# syntax=docker/dockerfile:1.7
FROM ubuntu:24.04 AS compat-builder

RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc libc6-dev \
    && rm -rf /var/lib/apt/lists/*

COPY compat/gs_null_shim.c /tmp/gs_null_shim.c
RUN gcc -std=c11 -O2 -fPIC -shared -Wall -Wextra -Werror \
    -o /gsfe-server-compat.so /tmp/gs_null_shim.c

FROM ubuntu:24.04

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV DEBIAN_FRONTEND=noninteractive
ENV GREENSERVE_MODULE_PATH=/usr/local/lib/modules
ENV PORT=3000

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates curl unzip sudo jq \
        libcurl4-openssl-dev libssl-dev zlib1g \
    && rm -rf /var/lib/apt/lists/*

# MacoraOne installs the runtime and native modules from the central
# greenServeFE- release repository. No alternate release source is used.
RUN curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && mkdir -p /usr/local/lib/modules \
    && one install greenServeFE server gs_json system construct gs_string gs_math \
    && greenServeFE --version \
    && for module in server gs_json system construct gs_string gs_math; do test -s "/usr/local/lib/modules/$module.so"; done

COPY --from=compat-builder /gsfe-server-compat.so /usr/local/lib/libgsfe-server-compat.so
ENV LD_PRELOAD=/usr/local/lib/libgsfe-server-compat.so

WORKDIR /app
COPY . .

# BuildKit secret is mounted only for this RUN and is never stored in an image layer.
RUN --mount=type=secret,id=github_token,target=/run/secrets/github_token,required=false \
    set -euo pipefail; \
    if [ -f /run/secrets/github_token ]; then export GITHUB_TOKEN="$(cat /run/secrets/github_token)"; fi; \
    chmod +x /app/start.sh \
    && greenServeFE vm-test.gsve \
    && greenServeFE server-module-test.gsve \
    && greenServeFE github-releases-test.gsve | tee /tmp/github-release-test.log \
    && grep -q "GREEN_SERVE_FE_GITHUB_RELEASE_API_TEST_PASS" /tmp/github-release-test.log

# Verify real GSVE HTTP routes with the same temporary GitHub credential.
RUN --mount=type=secret,id=github_token,target=/run/secrets/github_token,required=false \
    set -euo pipefail; \
    if [ -f /run/secrets/github_token ]; then export GITHUB_TOKEN="$(cat /run/secrets/github_token)"; fi; \
    greenServeFE server.gsve > /tmp/greenservefe-release-browser.log 2>&1 & \
    server_pid=$!; \
    trap 'kill "$server_pid" 2>/dev/null || true' EXIT; \
    ready=0; \
    for attempt in $(seq 1 30); do \
      if curl -fsS http://127.0.0.1:3000/api/health >/dev/null; then ready=1; break; fi; \
      sleep 1; \
    done; \
    if [ "$ready" != "1" ]; then cat /tmp/greenservefe-release-browser.log; exit 1; fi; \
    greenServeFE server-request-test.gsve | tee /tmp/github-release-http-test.log; \
    grep -q "GREEN_SERVE_FE_GITHUB_RELEASE_HTTP_TEST_PASS" /tmp/github-release-http-test.log

EXPOSE 3000
CMD ["/app/start.sh"]

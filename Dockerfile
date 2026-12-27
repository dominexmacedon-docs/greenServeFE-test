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

# Install the production runtime and only the native modules required by the app.
# The deployment platform supplies GITHUB_TOKEN at container runtime when configured.
RUN --mount=type=secret,id=github_token,target=/run/secrets/github_token,required=false \
    set -euo pipefail; \
    if [ -f /run/secrets/github_token ]; then export GITHUB_TOKEN="$(cat /run/secrets/github_token)"; fi; \
    curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && mkdir -p /usr/local/lib/modules \
    && one install greenServeFE server gs_json system construct gs_string gs_math \
    && greenServeFE --version \
    && for module in server gs_json system construct gs_string gs_math; do test -s "/usr/local/lib/modules/$module.so"; done

COPY --from=compat-builder /gsfe-server-compat.so /usr/local/lib/libgsfe-server-compat.so
ENV LD_PRELOAD=/usr/local/lib/libgsfe-server-compat.so

WORKDIR /app
COPY . .
RUN chmod +x /app/start.sh

EXPOSE 3000

# EthioDeploy starts this command when it launches the production container.
CMD ["/app/start.sh"]

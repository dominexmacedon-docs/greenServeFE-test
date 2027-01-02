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

# Install the runtime and each native module explicitly.
RUN curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && mkdir -p /usr/local/lib/modules \
    && one install greenServeFE \
    && greenServeFE --version \
    && one install gs_json \
    && test -s /usr/local/lib/modules/gs_json.so \
    && one install server \
    && test -s /usr/local/lib/modules/server.so \
    && one install filesystem \
    && test -s /usr/local/lib/modules/filesystem.so \
    && one install system \
    && test -s /usr/local/lib/modules/system.so \
    && one install huggingface \
    && { test -s /usr/local/lib/modules/huggingface.so || test -s /usr/local/lib/modules/huggingface; } \
    && one install gs_time \
    && test -s /usr/local/lib/modules/gs_time.so \
    && one install gs_math \
    && test -s /usr/local/lib/modules/gs_math.so

COPY --from=compat-builder /gsfe-server-compat.so /usr/local/lib/libgsfe-server-compat.so
ENV LD_PRELOAD=/usr/local/lib/libgsfe-server-compat.so

# Verify the native modules used by main.gsve can be loaded.
RUN printf 'import gs_json;\nprint(type(gs_json.parse("{}")) == "object");\n' > /tmp/gs-json-install-check.gsve \
    && greenServeFE /tmp/gs-json-install-check.gsve | grep -qx 'true' \
    && printf 'import huggingface;\nprint(huggingface.module_info().name);\n' > /tmp/huggingface-install-check.gsve \
    && greenServeFE /tmp/huggingface-install-check.gsve | grep -qx 'huggingface' \
    && printf 'import server;\nprint(server.info().version);\n' > /tmp/server-install-check.gsve \
    && greenServeFE /tmp/server-install-check.gsve | grep -qx '1.0.8' \
    && printf 'import system;\nprint(system.env_get("PATH") != null);\n' > /tmp/system-install-check.gsve \
    && greenServeFE /tmp/system-install-check.gsve | grep -qx 'true'

WORKDIR /app
COPY . .
RUN chmod +x /app/start.sh

# Confirm the application starts listening on the deployment-provided PORT.
RUN set -e; \
    test -s /app/main.gsve; \
    test -s /app/index.html; \
    PORT=18080 greenServeFE /app/main.gsve >/tmp/greenservefe-smoke.log 2>&1 & app_pid=$!; \
    trap 'kill "$app_pid" 2>/dev/null || true' EXIT; \
    for attempt in $(seq 1 20); do \
        if curl --silent --fail http://127.0.0.1:18080/api/status >/dev/null; then break; fi; \
        sleep 1; \
    done; \
    curl --silent --show-error --fail http://127.0.0.1:18080/ | grep -q 'GreenServeFE datasets'; \
    kill "$app_pid" 2>/dev/null || true; \
    wait "$app_pid" 2>/dev/null || true; \
    trap - EXIT

EXPOSE 3000
CMD ["/app/start.sh"]

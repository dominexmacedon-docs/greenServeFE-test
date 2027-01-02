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

# Install only the runtime modules used by this server-led website.
RUN curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && mkdir -p /usr/local/lib/modules \
    && one install greenServeFE \
    && greenServeFE --version \
    && one install server \
    && test -s /usr/local/lib/modules/server.so \
    && one install system \
    && test -s /usr/local/lib/modules/system.so

COPY --from=compat-builder /gsfe-server-compat.so /usr/local/lib/libgsfe-server-compat.so
ENV LD_PRELOAD=/usr/local/lib/libgsfe-server-compat.so

RUN printf 'import server;\nprint(server.info().version);\n' > /tmp/server-check.gsve \
    && greenServeFE /tmp/server-check.gsve | grep -qx '1.0.8' \
    && printf 'import system;\nprint(system.env_get("PATH") != null);\n' > /tmp/system-check.gsve \
    && greenServeFE /tmp/system-check.gsve | grep -qx 'true'

WORKDIR /app
COPY . .
RUN chmod +x /app/start.sh

# Exercise the actual GSVE routes and server-rendered template during image build.
RUN set -e; \
    test -s /app/main.gsve; \
    test -s /app/index.html; \
    PORT=18080 greenServeFE /app/main.gsve >/tmp/greenservefe-smoke.log 2>&1 & app_pid=$!; \
    trap 'kill "$app_pid" 2>/dev/null || true' EXIT; \
    ready=0; \
    for attempt in $(seq 1 25); do \
        if curl --silent --fail http://127.0.0.1:18080/health >/dev/null; then ready=1; break; fi; \
        sleep 1; \
    done; \
    if [ "$ready" -ne 1 ]; then cat /tmp/greenservefe-smoke.log; exit 1; fi; \
    curl --silent --show-error --fail http://127.0.0.1:18080/ | grep -q 'Understand the engine'; \
    curl --silent --show-error --fail http://127.0.0.1:18080/api/status | grep -q 'greenServeFE and Dominex Macedon learning site'; \
    curl --silent --show-error --fail http://127.0.0.1:18080/quiz | grep -q 'What is greenServeFE'; \
    curl --silent --show-error --fail --location --data 'step=0&score=0&answer=0' http://127.0.0.1:18080/answer | grep -q 'Which sequence describes the documented greenServeFE execution pipeline'; \
    kill "$app_pid" 2>/dev/null || true; \
    wait "$app_pid" 2>/dev/null || true; \
    trap - EXIT

EXPOSE 3000
CMD ["/app/start.sh"]

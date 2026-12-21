FROM ubuntu:24.04

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV DEBIAN_FRONTEND=noninteractive
ENV GREENSERVE_MODULE_PATH=/usr/local/lib/modules
ENV PORT=3000

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        jq \
        unzip \
        sudo \
        libcurl4-openssl-dev \
        libssl-dev \
        zlib1g \
    && rm -rf /var/lib/apt/lists/*

# Install the latest catalogued runtime and native modules.
# No module version is pinned: MacoraOne resolves the current release.
RUN curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && mkdir -p /usr/local/lib/modules \
    && one install greenServeFE \
    && one install server \
    && one install auth \
    && one install gs_json \
    && one install gs_file \
    && one install gs_validate \
    && one install gs_uuid \
    && one install gs_time \
    && one install gs_string \
    && one install construct \
    && greenServeFE --version \
    && for module in server auth gs_json gs_file gs_validate gs_uuid gs_time gs_string construct; do \
         test -s "/usr/local/lib/modules/$module.so"; \
       done

WORKDIR /app
COPY . .

RUN set -euo pipefail \
    && chmod +x /app/start.sh \
    && greenServeFE vm-test.gsve \
    && greenServeFE server-module-test.gsve \
    && greenServeFE json-test.gsve \
    && greenServeFE app-test.gsve | tee /tmp/app-test.log \
    && grep -q "GREEN_SERVE_FE_MESSAGING_APP_TEST_PASS" /tmp/app-test.log \
    && printf '%s\n' '{"users":[],"sessions":[]}' > /app/auth.json \
    && printf '%s\n' '{"conversations":[]}' > /app/database.json \
    && printf '%s\n' '{"messages":[]}' > /app/message.json \
    && rm -f /app/data/.build-check.json

EXPOSE 3000
CMD ["/app/start.sh"]

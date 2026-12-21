FROM debian:bookworm-slim

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV DEBIAN_FRONTEND=noninteractive
ENV GREENSERVE_MODULE_PATH=/usr/local/lib/modules
ENV PORT=10000

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        jq \
        unzip \
        sudo \
        libcurl4 \
        libssl3 \
        zlib1g \
    && rm -rf /var/lib/apt/lists/*

# Install MacoraOne, then install the greenServeFE runtime and native modules.
RUN curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && one install greenServeFE \
    && one install server \
    && one install gs_json \
    && greenServeFE --version \
    && test -s /usr/local/lib/modules/server.so \
    && test -s /usr/local/lib/modules/gs_json.so

WORKDIR /app

COPY . .

RUN chmod +x /app/start.sh \
    && mkdir -p /app/data \
    && greenServeFE vm-test.gsve \
    && greenServeFE server-module-test.gsve \
    && greenServeFE json-test.gsve \
    && rm -f /app/data/.build-check.json

EXPOSE 10000

CMD ["/app/start.sh"]

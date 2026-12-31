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

# Install the public greenServeFE runtime and native HTTP server module.
RUN curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && mkdir -p /usr/local/lib/modules \
    && one install greenServeFE server \
    && greenServeFE --version \
    && test -s /usr/local/lib/modules/server.so \
    # Install the native JSON module explicitly before the Hugging Face GSVE package.
    # The package manifest declares gs_json as a native dependency, but relying only
    # on transitive dependency installation leaves huggingface.gsve importing a
    # module without the parse export in this runtime image.
    && one install gs_json \
    && test -s /usr/local/lib/modules/gs_json.so \
    && one install huggingface

COPY --from=compat-builder /gsfe-server-compat.so /usr/local/lib/libgsfe-server-compat.so
ENV LD_PRELOAD=/usr/local/lib/libgsfe-server-compat.so

# Verify the installed Hugging Face package after the server compatibility shim is active.
RUN printf 'import gs_json;\nprint(gs_json.parse("{\\"ok\\":true}").ok);\n' > /tmp/gs-json-install-check.gsve \
    && greenServeFE /tmp/gs-json-install-check.gsve | grep -qx 'true' \
    && printf 'import huggingface;\nprint(huggingface.module_info().name);\n' > /tmp/huggingface-install-check.gsve \
    && greenServeFE /tmp/huggingface-install-check.gsve | grep -qx 'huggingface'

WORKDIR /app
COPY . .
RUN chmod +x /app/start.sh

# Compile/import the application-side GSVE loader after the repository files are copied.
RUN greenServeFE /app/huggingface_dataset.gsve

EXPOSE 3000
CMD ["/app/start.sh"]

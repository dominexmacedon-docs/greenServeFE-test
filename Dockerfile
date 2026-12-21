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

# Install MacoraOne, then install the runtime and native modules.
# The direct-release fallback is used only if the public GitHub API catalogue
# is temporarily rate-limited. The normal path remains the requested one install commands.
RUN curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && mkdir -p /usr/local/lib/modules \
    && install_release_asset() { \
         asset_url="$1"; \
         file_pattern="$2"; \
         destination="$3"; \
         temp_dir="$(mktemp -d)"; \
         curl -fL --retry 3 "$asset_url" -o "$temp_dir/package.zip"; \
         unzip -q "$temp_dir/package.zip" -d "$temp_dir/extracted"; \
         found_file="$(find "$temp_dir/extracted" -type f $file_pattern -print -quit)"; \
         if [ -z "$found_file" ]; then echo "Expected file not found in $asset_url" >&2; find "$temp_dir/extracted" -maxdepth 4 -type f -print >&2; exit 1; fi; \
         install -D -m 0755 "$found_file" "$destination"; \
         rm -rf "$temp_dir"; \
       } \
    && if ! one install greenServeFE; then \
         echo "MacoraOne catalogue unavailable; installing the published greenServeFE release asset."; \
         install_release_asset "https://github.com/dominexmacedon-docs/greenServeFE-/releases/download/greenServeFE-v1.0.8/greenServeFE-linux-x86_64.zip" "\\( -name greenServeFE -o -name greenServeFE-linux-x86_64 \\)" "/usr/local/bin/greenServeFE"; \
       fi \
    && if ! one install server; then \
         echo "MacoraOne catalogue unavailable; installing the published server module asset."; \
         install_release_asset "https://github.com/dominexmacedon-docs/greenServeFE-/releases/download/server-v1.0.7/server-linux-x86_64.zip" "-name server.so" "/usr/local/lib/modules/server.so"; \
       fi \
    && if ! one install gs_json; then \
         echo "MacoraOne catalogue unavailable; installing the published gs_json module asset."; \
         install_release_asset "https://github.com/dominexmacedon-docs/greenServeFE-/releases/download/gs_json-v1.0.1/gs_json-linux-x86_64.zip" "-name gs_json.so" "/usr/local/lib/modules/gs_json.so"; \
       fi \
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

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

# Prefer MacoraOne's unpinned installer commands so the catalogue selects
# the latest package. If the public GitHub release catalogue is rate-limited,
# use the latest published release asset recorded for each module.
RUN curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && mkdir -p /usr/local/lib/modules \
    && install_package() { \
         package="$1"; \
         release_tag="$2"; \
         if one install "$package"; then \
           echo "Installed $package through MacoraOne."; \
         else \
           echo "Catalogue unavailable for $package; using its latest published release asset."; \
           temp_dir="$(mktemp -d)"; \
           curl -fL --retry 3 "https://github.com/dominexmacedon-docs/greenServeFE-/releases/download/$release_tag/$package-linux-x86_64.zip" -o "$temp_dir/package.zip"; \
           unzip -q "$temp_dir/package.zip" -d "$temp_dir/extracted"; \
           if [ "$package" = "greenServeFE" ]; then \
             binary="$(find "$temp_dir/extracted" -type f -name 'greenServeFE' -print -quit)"; \
             if [ -z "$binary" ]; then binary="$(find "$temp_dir/extracted" -type f -name 'greenServeFE*' -print -quit)"; fi; \
             test -n "$binary"; \
             install -m 0755 "$binary" /usr/local/bin/greenServeFE; \
           else \
             module_file="$(find "$temp_dir/extracted" -type f -name "$package.so" -print -quit)"; \
             test -n "$module_file"; \
             install -m 0755 "$module_file" "/usr/local/lib/modules/$package.so"; \
           fi; \
           rm -rf "$temp_dir"; \
         fi; \
       } \
    && install_package greenServeFE greenServeFE-v1.0.8 \
    && install_package server server-v1.0.7 \
    && install_package auth auth-v1.0.0 \
    && install_package gs_json gs_json-v1.0.1 \
    && install_package gs_file gs_file-v1.0.0 \
    && install_package gs_validate gs_validate-v1.0.0 \
    && install_package gs_uuid gs_uuid-v1.0.0 \
    && install_package gs_time gs_time-v1.0.0 \
    && install_package gs_string gs_string-v1.0.0 \
    && install_package construct construct-v1.0.1 \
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

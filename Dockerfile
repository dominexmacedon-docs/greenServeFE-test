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
        ca-certificates curl unzip sudo \
        libcurl4-openssl-dev libssl-dev zlib1g \
    && rm -rf /var/lib/apt/lists/*

# Install the runtime and the native modules required by the release browser.
# MacoraOne remains the primary installer. The official build repository's
# published release assets are the deterministic fallback.
RUN curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && mkdir -p /usr/local/lib/modules \
    && install_release_or_catalogue() { \
         package="$1"; version="$2"; release_tag="$3"; asset="$4"; \
         if one install "$package" "$version"; then \
           echo "Installed $package $version through MacoraOne."; \
         else \
           echo "Catalogue install unavailable; using $package from greenServeFE-build/$release_tag."; \
           temp_dir="$(mktemp -d)"; \
           curl -fL --retry 3 "https://github.com/dominexmacedon-docs/greenServeFE-build/releases/download/$release_tag/$asset" -o "$temp_dir/package.zip"; \
           unzip -q "$temp_dir/package.zip" -d "$temp_dir/extracted"; \
           if [ "$package" = "greenServeFE" ]; then \
             binary="$(find "$temp_dir/extracted" -type f -name 'greenServeFE' -print -quit)"; \
             test -n "$binary"; install -m 0755 "$binary" /usr/local/bin/greenServeFE; \
           else \
             module_file="$(find "$temp_dir/extracted" -type f -name "$package.so" -print -quit)"; \
             test -n "$module_file"; install -m 0755 "$module_file" "/usr/local/lib/modules/$package.so"; \
           fi; \
           rm -rf "$temp_dir"; \
         fi; \
       } \
    && install_release_or_catalogue greenServeFE 1.1.0 greenServeFE-latest greenServeFE-linux-x86_64.zip \
    && install_release_or_catalogue server 1.0.8 server-build-13 server-linux-x86_64.zip \
    && one install gs_json 1.0.0 \
    && one install system 1.0.0 \
    && greenServeFE --version \
    && for module in server gs_json system; do test -s "/usr/local/lib/modules/$module.so"; done

COPY --from=compat-builder /gsfe-server-compat.so /usr/local/lib/libgsfe-server-compat.so
ENV LD_PRELOAD=/usr/local/lib/libgsfe-server-compat.so

WORKDIR /app
COPY . .

RUN set -euo pipefail \
    && chmod +x /app/start.sh \
    && greenServeFE vm-test.gsve \
    && greenServeFE server-module-test.gsve \
    && greenServeFE github-releases-test.gsve | tee /tmp/github-release-test.log \
    && grep -q "GREEN_SERVE_FE_GITHUB_RELEASE_API_TEST_PASS" /tmp/github-release-test.log

# Verify the actual GSVE HTTP routes, including the GitHub Releases proxy.
RUN set -euo pipefail; \
    greenServeFE server.gsve > /tmp/greenservefe-release-browser.log 2>&1 & \
    server_pid=$!; \
    trap 'kill "$server_pid" 2>/dev/null || true' EXIT; \
    ready=0; \
    for attempt in $(seq 1 30); do \
      if curl -fsS http://127.0.0.1:3000/api/health >/dev/null; then ready=1; break; fi; \
      sleep 1; \
    done; \
    test "$ready" = "1"; \
    greenServeFE server-request-test.gsve | tee /tmp/github-release-http-test.log; \
    grep -q "GREEN_SERVE_FE_GITHUB_RELEASE_HTTP_TEST_PASS" /tmp/github-release-http-test.log

EXPOSE 3000
CMD ["/app/start.sh"]

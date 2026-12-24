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
        ca-certificates curl jq unzip sudo \
        libcurl4-openssl-dev libssl-dev zlib1g \
    && rm -rf /var/lib/apt/lists/*

# Install a compatible runtime/module set. The small preload shim supplies
# the server 1.0.8 module's unused gs_null failure-path symbol reference.
RUN curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash \
    && command -v one \
    && mkdir -p /usr/local/lib/modules \
    && install_package() { \
         package="$1"; version="$2"; release_tag="$3"; release_repo="${4:-greenServeFE-}"; \
         if one install "$package" "$version"; then \
           echo "Installed $package $version through MacoraOne."; \
         else \
           echo "Catalogue unavailable for $package $version; using its matching release asset."; \
           temp_dir="$(mktemp -d)"; \
           curl -fL --retry 3 "https://github.com/dominexmacedon-docs/$release_repo/releases/download/$release_tag/$package-linux-x86_64.zip" -o "$temp_dir/package.zip"; \
           unzip -q "$temp_dir/package.zip" -d "$temp_dir/extracted"; \
           if [ "$package" = "greenServeFE" ]; then \
             binary="$(find "$temp_dir/extracted" -type f -name 'greenServeFE' -print -quit)"; \
             if [ -z "$binary" ]; then binary="$(find "$temp_dir/extracted" -type f -name 'greenServeFE*' -print -quit)"; fi; \
             test -n "$binary"; install -m 0755 "$binary" /usr/local/bin/greenServeFE; \
           else \
             module_file="$(find "$temp_dir/extracted" -type f -name "$package.so" -print -quit)"; \
             test -n "$module_file"; install -m 0755 "$module_file" "/usr/local/lib/modules/$package.so"; \
           fi; \
           rm -rf "$temp_dir"; \
         fi; \
       } \
    && install_package greenServeFE 1.1.0 greenServeFE-v1.1.0 \
    && install_package server 1.0.8 server-v1.0.8 \
    && install_package gs_compute 1.0.4 gs_compute-v1.0.4 \
    && install_package construct 1.0.1 construct-build-4 greenServeFE-build \
    && install_package filesystem 1.0.1 filesystem-build-4-1 greenServeFE-build \
    && greenServeFE --version \
    && for module in server gs_compute construct filesystem; do test -s "/usr/local/lib/modules/$module.so"; done

COPY --from=compat-builder /gsfe-server-compat.so /usr/local/lib/libgsfe-server-compat.so
ENV LD_PRELOAD=/usr/local/lib/libgsfe-server-compat.so

WORKDIR /app
COPY . .

RUN set -euo pipefail \
    && chmod +x /app/start.sh \
    && greenServeFE vm-test.gsve \
    && greenServeFE server-module-test.gsve \
    && greenServeFE app-test.gsve | tee /tmp/physics-test.log \
    && grep -q "GREEN_SERVE_FE_PHYSICS_APP_TEST_PASS" /tmp/physics-test.log \
    && greenServeFE module-integration-test.gsve | tee /tmp/module-test.log \
    && grep -q "GREEN_SERVE_FE_NATIVE_MODULE_INTEGRATION_TEST_PASS" /tmp/module-test.log \
    && greenServeFE memory-performance-test.gsve | tee /tmp/memory-test.log \
    && grep -q "GREEN_SERVE_FE_MEMORY_PERFORMANCE_TEST_PASS" /tmp/memory-test.log

EXPOSE 3000
CMD ["/app/start.sh"]

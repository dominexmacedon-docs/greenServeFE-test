#!/usr/bin/env bash
set -euo pipefail

cd /app
mkdir -p data

if [[ ! -f data/notes.json ]]; then
    printf '[]\n' > data/notes.json
fi

exec greenServeFE server.gsve

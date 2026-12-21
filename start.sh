#!/usr/bin/env bash
set -euo pipefail

cd /app

if [[ ! -f auth.json ]]; then
    printf '%s\n' '{"users":[],"sessions":[]}' > auth.json
fi

if [[ ! -f database.json ]]; then
    printf '%s\n' '{"conversations":[]}' > database.json
fi

if [[ ! -f message.json ]]; then
    printf '%s\n' '{"messages":[]}' > message.json
fi

exec greenServeFE server.gsve

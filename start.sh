#!/usr/bin/env bash
set -euo pipefail

cd /app
exec greenServeFE multiple_choice.gsve

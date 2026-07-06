#!/usr/bin/env bash
# Restore the pristine published package.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf node_modules/micro-memoize
npm i >/dev/null
echo "restored pristine micro-memoize@5.1.1"

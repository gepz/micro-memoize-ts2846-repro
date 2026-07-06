#!/usr/bin/env bash
# The working fix: point the re-export specifiers at the implementation paths,
# matching what dist/umd/index.d.ts already does ("./stats.js").
set -euo pipefail
cd "$(dirname "$0")/.."
sed -i "s|from './stats.d.mts'|from './stats.mjs'|" node_modules/micro-memoize/dist/es/index.d.mts
sed -i "s|from './stats.d.cts'|from './stats.cjs'|" node_modules/micro-memoize/dist/cjs/index.d.cts
echo "applied implementation-path specifier fix"

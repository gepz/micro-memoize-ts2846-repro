#!/usr/bin/env bash
# The variant proposed in issue #156: import type, then re-export.
# Clears TS2846 but makes the exports type-only -> TS1361 in consumer code.
set -euo pipefail
cd "$(dirname "$0")/.."
NAMES='clearStats, isCollectingStats, getStats, startCollectingStats, stopCollectingStats'
sed -i "s|export { $NAMES } from './stats.d.mts';|import type { $NAMES } from './stats.d.mts';\nexport { $NAMES };|" node_modules/micro-memoize/dist/es/index.d.mts
sed -i "s|export { $NAMES } from './stats.d.cts';|import type { $NAMES } from './stats.d.cts';\nexport { $NAMES };|" node_modules/micro-memoize/dist/cjs/index.d.cts
echo "applied import-type-then-export variant"

import { memoize, clearStats, getStats, startCollectingStats } from 'micro-memoize';

export const f = memoize((x: number) => x + 1);

// Exercise the stats exports as VALUES. This is what breaks under the
// "import type + export" declaration variant (TS1361), independent of skipLibCheck.
startCollectingStats();
export const stats = getStats();
clearStats();

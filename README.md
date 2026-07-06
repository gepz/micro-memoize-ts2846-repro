# micro-memoize TS2846 reproduction

Reproduction for [planttheidea/micro-memoize#156](https://github.com/planttheidea/micro-memoize/issues/156):
the es and cjs dist typings of `micro-memoize@5.1.1` re-export the stats functions from
declaration-file specifiers (`./stats.d.mts` / `./stats.d.cts`), which fails with **TS2846**
for any consumer compiling with `skipLibCheck: false`.

Pinned: `micro-memoize@5.1.1`, `typescript@5.9.3`, `@types/node@24.0.10`.

## Setup

```sh
npm i
```

## Scripts

| Script | What it does |
| --- | --- |
| `npm run check` | `tsc` with `module: esnext`, `moduleResolution: bundler`, `skipLibCheck: false` |
| `npm run check:skiplibcheck` | same, but `--skipLibCheck` |
| `npm run check:nodenext` | `tsc` with `module: nodenext` (exercises the cjs typings) |
| `npm run apply-fix` | edits `node_modules`: re-export specifiers → implementation paths (`./stats.mjs` / `./stats.cjs`) |
| `npm run apply-import-type-variant` | edits `node_modules`: `import type { ... }` then `export { ... }` |
| `npm run restore` | reinstalls pristine `micro-memoize@5.1.1` |

The consumer file (`index.ts`) deliberately **calls** the stats functions, because any
correct declaration shape must keep them value-exports:

```ts
import { memoize, clearStats, getStats, startCollectingStats } from 'micro-memoize';

export const f = memoize((x: number) => x + 1);

startCollectingStats();
export const stats = getStats();
clearStats();
```

## Results (typescript 5.9.3)

| Declaration shape | `skipLibCheck: false` | `skipLibCheck: true` |
| --- | --- | --- |
| pristine 5.1.1 | ❌ TS2846 | ✅ clean |
| `import type` + `export { ... }` | ❌ TS1361 (in consumer code) | ❌ TS1361 (in consumer code) |
| implementation-path specifiers | ✅ clean | ✅ clean |

`npm run check:nodenext` shows the same TS2846 on pristine 5.1.1 (via `dist/cjs/index.d.cts`)
and is clean after `apply-fix`.

### 1. Pristine

```
$ npm run check
node_modules/micro-memoize/dist/es/index.d.mts(4,100): error TS2846: A declaration file cannot be imported without 'import type'. Did you mean to import an implementation file './stats.mjs' instead?

$ npm run check:nodenext
node_modules/micro-memoize/dist/cjs/index.d.cts(4,100): error TS2846: A declaration file cannot be imported without 'import type'. Did you mean to import an implementation file './stats' instead?
```

`npm run check:skiplibcheck` passes: TS2846 is located inside the declaration file, so
`skipLibCheck: true` suppresses it.

### 2. `import type` + `export { ... }` variant

The variant proposed in the issue thread:

```ts
import type { clearStats, isCollectingStats, getStats, startCollectingStats, stopCollectingStats } from './stats.d.mts';

export { clearStats, isCollectingStats, getStats, startCollectingStats, stopCollectingStats };
```

This clears TS2846, but re-exporting bindings that were imported with `import type`
makes the exports **type-only**. Consumers that use the stats API as values then fail —
and since the errors land in *consumer* code, `skipLibCheck` does not help:

```
$ npm run apply-import-type-variant && npm run check
index.ts(7,1): error TS1361: 'startCollectingStats' cannot be used as a value because it was imported using 'import type'.
index.ts(8,22): error TS1361: 'getStats' cannot be used as a value because it was imported using 'import type'.
index.ts(9,1): error TS1361: 'clearStats' cannot be used as a value because it was imported using 'import type'.
```

Note the failure is silent for consumers that only use `memoize` — the break only
surfaces when the stats API is used as values.

The reason a plain `export { ... } from './stats.d.mts'` triggers TS2846 in the first
place is that `stats.d.mts` declares runtime values (`export declare function clearStats(...)`),
so the re-export is a *value* re-export; a genuinely type-only re-export would not
trigger the error.

### 3. Implementation-path specifiers (the fix)

```diff
--- a/dist/es/index.d.mts
+++ b/dist/es/index.d.mts
-export { clearStats, isCollectingStats, getStats, startCollectingStats, stopCollectingStats } from './stats.d.mts';
+export { clearStats, isCollectingStats, getStats, startCollectingStats, stopCollectingStats } from './stats.mjs';

--- a/dist/cjs/index.d.cts
+++ b/dist/cjs/index.d.cts
-export { clearStats, isCollectingStats, getStats, startCollectingStats, stopCollectingStats } from './stats.d.cts';
+export { clearStats, isCollectingStats, getStats, startCollectingStats, stopCollectingStats } from './stats.cjs';
```

```
$ npm run apply-fix
$ npm run check && npm run check:skiplibcheck && npm run check:nodenext
(all exit 0)
```

There is no physical `stats.mjs` / `stats.cjs` in the published `dist` (the runtime is
bundled into `index.mjs` / `index.cjs`) — the specifier works because tsc maps
`.mjs` → `.d.mts` (and `.cjs` → `.d.cts`) during type resolution, and declaration files
are never loaded at runtime. So the fix resolves to the exact same declaration file and
cannot weaken type coverage. This is the same pattern the published umd typings already
use: `dist/umd/index.d.ts` re-exports from `./stats.js`.

## Sidenote: TS2503 without @types/node

`@types/node` is installed here to keep the reproduction focused on TS2846. Remove it
and `npm run check` additionally reports:

```
node_modules/micro-memoize/dist/es/expires.d.mts(11,15): error TS2503: Cannot find namespace 'NodeJS'.
```

because `expires.d.mts` references `NodeJS.Timeout` unconditionally, which affects
browser-only consumers with `skipLibCheck: false`.

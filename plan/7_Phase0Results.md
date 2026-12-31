# Phase 0 results

Run on 31 December 2026 with Blood `0.0.28`. The spike code was throwaway and was deleted once phase 1 replaced it; the "How to run" steps and paths below are kept as a record.

**Verdict: continue with Blood for both backend and frontend.** The TypeScript fallback is not needed.

## How to run

With Docker Desktop running, from the project folder:

```sh
docker compose -f spikes/compose.yaml up -d toolchain   # http://localhost:8080
docker compose -f spikes/compose.yaml logs -f toolchain
docker compose -f spikes/compose.yaml down              # add -v to delete data and caches
```

The first start downloads packages and builds, so it takes a few minutes.

## Results

| Check | Result | Evidence |
|---|---|---|
| Toolchain in a container | Pass | Pinned, checksum-verified image in `deploy/docker/` |
| Server with PostgreSQL | Pass | `spikes/api/smoke.sh`: save and load, invalid input, 300 kB binary upload, 413 over 1 MiB, clean SIGTERM exit, data kept across restart |
| Types shared by server and browser | Pass | `spikes/contract` is compiled into both |
| 1. Form saves and loads | Pass | Typed with a real keyboard, including Unicode and mid-text edits |
| 2. Long list | Pass | 500 rows; one scroll step costs 3.6 ms median, 5.6 ms at p95 |
| 3. Drag, move, link | Pass | Mouse and touch |
| 4. Image, sound, upload | Pass, after a bridge fix | Real browser elements placed by `View.surface` |
| 5. Tablet | Partial | Emulated touch: tap, drag, typing and swipe scrolling work, the last only with our workaround |

The WASM module is about 970 kB uncompressed and builds in about 30 seconds.

## Not verified

- A real tablet, the on-screen keyboard, iOS Safari, and Firefox. Only Chromium with emulated touch was used.
- A screen reader.
- Crypto and TLS beyond database password authentication (no TLS, no OAuth, no password hashing yet).

## What we have to build ourselves

- **Network access.** The WASM module has no imports. The app queues requests in its model and JavaScript performs them.
- **Host hooks.** Blood's `host.js` exposes neither the WASM exports nor the frame. `spikes/web-host/patch.mjs` patches the copy at build time and fails if Blood changes it.
- **Touch scrolling.** The host scrolls on `wheel` only. The bridge converts swipes. It has no momentum, and it currently finds the drag board by its label, which needs a general solution.
- **Styling.** The default buttons and fields are barely visible on the dark background. Phase 1 needs a theme.
- **Responsive layout.** The spike board has a fixed 760 pt width, which does not fit a narrow tablet.

## Blood notes

Useful when writing the real code.

- Compiler errors were specific and usually included the fix.
- A layer states its `needs` on the `layer` header. Concrete layers are provided only in `main` or tests.
- Every route needs its own route id, even two methods on one path. Sharing one fails at startup with a route conflict.
- A catch-all arm over several error types cannot read the error; write one arm per type to log it.
- A workspace allows one `Grant` per target package, and none for a direct dependency.
- An all-zero clip rectangle from `View.surface` means "not clipped".
- `ui.canvas` draws strokes and triangles, not text. Text on the map is layered over the canvas.
- `blood lint` flags catch-all arms that drop errors. The spike code has some; real code should not.

# Frontend

## How Blood runs in the browser

`ui.web` compiles the app to a WASM module with no imports. It cannot call the browser itself. A JavaScript host runs it, draws the frame on a canvas and feeds input back. The host ships with Blood in `pkg/ui/web/js/`.

The Blood side is a model, a `draw` function and an `on` function that handles messages.

## Bridge we have to write

- **Network:** the app queues requests in its model. JavaScript reads them through an exported function, calls `fetch` and passes the response back in.
- **Browser elements:** `View.surface` reserves a rectangle in the layout. JavaScript places an `<img>`, `<audio>` control or file input there. This covers portraits, monster roars, maps and uploads.
- **URLs:** back button, deep links to an encounter.
- **Build:** WASM exports (modelled on `tools/ui-preview/frame.blood`) and a build script. It needs `wasm-ld`.

Keep the JavaScript small and free of game logic.

## Screens

| Screen | Contents |
|---|---|
| Library | Adversaries, items, NPCs: search, filter by tier and type, create and edit |
| Adversary window | Stat block, portrait, "play roar" button |
| Heroes | Party list and character sheet |
| Encounter builder | Adversaries and quantities, overrides, loot, notes, live budget display |
| Run | Spotlight, Fear, HP and stress tracks, conditions, adversary features |
| Campaign map | Drag encounters from a side list, move them, draw links, edit link descriptions, background map image |
| Account | Login, linked providers, sharing |

The run screen is used at the table, so it needs large targets, undo, and saving after every change.

## Spikes before feature work

Each one is small and throwaway. All must pass to continue with an all-Blood frontend.

1. A form with several text fields saves to and loads from a server.
2. A scrolling list of a few hundred rows stays smooth.
3. Dragging a box from a list onto a canvas, moving it, and connecting two boxes with a line.
4. An image and a sound shown through `View.surface`, and a file upload.
5. Usable on a tablet: touch drag and on-screen keyboard.

If one fails, record why (it is useful feedback on the language) and decide on the TypeScript fallback. The API does not change either way.

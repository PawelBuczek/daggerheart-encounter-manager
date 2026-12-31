// Exposes the hooks our bridge needs from Blood's browser host. Each anchor must match
// exactly once, so a Blood upgrade that changes the host fails the build instead of the app.
import { readFileSync, writeFileSync } from 'node:fs'

const dir = process.argv[2]

function patch(file, anchor, replacement) {
  const path = `${dir}/${file}`
  const parts = readFileSync(path, 'utf8').split(anchor)
  if (parts.length !== 2) throw Error(`${file}: expected one match for ${JSON.stringify(anchor)}, found ${parts.length - 1}`)
  writeFileSync(path, parts.join(replacement))
}

patch('window.js', 'get dead() { return dead },', 'get dead() { return dead },\n    exports: e,\n    handle,')
patch('host.js', 'runtimeReady = true\n', 'runtimeReady = true\n  queueMicrotask(() => opts.onReady?.({ ui, repaint: () => send() }))\n')
patch('host.js', 'showShapes, showLabels })\n  }', 'showShapes, showLabels })\n    queueMicrotask(() => opts.onFrame?.(frame))\n  }')
patch('host.js', "if (typeof document !== 'undefined' && document.getElementById('surface')) {\n  start().catch(fail)\n}", '')

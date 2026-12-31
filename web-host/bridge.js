// Gives the import-free WASM app what it cannot do itself: network requests.
import { start } from './host.js'

const encoder = new TextEncoder()
const decoder = new TextDecoder()
let app = null
let queue = Promise.resolve()

function withBuffer(size, use) {
  const e = app.ui.exports
  const ptr = e.blood_alloc(size, 16) >>> 0
  if (!ptr) throw Error('Wasm allocation failed')
  try {
    return use(ptr)
  } finally {
    e.blood_free(ptr, size)
  }
}

function takeRequest(size = 4096) {
  const [length, json] = withBuffer(size, ptr => {
    const n = app.ui.exports.bridge_take(app.ui.handle, ptr, size) >>> 0
    return [n, n && n <= size ? decoder.decode(new Uint8Array(app.ui.exports.memory.buffer, ptr, n)) : null]
  })
  if (!length) return null
  return json === null ? takeRequest(length) : JSON.parse(json)
}

function deliver(response) {
  const bytes = encoder.encode(JSON.stringify(response))
  withBuffer(bytes.length, ptr => {
    new Uint8Array(app.ui.exports.memory.buffer, ptr, bytes.length).set(bytes)
    if (!app.ui.exports.bridge_deliver(app.ui.handle, ptr, bytes.length)) throw Error('Response rejected')
  })
  app.repaint()
}

async function perform({ method, path, tag, body }) {
  let status = 0
  let text = ''
  try {
    const reply = await fetch(path, {
      method,
      // The server refuses writes without this header (CSRF protection).
      headers: { 'x-requested-with': 'encounter-manager', 'content-type': 'application/json' },
      body: method === 'GET' ? undefined : body,
      signal: AbortSignal.timeout(15000),
    })
    text = await reply.text()
    status = reply.status
  } catch (err) {
    console.error(err)
  }
  deliver({ tag, status, body: text })
}

function drain() {
  if (!app || app.ui.dead) return
  for (let request = takeRequest(); request; request = takeRequest()) {
    const next = request
    queue = queue.then(() => perform(next)).catch(console.error)
  }
}

// Blood's host scrolls on `wheel` only. Turn vertical swipes into wheel events, cancelling the
// press first so a swipe never counts as a tap.
function touchScroll(surface) {
  let id = null
  let startY = 0
  let lastY = 0
  let scrolling = false
  surface.addEventListener('pointerdown', e => {
    if (e.pointerType !== 'touch') return
    id = e.pointerId
    startY = lastY = e.clientY
    scrolling = false
  })
  surface.addEventListener('pointermove', e => {
    if (e.pointerId !== id) return
    if (!scrolling) {
      if (Math.abs(e.clientY - startY) < 8) return
      scrolling = true
      surface.dispatchEvent(new PointerEvent('pointercancel', { pointerId: id, bubbles: true }))
    }
    surface.dispatchEvent(new WheelEvent('wheel', { deltaY: lastY - e.clientY, clientX: e.clientX, clientY: e.clientY, bubbles: true, cancelable: true }))
    lastY = e.clientY
  })
  for (const type of ['pointerup', 'pointercancel']) {
    surface.addEventListener(type, e => {
      if (e.isTrusted && e.pointerId === id) id = null
    })
  }
}

start({
  onReady: ready => {
    app = ready
    touchScroll(document.getElementById('surface'))
    drain()
  },
  onFrame: drain,
}).catch(err => {
  const error = document.getElementById('error')
  error.hidden = false
  error.textContent = err?.message ?? String(err)
})

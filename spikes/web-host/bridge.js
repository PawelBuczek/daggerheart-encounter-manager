// Gives the import-free WASM app what it cannot do itself: fetch and real browser elements.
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
  let status = 599
  let text = ''
  try {
    const reply = await fetch(path, { method, body: method === 'GET' ? undefined : body })
    status = reply.status
    text = await reply.text()
  } catch (err) {
    text = String(err)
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

// A one second synthetic growl, standing in for an uploaded monster roar.
function roar() {
  const rate = 22050
  const data = new DataView(new ArrayBuffer(44 + rate * 2))
  const text = (at, value) => [...value].forEach((c, i) => data.setUint8(at + i, c.charCodeAt(0)))
  text(0, 'RIFF'); data.setUint32(4, 36 + rate * 2, true); text(8, 'WAVEfmt ')
  data.setUint32(16, 16, true); data.setUint16(20, 1, true); data.setUint16(22, 1, true)
  data.setUint32(24, rate, true); data.setUint32(28, rate * 2, true)
  data.setUint16(32, 2, true); data.setUint16(34, 16, true)
  text(36, 'data'); data.setUint32(40, rate * 2, true)
  for (let i = 0; i < rate; i++) {
    const t = i / rate
    const growl = Math.sin(2 * Math.PI * 70 * t) * (0.6 + 0.4 * Math.sin(2 * Math.PI * 23 * t))
    const noise = (Math.random() - 0.5) * 0.5
    data.setInt16(44 + i * 2, (growl + noise) * Math.sin(Math.PI * t) * 12000, true)
  }
  return URL.createObjectURL(new Blob([data.buffer], { type: 'audio/wav' }))
}

const slots = {
  1: () => {
    const img = document.createElement('img')
    img.id = 'portrait'
    img.alt = 'Uploaded portrait'
    img.src = '/api/file'
    return img
  },
  2: () => {
    const audio = document.createElement('audio')
    audio.id = 'roar'
    audio.controls = true
    audio.src = roar()
    return audio
  },
  3: () => {
    const input = document.createElement('input')
    input.id = 'upload'
    input.type = 'file'
    input.accept = 'image/png,image/jpeg,image/webp'
    input.addEventListener('change', async () => {
      const file = input.files[0]
      if (!file) return
      const reply = await fetch('/api/file', { method: 'PUT', headers: { 'content-type': file.type }, body: file })
      await reply.arrayBuffer()
      const img = document.getElementById('portrait')
      if (reply.ok && img) img.src = `/api/file?v=${Date.now()}`
      input.dataset.status = String(reply.status)
    })
    return input
  },
}

const embeds = new Map()

function place(frame) {
  const shown = new Set()
  for (const surface of frame.surfaces) {
    if (!surface.visible || !slots[surface.slotId]) continue
    let node = embeds.get(surface.slotId)
    if (!node) {
      node = slots[surface.slotId]()
      embeds.set(surface.slotId, node)
      document.getElementById('embeds').append(node)
    }
    const [x, y, w, h] = surface.rect
    const [cx, cy, cw, ch] = surface.clip
    // Blood sends an all-zero clip rectangle for "not clipped".
    const clipPath = cw > 0 && ch > 0
      ? `inset(${Math.max(0, cy - y)}px ${Math.max(0, x + w - cx - cw)}px ${Math.max(0, y + h - cy - ch)}px ${Math.max(0, cx - x)}px)`
      : 'none'
    Object.assign(node.style, { display: '', left: `${x}px`, top: `${y}px`, width: `${w}px`, height: `${h}px`, clipPath })
    shown.add(surface.slotId)
  }
  for (const [slot, node] of embeds) if (!shown.has(slot)) node.style.display = 'none'
}

// Blood's host scrolls on `wheel` only. Turn vertical swipes into wheel events, cancelling the
// press first so a swipe never counts as a tap. The drag board keeps its touches.
function touchScroll(surface) {
  let id = null
  let startY = 0
  let lastY = 0
  let scrolling = false
  const onBoard = e => {
    const rect = document.querySelector('[aria-label="Campaign board"]')?.getBoundingClientRect()
    return !!rect && e.clientX >= rect.left && e.clientX <= rect.right && e.clientY >= rect.top && e.clientY <= rect.bottom
  }
  surface.addEventListener('pointerdown', e => {
    if (e.pointerType !== 'touch' || onBoard(e)) return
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
  onFrame: frame => {
    place(frame)
    drain()
  },
}).catch(err => {
  const error = document.getElementById('error')
  error.hidden = false
  error.textContent = err?.message ?? String(err)
})

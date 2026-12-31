// Development server: serves dist/ and forwards /api to the API on the same origin.
import { createReadStream, statSync } from 'node:fs'
import { createServer, request } from 'node:http'
import { extname, join } from 'node:path'

const root = join(import.meta.dirname, 'dist')
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.wgsl': 'text/plain' }

createServer((req, res) => {
  if (req.url.startsWith('/api/')) {
    const upstream = request({ host: '127.0.0.1', port: 8080, method: req.method, path: req.url, headers: req.headers }, reply => {
      res.writeHead(reply.statusCode, reply.headers)
      reply.pipe(res)
    })
    upstream.on('error', () => res.writeHead(502).end())
    req.pipe(upstream)
    return
  }
  const name = req.url.split('?')[0].slice(1) || 'index.html'
  const path = join(root, name)
  if (name.includes('..') || !statSync(path, { throwIfNoEntry: false })?.isFile()) {
    res.writeHead(404).end()
    return
  }
  res.writeHead(200, { 'content-type': types[extname(path)] ?? 'application/octet-stream', 'cache-control': 'no-store' })
  createReadStream(path).pipe(res)
}).listen(8000, () => console.log('web on :8000'))

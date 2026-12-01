// Servidor estático local, sin dependencias ni publicación en Internet.
import { createServer } from 'node:http';
import { readFile, stat } from 'node:fs/promises';
import { dirname, extname, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../build/web');
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png', '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon', '.ttf': 'font/ttf', '.otf': 'font/otf', '.woff2': 'font/woff2', '.css': 'text/css' };
await stat(resolve(root, 'index.html')).catch(() => { throw Error('Primero compila la app: scripts/abrir-app-web-local.ps1 -Rebuild'); });
const server = createServer(async (request, response) => {
  try {
    if (!['GET', 'HEAD'].includes(request.method)) { response.writeHead(405).end(); return; }
    const path = decodeURIComponent(new URL(request.url, 'http://localhost').pathname);
    const target = resolve(root, '.' + (path === '/' ? '/index.html' : path));
    if (!target.startsWith(root + sep)) { response.writeHead(403).end(); return; }
    const bytes = await readFile(target);
    response.writeHead(200, { 'Content-Type': types[extname(target)] ?? 'application/octet-stream',
      'X-AgeCare-Preview': 'mobile-web',
      'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff', 'Referrer-Policy': 'no-referrer' });
    response.end(request.method === 'HEAD' ? undefined : bytes);
  } catch { response.writeHead(404).end('Archivo no disponible'); }
});
server.on('error', error => { console.error(error.code === 'EADDRINUSE' ? 'El puerto 8080 está ocupado. Si la app ya está abierta, usa http://localhost:8080.' : error.message); process.exitCode = 1; });
server.listen(8080, '127.0.0.1', () => console.log('AgeCare app: http://localhost:8080 · Ctrl+C para cerrar.'));

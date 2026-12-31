// Tarayıcı sürümünü (export/web) bu bilgisayarda açar: node araclar/web_sun.mjs
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join, normalize } from 'node:path';
const KOK = new URL('../export/web/', import.meta.url).pathname;
const TUR = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png' };
createServer(async (istek, yanit) => {
  const yol = normalize(decodeURIComponent(new URL(istek.url, 'http://x').pathname)).replace(/^(\.\.[/\\])+/, '');
  try {
    const veri = await readFile(join(decodeURIComponent(KOK), yol === '/' ? 'index.html' : yol));
    yanit.writeHead(200, { 'Content-Type': TUR[extname(yol)] ?? (yol === '/' ? TUR['.html'] : 'application/octet-stream'), 'Cache-Control': 'no-store' });
    yanit.end(veri);
  } catch { yanit.writeHead(404); yanit.end('yok'); }
}).listen(8791, '127.0.0.1');

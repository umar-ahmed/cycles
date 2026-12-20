// SPDX-FileCopyrightText: 2026 Blender Authors
//
// SPDX-License-Identifier: Apache-2.0

// Minimal static file server for the browser build. Threads need SharedArrayBuffer, which
// browsers only allow on cross-origin isolated pages, so every response sends the COOP and COEP
// headers.
//
// Usage: node wasm/web/serve.mjs <build-bin-dir> [port]

import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join, normalize, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const pageDir = resolve(fileURLToPath(new URL('.', import.meta.url)));
const buildDir = resolve(process.argv[2] ?? '.');
const port = Number(process.argv[3] ?? 8000);

const types = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.mjs': 'text/javascript',
  '.wasm': 'application/wasm',
  '.data': 'application/octet-stream',
};

createServer(async (request, response) => {
  const path = normalize(decodeURIComponent(new URL(request.url, 'http://localhost').pathname));
  const name = path === '/' ? 'index.html' : path.slice(1);
  if (name.includes('..')) {
    response.writeHead(400).end();
    return;
  }
  /* The page comes from this directory, the build outputs from the build directory. */
  const file = name === 'index.html' ? join(pageDir, name) : join(buildDir, name);
  try {
    const body = await readFile(file);
    response.writeHead(200, {
      'Content-Type': types[extname(file)] ?? 'application/octet-stream',
      'Cross-Origin-Opener-Policy': 'same-origin',
      'Cross-Origin-Embedder-Policy': 'require-corp',
    });
    response.end(body);
  }
  catch {
    response.writeHead(404).end();
  }
}).listen(port, () => {
  console.log(`Serving http://localhost:${port}/ (build outputs from ${buildDir})`);
});

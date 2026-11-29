// Inlines src/ into one self-contained page: dist/index.html
// The page expects models/u2netp.onnx beside it, and optionally ort/ort-wasm-simd.wasm
// (otherwise the wasm runtime loads from the jsDelivr CDN).
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
const src = (f) => readFileSync(new URL('./src/' + f, import.meta.url), 'utf8');
const scripts = ['bgremove.js', 'color.js', 'samples.js', 'store.js', 'stylist.js', 'world.js', 'storm.js', 'app.js'];
for (const f of scripts) if (/<\/script/i.test(src(f))) throw new Error(f + ' contains a closing script tag');
let html = src('index.html')
  .replace('<!-- @inline styles.css -->', () => `<style>\n${src('styles.css')}</style>`)
  .replace('<!-- @inline scripts -->', () => `<script>\n${scripts.map((f) => `/* ${f} */\n${src(f)}`).join('\n')}</script>`);
mkdirSync(new URL('./dist/', import.meta.url), { recursive: true });
writeFileSync(new URL('./dist/index.html', import.meta.url), html);
// standalone copy (closet-pop/index.html) with its own document skeleton, next to models/
const skeleton = (body) => `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><style>:root{padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}body{margin:0}img{max-width:100%}[hidden]{display:none!important}</style></head><body>\n${body}\n</body></html>`;
writeFileSync(new URL('./index.html', import.meta.url), skeleton(html));
console.log('dist/index.html', (html.length / 1024).toFixed(1) + ' KB');

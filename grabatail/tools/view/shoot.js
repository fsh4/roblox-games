const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const [,, scenePath, outDir, scale] = process.argv;
const THREE = process.env.THREE_DIR || '/tmp/claude-0/s/948013194697/scratchpad/viewer/node_modules/three';
const GLB = process.env.GLB_DIR || '/tmp/claude-0/s/948013194697/scratchpad/gat/glb';
const only = process.env.ONLY ? new RegExp(process.env.ONLY) : null;
const scenes = JSON.parse(fs.readFileSync(scenePath, 'utf8'));
const types = { '.js': 'text/javascript', '.json': 'application/json', '.html': 'text/html', '.glb': 'model/gltf-binary', '.png': 'image/png', '.ttf': 'font/ttf', '.woff2': 'font/woff2', '.otf': 'font/otf' };
(async () => {
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: Number(scale || 1) });
  page.on('pageerror', e => console.log('ERR', e.message));
  page.on('console', m => { const t = m.text(); if (!/GPU stall|GL Driver/.test(t)) console.log(t); });
  await page.route('http://v.local/**', route => {
    const p = decodeURIComponent(new URL(route.request().url()).pathname);
    let f;
    if (p === '/') f = path.join(__dirname, 'index.html');
    else if (p === '/scene.json') f = scenePath;
    else if (p.startsWith('/three/')) f = path.join(THREE, p.slice(7));
    else if (p.startsWith('/glb/')) f = path.join(GLB, p.slice(5));
    else if (p.startsWith('/img/pack/')) f = path.join(process.env.PACK_DIR || '/tmp/claude-0/s/948013194697/scratchpad/v18/tex', p.slice(10));
    else if (p.startsWith('/img/')) f = path.join(__dirname, '../../assets/images', p.slice(5));
    else if (p.startsWith('/font/')) f = path.join(__dirname, 'fonts', p.slice(6));
    else if (p.startsWith('/file/')) f = p.slice(5).replace(/^\/+/, '/');
    else f = path.join(__dirname, p);
    if (!fs.existsSync(f)) { console.log('404', p); return route.fulfill({ status: 404, body: '' }); }
    route.fulfill({ status: 200, contentType: types[path.extname(f)] || 'application/octet-stream', body: fs.readFileSync(f) });
  });
  await page.goto('http://v.local/');
  await page.waitForFunction(() => window.ready > 0, null, { timeout: 60000 });
  for (let i = 0; i < scenes.length; i++) {
    const s = scenes[i];
    if (only && !only.test(s.name)) continue;
    await page.setViewportSize({ width: s.w || 1280, height: s.h || 720 });
    const tris = await page.evaluate(k => window.render(k), i);
    await page.waitForTimeout(s.gui || s.screens ? 120 : 30);
    await page.screenshot({ path: path.join(outDir, s.name + '.png'), omitBackground: !!s.clear });
    if (process.env.V) console.log(s.name, tris);
  }
  await browser.close();
})();

const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const [,, scenePath, threePath, outDir, viewsPath] = process.argv;
const views = JSON.parse(fs.readFileSync(viewsPath, 'utf8'));
(async () => {
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  for (const v of views) {
    const page = await browser.newPage({ viewport: { width: v.w || 1600, height: v.h || 1000 } });
    page.on('pageerror', e => console.log('ERR', v.name, e.message));
    await page.route('http://preview.local/**', route => {
      const u = new URL(route.request().url());
      const map = { '/scene.json': scenePath, '/three.module.js': threePath, '/': path.join(__dirname, 'index.html'), '/font.ttf': path.join(__dirname, 'LuckiestGuy.ttf') };
      const f = map[u.pathname];
      if (!f) return route.fulfill({ status: 404, body: '' });
      const type = f.endsWith('.js') ? 'text/javascript' : f.endsWith('.json') ? 'application/json' : 'text/html';
      route.fulfill({ status: 200, contentType: type, body: fs.readFileSync(f) });
    });
    await page.goto('http://preview.local/#' + encodeURIComponent(JSON.stringify(v)));
    await page.waitForFunction(() => window.done === true, null, { timeout: 120000 });
    await page.screenshot({ path: path.join(outDir, v.name + '.png') });
    console.log('shot', v.name);
    await page.close();
  }
  await browser.close();
})();

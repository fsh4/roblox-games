// node tools/ui/shoot.js build/ui.json outDir
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const scenes = JSON.parse(fs.readFileSync(process.argv[2]));
  const out = process.argv[3]; fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch();
  const files = { '/': 'render.html', '/Fondamento.ttf': 'Fondamento.ttf', '/NunitoSans.ttf': 'NunitoSans.ttf', '/bg.png': process.env.UI_BG || 'bg.png', '/Merriweather.ttf': 'Merriweather.ttf', '/FredokaOne.woff2': 'FredokaOne.woff2', '/stud.png': '../../assets/stud_tile.png' };
  for (const sc of scenes) {
    const page = await browser.newPage({ viewport: { width: sc.vw, height: sc.vh } });
    page.on('pageerror', e => console.log('pageerror', e.message));
    await page.route('http://ui.local/**', r => {
      const pn = new URL(r.request().url()).pathname; const f = pn.startsWith('/ui/') ? '../../assets/ui/' + pn.slice(4) : files[pn];
      if (!f) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(path.resolve(__dirname, f)) });
    });
    await page.goto('http://ui.local/#' + encodeURIComponent(JSON.stringify(sc)));
    await page.waitForFunction('window.done === true', null, { timeout: 20000 });
    await page.screenshot({ path: path.join(out, sc.name + '.png') });
    await page.close();
  }
  await browser.close();
})();

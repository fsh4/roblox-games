// Draws preview.luau's JSON: one row per clip, one cell per keyframe, each cell the rig from the side (facing right),
// the front (facing you) and above. Right side red, left side blue, weapon gold.
// node preview.js <in.json> <out.png>
const fs = require('fs');
const { chromium } = require('playwright');
const clips = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const S = +(process.env.S || 30), CW = +(process.env.CW || 620), CH = +(process.env.CH || 280);
const col = { r: '#d0463a', l: '#3a6ad0', c: '#333', w: '#d8a020' };
const views = [
  { title: 'side', p: (x, y, z) => [-z, y] },
  { title: 'front', p: (x, y, z) => [-x, y] },
  { title: 'top', p: (x, y, z) => [-x, z] },
];
let maxF = Math.max(...clips.map(c => c.frames.length));
let svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${maxF * CW + 140}" height="${clips.length * CH}" font-family="sans-serif" font-size="11">`;
clips.forEach((c, i) => {
  const y0 = i * CH;
  svg += `<text x="4" y="${y0 + 16}" font-weight="bold">${c.name}</text>`;
  c.frames.forEach((f, j) => {
    const x0 = 140 + j * CW;
    svg += `<rect x="${x0}" y="${y0}" width="${CW - 4}" height="${CH - 4}" fill="#f4efe4" stroke="#ccc"/>`;
    svg += `<text x="${x0 + 4}" y="${y0 + 12}">t=${f.t.toFixed(2)}</text>`;
    views.forEach((v, k) => {
      const cx = x0 + CW * (0.17 + k * 0.32), cy = y0 + CH * (k === 2 ? 0.5 : 0.42);
      f.segs.forEach(s => {
        const [ax, ay] = v.p(s[0], s[1], s[2]), [bx, by] = v.p(s[3], s[4], s[5]);
        const fy = k === 2 ? 1 : -1;
        svg += `<line x1="${cx + ax * S * 0.7}" y1="${cy + fy * ay * S * 0.7}" x2="${cx + bx * S * 0.7}" y2="${cy + fy * by * S * 0.7}" stroke="${col[s[6]]}" stroke-width="${s[6] === 'w' ? 3 : 2.2}" stroke-linecap="round"/>`;
      });
      svg += `<text x="${cx - 14}" y="${y0 + CH - 10}" fill="#888">${v.title}</text>`;
    });
  });
});
svg += '</svg>';
(async () => {
  const b = await chromium.launch();
  const pg = await b.newPage({ viewport: { width: maxF * CW + 140, height: clips.length * CH } });
  await pg.setContent(`<body style="margin:0;background:#fff">${svg}</body>`);
  await pg.screenshot({ path: process.argv[3], fullPage: true });
  await b.close();
})();

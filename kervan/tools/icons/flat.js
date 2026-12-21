// KERVAN v10 flat "sticker" HUD icons: SVG drawn here, rendered to 256 px PNGs with the preinstalled Chromium.
//   node tools/icons/flat.js <out_dir>
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const OUT = process.argv[2];
const INK = '#1f150d';
const SW = 16;

function gear(cx, cy, rOut, rIn, teeth, tw) {
  let d = '';
  for (let i = 0; i < teeth * 2; i++) {
    const a0 = (i / (teeth * 2)) * Math.PI * 2 - tw / 2;
    const a1 = a0 + tw;
    const r = i % 2 === 0 ? rOut : rIn;
    const p0 = [cx + Math.cos(a0) * r, cy + Math.sin(a0) * r];
    const p1 = [cx + Math.cos(a1) * r, cy + Math.sin(a1) * r];
    d += (i === 0 ? 'M' : 'L') + p0[0].toFixed(1) + ' ' + p0[1].toFixed(1) + ' L' + p1[0].toFixed(1) + ' ' + p1[1].toFixed(1) + ' ';
  }
  return d + 'Z';
}
function star(cx, cy, ro, ri, n) {
  let d = '';
  for (let i = 0; i < n * 2; i++) {
    const a = (i / (n * 2)) * Math.PI * 2 - Math.PI / 2;
    const r = i % 2 === 0 ? ro : ri;
    d += (i === 0 ? 'M' : 'L') + (cx + Math.cos(a) * r).toFixed(1) + ' ' + (cy + Math.sin(a) * r).toFixed(1) + ' ';
  }
  return d + 'Z';
}
const o = `stroke="${INK}" stroke-width="${SW}" stroke-linejoin="round" stroke-linecap="round" paint-order="stroke"`;
const grad = (id, a, b) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`;
const shine = (d) => `<path d="${d}" fill="#ffffff" opacity="0.38"/>`;

const ICONS = {
  heart: `<defs>${grad('g', '#ff6b5e', '#c9261c')}</defs>
    <path d="M128 222 C 60 170 24 132 24 88 C 24 52 52 30 82 30 C 104 30 120 44 128 60 C 136 44 152 30 174 30 C 204 30 232 52 232 88 C 232 132 196 170 128 222 Z" fill="url(#g)" ${o}/>
    ${shine('M62 64 C 74 50 96 52 104 66 C 92 66 78 74 70 88 C 60 84 56 72 62 64 Z')}`,
  bolt: `<defs>${grad('g', '#ffe066', '#f2a516')}</defs>
    <path d="M150 18 L 52 140 L 118 140 L 98 238 L 204 106 L 136 106 Z" fill="url(#g)" ${o}/>
    ${shine('M140 40 L 78 120 L 100 120 L 150 52 Z')}`,
  drop: `<defs>${grad('g', '#6fd6ff', '#1d86c9')}</defs>
    <path d="M128 18 C 128 18 50 112 50 160 A 78 78 0 0 0 206 160 C 206 112 128 18 128 18 Z" fill="url(#g)" ${o}/>
    ${shine('M92 150 C 92 128 104 108 116 92 C 112 116 108 136 110 160 C 104 170 92 166 92 150 Z')}`,
  food: `<defs>${grad('g', '#e88a45', '#a9501d')}</defs>
    <g transform="rotate(-40 128 128)">
      <rect x="116" y="150" width="24" height="70" rx="10" fill="#fff6e6" ${o}/>
      <circle cx="112" cy="224" r="16" fill="#fff6e6" ${o}/><circle cx="144" cy="224" r="16" fill="#fff6e6" ${o}/>
      <rect x="116" y="150" width="24" height="70" rx="10" fill="#fff6e6"/>
      <ellipse cx="128" cy="98" rx="66" ry="76" fill="url(#g)" ${o}/>
      ${shine('M92 64 C 104 44 132 38 150 48 C 124 54 106 70 100 92 C 90 90 86 76 92 64 Z')}
    </g>`,
  coin: `<defs>${grad('g', '#f1f5fa', '#93a6bb')}${grad('h', '#b8c6d6', '#eef3f8')}</defs>
    <circle cx="128" cy="128" r="102" fill="url(#g)" ${o}/>
    <circle cx="128" cy="128" r="70" fill="url(#h)" stroke="#7f93a8" stroke-width="8"/>
    <path d="M150 92 A 42 42 0 1 0 150 164 A 34 34 0 1 1 150 92 Z" fill="#7f93a8"/>
    ${shine('M52 104 C 60 70 90 44 124 40 C 96 56 76 80 70 110 Z')}`,
  merit: `<defs>${grad('g', '#ffe27a', '#e09b12')}</defs>
    <path d="${star(128, 132, 112, 50, 5)}" fill="url(#g)" ${o}/>
    ${shine('M128 40 L 110 92 L 70 94 L 116 104 Z')}`,
  gear: `<path d="${gear(128, 128, 110, 84, 8, 0.32)}" fill="#ffffff" ${o}/>
    <circle cx="128" cy="128" r="34" fill="${INK}"/>`,
  check: `<defs>${grad('g', '#6fe07a', '#24a33a')}</defs>
    <circle cx="128" cy="128" r="104" fill="url(#g)" ${o}/>
    <path d="M78 132 L 114 168 L 182 92" fill="none" stroke="${INK}" stroke-width="40" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M78 132 L 114 168 L 182 92" fill="none" stroke="#ffffff" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"/>`,
  info: `<defs>${grad('g', '#6fb5ff', '#2464c9')}</defs>
    <circle cx="128" cy="128" r="104" fill="url(#g)" ${o}/>
    <circle cx="128" cy="76" r="18" fill="#ffffff" stroke="${INK}" stroke-width="8"/>
    <rect x="110" y="106" width="36" height="96" rx="14" fill="#ffffff" stroke="${INK}" stroke-width="8"/>`,
  warn: `<defs>${grad('g', '#ffc247', '#f07a12')}</defs>
    <path d="M128 26 L 236 216 L 20 216 Z" fill="url(#g)" ${o}/>
    <rect x="112" y="84" width="32" height="80" rx="14" fill="#ffffff" stroke="${INK}" stroke-width="8"/>
    <circle cx="128" cy="190" r="16" fill="#ffffff" stroke="${INK}" stroke-width="8"/>`,
  camel: `<defs>${grad('g', '#f0c27a', '#c4843d')}</defs>
    <path d="M40 118 C 44 104 56 98 66 96 C 76 70 96 52 116 52 C 136 52 150 70 158 90 C 166 92 172 90 178 82 L 186 56 C 188 44 198 38 210 40 C 222 42 234 46 238 56 L 238 66 C 230 70 220 70 212 72 L 206 104 C 204 124 196 140 184 150 L 186 222 L 166 222 L 162 160 L 104 162 L 98 222 L 78 222 L 76 156 C 62 150 52 140 48 128 C 44 128 38 126 40 118 Z" fill="url(#g)" ${o}/>
    ${shine('M84 92 C 92 72 106 62 120 62 C 134 62 144 72 148 84 C 128 76 104 80 84 92 Z')}
    <circle cx="214" cy="54" r="6" fill="${INK}"/>`,
  pin: `<defs>${grad('g', '#ff7a5c', '#d0381f')}</defs>
    <path d="M128 238 C 90 184 50 146 50 102 A 78 78 0 1 1 206 102 C 206 146 166 184 128 238 Z" fill="url(#g)" ${o}/>
    <circle cx="128" cy="100" r="32" fill="#ffffff" stroke="${INK}" stroke-width="8"/>`,
  arrow: `<defs>${grad('g', '#ffe066', '#f2a516')}</defs>
    <path d="M90 24 L 166 24 L 166 118 L 214 118 L 128 230 L 42 118 L 90 118 Z" fill="url(#g)" ${o}/>
    ${shine('M100 34 L 120 34 L 120 126 L 84 126 L 100 120 Z')}`,
  close: `<path d="M70 70 L 186 186 M186 70 L 70 186" stroke="${INK}" stroke-width="52" stroke-linecap="round"/>
    <path d="M70 70 L 186 186 M186 70 L 70 186" stroke="#ffffff" stroke-width="30" stroke-linecap="round"/>`,
  bag: `<defs>${grad('g', '#d99a5a', '#9a5a26')}</defs>
    <path d="M92 64 C 92 30 164 30 164 64" fill="none" stroke="${INK}" stroke-width="30" stroke-linecap="round"/>
    <path d="M92 64 C 92 30 164 30 164 64" fill="none" stroke="#c98c4e" stroke-width="14" stroke-linecap="round"/>
    <path d="M52 92 C 52 72 66 62 84 62 L 172 62 C 190 62 204 72 204 92 L 210 208 C 210 222 200 230 186 230 L 70 230 C 56 230 46 222 46 208 Z" fill="url(#g)" ${o}/>
    <path d="M60 94 L 196 94 L 194 136 C 160 150 96 150 62 136 Z" fill="#7a4319" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
    <rect x="114" y="126" width="28" height="30" rx="6" fill="#ffd166" stroke="${INK}" stroke-width="8"/>`,
  run: `<path d="M40 150 L 92 150 M24 118 L 70 118 M48 86 L 84 86" stroke="${INK}" stroke-width="26" stroke-linecap="round"/>
    <path d="M40 150 L 92 150 M24 118 L 70 118 M48 86 L 84 86" stroke="#ffffff" stroke-width="12" stroke-linecap="round"/>
    <path d="M110 70 C 140 64 160 74 170 96 L 200 112 C 222 120 230 140 226 158 L 224 176 L 96 176 C 92 160 94 138 102 120 Z" fill="#ffffff" ${o}/>
    <path d="M96 176 L 224 176 L 222 196 L 96 196 Z" fill="#ffd166" ${o}/>`,
  horn: `<path d="M44 104 L 98 104 L 196 48 L 196 208 L 98 152 L 44 152 Z" fill="#ffffff" ${o}/>
    <path d="M214 96 C 228 116 228 140 214 160" fill="none" stroke="${INK}" stroke-width="26" stroke-linecap="round"/>
    <path d="M214 96 C 228 116 228 140 214 160" fill="none" stroke="#ffffff" stroke-width="12" stroke-linecap="round"/>`,
  drum: `<defs>${grad('g', '#e0664c', '#9c2e22')}</defs>
    <path d="M44 70 C 44 124 82 150 106 164 L 98 206 C 80 212 74 222 74 230 L 182 230 C 182 222 176 212 158 206 L 150 164 C 174 150 212 124 212 70 Z" fill="url(#g)" ${o}/>
    <path d="M60 100 C 100 116 156 116 196 100" fill="none" stroke="#f4efe4" stroke-width="10"/>
    <path d="M78 136 C 110 148 146 148 178 136" fill="none" stroke="#2ab0a0" stroke-width="9"/>
    <ellipse cx="128" cy="68" rx="88" ry="26" fill="#f4e6c8" ${o}/>
    <ellipse cx="128" cy="66" rx="60" ry="14" fill="#fffaf0"/>`,
  flame: `<defs>${grad('g', '#ffd35c', '#f05a14')}${grad('h', '#fff4c2', '#ffb02e')}</defs>
    <path d="M128 20 C 150 62 204 96 204 160 A 76 76 0 0 1 52 160 C 52 124 72 102 88 84 C 92 108 100 120 114 126 C 106 86 110 52 128 20 Z" fill="url(#g)" ${o}/>
    <path d="M128 118 C 140 140 166 156 166 186 A 38 38 0 0 1 90 186 C 90 166 102 152 112 142 C 116 152 122 158 128 160 C 124 146 122 132 128 118 Z" fill="url(#h)"/>
    ${shine('M78 150 C 80 128 90 112 100 100 C 98 120 98 136 102 152 C 94 164 78 166 78 150 Z')}`,
  tent: `<defs>${grad('g', '#f2dcae', '#c49a5c')}</defs>
    <path d="M128 34 L 238 214 L 18 214 Z" fill="url(#g)" ${o}/>
    <path d="M128 92 L 168 214 L 88 214 Z" fill="#4a2a14" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
    <path d="M128 34 L 128 92" stroke="${INK}" stroke-width="8"/>
    ${shine('M122 52 L 60 170 L 78 170 L 124 76 Z')}`,
  frost: `<g stroke="${INK}" stroke-width="40" stroke-linecap="round" fill="none">
      <path d="M128 30 L 128 226 M43 79 L 213 177 M43 177 L 213 79"/>
      <path d="M100 48 L 128 76 L 156 48 M100 208 L 128 180 L 156 208"/>
    </g>
    <g stroke="#9fdcff" stroke-width="20" stroke-linecap="round" fill="none">
      <path d="M128 30 L 128 226 M43 79 L 213 177 M43 177 L 213 79"/>
      <path d="M100 48 L 128 76 L 156 48 M100 208 L 128 180 L 156 208"/>
    </g>
    <circle cx="128" cy="128" r="22" fill="#ffffff" stroke="${INK}" stroke-width="8"/>`,
  moon: `<defs>${grad('g', '#fff1b8', '#e8b83c')}</defs>
    <path d="M168 30 A 104 104 0 1 0 226 170 A 84 84 0 1 1 168 30 Z" fill="url(#g)" ${o}/>
    ${shine('M88 70 C 72 92 66 120 72 146 C 60 124 62 92 88 70 Z')}
    <path d="M186 64 l 8 18 l 18 8 l -18 8 l -8 18 l -8 -18 l -18 -8 l 18 -8 Z" fill="#ffffff" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>`,
  eye: `<defs>${grad('g', '#ffffff', '#d8e2ec')}${grad('h', '#6fd6a0', '#1f8a5a')}</defs>
    <path d="M16 128 C 56 62 200 62 240 128 C 200 194 56 194 16 128 Z" fill="url(#g)" ${o}/>
    <circle cx="128" cy="128" r="44" fill="url(#h)" stroke="${INK}" stroke-width="8"/>
    <circle cx="128" cy="128" r="20" fill="${INK}"/>
    <circle cx="142" cy="114" r="9" fill="#ffffff"/>`,
  shield: `<defs>${grad('g', '#7fa8d8', '#2f5f9a')}</defs>
    <path d="M128 22 L 222 54 C 222 140 190 200 128 236 C 66 200 34 140 34 54 Z" fill="url(#g)" ${o}/>
    <path d="M128 52 L 194 74 C 192 134 170 178 128 204 Z" fill="#ffd166" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
    ${shine('M52 66 L 116 44 L 116 70 L 66 86 C 66 120 72 148 84 172 C 64 146 54 110 52 66 Z')}`,
  cross: `<defs>${grad('g', '#ff6b5e', '#c9261c')}</defs>
    <rect x="22" y="22" width="212" height="212" rx="44" fill="#ffffff" ${o}/>
    <path d="M100 52 L 156 52 L 156 100 L 204 100 L 204 156 L 156 156 L 156 204 L 100 204 L 100 156 L 52 156 L 52 100 L 100 100 Z" fill="url(#g)" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>`,
  trophy: `<defs>${grad('g', '#ffe27a', '#e09b12')}</defs>
    <path d="M72 58 C 30 58 30 120 82 128 M184 58 C 226 58 226 120 174 128" fill="none" stroke="${INK}" stroke-width="30" stroke-linecap="round"/>
    <path d="M72 58 C 30 58 30 120 82 128 M184 58 C 226 58 226 120 174 128" fill="none" stroke="#f2b632" stroke-width="14" stroke-linecap="round"/>
    <path d="M66 30 L 190 30 L 184 104 C 180 140 156 158 128 158 C 100 158 76 140 72 104 Z" fill="url(#g)" ${o}/>
    <path d="M114 156 L 142 156 L 146 194 L 110 194 Z" fill="#e09b12" ${o}/>
    <rect x="72" y="192" width="112" height="36" rx="10" fill="#8a5a2b" ${o}/>
    ${shine('M86 42 L 110 42 L 106 112 C 92 104 86 90 86 72 Z')}`,
  skull: `<path d="M128 24 C 66 24 34 66 34 114 C 34 146 50 168 74 180 L 74 214 C 74 224 82 230 92 230 L 164 230 C 174 230 182 224 182 214 L 182 180 C 206 168 222 146 222 114 C 222 66 190 24 128 24 Z" fill="#f4efe4" ${o}/>
    <ellipse cx="92" cy="122" rx="26" ry="28" fill="${INK}"/>
    <ellipse cx="164" cy="122" rx="26" ry="28" fill="${INK}"/>
    <path d="M128 150 L 114 176 L 142 176 Z" fill="${INK}"/>
    <path d="M104 230 L 104 204 M128 230 L 128 204 M152 230 L 152 204" stroke="${INK}" stroke-width="8"/>`,
  fist: `<defs>${grad('g', '#f2c79a', '#c98a5a')}</defs>
    <path d="M60 96 C 60 70 76 58 94 62 C 98 46 114 40 128 46 C 136 34 156 34 166 46 C 180 40 200 48 200 68 L 206 136 C 208 186 182 222 134 222 L 112 222 C 80 222 58 198 58 166 Z" fill="url(#g)" ${o}/>
    <path d="M94 62 L 98 112 M128 46 L 132 108 M166 46 L 166 110" fill="none" stroke="${INK}" stroke-width="9" stroke-linecap="round"/>
    <path d="M56 130 C 70 116 116 116 150 130 C 160 136 158 154 146 156 L 96 156" fill="url(#g)" ${o}/>
    ${shine('M72 82 C 76 70 86 68 90 76 C 86 84 80 92 76 98 C 70 96 70 88 72 82 Z')}`,
  target: `<defs>${grad('g', '#ff7a5c', '#c4321f')}</defs>
    <circle cx="128" cy="128" r="84" fill="none" stroke="${INK}" stroke-width="52"/>
    <circle cx="128" cy="128" r="84" fill="none" stroke="url(#g)" stroke-width="24"/>
    <path d="M128 32 L 128 84 M128 172 L 128 224 M32 128 L 84 128 M172 128 L 224 128" stroke="${INK}" stroke-width="44" stroke-linecap="round"/>
    <path d="M128 32 L 128 84 M128 172 L 128 224 M32 128 L 84 128 M172 128 L 224 128" stroke="#fff6e6" stroke-width="18" stroke-linecap="round"/>
    <circle cx="128" cy="128" r="16" fill="#ffd24a" ${o}/>`,
  gift: `<defs>${grad('g', '#ff6b5e', '#b92a20')}</defs>
    <rect x="42" y="112" width="172" height="118" rx="14" fill="url(#g)" ${o}/>
    <rect x="28" y="78" width="200" height="50" rx="12" fill="#e2493c" ${o}/>
    <rect x="110" y="78" width="36" height="152" fill="#ffd24a"/>
    <path d="M128 76 C 96 76 62 64 66 40 C 70 18 108 22 128 72 C 148 22 186 18 190 40 C 194 64 160 76 128 76 Z" fill="#ffd24a" ${o}/>
    ${shine('M42 90 L 100 90 L 100 100 L 42 100 Z')}`,
  chev: `<path d="M44 52 L 120 128 L 44 204 M136 52 L 212 128 L 136 204" fill="none" stroke="${INK}" stroke-width="58" stroke-linecap="round" stroke-linejoin="round" opacity="0.55"/>
    <path d="M44 52 L 120 128 L 44 204 M136 52 L 212 128 L 136 204" fill="none" stroke="#ffffff" stroke-width="34" stroke-linecap="round" stroke-linejoin="round"/>`,
};

module.exports = { ICONS };
if (require.main === module) (async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 256, height: 256 } });
  const names = process.argv.slice(3).length ? process.argv.slice(3) : Object.keys(ICONS);
  for (const n of names) {
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">${ICONS[n]}</svg>`;
    await page.setContent(`<html><body style="margin:0;background:transparent">${svg}</body></html>`);
    await page.screenshot({ path: path.join(OUT, n + '.png'), omitBackground: true, clip: { x: 0, y: 0, width: 256, height: 256 } });
  }
  await browser.close();
})();

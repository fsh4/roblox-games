// KERVAN badge medallions (8d2): one flat HUD icon on a 512 px round medallion (Roblox crops badges to a circle).
//   node tools/icons/badges.js <out_dir> <Name:icon:tone> ...    tone = gold | teal | madder | cobalt | plum | earth
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const { ICONS } = require('./flat.js');

const TONES = {
  gold: ['#f6c95a', '#b8761c', '#6a3f0e'],
  teal: ['#5fd0c8', '#18808c', '#0b3c44'],
  madder: ['#e8755a', '#a8302a', '#4c1210'],
  cobalt: ['#7fa2ee', '#2f4fa8', '#14214e'],
  plum: ['#c98ac0', '#7a3270', '#33122f'],
  earth: ['#9a6a3e', '#5c3519', '#2a1608'],
};

function medal(icon, tone) {
  const [l, m, d] = TONES[tone] || TONES.gold;
  let rays = '';
  for (let i = 0; i < 24; i++) {
    const a = (i / 24) * 360;
    rays += `<rect x="252" y="40" width="8" height="70" rx="4" fill="#ffffff" opacity="0.10" transform="rotate(${a} 256 256)"/>`;
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
    <defs>
      <radialGradient id="bg" cx="0.5" cy="0.38" r="0.7"><stop offset="0" stop-color="${l}"/><stop offset="0.6" stop-color="${m}"/><stop offset="1" stop-color="${d}"/></radialGradient>
      <linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff1c8"/><stop offset="1" stop-color="#9a6a24"/></linearGradient>
    </defs>
    <circle cx="256" cy="256" r="250" fill="#1f150d"/>
    <circle cx="256" cy="256" r="236" fill="url(#rim)"/>
    <circle cx="256" cy="256" r="206" fill="url(#bg)"/>
    ${rays}
    <circle cx="256" cy="256" r="206" fill="none" stroke="#1f150d" stroke-width="10"/>
    <g transform="translate(96 92) scale(1.25)">${ICONS[icon]}</g>
  </svg>`;
}

(async () => {
  const out = process.argv[2];
  fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 512, height: 512 } });
  for (const spec of process.argv.slice(3)) {
    const [name, icon, tone] = spec.split(':');
    await page.setContent(`<html><body style="margin:0;background:transparent">${medal(icon, tone)}</body></html>`);
    await page.screenshot({ path: path.join(out, name + '.png'), omitBackground: true, clip: { x: 0, y: 0, width: 512, height: 512 } });
  }
  await browser.close();
})();

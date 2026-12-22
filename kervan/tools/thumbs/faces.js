// Draws the printed faces used on the thumbnail character: node faces.js <outdir>
const { chromium } = require('playwright');
const K = 'stroke="#111" stroke-linecap="round" stroke-linejoin="round"';
const smug = `
<g fill="none" ${K}>
 <path d="M92 150 Q140 112 208 160" stroke-width="15"/>
 <path d="M300 118 Q352 74 420 108" stroke-width="15"/>
 <path d="M104 206 L214 214 Q206 262 160 262 Q116 256 104 206 Z" fill="#fff" stroke-width="9"/>
 <path d="M298 200 L412 188 Q406 242 358 248 Q312 246 298 200 Z" fill="#fff" stroke-width="9"/>
 <path d="M98 204 L220 213" stroke-width="16"/><path d="M292 201 L418 187" stroke-width="16"/>
 <path d="M150 270 Q170 274 188 268 M340 258 Q364 260 384 250" stroke-width="5"/>
</g>
<path d="M150 211 L198 214 Q196 248 172 248 Q150 244 150 211Z" fill="#111"/><path d="M342 197 L390 192 Q390 232 364 232 Q344 228 342 197Z" fill="#111"/>
<circle cx="184" cy="224" r="6" fill="#fff"/><circle cx="376" cy="207" r="6" fill="#fff"/>
<path d="M112 326 Q256 372 424 288 Q420 420 286 432 Q152 438 112 326 Z" fill="#fff" ${K} stroke-width="15"/>
<path d="M140 376 Q270 414 406 352" fill="none" ${K} stroke-width="8"/>
<g fill="none" ${K} stroke-width="7"><path d="M192 346 L200 428 M262 350 L268 434 M334 330 L344 418"/></g>
<path d="M96 312 Q104 326 116 332 M438 272 Q434 290 420 296" fill="none" ${K} stroke-width="13"/>`;
const scared = `
<g fill="none" ${K} stroke-width="15"><path d="M84 122 Q122 74 196 82"/><path d="M430 122 Q392 74 318 82"/></g>
<g ${K} stroke-width="11" fill="#fff"><ellipse cx="152" cy="190" rx="60" ry="70"/><ellipse cx="362" cy="190" rx="60" ry="70"/></g>
<circle cx="170" cy="198" r="19" fill="#111"/><circle cx="380" cy="198" r="19" fill="#111"/>
<circle cx="177" cy="191" r="6" fill="#fff"/><circle cx="387" cy="191" r="6" fill="#fff"/>
<path d="M120 318 Q256 286 394 318 Q420 330 412 372 Q404 430 366 432 Q256 412 148 432 Q110 430 102 372 Q94 330 120 318 Z" fill="#fff" ${K} stroke-width="15"/>
<path d="M104 370 Q256 346 410 370" fill="none" ${K} stroke-width="9"/>
<g fill="none" ${K} stroke-width="7"><path d="M168 308 L164 426 M226 300 L224 418 M288 300 L290 418 M346 308 L350 426"/></g>
<path d="M452 96 Q478 138 456 152 Q432 146 452 96Z" fill="#7fd0ff" ${K} stroke-width="6"/>`;
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1024, height: 1024 } });
  for (const [n, s] of Object.entries({ smug, scared })) {
    await p.setContent(`<body style="margin:0"><svg width="1024" height="1024" viewBox="0 0 512 512">${s}</svg>`);
    await p.screenshot({ path: `${process.argv[2]}/face_${n}.png`, omitBackground: true });
  }
  await b.close();
})();

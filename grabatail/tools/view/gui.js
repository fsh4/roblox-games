const css = (c, a = 1) => `rgba(${c.map(v => Math.round(Math.max(0, Math.min(1, v)) * 255)).join(',')},${a})`;
const kid = (n, c) => n.k2.find(k => k.c === c);
const fix = n => { if (!Array.isArray(n.k2)) n.k2 = []; n.k2.forEach(fix); };
const pen = document.createElement('canvas').getContext('2d');
const fontOf = k => /Montserrat/.test(k.font || '') ? 'Mont' : /Fredoka/.test(k.font || '') ? 'Fredoka' : 'Builder';
const weight = k => /Montserrat/.test(k.font || '') ? (/ExtraBold/.test(k.font) ? 800 : 900) : 400;
const EM = k => /Montserrat/.test(k.font || '') ? .82 : 1;
const plain = x => x.replace(/<[^>]+>/g, '');
const wide = (k, size) => { pen.font = `${weight(k)} ${size * EM(k)}px ${fontOf(k)}`; return pen.measureText(plain(k.x)).width; };
const sizes = {};
const url = img => '/img/' + img.replace('file:', '') + '.png';

export async function loadImages(names) {
  await Promise.all([...new Set(names)].filter(Boolean).map(n => new Promise(done => {
    if (sizes[n]) return done();
    const im = new Image();
    im.onload = () => { sizes[n] = { w: im.width, h: im.height, im }; done(); };
    im.onerror = () => done();
    im.src = url(n);
  })));
}
export const picture = n => sizes[n];

const tinted = {};
function tint(name, rect, color) {
  const src = sizes[name];
  if (!src) return null;
  const key = [name, rect, color.map(v => v.toFixed(2))].join();
  if (tinted[key]) return tinted[key];
  const [x, y, w, h] = rect && rect[2] > 0 ? rect : [0, 0, src.w, src.h];
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  const g = c.getContext('2d');
  g.drawImage(src.im, x, y, w, h, 0, 0, w, h);
  if (color.some(v => v < .99)) {
    g.globalCompositeOperation = 'multiply'; g.fillStyle = css(color); g.fillRect(0, 0, w, h);
    g.globalCompositeOperation = 'destination-in'; g.drawImage(src.im, x, y, w, h, 0, 0, w, h);
  }
  return tinted[key] = c.toDataURL();
}
export { tint };

function shade(g, base, alpha) {
  const at = (rows, t) => { let a = rows[0], b = rows[rows.length - 1]; for (let i = 0; i < rows.length - 1; i++) if (t >= rows[i][0] && t <= rows[i + 1][0]) { a = rows[i]; b = rows[i + 1]; } const k = b[0] > a[0] ? (t - a[0]) / (b[0] - a[0]) : 0; return Array.isArray(a[1]) ? a[1].map((v, i) => v + (b[1][i] - v) * k) : a[1] + (b[1] - a[1]) * k; };
  const times = [...new Set([...g.gc.map(v => v[0]), ...g.gt.map(v => v[0])])].sort((a, b) => a - b);
  return `linear-gradient(${(g.gr || 0) + 90}deg,${times.map(t => { const c = at(g.gc, t); return css(c.map((v, i) => v * base[i]), alpha * (1 - at(g.gt, t))) + ' ' + t * 100 + '%'; }).join(',')})`;
}
function auto(k) {
  if (!k.auto || k.auto === 'None') return [0, 0];
  const pad = kid(k, 'UIPadding')?.pad || [0, 0, 0, 0];
  if (k.x !== undefined) return [wide(k, k.f) + 2, k.f];
  let w = 0, h = 0;
  const list = kid(k, 'UIListLayout'), grid = kid(k, 'UIGridLayout');
  const kids = k.k2.filter(q => q.p);
  if (list) {
    for (const q of kids) { const a = box(q, 0, 0); if (list.dir === 'Horizontal') { w += a[0] + list.gap[0]; h = Math.max(h, a[1]); } else { h += a[1] + list.gap[1]; w = Math.max(w, a[0]); } }
    if (kids.length) { if (list.dir === 'Horizontal') w -= list.gap[0]; else h -= list.gap[1]; }
  } else if (grid) {
    const iw = k.iw || 800, cols = Math.max(1, Math.floor((iw + grid.gap[0]) / (grid.cell[0] + grid.gap[0]))), rows = Math.ceil(kids.length / cols);
    h = rows * grid.cell[1] + (rows - 1) * grid.gap[1];
  } else for (const q of kids) { const a = box(q, 0, 0); w = Math.max(w, q.p[1] + a[0]); h = Math.max(h, q.p[3] + a[1]); }
  return [w + pad[0] + pad[2], h + pad[1] + pad[3]];
}
function box(k, iw, ih) {
  let w = k.s[0] * iw + k.s[1], h = k.s[2] * ih + k.s[3];
  if (k.auto && k.auto !== 'None') {
    k.iw = w;
    if (w) k.k2.forEach(q => { if (q.p) q.iw = q.s[0] * w + q.s[1]; });
    const a = auto(k);
    if (/X/.test(k.auto)) w = Math.max(w, a[0]);
    if (/Y/.test(k.auto)) h = Math.max(h, a[1]);
  }
  return [w, h];
}

export function layout(host, node, w, h) {
  const pad = kid(node, 'UIPadding')?.pad || [0, 0, 0, 0];
  const iw = w - pad[0] - pad[2], ih = h - pad[1] - pad[3];
  const grid = kid(node, 'UIGridLayout'), list = kid(node, 'UIListLayout'), flow = grid || list;
  const kids = node.k2.filter(k => k.p);
  kids.forEach((k, i) => k.i = i);
  const order = flow ? [...kids].sort((a, b) => a.o - b.o || a.i - b.i) : kids;
  const cols = grid ? Math.max(1, Math.floor((iw + grid.gap[0]) / (grid.cell[0] + grid.gap[0]))) : 1;
  const dims = order.map(k => grid ? grid.cell : box(k, iw, ih));
  const flat = list && list.dir === 'Horizontal';
  let cur = 0;
  if (list) {
    const total = dims.reduce((a, d) => a + (flat ? d[0] : d[1]), 0) + list.gap[0] * Math.max(0, order.length - 1);
    if (flat) cur = list.ha === 'Center' ? (iw - total) / 2 : list.ha === 'Right' ? iw - total : 0;
    else cur = list.va === 'Center' ? (ih - total) / 2 : list.va === 'Bottom' ? ih - total : 0;
  }
  order.forEach((k, i) => {
    const [sw, sh] = dims[i];
    let x, y;
    if (grid) { x = (i % cols) * (sw + grid.gap[0]); y = Math.floor(i / cols) * (sh + grid.gap[1]); }
    else if (flat) { x = cur; y = list.va === 'Center' ? (ih - sh) / 2 : list.va === 'Bottom' ? ih - sh : 0; cur += sw + list.gap[0]; }
    else if (list) { y = cur; x = list.ha === 'Center' ? (iw - sw) / 2 : list.ha === 'Right' ? iw - sw : 0; cur += sh + list.gap[1]; }
    else { x = k.p[0] * iw + k.p[1] - k.a[0] * sw; y = k.p[2] * ih + k.p[3] - k.a[1] * sh; }
    x += pad[0]; y += pad[1] - (node.cv || 0);
    const e = document.createElement('div');
    const sc = k.k2.filter(q => q.c === 'UIScale').reduce((a, q) => a * q.scale, 1);
    let st = `position:absolute;box-sizing:border-box;left:${x}px;top:${y}px;width:${sw}px;height:${sh}px;z-index:${k.z};`;
    const ax = flow ? 0 : k.a[0] - .5, ay = flow ? 0 : k.a[1] - .5;
    if (sc !== 1 || k.r) st += `transform:translate(${ax * sw * (1 - sc)}px,${ay * sh * (1 - sc)}px) scale(${sc}) rotate(${k.r || 0}deg);transform-origin:50% 50%;`;
    const cr = kid(k, 'UICorner');
    if (cr) st += `border-radius:${Math.min(cr.rad[0] * Math.min(sw, sh) + cr.rad[1], Math.min(sw, sh) / 2)}px;`;
    const gr = kid(k, 'UIGradient');
    if (k.t < 1 && k.c !== 'TextLabel') st += `background:${gr ? shade(gr, k.b, 1 - k.t) : css(k.b, 1 - k.t)};`;
    const bs = k.k2.find(q => q.c === 'UIStroke' && q.m === 'Border');
    if (bs) st += `box-shadow:0 0 0 ${bs.th / (window.guiScale || 1)}px ${css(bs.k, 1 - bs.t)};`;
    if (k.clip || k.c === 'ScrollingFrame') st += 'overflow:hidden;';
    e.style.cssText = st;
    host.appendChild(e);
    if (k.x) text(e, k, sw, sh);
    if (k.img !== undefined) image(e, k);
    layout(e, k, sw, sh);
  });
}
function image(e, k) {
  if (!k.img || !sizes[k.img]) { if (k.img) e.style.outline = '1px dashed red'; return; }
  const src = tint(k.img, k.rect, k.ic);
  const d = document.createElement('div');
  d.style.cssText = `position:absolute;inset:0;opacity:${1 - k.it};background:url(${src}) ${k.tile ? '0 0/' + k.tile[0] + 'px ' + k.tile[1] + 'px repeat' : (k.fit2 ? 'center/contain' : '0 0/100% 100%') + ' no-repeat'};${k.flip ? 'transform:scaleX(-1)' : ''}`;
  e.appendChild(d);
}
function text(e, k, w, h) {
  const o = k.k2.find(q => q.c === 'UIStroke' && q.m !== 'Border');
  const fam = fontOf(k);
  let f = k.f;
  if (k.sc) { f = 200; while (f > 6 && (wide(k, f) > w || f * 1.0 > h)) f -= 1; }
  if (!k.sc && !k.w && !/X/.test(k.auto) && wide(k, f) > w + 2) console.log('text overflow:', k.x, Math.round(wide(k, f)), '>', Math.round(w));
  const d = document.createElement('div');
  const jx = { Left: 'flex-start', Center: 'center', Right: 'flex-end' }[k.xa], jy = { Top: 'flex-start', Center: 'center', Bottom: 'flex-end' }[k.ya];
  const th = o && o.fit ? o.th * f : o ? o.th / (e.closest('[data-board]') ? 1 : (window.guiScale || 1)) : 0;
  d.style.cssText = `position:absolute;inset:0;display:flex;align-items:${jy};justify-content:${jx};font-family:${fam};font-weight:${weight(k)};font-size:${f * EM(k)}px;line-height:1.05;color:${css(k.tc)};opacity:${1 - k.tt};white-space:${k.w ? 'normal' : 'nowrap'};text-align:${k.xa.toLowerCase()};${th > 0 && o.t < 1 ? `-webkit-text-stroke:${th * 2}px ${css(o.k)};paint-order:stroke fill;` : ''}`;
  const sp = document.createElement('span');
  if (k.rich) sp.innerHTML = k.x.replace(/<font color="(#[0-9a-fA-F]{6})">/g, '<span style="color:$1">').replace(/<\/font>/g, '</span>'); else sp.textContent = k.x;
  d.appendChild(sp);
  e.appendChild(d);
  const gr = kid(k, 'UIGradient');
  if (gr) {
    const top = d.cloneNode(true);
    top.style.webkitTextStroke = '0';
    top.style.background = shade(gr, k.tc, 1);
    top.style.webkitBackgroundClip = 'text';
    top.style.color = 'transparent';
    e.appendChild(top);
  }
}
export function drawGui(root, screens, W, H) {
  screens.forEach(fix);
  const find = n => n.scale && n.c === 'UIScale' ? n.scale : n.k2.map(find).find(Boolean);
  window.guiScale = 1;
  for (const s of [...screens].sort((a, b) => a.order - b.order)) {
    const g = s.k2.find(k => k.n === 'Grip' || k.n === 'Purse' || k.n === 'Side');
    if (g) window.guiScale = kid(g, 'UIScale')?.scale || 1;
    else if (find(s)) window.guiScale = find(s);
    const d = document.createElement('div');
    d.style.cssText = `position:absolute;isolation:isolate;left:0;top:0;width:${W}px;height:${H}px;`;
    root.appendChild(d);
    layout(d, s, W, H);
  }
}
export function drawBoards(root, boards, plates, cf, fov, W, H) {
  boards.forEach(fix); plates.forEach(fix);
  const R = [cf[3], cf[6], cf[9]], U = [cf[4], cf[7], cf[10]], B = [cf[5], cf[8], cf[11]], f = H / 2 / Math.tan(fov * Math.PI / 360);
  const to = p => { const d = [p[0] - cf[0], p[1] - cf[1], p[2] - cf[2]], dot = v => v[0] * d[0] + v[1] * d[1] + v[2] * d[2], z = -dot(B); return { z, x: W / 2 + dot(R) * f / z, y: H / 2 - dot(U) * f / z }; };
  const list = [];
  for (const b of boards) { const q = to(b.at); if (q.z > 1 && q.z < b.far) list.push({ ...q, b }); }
  list.sort((a, b) => b.z - a.z);
  for (const p of plates) {
    const q = p.q.map(to);
    if (q.some(v => v.z < 1)) continue;
    const e1 = [q[1].x - q[0].x, q[1].y - q[0].y], e2 = [q[3].x - q[0].x, q[3].y - q[0].y];
    if (e1[0] * e2[1] - e1[1] * e2[0] <= 0) continue;
    const d = document.createElement('div');
    d.dataset.board = 1;
    d.style.cssText = `position:absolute;left:0;top:0;width:${p.w}px;height:${p.h}px;transform-origin:0 0;transform:matrix3d(${homography(p.w, p.h, q)})`;
    root.appendChild(d);
    layout(d, { k2: p.k2 }, p.w, p.h);
  }
  for (const q of list) {
    const w = q.b.w * f / q.z, h = q.b.h * f / q.z;
    const d = document.createElement('div');
    d.dataset.board = 1;
    d.style.cssText = `position:absolute;left:${q.x - w / 2}px;top:${q.y - h / 2}px;width:${w}px;height:${h}px`;
    root.appendChild(d);
    layout(d, { k2: q.b.k2 }, w, h);
  }
}
function homography(w, h, q) {
  const s = [[0, 0], [w, 0], [w, h], [0, h]], A = [], b = [];
  s.forEach(([x, y], i) => { A.push([x, y, 1, 0, 0, 0, -q[i].x * x, -q[i].x * y]); b.push(q[i].x); A.push([0, 0, 0, x, y, 1, -q[i].y * x, -q[i].y * y]); b.push(q[i].y); });
  for (let i = 0; i < 8; i++) {
    let p = i; for (let r = i + 1; r < 8; r++) if (Math.abs(A[r][i]) > Math.abs(A[p][i])) p = r;
    [A[i], A[p]] = [A[p], A[i]]; [b[i], b[p]] = [b[p], b[i]];
    for (let r = 0; r < 8; r++) if (r !== i) { const k = A[r][i] / A[i][i]; for (let c = i; c < 8; c++) A[r][c] -= k * A[i][c]; b[r] -= k * b[i]; }
  }
  const m = b.map((v, i) => v / A[i][i]);
  return [m[0], m[3], 0, m[6], m[1], m[4], 0, m[7], 0, 0, 1, 0, m[2], m[5], 0, 1].join(',');
}

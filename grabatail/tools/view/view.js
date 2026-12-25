import * as THREE from 'three';
import { drawGui, drawBoards, loadImages, tint } from '/gui.js';
import { GLTFLoader } from '/three/examples/jsm/loaders/GLTFLoader.js';

const scenes = await (await fetch('/scene.json')).json();
for (const scene of scenes) for (const key of ['items', 'panels', 'plates', 'parts', 'puffs', 'beams', 'boards', 'decals', 'screens']) if (scene[key] && !Array.isArray(scene[key])) scene[key] = [];
const loader = new GLTFLoader();
const cache = {};
function linear(g) {
  const a = g.attributes.color; if (!a) return;
  const n = a.itemSize, c = new Float32Array(a.count * n), f = v => v > .04045 ? ((v + .055) / 1.055) ** 2.4 : v / 12.92;
  for (let i = 0; i < a.count; i++) for (let k = 0; k < n; k++) { const v = a.getComponent(i, k); c[i * n + k] = k < 3 ? f(v) : v; }
  g.setAttribute('color', new THREE.BufferAttribute(c, n));
}
async function glb(url) {
  if (!cache[url]) cache[url] = loader.loadAsync(url[0] === '/' ? '/file/' + url : '/glb/' + url + '.glb').then(g => {
    const map = {};
    g.scene.updateMatrixWorld(true);
    g.scene.traverse(o => { if (o.isMesh) { linear(o.geometry); o.geometry.rotateY(Math.PI); o.geometry.computeBoundingBox(); map[o.name] = o; } });
    return map;
  });
  return cache[url];
}
const wedge = (() => {
  const s = new THREE.Shape([new THREE.Vector2(-.5, -.5), new THREE.Vector2(.5, -.5), new THREE.Vector2(.5, .5)]);
  const g = new THREE.ExtrudeGeometry(s, { depth: 1, bevelEnabled: false });
  g.translate(0, 0, -.5); g.rotateY(-Math.PI / 2); return g;
})();
const geo = { box: new THREE.BoxGeometry(1, 1, 1), ball: new THREE.SphereGeometry(.5, 24, 16), cyl: new THREE.CylinderGeometry(.5, .5, 1, 24).rotateZ(Math.PI / 2), wedge };
function matrix(c, s) {
  const m = new THREE.Matrix4();
  m.set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
  if (s) m.scale(new THREE.Vector3(s[0], s[1], s[2]));
  return m;
}
const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true, alpha: true });
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
document.body.prepend(renderer.domElement);
const mats = {};
function mat(color, alpha, map, vc, neon) {
  const k = [color, alpha, map ? map.uuid : 0, vc, neon].join();
  if (!mats[k]) {
    mats[k] = neon ? new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(...color, THREE.SRGBColorSpace), transparent: alpha < 1, opacity: alpha, depthWrite: alpha >= 1 })
      : new THREE.MeshLambertMaterial({ color: new THREE.Color().setRGB(...color, THREE.SRGBColorSpace), map, vertexColors: vc, transparent: alpha < 1, opacity: alpha, depthWrite: alpha >= 1 });
  }
  return mats[k];
}
function shade(s, l) {
  const power = 2 ** l.expo * Math.PI;
  s.amb = power * 1.3; s.ambTop = l.outdoor; s.ambBottom = l.ambient; s.sun = '#fff6e8'; s.sunPower = l.bright * .48 * power;
  s.sunDir = [.35, .85, .4]; s.flat = true;
  s.sky = l.haze; s.fogColor = l.haze; s.fog = [60, 5200 * (1 - l.density * 2)];
}
const DAY = { expo: .08, ambient: '#818181', outdoor: '#8ca0b9', bright: 1.3, haze: '#50a0eb', density: .2 };
function mood(s) {
  shade(s, { ...DAY, ...s.light });
  s.focus = [s.cam.cf[0] - s.cam.cf[5] * 40, 0, s.cam.cf[2] - s.cam.cf[11] * 40]; s.shadow = 80;
  s.w = Math.round(s.w); s.h = Math.round(s.h);
}
const beamPics = {};
window.render = async (i) => {
  const s = scenes[i];
  if (s.light) mood(s); else if (s.day) shade(s, { ...DAY, ...s.day });
  const pics = [];
  const seek = n => { if (Array.isArray(n)) n.forEach(seek); else if (n && typeof n === 'object') { if (typeof n.img === 'string') pics.push(n.img); if (n.k2) seek(n.k2); } };
  [s.screens, s.boards, s.plates, s.puffs, s.decals, s.panels].forEach(seek);
  await loadImages(pics);
  const W = s.w || 1280, H = s.h || 720;
  renderer.setPixelRatio(window.devicePixelRatio);
  renderer.setSize(W, H);
  const scene = new THREE.Scene();
  const sky = new THREE.Color(s.sky || '#9fdcf7');
  if (!s.clear) scene.background = sky;
  if (s.dome && s.dome[0] && s.dome[0].startsWith('file:')) {
    const [side, sun, up, dn] = s.dome.map(n => '/img/' + n.slice(5) + '.png');
    const faces = await Promise.all([side, side, up, dn, side, sun].map(u => new Promise(ok => { const im = new Image(); im.onload = () => { const c = document.createElement('canvas'); c.width = c.height = 1024; c.getContext('2d').drawImage(im, 0, 0, 1024, 1024); ok(c); }; im.src = u; })));
    const t = new THREE.CubeTexture(faces); t.needsUpdate = true;
    t.colorSpace = THREE.SRGBColorSpace; scene.background = t;
  }
  document.documentElement.style.background = document.body.style.background = s.clear ? 'transparent' : '';
  if (s.fog) scene.fog = new THREE.Fog(new THREE.Color(s.fogColor || s.sky || '#9fdcf7'), s.fog[0], s.fog[1]);
  const amb = new THREE.HemisphereLight(new THREE.Color(s.ambTop || '#ffffff'), new THREE.Color(s.ambBottom || '#b9a98f'), s.amb || 2.3);
  scene.add(amb);
  const sun = new THREE.DirectionalLight(new THREE.Color(s.sun || '#fff1d6'), s.sunPower || 1.9);
  const at = new THREE.Vector3(...(s.focus || s.cam.t));
  const dir = new THREE.Vector3(...(s.sunDir || [.45, .85, .35])).normalize();
  sun.position.copy(at).addScaledVector(dir, 300);
  sun.target.position.copy(at);
  const R = s.shadow || 60;
  Object.assign(sun.shadow.camera, { left: -R, right: R, top: R, bottom: -R, near: 1, far: 700 });
  sun.shadow.mapSize.set(4096, 4096);
  sun.shadow.bias = -.0006; sun.shadow.normalBias = .06;
  sun.castShadow = !s.flat;
  scene.add(sun, sun.target);
  let tris = 0;
  for (const it of s.items || []) {
    const map = await glb(it.glb);
    for (const n of (it.node ? [it.node] : Object.keys(map))) {
      if (it.skip && it.skip.includes(n)) continue;
      const src = map[n];
      if (!src) { console.log('missing node', it.glb, n); continue; }
      const m = new THREE.Mesh(src.geometry, mat(it.color || [1, 1, 1], it.alpha ?? 1, src.material.map, true, false));
      const M = matrix(it.cf || [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1]);
      if (it.size) {
        const bb = src.geometry.boundingBox, c = bb.getCenter(new THREE.Vector3()), z = bb.getSize(new THREE.Vector3());
        M.multiply(new THREE.Matrix4().makeScale(it.size[0] / z.x, it.size[1] / z.y, it.size[2] / z.z)).multiply(new THREE.Matrix4().makeTranslation(-c.x, -c.y, -c.z));
      } else if (it.scale) M.multiply(new THREE.Matrix4().makeScale(it.scale, it.scale, it.scale));
      m.matrixAutoUpdate = false; m.matrix.copy(M);
      m.castShadow = it.shadow !== false; m.receiveShadow = true;
      tris += src.geometry.index.count / 3;
      scene.add(m);
      if (it.glow && (it.alpha ?? 1) > .1) {
        const col = c => new THREE.Color().setRGB(...c, THREE.SRGBColorSpace);
        const over = new THREE.Mesh(src.geometry, new THREE.MeshBasicMaterial({ color: col(it.glow[0]), transparent: true, opacity: it.glow[1], depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }));
        over.matrixAutoUpdate = false; over.matrix.copy(M); scene.add(over);
        const bb = src.geometry.boundingBox, c = bb.getCenter(new THREE.Vector3()), z = bb.getSize(new THREE.Vector3());
        const real = it.size || [z.x, z.y, z.z], g = [0, 1, 2].map(i => 1 + (Math.max(...real) > 40 ? 3 : .34) / Math.max(real[i], .5));
        const line = new THREE.Mesh(src.geometry, new THREE.MeshBasicMaterial({ color: col(it.glow[2]), side: THREE.BackSide }));
        line.matrixAutoUpdate = false; line.matrix.copy(M).multiply(new THREE.Matrix4().makeTranslation(c.x, c.y, c.z)).multiply(new THREE.Matrix4().makeScale(...g)).multiply(new THREE.Matrix4().makeTranslation(-c.x, -c.y, -c.z)); scene.add(line);
      }
    }
  }
  for (const p of s.parts || []) {
    const m = new THREE.Mesh(geo[p.t || 'box'], mat(p.k, 1 - (p.a || 0), null, false, p.m === 'Neon'));
    m.matrixAutoUpdate = false; m.matrix.copy(matrix(p.c, p.s));
    m.castShadow = p.sh !== false && (p.a || 0) < .3 && p.m !== 'Neon'; m.receiveShadow = true;
    scene.add(m);
  }
  const asList = v => Array.isArray(v) ? v : [];
  for (const d of asList(s.decals)) {
    const src = tint(d.img, null, d.k); if (!src) continue;
    const t = await new THREE.TextureLoader().loadAsync(src); t.colorSpace = THREE.SRGBColorSpace;
    const m = new THREE.Mesh(new THREE.PlaneGeometry(d.s[0], d.s[1]).rotateX(-Math.PI / 2).rotateY(Math.PI).translate(0, .3, 0), new THREE.MeshBasicMaterial({ map: t, transparent: true, opacity: 1 - d.a, depthWrite: false }));
    m.matrixAutoUpdate = false; m.matrix.copy(matrix(d.cf)); scene.add(m);
  }
  const lens = s.cam.cf ? new THREE.Vector3(...s.cam.cf.slice(0, 3)) : new THREE.Vector3();
  const depth = b => Math.hypot((b.a[0] + b.b[0]) / 2 - lens.x, (b.a[1] + b.b[1]) / 2 - lens.y, (b.a[2] + b.b[2]) / 2 - lens.z) - (b.front || 0);
  for (const b of asList(s.beams).map((b, i) => [depth(b), i, b]).sort((p, q) => q[0] - p[0] || p[1] - q[1]).map(p => p[2])) {
    const c = document.createElement('canvas'); c.width = 64; c.height = 256; const g = c.getContext('2d');
    const down = g.createLinearGradient(0, 256, 0, 0); for (const [x, y] of b.t) down.addColorStop(x, `rgba(255,255,255,${y})`);
    g.fillStyle = down; g.fillRect(0, 0, 64, 256);
    if (b.img) {
      const pic = beamPics[b.img] ||= await new Promise(ok => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => ok(null); i.src = '/img/' + b.img; });
      const far = Math.hypot(b.a[0] - b.b[0], b.a[1] - b.b[1], b.a[2] - b.b[2]);
      const n = b.tile ? Math.max(1, Math.min(24, Math.round(far / b.tile))) : 1;
      c.width = n > 1 ? 128 : 512; c.height = n > 1 ? 1024 : 512;
      if (pic) for (let i = 0; i < n; i++) g.drawImage(pic, 0, i * c.height / n, c.width, c.height / n);
      const fade = g.createLinearGradient(0, c.height, 0, 0); for (const [x, y] of b.t) fade.addColorStop(x, `rgba(255,255,255,${y})`);
      g.globalCompositeOperation = 'destination-in'; g.fillStyle = fade; g.fillRect(0, 0, c.width, c.height);
      if (b.gain > 1) { g.globalCompositeOperation = 'lighter'; g.globalAlpha = Math.min(1, b.gain - 1); g.drawImage(c, 0, 0); }
    }
    const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
    const a = new THREE.Vector3(...b.a), z = new THREE.Vector3(...b.b), eye = new THREE.Vector3(...s.cam.cf.slice(0, 3));
    const along = z.clone().sub(a), side = along.clone().cross(eye.sub(a)).normalize();
    const pts = b.q ? b.q.map(v => new THREE.Vector3(...v)) : [a.clone().addScaledVector(side, -b.w[0] / 2), a.clone().addScaledVector(side, b.w[0] / 2), z.clone().addScaledVector(side, b.w[1] / 2), z.clone().addScaledVector(side, -b.w[1] / 2)];
    const q = new THREE.BufferGeometry().setFromPoints(pts); q.setAttribute('uv', new THREE.Float32BufferAttribute([0, 0, 1, 0, 1, 1, 0, 1], 2)); q.setIndex([0, 1, 2, 0, 2, 3]);
    scene.add(new THREE.Mesh(q, new THREE.MeshBasicMaterial({ map: t, color: new THREE.Color().setRGB(...b.k, THREE.SRGBColorSpace), transparent: true, depthWrite: false, side: THREE.DoubleSide, fog: false, blending: b.plain || b.soft ? THREE.NormalBlending : THREE.AdditiveBlending })));
  }
  for (const p of asList(s.panels)) {
    const src = tint(p.img, null, p.k); if (!src || p.a <= 0) continue;
    const t = await new THREE.TextureLoader().loadAsync(src); t.colorSpace = THREE.SRGBColorSpace; t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(p.tile, p.tile);
    const q = new THREE.BufferGeometry().setFromPoints(p.q.map(v => new THREE.Vector3(...v))); q.setAttribute('uv', new THREE.Float32BufferAttribute([0, 1, 1, 1, 1, 0, 0, 0], 2)); q.setIndex([0, 1, 2, 0, 2, 3]);
    scene.add(new THREE.Mesh(q, new THREE.MeshBasicMaterial({ map: t, transparent: true, opacity: p.a, depthWrite: false, side: THREE.DoubleSide, fog: false })));
  }
  renderer.domElement.style.filter = s.drama ? `saturate(${s.drama[0]}) contrast(${s.drama[1]}) brightness(${s.drama[2]})` : '';
  const seen = {};
  for (const p of asList(s.puffs)) {
    const src = tint(p.img, null, p.k); if (!src) continue;
    const base = seen[src] ||= await new THREE.TextureLoader().loadAsync(src), t = base.clone(); t.colorSpace = THREE.SRGBColorSpace;
    if (p.cell != null) { t.repeat.set(.25, .25); t.offset.set((p.cell % 4) / 4, .75 - Math.floor(p.cell / 4) / 4); }
    if (p.flat) {
      const q = new THREE.Mesh(new THREE.PlaneGeometry(p.s, p.s).rotateZ(p.r).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ map: t, transparent: true, opacity: p.a, depthWrite: false, side: THREE.DoubleSide }));
      q.position.set(...p.at); scene.add(q); continue;
    }
    const m = new THREE.Sprite(new THREE.SpriteMaterial({ map: t, transparent: true, opacity: p.a, depthWrite: false, rotation: p.r, blending: p.add ? THREE.AdditiveBlending : THREE.NormalBlending, fog: !p.add }));
    m.position.set(...p.at); m.scale.set(p.s, p.h || p.s, 1); scene.add(m);
  }
  const cam = new THREE.PerspectiveCamera(s.cam.fov || 50, W / H, .1, 6000);
  if (s.cam.ortho) {
    const o = s.cam.ortho; const oc = new THREE.OrthographicCamera(-o * W / H, o * W / H, o, -o, .1, 4000);
    oc.position.set(...s.cam.p); oc.lookAt(...s.cam.t); renderer.render(scene, oc);
  } else {
    if (s.cam.cf) { cam.matrixAutoUpdate = false; cam.matrix.copy(matrix(s.cam.cf)); cam.matrixWorldNeedsUpdate = true; }
    else { cam.position.set(...s.cam.p); cam.lookAt(...s.cam.t); }
    renderer.render(scene, cam);
  }
  const root = document.getElementById('gui');
  root.innerHTML = s.gui || '';
  await document.fonts.ready;
  await Promise.all([document.fonts.load('20px Fredoka'), document.fonts.load('20px Builder')]);
  const layer = () => { const d = document.createElement('div'); d.style.cssText = `position:absolute;left:0;top:0;width:${W}px;height:${H}px;isolation:isolate;overflow:hidden`; root.appendChild(d); return d; };
  if (s.cam.cf) drawBoards(layer(), asList(s.boards), asList(s.plates), s.cam.cf, s.cam.fov, W, H);
  if (s.screens) drawGui(layer(), asList(s.screens), W, H);
  return tris;
};
window.ready = scenes.length;

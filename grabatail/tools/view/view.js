import * as THREE from 'three';
import { GLTFLoader } from '/three/examples/jsm/loaders/GLTFLoader.js';

const scenes = await (await fetch('/scene.json')).json();
const loader = new GLTFLoader();
const cache = {};
async function glb(url) {
  if (!cache[url]) cache[url] = loader.loadAsync('/file/' + url).then(g => {
    const map = {};
    g.scene.updateMatrixWorld(true);
    g.scene.traverse(o => { if (o.isMesh) { o.geometry.rotateY(Math.PI); o.geometry.computeBoundingBox(); map[o.name] = o; } });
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
window.render = async (i) => {
  const s = scenes[i];
  const W = s.w || 1280, H = s.h || 720;
  renderer.setPixelRatio(window.devicePixelRatio);
  renderer.setSize(W, H);
  const scene = new THREE.Scene();
  const sky = new THREE.Color(s.sky || '#9fdcf7');
  if (!s.clear) scene.background = sky;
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
  sun.castShadow = true;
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
    }
  }
  for (const p of s.parts || []) {
    const m = new THREE.Mesh(geo[p.t || 'box'], mat(p.k, 1 - (p.a || 0), null, false, p.m === 'Neon'));
    m.matrixAutoUpdate = false; m.matrix.copy(matrix(p.c, p.s));
    m.castShadow = p.sh !== false && (p.a || 0) < .3 && p.m !== 'Neon'; m.receiveShadow = true;
    scene.add(m);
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
  document.getElementById('gui').innerHTML = s.gui || '';
  await document.fonts.ready;
  return tris;
};
window.ready = scenes.length;

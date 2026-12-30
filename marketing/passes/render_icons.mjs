// The game passes' icon art (v184), rendered in 3D from the same Creator Store meshes the game puts in your hand, plus a few
// built shapes: one transparent 1024 px picture a pass. make_v184.py puts them on their backgrounds with their names, inside the
// circle Roblox crops a pass icon to (the old ones had their names cut off).
//   node marketing/passes/render_icons.mjs <cacheDir> <outDir>     (cacheDir: tools/assets fetch.py + inspect.luau of IDS below)
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { execFileSync } from 'child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), A = path.join(here, '../../tools/assets');
const { decodeMesh } = await import(path.join(A, 'mesh.mjs'));
const { chromium } = createRequire(path.join(A, 'x.js'))('playwright');
const [,, cache, out] = process.argv;
const IDS = { taser: '8567261803', rocket: '145390525', goggles: '139203903570107', torch: '9997156660', shoe: process.env.SHOE_ID || '16408542167', crown: '119918889816166', slippers: process.env.SLIP_ID || '12582264667' };
const models = {}, meshes = {}, textures = {};
for (const k in IDS) {
  models[k] = JSON.parse(fs.readFileSync(path.join(cache, IDS[k] + '.json'), 'utf8'));
  const m = new Set(), t = new Set();
  for (const p of models[k].Parts) {
    const s = p.Special || {}, u = p.Surface || {};
    for (const x of [p.MeshId, s.MeshId]) if (x) m.add(x);
    for (const x of [p.TextureID, s.TextureId, u.Color, u.Normal]) if (x) t.add(x);
  }
  try { execFileSync('python3', [path.join(A, 'fetch.py'), cache, ...m, ...t], { stdio: 'pipe' }); } catch (e) {}
  for (const id of m) try { const d = await decodeMesh(new Uint8Array(fs.readFileSync(path.join(cache, id + '.bin')))); meshes[id] = { pos: Array.from(d.pos), nrm: Array.from(d.nrm), uv: Array.from(d.uv), idx: Array.from(d.idx), min: d.min, max: d.max }; } catch (e) { console.log(k, id, e.message); }
  for (const id of t) { const f = path.join(cache, id + '.bin'); if (!fs.existsSync(f)) continue; const b = fs.readFileSync(f); const mime = b[0] === 0x89 ? 'image/png' : b[0] === 0xff ? 'image/jpeg' : null; if (mime) textures[id] = `data:${mime};base64,` + b.toString('base64'); }
}
const browser = await chromium.launch({ executablePath: process.env.PW_CHROME || '/opt/pw-browsers/chromium', args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
page.on('console', m => { if (m.type() === 'error') console.log('PAGE', m.text()); });
page.on('pageerror', e => console.log('PAGE', e.message));
await page.setContent('<html><body><canvas id="c" width="1024" height="1024"></canvas></body></html>');
await page.addScriptTag({ path: path.join(A, 'node_modules/three/build/three.min.js') });
const shots = await page.evaluate(async ([models, meshes, textures]) => {
  const T = THREE;
  const R = new T.WebGLRenderer({ canvas: document.getElementById('c'), antialias: true, alpha: true, preserveDrawingBuffer: true });
  R.setSize(1024, 1024, false); R.outputColorSpace = T.SRGBColorSpace; R.toneMapping = T.ACESFilmicToneMapping;
  // a studio to reflect: a big soft key, a strip on each side, dark elsewhere
  const env = new T.Scene(); env.background = new T.Color(0x0c0c10);
  const panel = (x, y, z, w, h, i, c = 0xffffff) => { const m = new T.Mesh(new T.PlaneGeometry(w, h), new T.MeshBasicMaterial({ color: new T.Color(c).multiplyScalar(i), side: T.DoubleSide })); m.position.set(x, y, z); m.lookAt(0, 0, 0); env.add(m); };
  panel(4, 7, 6, 8, 5, 7); panel(-8, 1, 2, 2, 9, 5); panel(8, 0, -3, 2, 9, 6); panel(0, -6, 3, 9, 3, 0.7);
  const envMap = new T.PMREMGenerator(R).fromScene(env, 0.03).texture;
  const L = new T.TextureLoader(), tex = {};
  for (const id in textures) { const t = await L.loadAsync(textures[id]); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 8; tex[id] = t; }
  const box = new T.BoxGeometry(1, 1, 1);
  const model = (k, o = {}) => {
    const all = new T.Group();
    for (const p of models[k].Parts) {
      if (p.Transparency >= 0.99) continue;
      const tid = p.TextureID || (p.Special && p.Special.TextureId) || (p.Surface && p.Surface.Color), map = tid ? tex[tid] || null : null;
      const col = new T.Color(`rgb(${p.Color[0]},${p.Color[1]},${p.Color[2]})`);
      const mat = new T.MeshStandardMaterial({ color: o.plain ?? (map ? 0xffffff : col), map: o.plain ? null : map, roughness: o.rough ?? 0.45, metalness: o.metal ?? 0.2, side: T.DoubleSide, envMapIntensity: o.env ?? 1 });
      if (/Neon/.test(p.Material)) { mat.emissive = col; mat.emissiveIntensity = 1; }
      const mid = p.MeshId || (p.Special && p.Special.MeshId), m = mid && meshes[mid];
      let s = [...p.Size], off = [0, 0, 0], g = box;
      if (m) {
        g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(m.pos, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(m.nrm, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(m.uv, 2)); g.setIndex(m.idx);
        if (p.MeshId) { s = s.map((v, i) => v / ((m.max[i] - m.min[i]) || 1)); off = s.map((v, i) => -(m.max[i] + m.min[i]) / 2 * v); }
        else { s = p.Special.Scale || [1, 1, 1]; off = p.Special.Offset || [0, 0, 0]; }
      }
      const me = new T.Mesh(g, mat), h = new T.Group(), c = p.CFrame;
      h.matrixAutoUpdate = false; h.matrix.set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
      me.scale.set(...s); me.position.set(...off); h.add(me); all.add(h);
    }
    return norm(all);
  };
  // centred, its longest side 1
  const norm = (g) => { g.updateMatrixWorld(true); const b = new T.Box3().setFromObject(g), c = b.getCenter(new T.Vector3()), s = b.getSize(new T.Vector3()); const k = 1 / Math.max(s.x, s.y, s.z); const o = new T.Group(); g.position.sub(c); const i = new T.Group(); i.add(g); i.scale.setScalar(k); o.add(i); return o; };
  const put = (o, x, y, z, s, rx = 0, ry = 0, rz = 0) => { o.position.set(x, y, z); o.scale.setScalar(s); o.rotation.set(rx, ry, rz, 'YXZ'); return o; };
  const std = (color, rough = 0.4, metal = 0, em = 0) => new T.MeshStandardMaterial({ color, roughness: rough, metalness: metal, emissive: em ? color : 0, emissiveIntensity: em });
  const cyl = (r1, r2, h, mat, seg = 64) => new T.Mesh(new T.CylinderGeometry(r1, r2, h, seg), mat);
  const GOLD = () => std(0xf5b62a, 0.22, 1);
  const star = (r, d, mat) => { const s = new T.Shape(); for (let i = 0; i < 10; i++) { const a = Math.PI / 2 + i * Math.PI / 5, q = i % 2 ? r * 0.45 : r; s[i ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); } s.closePath(); const g = new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: r * 0.09, bevelThickness: d * 0.5, bevelSegments: 5 }); g.center(); return new T.Mesh(g, mat); };
  const guy = (shirt, pants, skin, hair, dark) => { const g = new T.Group(), k = dark ? 0.32 : 1, m = (c) => { const x = std(c, 0.65); x.color.multiplyScalar(k); return x; };
    const b = (w, h, d, x, y, z, c) => { const q = new T.Mesh(new T.BoxGeometry(w, h, d), m(c)); q.position.set(x, y, z); g.add(q); };
    b(2, 2, 1, 0, 0, 0, shirt); b(0.96, 2, 0.98, -1.5, 0, 0, shirt); b(0.96, 2, 0.98, 1.5, 0, 0, shirt); b(0.96, 0.5, 1, -1.5, -0.95, 0, skin); b(0.96, 0.5, 1, 1.5, -0.95, 0, skin); b(0.97, 2, 1, -0.5, -2, 0, pants); b(0.97, 2, 1, 0.5, -2, 0, pants);
    const h = cyl(0.62, 0.62, 1.15, m(skin)); h.position.y = 1.62; g.add(h); const a = cyl(0.7, 0.72, 0.5, m(hair)); a.position.y = 2.1; g.add(a); const f = new T.Mesh(new T.BoxGeometry(1.0, 0.34, 0.4), m(hair)); f.position.set(0, 1.98, 0.42); g.add(f);
    for (const s of [-1, 1]) { const e = new T.Mesh(new T.SphereGeometry(0.09, 16, 12), std(0x101010, 0.3)); e.scale.y = 1.7; e.position.set(s * 0.22, 1.68, 0.6); g.add(e); }
    return norm(g); };
  const icons = {
    taser: (s) => { s.add(put(model('taser', { rough: 0.4 }), -0.1, 0.05, 0, 1.62, 0.12, -1.08, 0)); },
    rocket: (s) => { s.add(put(model('rocket', { rough: 0.5 }), 0, 0, 0, 2.15, 0.12, 2.72, -0.42)); },
    night_vision: (s) => { s.add(put(model('goggles', { rough: 0.4 }), 0, 0.02, 0, 1.5, 0.16, Math.PI + 0.32, 0)); },
    head_start: (s) => {
      s.add(put(model('torch', { rough: 0.3, metal: 0.5, env: 1.5 }), 0.3, 0.12, 0, 1.55, -0.55, 0.62, 0));
      const c = new T.Group(), red = std(0xc4231c, 0.32, 0.1); const b = cyl(0.3, 0.3, 1, red); c.add(b);
      const sh = cyl(0.17, 0.3, 0.16, std(0xb8bcc4, 0.25, 1)); sh.position.y = 0.58; c.add(sh); const cap = cyl(0.13, 0.15, 0.2, std(0x18181c, 0.4)); cap.position.y = 0.76; c.add(cap);
      const band = cyl(0.302, 0.302, 0.36, std(0xf2ead8, 0.5)); band.position.y = -0.05; c.add(band);
      s.add(put(c, -0.52, -0.06, 0.1, 0.98, 0.12, 0, 0.14)); },
    battery: (s) => { const c = new T.Group(); const a = cyl(0.42, 0.42, 1.1, std(0x16161a, 0.3, 0.35)); a.position.y = -0.18; c.add(a); const b = cyl(0.422, 0.422, 0.5, std(0xd98a1c, 0.26, 0.85)); b.position.y = 0.6; c.add(b); const n = cyl(0.17, 0.17, 0.14, std(0xc9ccd2, 0.2, 1)); n.position.y = 0.92; c.add(n); const r = cyl(0.4, 0.42, 0.05, std(0xc9ccd2, 0.2, 1)); r.position.y = 0.865; c.add(r);
      s.add(put(c, 0, 0.0, 0, 1.0, 0.28, 0, -0.3)); },
    marathon: (s) => { s.add(put(model('shoe', { rough: 0.42, metal: 0, plain: 0xd8281e }), 0.0, 0.0, 0, 1.75, 0.3, SHOE, 0.1)); },
    silent: (s) => { s.add(put(model('slippers', { rough: 0.95, metal: 0, plain: 0x8fa8e0 }), 0, 0, 0, 1.75, -0.55, SLIP, 0)); },
    colours: (s) => { s.add(put(model('torch', { rough: 0.3, metal: 0.5, env: 1.5 }), 0, -0.62, 0, 1.5, -Math.PI / 2 + 0.25, 0, 0)); },
    role: (s) => { const P = [[0x2f6fd0, 0x20242e, 0xf0c79a, 0x3a2414], [0x2f9c55, 0x2a2a30, 0x9c6840, 0x141010], [0xc93a34, 0x23262e, 0xf5cfa8, 0xd8a03a], [0xe2b62c, 0x2b3a5c, 0x7a4c2c, 0x0e0c0c]];
      s.add(put(guy(...P[1], true), -0.62, 0.02, -0.8, 1.5)); s.add(put(guy(...P[3], true), 0.62, 0.02, -0.8, 1.5)); s.add(put(guy(...P[0], true), 0, 0.14, -1.3, 1.5)); s.add(put(guy(...P[2], false), 0, -0.06, 0.2, 1.62, 0, -0.32, 0)); },
    supporter: (s) => { s.add(put(star(0.86, 0.26, std(0xffbe2e, 0.34, 0.55)), 0, 0.0, 0, 1, 0.1, -0.42, 0)); },
    vip: (s) => { s.add(put(model('crown', { rough: 0.25, metal: 0.75, env: 1.5 }), 0, 0.1, 0, 1.75, 0.22, 0.3, -0.08)); },
    double_coins: (s) => { const coin = (x, y, z, rx, rz) => { const g = new T.Group(); g.add(cyl(0.44, 0.44, 0.12, GOLD(), 96)); for (const q of [-1, 1]) { const t = new T.Mesh(new T.TorusGeometry(0.38, 0.03, 16, 96), GOLD()); t.rotation.x = Math.PI / 2; t.position.y = 0.062 * q; g.add(t); const st = star(0.2, 0.03, GOLD()); st.rotation.x = -Math.PI / 2; st.position.y = 0.07 * q; g.add(st); } g.position.set(x, y, z); g.rotation.set(rx, 0, rz); s.add(g); };
      for (let i = 0; i < 6; i++) coin(-0.46 + (i % 2) * 0.03, -0.62 + i * 0.135, 0.02 * (i % 3), 0.35, 0.02 * (i % 2)); for (let i = 0; i < 3; i++) coin(0.42 - (i % 2) * 0.03, -0.66 + i * 0.135, 0.25, 0.35, 0); coin(0.36, 0.34, 0.4, 1.25, -0.25); },
    admin: (s) => { const g = new T.Group(); const c = document.createElement('canvas'); c.width = 768; c.height = 560; const x = c.getContext('2d'); x.fillStyle = '#0d0f14'; x.fillRect(0, 0, 768, 560); x.fillStyle = '#ffd05a'; x.fillRect(0, 0, 768, 92); x.fillStyle = '#14120c'; x.font = 'bold 58px sans-serif'; x.fillText('ADMIN', 34, 67); x.beginPath(); x.arc(716, 46, 20, 0, 7); x.fillStyle = '#e0362c'; x.fill();
      const cols = ['#e0362c', '#3b82e0', '#3bb36a', '#e08a2c', '#5b6272', '#e0362c'], ic = ['😱', '🧊', '🌀', '💀', '🔦', '👻']; for (let i = 0; i < 6; i++) { const X = 30 + (i % 3) * 242, Y = 122 + Math.floor(i / 3) * 214; x.fillStyle = cols[i]; x.beginPath(); x.roundRect(X, Y, 222, 192, 26); x.fill(); x.font = '112px sans-serif'; x.textAlign = 'center'; x.fillText(ic[i], X + 111, Y + 138); x.textAlign = 'left'; }
      const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; const b = new T.Mesh(new T.BoxGeometry(1.7, 1.28, 0.09), std(0x26282e, 0.3, 0.9)); g.add(b); const f = new T.Mesh(new T.PlaneGeometry(1.58, 1.15), new T.MeshBasicMaterial({ map: t, toneMapped: false })); f.position.z = 0.047; g.add(f); s.add(put(g, 0, 0, 0, 1, -0.16, -0.4, 0.05)); },
  };
  const SHOE = 2.3, SLIP = Math.PI + 0.4;
  const res = {};
  for (const k in icons) {
    const s = new T.Scene(); s.environment = envMap;
    const key = new T.DirectionalLight(0xffffff, 2.2); key.position.set(3, 5, 5); s.add(key);
    const rim = new T.DirectionalLight(0xffffff, 2.6); rim.position.set(-4, 3, -4); s.add(rim);
    icons[k](s);
    const cam = new T.PerspectiveCamera(24, 1, 0.1, 50); cam.position.set(0, 0, 5.4); cam.lookAt(0, 0, 0);
    R.setClearColor(0, 0); R.render(s, cam); res[k] = R.domElement.toDataURL('image/png');
  }
  return res;
}, [models, meshes, textures]);
fs.mkdirSync(out, { recursive: true });
for (const k in shots) fs.writeFileSync(path.join(out, k + '.png'), Buffer.from(shots[k].split(',')[1], 'base64'));
await browser.close();

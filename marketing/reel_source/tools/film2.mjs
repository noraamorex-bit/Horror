// node film.mjs world.json creature_frames.json spec.json outdir [from] [to]
// spec: { W, H, shots: { name: { center:[x,y,z], lampRadius, maxLamps, lights:[{p,col,b,r}] } },
//         frames: [{ f, shot, cam:{pos,look,fov,roll}, lamps, ambient, moon, lightning, fog, bg, exposure,
//                    flash:{i, pos, target, angle}, burst:{pos, col, i, r}, creature: true|false, radius, hide:[names | {near:[x,z], r, names?}] }] }
import { chromium } from 'playwright';
import fs from 'fs';
import { loadProps } from '../../../tools/assets/propload.mjs';
import { decodeMesh } from '../../../tools/assets/mesh.mjs';
const [,, worldPath, crPath, specPath, outDir, fromArg, toArg] = process.argv;
const world = JSON.parse(fs.readFileSync(worldPath, 'utf8'));
const cr = JSON.parse(fs.readFileSync(crPath, 'utf8'));
const spec = JSON.parse(fs.readFileSync(specPath, 'utf8'));
fs.mkdirSync(outDir, { recursive: true });
world.neon = spec.neon; // (reel 80) how bright Neon parts glow (default 1.6; lower keeps coloured bulbs coloured)
const W = spec.W, H = spec.H;
// Creator Store furniture (spec.props = { cache }): the world file is then a stage.json from
// tools/harness/stage_dump.luau, and its placeholders get their props exactly as the game places them
let props = null;
if (spec.props && world.holders) {
  props = await loadProps(world, spec.props.cache);
  world.swapped = world.holders.filter(h => props.models[String(h.entry.Id)]).map(h => h.key);
}
// (v145) the surfaces' textures (wallpaper, floors, tile: the Texture instances stage_dump lists per part as `tx`) and
// the paintings' pictures (`art`: a decal asset whose image World/Props puts on the canvas), from the props cache
const texImgs = {}, artImgs = {};
if (spec.props && world.parts) {
  const { execFileSync } = await import('child_process');
  const cache = spec.props.cache;
  const fetchIds = (ids) => { const miss = ids.filter(id => !fs.existsSync(`${cache}/${id}.bin`)); for (let i = 0; i < miss.length; i += 40) { try { execFileSync('python3', ['../../../tools/assets/fetch.py', cache, ...miss.slice(i, i + 40)], { stdio: 'pipe' }); } catch (e) {} } };
  const dataUrl = (id) => { try { const b = fs.readFileSync(`${cache}/${id}.bin`); const mime = b[0] === 0x89 ? 'image/png' : (b[0] === 0xff ? 'image/jpeg' : null); return mime ? `data:${mime};base64,` + b.toString('base64') : null; } catch (e) { return null; } };
  const tids = new Set();
  for (const p of world.parts) for (const t of (p.tx || [])) { const m = String(t.id).match(/(\d+)/); if (m) tids.add(m[1]); }
  fetchIds([...tids]);
  for (const id of tids) { const u = dataUrl(id); if (u) texImgs[id] = u; }
  const aids = [...new Set(world.parts.filter(p => p.art).map(p => String(p.art)))];
  fetchIds(aids);
  const imgOf = {};
  for (const id of aids) { try { const m = fs.readFileSync(`${cache}/${id}.bin`, 'utf8').match(/<url>[^<]*?id=(\d+)/); if (m) imgOf[id] = m[1]; } catch (e) {} }
  fetchIds(Object.values(imgOf));
  for (const [id, img] of Object.entries(imgOf)) { const u = dataUrl(img); if (u) artImgs[id] = u; }
  // (an empty Luau list comes out of the dump as {})
  for (const k of ["texts", "shades"]) if (!Array.isArray(world[k])) world[k] = [];
  // (v185) real surfaces (part `gr`, World/Grain): colour, bumps and shine, from tools/assets/grain.json; and the soft shade image
  world.grain = {};
  const grain = JSON.parse(fs.readFileSync('../../../tools/assets/grain.json', 'utf8'));
  for (const k of new Set(world.parts.map(p => p.gr).filter(Boolean))) {
    const g = grain[k]; if (!g) continue;
    const ids = [g.color, g.normal, g.rough]; fetchIds(ids);
    world.grain[k] = { studs: g.studs, maps: ids.map(dataUrl) };
  }
  if ((world.shades || []).length) { fetchIds(['867619398']); world.shadeImg = dataUrl('867619398'); }
  console.log('textures', Object.keys(texImgs).length, 'art', Object.keys(artImgs).length);
}
// (v112) the skinned creature: a creature file from tools/creature/skin_frames.luau ("skin") draws the
// game's real mesh, posed by SkinPose, instead of the old part-built figure. Its mesh and maps are
// fetched into spec.skinCache (default ./cache_skin)
let skinData = null;
if (cr.skin) {
  const { execFileSync } = await import('child_process');
  const cache = spec.skinCache || 'cache_skin';
  fs.mkdirSync(cache, { recursive: true });
  const img = (id) => 'data:image/png;base64,' + fs.readFileSync(`${cache}/${id}.bin`).toString('base64');
  const fetchId = (id) => { if (!fs.existsSync(`${cache}/${id}.bin`)) execFileSync('python3', ['../../../tools/assets/fetch.py', cache, String(id)], { stdio: 'pipe' }); };
  const meshData = (m) => ({ pos: Array.from(m.pos), nrm: Array.from(m.nrm), uv: Array.from(m.uv), idx: Array.from(m.idx), skin: { bones: m.skin.bones, skinIndex: Array.from(m.skin.skinIndex), skinWeight: Array.from(m.skin.skinWeight) } });
  if (cr.skin.pieces && cr.skin.pieces.length) {
    // (v156) his body is 14 skinned pieces (tools/creature/make_lodger.luau), each with its own mesh space: rel puts it on the body
    const pieces = [];
    const texs = {};
    for (const pc of cr.skin.pieces) {
      fetchId(pc.mesh); if (pc.tex) { fetchId(pc.tex); texs[pc.tex] = texs[pc.tex] || img(pc.tex); }
      const m = await decodeMesh(new Uint8Array(fs.readFileSync(`${cache}/${pc.mesh}.bin`)));
      pieces.push({ mesh: meshData(m), tex: pc.tex, rel: pc.rel, col: pc.col });
    }
    skinData = { pieces, texs, info: cr.skin };
  } else {
    const ids = { mesh: '17737123792', color: '17737123793', normal: '17737124050', rough: '17737123673' };
    for (const id of Object.values(ids)) fetchId(id);
    const m = await decodeMesh(new Uint8Array(fs.readFileSync(`${cache}/${ids.mesh}.bin`)));
    skinData = { mesh: meshData(m), tex: { color: img(ids.color), normal: img(ids.normal), rough: img(ids.rough) }, info: cr.skin };
  }
}
// (v148) mask parts that are file meshes (his sculpted face): decoded here, built in the page at their native size x Scale
if (cr.parts) {
  const { execFileSync } = await import('child_process');
  const mcache = spec.skinCache || 'cache_skin';
  fs.mkdirSync(mcache, { recursive: true });
  cr.meshes = {};
  for (const p of cr.parts) {
    if (p.m && p.m.t === 'FileMesh' && p.m.id && !cr.meshes[p.m.id]) {
      if (!fs.existsSync(`${mcache}/${p.m.id}.bin`)) execFileSync('python3', ['../../../tools/assets/fetch.py', mcache, String(p.m.id)], { stdio: 'pipe' });
      const fm = await decodeMesh(new Uint8Array(fs.readFileSync(`${mcache}/${p.m.id}.bin`)));
      cr.meshes[p.m.id] = { pos: Array.from(fm.pos), nrm: Array.from(fm.nrm), idx: Array.from(fm.idx) };
    }
  }
}
const photos = (spec.photos || []).map(p => 'data:image/png;base64,' + fs.readFileSync(p).toString('base64'));
const browser = await chromium.launch({ executablePath: process.env.PW_CHROME || '/opt/pw-browsers/chromium', args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await browser.newPage({ viewport: { width: W, height: H } });
page.on('console', m => { if (m.type() === 'error') console.log('PAGE', m.text()); });
await page.setContent(`<html><body style="margin:0;background:#000"><canvas id="c" width="${W}" height="${H}"></canvas></body></html>`);
await page.addScriptTag({ path: 'node_modules/three/build/three.min.js' });
await page.evaluate(([world, cr, W, H, fx]) => {
  const T = THREE;
  const renderer = new T.WebGLRenderer({ canvas: document.getElementById('c'), antialias: true, preserveDrawingBuffer: true });
  renderer.setSize(W, H, false);
  renderer.outputColorSpace = T.SRGBColorSpace;
  renderer.toneMapping = T.ACESFilmicToneMapping;
  window.R = renderer; window.W = W; window.H = H;
  // (v174) spec.fx: the game's Future lighting as near as this gets: lamps, his lantern and the torch cast shadows, and a polished
  // floor (spec.fx.mirror) reflects the room
  window.FX = fx || null;
  if (fx) { renderer.shadowMap.enabled = true; renderer.shadowMap.type = T.PCFSoftShadowMap; renderer.shadowMap.autoUpdate = true; }
  const unitBox = new T.BoxGeometry(1, 1, 1);
  const unitSphere = new T.SphereGeometry(0.5, 24, 16);
  const unitCyl = new T.CylinderGeometry(0.5, 0.5, 1, 24); unitCyl.rotateZ(-Math.PI / 2);
  const wedge = (() => { const g = new T.BufferGeometry();
    const v = [[-.5,-.5,-.5],[-.5,-.5,.5],[-.5,.5,.5],[.5,-.5,-.5],[.5,-.5,.5],[.5,.5,.5]];
    const f = [[0,1,2],[3,5,4],[0,1,4],[0,4,3],[1,2,5],[1,5,4],[0,3,5],[0,5,2]];
    const pos = []; for (const t of f) for (const i of t) pos.push(...v[i]);
    g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.computeVertexNormals(); return g; })();
  const mats = {};
  function mat(p) {
    const key = p.col.join(',') + p.mat + p.tr;
    if (mats[key]) return mats[key];
    const color = new T.Color(`rgb(${p.col[0]},${p.col[1]},${p.col[2]})`);
    const o = { color, roughness: 0.8, metalness: 0 };
    if (p.mat === 'Neon' && p.col[0] + p.col[1] + p.col[2] < 6) return (mats[key] = new T.MeshBasicMaterial({ color: 0x000000 })); // (black neon: a hole)
    if (p.mat === 'Neon') { o.emissive = color; o.emissiveIntensity = world.neon ?? 1.6; }
    if (p.mat === 'Metal' || p.mat === 'DiamondPlate' || p.mat === 'CorrodedMetal') { o.metalness = 0.5; o.roughness = 0.45; }
    if (p.mat === 'Glass') { o.transparent = true; o.opacity = Math.min(0.5, 1 - p.tr); o.roughness = 0.1; }
    else if (p.tr > 0.02) { o.transparent = true; o.opacity = 1 - p.tr; }
    if (p.mat === 'SmoothPlastic' || p.mat === 'Marble') o.roughness = 0.45;
    if (p.mat === 'Fabric') o.roughness = 0.95;
    return (mats[key] = new T.MeshStandardMaterial(o));
  }
  const fileGeos = {};
  function geo(p) {
    let g, sx = p.s[0], sy = p.s[1], sz = p.s[2], off = null;
    if (p.m && p.m.t === 'FileMesh' && cr.meshes && cr.meshes[p.m.id]) {
      if (!fileGeos[p.m.id]) {
        const d = cr.meshes[p.m.id], fg = new T.BufferGeometry();
        fg.setAttribute('position', new T.Float32BufferAttribute(d.pos, 3));
        if (d.nrm && d.nrm.length === d.pos.length) fg.setAttribute('normal', new T.Float32BufferAttribute(d.nrm, 3)); else fg.computeVertexNormals();
        fg.setIndex(d.idx);
        fileGeos[p.m.id] = fg;
      }
      return { g: fileGeos[p.m.id], sx: p.m.s[0], sy: p.m.s[1], sz: p.m.s[2], off: p.m.o };
    }
    if (p.m && (p.m.t === 'Sphere' || p.m.t === 'Brick' || p.m.t === 'Wedge' || p.m.t === 'Cylinder')) {
      g = p.m.t === 'Sphere' ? unitSphere : p.m.t === 'Wedge' ? wedge : p.m.t === 'Cylinder' ? unitCyl : unitBox;
      sx *= p.m.s[0]; sy *= p.m.s[1]; sz *= p.m.s[2]; off = p.m.o;
    } else if (p.sh === 'Ball') { g = unitSphere; const d = Math.min(sx, sy, sz); sx = sy = sz = d; }
    else if (p.sh === 'Cylinder') { g = unitCyl; const d = Math.min(sy, sz); sy = sz = d; }
    else if (p.sh === 'Wedge') g = wedge;
    else g = unitBox;
    return { g, sx, sy, sz, off };
  }
  function place(mesh, c, gi) {
    const m = new T.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
    if (gi.off) m.multiply(new T.Matrix4().makeTranslation(gi.off[0], gi.off[1], gi.off[2]));
    m.multiply(new T.Matrix4().makeScale(gi.sx, gi.sy, gi.sz));
    mesh.matrix.copy(m);
  }
  const scene = new T.Scene(); window.S = scene;
  const swapped = new Set(world.swapped || []);
  for (const p of world.parts) {
    if (p.ph && swapped.has(p.ph)) continue;
    const gi = geo(p);
    const mesh = new T.Mesh(gi.g, mat(p));
    mesh.matrixAutoUpdate = false; place(mesh, p.c, gi);
    mesh.userData.pos = new T.Vector3(p.c[0], p.c[1], p.c[2]); mesh.userData.name = p.n;
    if ((p.tx || p.art) && gi.g === unitBox) { mesh.userData.tx = p.tx; mesh.userData.art = p.art; mesh.userData.af = p.af; mesh.userData.size = p.s; }
    if (p.gr) { mesh.userData.gr = p.gr; mesh.userData.size = p.s; mesh.userData.wedge = gi.g !== unitBox; }
    scene.add(mesh);
  }
  // the creature
  const crGroup = new T.Group(); scene.add(crGroup);
  window.CR = cr.parts.map(p => {
    const gi = geo(p);
    const mesh = new T.Mesh(gi.g, mat(p));
    mesh.matrixAutoUpdate = false; mesh.visible = p.tr < 0.98; mesh.userData.cr = true;
    crGroup.add(mesh);
    return { mesh, gi };
  });
  window.CRG = crGroup; window.place = place;
  // the faint cold glow in front of his mask (a PointLight in the game)
  window.GLOW_I = cr.parts.findIndex(p => p.n === 'FaceGlow');
  window.GLOW = new T.PointLight(0xc4cee8, 0, 6, 1.2); scene.add(window.GLOW);
  // (v174) his lantern: a warm light at the candle's flame (fr.lantern: its strength, default 9)
  window.LANTERN = new T.PointLight(0xffb060, 0, 26, 1.5); scene.add(window.LANTERN);
  window.LIGHTS = world.lights;
  window.SHOT = null;
  // the photos on his wall: real pictures of the family's rooms
  window.PHOTOS = [];
}, [world, { parts: cr.parts || [], meshes: cr.meshes || {} }, W, H, spec.fx || null]);
if (Object.keys(texImgs).length || Object.keys(artImgs).length) {
  await page.evaluate(async ([texImgs, artImgs]) => {
    const T = THREE, loader = new T.TextureLoader();
    const load = async (u) => { try { const t = await loader.loadAsync(u); t.colorSpace = T.SRGBColorSpace; return t; } catch (e) { return null; } };
    const base = {}, art = {};
    for (const id in texImgs) { const t = await load(texImgs[id]); if (t) { t.wrapS = t.wrapT = T.RepeatWrapping; base[id] = t; } }
    for (const id in artImgs) art[id] = await load(artImgs[id]);
    // Roblox faces -> BoxGeometry material groups (+X, -X, +Y, -Y, +Z, -Z)
    const FACE = { Right: 0, Left: 1, Top: 2, Bottom: 3, Back: 4, Front: 5 };
    const cache = {};
    window.S.traverse(o => {
      const ud = o.userData;
      if (!o.isMesh || !ud.size) return;
      const m0 = o.material, s = ud.size;
      const arr = [m0, m0, m0, m0, m0, m0];
      for (const t of ud.tx || []) {
        const id = (String(t.id).match(/(\d+)/) || [])[1], bt = base[id], fi = FACE[t.f];
        if (!bt || fi === undefined) continue;
        const dims = fi < 2 ? [s[2], s[1]] : fi < 4 ? [s[0], s[2]] : [s[0], s[1]];
        const k = [id, (dims[0] / t.u).toFixed(2), (dims[1] / t.v).toFixed(2)].join('|');
        let tex = cache[k];
        if (!tex) { tex = bt.clone(); tex.needsUpdate = true; tex.repeat.set(dims[0] / t.u, dims[1] / t.v); cache[k] = tex; }
        const col = new T.Color().setRGB(t.col[0], t.col[1], t.col[2], T.SRGBColorSpace);
        arr[fi] = new T.MeshStandardMaterial({ map: tex, color: col, roughness: m0.roughness, metalness: m0.metalness, transparent: t.tr > 0.5, opacity: 1 - (t.tr > 0.5 ? t.tr : 0) });
      }
      if (ud.art && art[ud.art]) arr[FACE[ud.af] ?? 5] = new T.MeshStandardMaterial({ map: art[ud.art], roughness: 0.8, color: new T.Color('rgb(235,228,212)') });
      o.material = arr;
    });
  }, [texImgs, artImgs]);
}
// (v185) the real surfaces and the soft shades under the furniture
if (world.grain && (Object.keys(world.grain).length || world.shadeImg)) {
  await page.evaluate(async ([grain, shades, shadeImg]) => {
    const T = THREE, loader = new T.TextureLoader();
    for (const k in grain) {
      const g = grain[k]; g.t = [];
      for (let i = 0; i < 3; i++) { if (!g.maps[i]) continue; const t = await loader.loadAsync(g.maps[i]); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = 8; if (i === 0) t.colorSpace = T.SRGBColorSpace; g.t[i] = t; }
    }
    const cache = {};
    window.S.traverse(o => {
      const g = o.isMesh && o.userData.gr && grain[o.userData.gr]; if (!g || !g.t[0]) return;
      const s = o.userData.size, col = (Array.isArray(o.material) ? o.material[0] : o.material).color;
      const face = (w, h) => {
        const key = [o.userData.gr, col.getHexString(), (w / g.studs).toFixed(2), (h / g.studs).toFixed(2)].join('|');
        if (cache[key]) return cache[key];
        const [c, n, r] = g.t.map(t => { if (!t) return null; const q = t.clone(); q.needsUpdate = true; q.repeat.set(w / g.studs, h / g.studs); return q; });
        return (cache[key] = new T.MeshStandardMaterial({ map: c, normalMap: n || null, roughnessMap: r || null, roughness: 1, metalness: 0, color: col }));
      };
      if (o.userData.wedge) return;
      o.material = [0, 1, 2, 3, 4, 5].map(i => i < 2 ? face(s[2], s[1]) : i < 4 ? face(s[0], s[2]) : face(s[0], s[1]));
    });
    if (shadeImg) {
      const t = await loader.loadAsync(shadeImg);
      for (const e of shades) {
        const m = new T.Mesh(new T.PlaneGeometry(e.s[0], e.s[1]), new T.MeshBasicMaterial({ color: 0, alphaMap: null, map: t, transparent: true, opacity: 1 - e.tr, depthWrite: false }));
        m.rotation.x = -Math.PI / 2; m.position.set(...e.p); m.userData.pos = m.position.clone(); m.userData.name = 'ContactShade'; m.updateMatrix(); window.S.add(m);
      }
    }
  }, [world.grain, world.shades || [], world.shadeImg || null]);
}
if (skinData) {
  await page.evaluate(async (sd) => {
    const T = THREE;
    const loader = new T.TextureLoader();
    const load = async (u, srgb) => { const t = await loader.loadAsync(u); if (srgb) t.colorSpace = T.SRGBColorSpace; t.flipY = false; return t; };
    const cf = (a) => new T.Matrix4().set(a[3], a[4], a[5], a[0], a[6], a[7], a[8], a[1], a[9], a[10], a[11], a[2], 0, 0, 0, 1);
    if (sd.pieces) {
      // (v156) one skeleton, 14 skinned pieces: each piece's vertices moved into the body's space (rel), its bind inverses with them
      const maps = {};
      for (const [id, u] of Object.entries(sd.texs)) maps[id] = await load(u, true);
      const outer = new T.Group(); window.S.add(outer);
      const inner = new T.Group(); inner.position.set(0, sd.info.half, 0); outer.add(inner);
      const tb = {};
      for (const b of sd.info.bones) { const o = new T.Bone(); o.name = b.name; o.matrixAutoUpdate = false; o.userData.rest = cf(b.rest); o.matrix.copy(o.userData.rest); tb[b.name] = o; }
      for (const b of sd.info.bones) (b.parent ? tb[b.parent] : inner).add(tb[b.name]);
      const tint = sd.info.tint ? new T.Color(sd.info.tint[0] / 255, sd.info.tint[1] / 255, sd.info.tint[2] / 255) : new T.Color(1, 1, 1);
      const skins = [];
      for (const pc of sd.pieces) {
        const mesh = pc.mesh, M = cf(pc.rel), N = new T.Matrix3().getNormalMatrix(M);
        const pos = new Float32Array(mesh.pos), nrm = new Float32Array(mesh.nrm), v = new T.Vector3();
        for (let i = 0; i < pos.length; i += 3) { v.set(pos[i], pos[i + 1], pos[i + 2]).applyMatrix4(M); pos[i] = v.x; pos[i + 1] = v.y; pos[i + 2] = v.z;
          v.set(nrm[i], nrm[i + 1], nrm[i + 2]).applyMatrix3(N).normalize(); nrm[i] = v.x; nrm[i + 1] = v.y; nrm[i + 2] = v.z; }
        const uv = new Float32Array(mesh.uv); for (let i = 1; i < uv.length; i += 2) uv[i] = 1 - uv[i];
        const g = new T.BufferGeometry();
        g.setAttribute('position', new T.Float32BufferAttribute(pos, 3));
        g.setAttribute('normal', new T.Float32BufferAttribute(nrm, 3));
        g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2));
        g.setAttribute('skinIndex', new T.Uint16BufferAttribute(mesh.skin.skinIndex, 4));
        g.setAttribute('skinWeight', new T.Float32BufferAttribute(mesh.skin.skinWeight, 4));
        g.setIndex(mesh.idx);
        // (v174: a piece without a colour map shows its own colour: the white gloves, the tie)
        const mat = new T.MeshStandardMaterial({ map: pc.tex ? maps[pc.tex] : null, roughness: 0.78, metalness: 0, color: pc.tex ? tint : new T.Color(`rgb(${(pc.col || [200, 200, 200]).join(',')})`) });
        const ordered = mesh.skin.bones.map(b => tb[b.name] || new T.Bone());
        const inverses = mesh.skin.bones.map(b => { const r = b.rot; return M.clone().multiply(new T.Matrix4().set(r[0], r[1], r[2], b.pos[0], r[3], r[4], r[5], b.pos[1], r[6], r[7], r[8], b.pos[2], 0, 0, 0, 1)).invert(); });
        const sk = new T.SkinnedMesh(g, mat);
        sk.frustumCulled = false; sk.castShadow = true;
        inner.add(sk);
        skins.push({ sk, ordered, inverses });
      }
      outer.updateMatrixWorld(true);
      for (const x of skins) x.sk.bind(new T.Skeleton(x.ordered, x.inverses), new T.Matrix4());
      outer.visible = false;
      window.SKIN = { outer, inner, sk: skins[0].sk, tb, cf, scale: sd.info.scale };
      return;
    }
    const [cmap, nmap, rmap] = await Promise.all([load(sd.tex.color, true), load(sd.tex.normal), load(sd.tex.rough)]);
    const mesh = sd.mesh;
    const uv = new Float32Array(mesh.uv); for (let i = 1; i < uv.length; i += 2) uv[i] = 1 - uv[i];
    const g = new T.BufferGeometry();
    g.setAttribute('position', new T.Float32BufferAttribute(mesh.pos, 3));
    g.setAttribute('normal', new T.Float32BufferAttribute(mesh.nrm, 3));
    g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2));
    g.setAttribute('skinIndex', new T.Uint16BufferAttribute(mesh.skin.skinIndex, 4));
    g.setAttribute('skinWeight', new T.Float32BufferAttribute(mesh.skin.skinWeight, 4));
    g.setIndex(mesh.idx);
    const mat = new T.MeshStandardMaterial({ map: cmap, normalMap: nmap, roughnessMap: rmap, roughness: 1, metalness: 0 });
    // (v114: the body without its colour map, tools/creature/plain_skin.luau: the part's colour + the normal map)
    if (sd.info.color) { mat.map = null; mat.roughnessMap = null; mat.roughness = 0.62; mat.color = new T.Color(`rgb(${sd.info.color[0]},${sd.info.color[1]},${sd.info.color[2]})`); }
    // (v149: his textured body: the SurfaceAppearance's Color tint over the colour map, as the game sets it)
    else if (sd.info.tint) mat.color = new T.Color(sd.info.tint[0] / 255, sd.info.tint[1] / 255, sd.info.tint[2] / 255);
    const outer = new T.Group(); window.S.add(outer);
    const inner = new T.Group(); inner.position.set(0, sd.info.half, 0); outer.add(inner);
    const tb = {};
    for (const b of sd.info.bones) { const o = new T.Bone(); o.name = b.name; o.matrixAutoUpdate = false; o.userData.rest = cf(b.rest); o.matrix.copy(o.userData.rest); tb[b.name] = o; }
    for (const b of sd.info.bones) (b.parent ? tb[b.parent] : inner).add(tb[b.name]);
    const ordered = mesh.skin.bones.map(b => tb[b.name] || new T.Bone());
    const inverses = mesh.skin.bones.map(b => { const r = b.rot; return new T.Matrix4().set(r[0], r[1], r[2], b.pos[0], r[3], r[4], r[5], b.pos[1], r[6], r[7], r[8], b.pos[2], 0, 0, 0, 1).invert(); });
    const sk = new T.SkinnedMesh(g, mat);
    sk.frustumCulled = false; sk.castShadow = true;
    inner.add(sk);
    outer.updateMatrixWorld(true);
    sk.bind(new T.Skeleton(ordered, inverses), new T.Matrix4()); // (vertices are in the mesh's own space)
    outer.visible = false;
    window.SKIN = { outer, inner, sk, tb, cf, scale: sd.info.scale };
  }, skinData);
}
if (props) {
  await page.addScriptTag({ path: '../../../tools/assets/propscene.js' });
  // (a dozen models at a time: one message with every texture in it brings the page down)
  const ids = [...new Set(world.holders.map(h => String(h.entry.Id)))].filter(id => props.models[id]);
  for (let i = 0; i < ids.length; i += 12) {
    const some = new Set(ids.slice(i, i + 12));
    const models = Object.fromEntries([...some].map(id => [id, props.models[id]]));
    const text = JSON.stringify(models);
    const used = o => Object.fromEntries(Object.entries(o).filter(([k]) => text.includes(k)));
    await page.evaluate(async ([stage, models, meshes, textures]) => {
      await window.addProps(window.S, stage, models, meshes, textures);
      window.S.updateMatrixWorld(true);
    }, [{ holders: world.holders.filter(h => some.has(String(h.entry.Id))) }, models, used(props.meshes), used(props.textures)]);
  }
}
// staged Roblox avatars (spec.avatars), with a phone in their hands if asked. An avatar with "rbx" is
// dressed in real catalog items (avatar_rbx.js): its files are read here and passed in as data
// (rbx: { skin, shirt, pants, faces: [png], hats: [item json from avatar_items.luau] }, all from rbx.cache)
if (spec.avatars && spec.avatars.length) {
  await page.addScriptTag({ path: 'avatar.js' });
  await page.addScriptTag({ path: 'avatar_rbx.js' });
  const dataUrl = (f) => f && fs.existsSync(f) ? 'data:image/png;base64,' + fs.readFileSync(f).toString('base64') : null;
  for (const a of spec.avatars) {
    if (!a.rbx) continue;
    const C = a.rbx.cache, X = a.rbx;
    const hats = [];
    for (const id of X.hats || []) {
      const it = JSON.parse(fs.readFileSync(`${C}/${id}.json`, 'utf8'));
      const m = await decodeMesh(new Uint8Array(fs.readFileSync(`${C}/${it.mesh}.bin`)));
      hats.push({ mesh: { pos: Array.from(m.pos), nrm: Array.from(m.nrm), uv: Array.from(m.uv), idx: Array.from(m.idx) },
                  texture: it.texture ? dataUrl(`${C}/${it.texture}.bin`) : null, scale: it.scale, offset: it.offset, attachCF: it.attachCF, attachment: it.attachment });
    }
    a.rbx = { skin: X.skin, shirt: dataUrl(X.shirt && `${C}/${X.shirt}.bin`), pants: dataUrl(X.pants && `${C}/${X.pants}.bin`),
              faces: (X.faces || []).map(f => dataUrl(`${C}/${f}.bin`)), hats };
  }
  await page.evaluate(async (avatars) => {
    const T = THREE;
    for (const a of avatars) {
      const g = a.rbx ? await window.buildRobloxAvatar(a) : window.buildAvatar(a);
      g.position.set(...a.pos); g.rotation.order = "YXZ"; if (a.rot) g.rotation.set(...a.rot, 'YXZ'); else g.rotation.set(a.pitch || 0, a.yaw || 0, 0, 'XYZ');
      window.S.add(g); g.updateMatrixWorld(true);
      (window.AV = window.AV || []).push(g);
      if (a.flashlight) {
        // a flashlight in the right hand, pointing where the avatar faces (or at a.flashlight.target)
        const r = new T.Vector3(); g.userData.hands.r.getWorldPosition(r);
        const fl = new T.Group(); fl.position.copy(r); window.S.add(fl);
        const tgt = a.flashlight.target ? new T.Vector3(...a.flashlight.target) : r.clone().add(new T.Vector3(-Math.sin(g.rotation.y), 0, -Math.cos(g.rotation.y)).multiplyScalar(10));
        fl.lookAt(tgt);
        const body = new T.Mesh(new T.CylinderGeometry(0.16, 0.13, 1.0, 16), new T.MeshStandardMaterial({ color: 0x1c1c22, roughness: 0.4, metalness: 0.5 }));
        body.rotation.x = Math.PI / 2; body.position.z = 0.3; fl.add(body);
        const lens = new T.Mesh(new T.CircleGeometry(0.15, 20), new T.MeshStandardMaterial({ color: 0xfff6dc, emissive: 0xfff6dc, emissiveIntensity: 3 }));
        lens.position.z = 0.81; fl.add(lens);
        const sp = new T.SpotLight(0xfff2dc, a.flashlight.intensity ?? 16, 60, 0.42, 0.5, 1.1);
        sp.position.set(0, 0, 0.85); fl.add(sp); const st = new T.Object3D(); st.position.set(0, 0, 10); fl.add(st); sp.target = st;
      }
      if (a.phone) {
        const l = new T.Vector3(), r = new T.Vector3(), head = new T.Vector3();
        g.userData.hands.l.getWorldPosition(l); g.userData.hands.r.getWorldPosition(r); g.userData.headNode.getWorldPosition(head);
        head.y += 0.86;
        const at = (a.phone.hand === 'r' ? r.clone() : a.phone.hand === 'l' ? l.clone() : l.clone().add(r).multiplyScalar(0.5)).add(new T.Vector3(...(a.phone.offset || [0, 0, 0])));
        const ph = new T.Group(); ph.position.copy(at); window.S.add(ph); ph.lookAt(head);
        const body = new T.Mesh(new T.BoxGeometry(0.62, 1.12, 0.09), new T.MeshStandardMaterial({ color: 0x141418, roughness: 0.35, metalness: 0.3 }));
        ph.add(body);
        const scr = new T.Mesh(new T.PlaneGeometry(0.55, 1.02), new T.MeshStandardMaterial({ color: 0xd8e8ff, emissive: 0xd8e8ff, emissiveIntensity: 2.4 }));
        scr.position.z = 0.05; ph.add(scr);
        const lens = new T.Mesh(new T.CylinderGeometry(0.07, 0.07, 0.04, 16), new T.MeshStandardMaterial({ color: 0x2a2a30 }));
        lens.rotation.x = Math.PI / 2; lens.position.set(-0.17, 0.4, -0.06); ph.add(lens);
        const glow = new T.PointLight(0xb8d2ff, a.phone.light ?? 3.0, 6, 1.8); glow.position.set(0, 0, 0.5); ph.add(glow);
      }
    }
  }, spec.avatars);
}
// (reel 83) writing on things: the world's (stage_dump `texts`) and an extra's own (`text`: { t, col, font: 'hand'|'print', bg }), plus
// pictures on an extra's front (`img`: a png path; both on local -Z)
// (spec.texts: [{ n, of, t, font, col }]: another text on the same thing as the world's text `of`, as its own mesh `n`: hide either per shot)
for (const e of spec.texts || []) { const o = (world.texts || []).find(q => q.n === e.of && (!e.was || q.t === e.was)); if (o) (world.texts = world.texts || []).push(Object.assign({}, o, e)); }
// (an extra's `wrap`: an image id from the props cache repeated over all its sides, `wrapS` studs a tile, `wrapCol` its tint)
for (const e of spec.extras || []) if (e.wrap) e.wrapData = 'data:image/png;base64,' + fs.readFileSync(`${spec.props.cache}/${e.wrap}.bin`).toString('base64');
{
  const F1 = '/mnt/skills/examples/canvas-design/canvas-fonts/NothingYouCouldDo-Regular.ttf', F2 = '../../fonts/EBGaramond.ttf';
  const b64 = (f) => fs.existsSync(f) ? fs.readFileSync(f).toString('base64') : null;
  const usesText = (world.texts || []).length || (spec.extras || []).some(e => e.text);
  if (usesText) await page.evaluate(async ([a, b]) => { for (const [n, d] of [['Hand', a], ['Print', b]]) if (d) { const f = new FontFace(n, `url(data:font/ttf;base64,${d})`); await f.load(); document.fonts.add(f); } }, [b64(F1), b64(F2)]);
  for (const e of spec.extras || []) if (e.img) e.imgData = 'data:image/png;base64,' + b64(e.img);
  await page.evaluate((texts) => {
    const T = THREE;
    // text filling a w x h face, as large as fits (TextScaled)
    window.textTex = (t, w, h, col, font, bg) => {
      const k = Math.min(900 / w, 900 / h), c = document.createElement('canvas'); c.width = Math.round(w * k); c.height = Math.round(h * k);
      const g = c.getContext('2d'); if (bg) { g.fillStyle = `rgb(${bg})`; g.fillRect(0, 0, c.width, c.height); }
      const L = t.split('\n'); let px = c.height / L.length / 1.15; const fam = font === 'print' ? 'Print' : 'Hand', bold = font === 'print' ? '' : 'bold ';
      g.font = `${bold}${px}px ${fam}`; const wide = Math.max(...L.map(q => g.measureText(q).width)); if (wide > c.width * 0.9) px *= c.width * 0.9 / wide;
      g.font = `${bold}${px}px ${fam}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = g.strokeStyle = `rgb(${col})`; g.lineWidth = font === 'print' ? 0 : px * 0.035;
      L.forEach((q, i) => { const y = c.height / 2 + (i - (L.length - 1) / 2) * px * 1.15; g.fillText(q, c.width / 2, y); if (g.lineWidth && font !== 'print') g.strokeText(q, c.width / 2, y); });
      const tex = new T.CanvasTexture(c); tex.colorSpace = T.SRGBColorSpace; tex.anisotropy = 8; return tex;
    };
    for (const e of texts) {
      if (e.f !== 'Front') continue;
      const m = new T.Mesh(new T.PlaneGeometry(1, 1), new T.MeshStandardMaterial({ map: window.textTex(e.t, e.s[0], e.s[1], e.col, /Garamond/.test(e.font) ? 'print' : 'hand'), transparent: true, roughness: 0.9, polygonOffset: true, polygonOffsetFactor: -2 }));
      const c = e.c, M = new T.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
      M.multiply(new T.Matrix4().makeTranslation(0, 0, -e.s[2] / 2 - 0.006)).multiply(new T.Matrix4().makeRotationY(Math.PI)).multiply(new T.Matrix4().makeScale(e.s[0], e.s[1], 1));
      m.matrixAutoUpdate = false; m.matrix.copy(M); m.userData.pos = new T.Vector3(c[0], c[1], c[2]); m.userData.name = e.n; window.S.add(m);
    }
  }, world.texts || []);
}
// extra props for staged shots (spec.extras: boxes/balls with optional glow)
if (spec.extras && spec.extras.length) {
  await page.evaluate(async (extras) => {
    const T = THREE;
    for (const e of extras) {
      const geo = e.shape === 'ball' ? new T.SphereGeometry(0.5, 32, 20) : (e.shape === 'cyl' ? new T.CylinderGeometry(0.5, 0.5, 1, 32) : (e.shape === 'ring' ? new T.TorusGeometry(0.4, e.tube || 0.1, 12, 24) : new T.BoxGeometry(1, 1, 1))); // (ring: reel 85, a chain's link)
      const o = { color: new T.Color(`rgb(${e.col[0]},${e.col[1]},${e.col[2]})`), roughness: e.rough ?? 0.75, metalness: 0 };
      if (e.emissive) { o.emissive = new T.Color(`rgb(${e.emissive[0]},${e.emissive[1]},${e.emissive[2]})`); o.emissiveIntensity = e.ei ?? 1.5; }
      let mat = new T.MeshStandardMaterial(o);
      if (e.face !== undefined) {
        // a Roblox face drawn on one side of the head (0..5 = +x,-x,+y,-y,+z,-z)
        const c = document.createElement('canvas'); c.width = c.height = 256;
        const g = c.getContext('2d');
        g.fillStyle = `rgb(${e.col[0]},${e.col[1]},${e.col[2]})`; g.fillRect(0, 0, 256, 256);
        g.fillStyle = '#111';
        for (const x of [88, 168]) { g.beginPath(); g.ellipse(x, 104, 13, 26, 0, 0, Math.PI * 2); g.fill(); }
        g.lineWidth = 13; g.lineCap = 'round'; g.strokeStyle = '#111';
        g.beginPath(); g.arc(128, 128, 62, 0.22 * Math.PI, 0.78 * Math.PI); g.stroke();
        const tex = new T.CanvasTexture(c); tex.colorSpace = T.SRGBColorSpace;
        const mats = [0, 1, 2, 3, 4, 5].map(i => i === e.face ? new T.MeshStandardMaterial(Object.assign({}, o, { map: tex, color: new T.Color(1, 1, 1) })) : mat);
        mat = mats;
      }
      if (e.text || e.imgData) {
        const tex = e.text ? window.textTex(e.text.t, e.s[0], e.s[1], e.text.col || [30, 26, 30], e.text.font, e.col) : await new T.TextureLoader().loadAsync(e.imgData);
        tex.colorSpace = T.SRGBColorSpace; tex.anisotropy = 8;
        mat = [0, 1, 2, 3, 4, 5].map(i => i === 5 ? new T.MeshStandardMaterial(Object.assign({}, o, { map: tex, color: new T.Color(1, 1, 1) }, e.emissive ? { emissiveMap: tex } : {})) : mat);
      }
      if (e.wrapData) {
        const base = await new T.TextureLoader().loadAsync(e.wrapData); base.colorSpace = T.SRGBColorSpace;
        mat = [0, 1, 2, 3, 4, 5].map(i => { const [w, h] = i < 2 ? [e.s[2], e.s[1]] : i < 4 ? [e.s[0], e.s[2]] : [e.s[0], e.s[1]]; const t = base.clone(); t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(w / e.wrapS[0], h / e.wrapS[1]); t.anisotropy = 8; t.needsUpdate = true;
          return new T.MeshStandardMaterial({ map: t, color: new T.Color(`rgb(${e.wrapCol || [235, 235, 235]})`), roughness: 0.7 }); });
      }
      const m = new T.Mesh(geo, mat);
      m.position.set(...e.pos); m.rotation.set(...(e.rot || [0, 0, 0]), 'YXZ'); m.scale.set(...e.s);
      window.S.add(m);
      (window.EXTRAS = window.EXTRAS || []).push(m);
    }
  }, spec.extras);
}
if (photos.length) {
  await page.evaluate(async (photos) => {
    const T = THREE; const loader = new T.TextureLoader();
    const tex = await Promise.all(photos.map(u => new Promise(r => loader.load(u, t => { t.colorSpace = T.SRGBColorSpace; r(t); }))));
    let i = 0;
    window.S.traverse(o => {
      if (o.isMesh && o.userData.name === 'PhotoImage' && o.userData.pos.x < -27 && i < tex.length) {
        o.material = new T.MeshStandardMaterial({ map: tex[i++], roughness: 0.7 });
      }
    });
  }, photos);
}

const from = +(fromArg ?? 0), to = +(toArg ?? Math.max(...spec.frames.map(x => x.f)));
let t0 = Date.now();
for (const fr of spec.frames) {
  if (fr.f < from || fr.f > to) continue;
  const crFrame = fr.creature ? cr.frames[String(fr.creatureF ?? fr.f)] : null;
  if (spec.fx && spec.fx.trace) console.log('shot', fr.shot);
  await page.evaluate(([fr, shotCfg, crFrame]) => {
    const T = THREE, scene = window.S;
    // per-shot light rig (built once per shot so shaders don't recompile every frame)
    if (window.SHOT !== fr.shot) {
      window.SHOT = fr.shot;
      window.FRESH = true; // (a new light rig: the first render after it came out dark, so it renders twice)
      for (const l of (window.RIG || [])) scene.remove(l);
      const rig = window.RIG = [];
      const add = (o) => { scene.add(o); rig.push(o); return o; };
      window.HEMI = add(new T.HemisphereLight(0x8fa4c8, 0x1a1612, 0.1));
      window.MOON = add(new T.DirectionalLight(0x9fb4d8, 0.05)); window.MOON.position.set(-60, 90, -80);
      window.BOLT = add(new T.DirectionalLight(0xc8d8ff, 0)); window.BOLT.position.set(30, 120, -160);
      window.FLASH = add(new T.SpotLight(0xfff2dc, 0, 110, 0.42, 0.55, 1.1)); add(window.FLASH.target);
      // (reel 39) a burst of light for a frame or two: an explosion (fr.burst: { pos, col, i, r })
      window.BURST = add(new T.PointLight(0xff9a3c, 0, 40, 1.4));
      const c = shotCfg.center;
      const ls = window.LIGHTS.map(l => ({ l, d: Math.hypot(l.p[0] - c[0], l.p[1] - c[1], l.p[2] - c[2]) }))
        .filter(x => x.d < (shotCfg.lampRadius || 50)).sort((a, b) => a.d - b.d).slice(0, shotCfg.maxLamps ?? 14);
      window.LAMPS = ls.map(({ l }) => { const pl = add(new T.PointLight(new T.Color(l.col[0], l.col[1], l.col[2]), 0, l.r * 1.6, 1.4)); pl.position.set(...l.p); pl.userData.b = l.b; return pl; });
      window.XL = (shotCfg.lights || []).map(e => { const pl = add(new T.PointLight(new T.Color(e.col), 0, e.r, e.decay ?? 1.4)); pl.position.set(...e.p); pl.userData.b = e.b; return pl; });
      const cpos = new T.Vector3(...c), r = shotCfg.radius || 1e9;
      scene.traverse(o => { if (o.isMesh && o.userData.pos) o.visible = o.userData.pos.distanceTo(cpos) < r && !(shotCfg.hide || []).some(h => typeof h === 'string' ? o.userData.name === h : ((!h.names || h.names.includes(o.userData.name)) && Math.hypot(o.userData.pos.x - h.near[0], o.userData.pos.z - h.near[1]) < h.r)); });
      // see-through parts for this shot (a shower curtain he's a shape behind): { names, near, r, opacity }
      scene.traverse(o => {
        if (!o.isMesh || !o.userData.pos) return;
        const tl = shotCfg.translucent;
        const hit = tl && (tl.names || []).includes(o.userData.name) && o.userData.pos.distanceTo(new T.Vector3(...tl.near)) < tl.r;
        if (hit) {
          if (!o.userData.mat0) { o.userData.mat0 = o.material; o.material = o.material.clone(); }
          o.material.transparent = true; o.material.opacity = tl.opacity; o.material.depthWrite = false;
        } else if (o.userData.mat0) { o.material = o.userData.mat0; o.userData.mat0 = null; }
      });
      // (reel 62) a second rig in the same shot (shotCfg.door2 / fr.door2: the bedroom door ajar and a wardrobe leaf opening)
      for (const o of (window.DOOR2 || [])) if (o.userData.m0) o.matrix.copy(o.userData.m0);
      window.DOOR2 = [];
      if (shotCfg.door2) {
        const dc2 = new T.Vector3(...shotCfg.door2.near);
        scene.traverse(o => { if (o.isMesh && o.userData.pos && (shotCfg.door2.names || []).includes(o.userData.name) && o.userData.pos.distanceTo(dc2) < shotCfg.door2.r) { o.userData.m0 = o.userData.m0 || o.matrix.clone(); window.DOOR2.push(o); } });
      }
      if (window.FX) {
        // what throws a shadow: everything solid but the lamps' own glass, shades and flames
        const NO = /^L(Foot|Post|Pane|Cap\d|Knob|Bail|Candle|Flame)$|Bulb|Globe|Bowl|Shade|Flame|Candle|Glow|Pane|Glass|Paint|Neon|Light|Fairy|Rug|LFlame|LPane|LCandle/;
        scene.traverse(o => {
          if (!o.isMesh || o.userData.shDone) return;
          o.userData.shDone = true;
          const m = Array.isArray(o.material) ? o.material[0] : o.material;
          o.receiveShadow = !(m.isMeshBasicMaterial);
          o.castShadow = !(m.transparent || m.isMeshBasicMaterial || NO.test(o.userData.name || '')) && (!m.emissive || m.emissiveIntensity * (m.emissive.r + m.emissive.g) < 0.2 || m.emissive.getHex() === 0);
        });
        const sh = (l, size) => { l.castShadow = true; l.shadow.mapSize.set(size, size); l.shadow.bias = -0.0015; l.shadow.normalBias = 0.05; l.shadow.camera.near = 0.25; l.shadow.radius = 3; };
        const nL = shotCfg.shadowLamps ?? window.FX.lamps ?? 3;
        window.LAMPS.slice(0, nL).forEach(l => { sh(l, 1024); l.shadow.camera.near = 1.0; /* (not its own fixture's) */ l.shadow.autoUpdate = false; l.shadow.needsUpdate = true; });
        (shotCfg.lights || []).forEach((e, i) => { if (e.sh) { sh(window.XL[i], 1024); window.XL[i].shadow.autoUpdate = !!e.dyn; window.XL[i].shadow.needsUpdate = true; } });
        sh(window.FLASH, 1024);
        window.LANTERN.castShadow = false;
        if (shotCfg.lantern !== false) { sh(window.LANTERN, 1024); window.LANTERN.shadow.camera.near = 0.75; /* (not its own frame's) */ }
        // the polished floor: a mirrored view, added over its texture, stronger at a low angle
        const mir = shotCfg.mirror;
        if (mir && !window.MIR) {
          window.MIR = { rt: new T.WebGLRenderTarget(Math.round(window.W * 0.6), Math.round(window.H * 0.6), { type: T.HalfFloatType, samples: 2 }), m: { value: new T.Matrix4() }, k: { value: 0.3 }, b: { value: 0.004 } };
          window.MIR.t = { value: window.MIR.rt.texture };
        }
        if (mir) {
          window.MIR.y = mir.y; window.MIR.k.value = mir.k ?? 0.35; window.MIR.b.value = mir.blur ?? 0.004;
          scene.traverse(o => {
            if (!o.isMesh || !o.userData.pos || o.userData.mirD || !(mir.names || ['HallFloor', 'Floor']).includes(o.userData.name)) return;
            o.userData.mirD = true;
            const patch = (m0) => {
              const m = m0.clone();
              m.onBeforeCompile = (sd) => {
                sd.uniforms.uRef = window.MIR.t; sd.uniforms.uRefM = window.MIR.m; sd.uniforms.uRefK = window.MIR.k; sd.uniforms.uRefB = window.MIR.b;
                sd.vertexShader = sd.vertexShader.replace('#include <common>', '#include <common>\nuniform mat4 uRefM; varying vec4 vRefP; varying vec3 vRefW;')
                  .replace('#include <project_vertex>', '#include <project_vertex>\nvec4 rw = modelMatrix * vec4(transformed, 1.0); vRefP = uRefM * rw; vRefW = rw.xyz;');
                sd.fragmentShader = sd.fragmentShader.replace('#include <common>', '#include <common>\nuniform sampler2D uRef; uniform float uRefK; uniform float uRefB; varying vec4 vRefP; varying vec3 vRefW;')
                  .replace('#include <opaque_fragment>', `#include <opaque_fragment>
                    if (vRefP.w > 0.0) {
                      vec2 ruv = vRefP.xy / vRefP.w; vec3 rc = vec3(0.0); float rn = 0.0;
                      for (int i = -3; i <= 3; i++) for (int j = -1; j <= 1; j++) { float w = 1.0 / (1.0 + float(i * i) * 0.35 + float(j * j)); rc += texture2D(uRef, clamp(ruv + vec2(float(j) * uRefB * 0.6, float(i) * uRefB), 0.0, 1.0)).rgb * w; rn += w; }
                      rc /= rn;
                      float fr = pow(1.0 - clamp(abs(normalize(cameraPosition - vRefW).y), 0.0, 1.0), 3.0);
                      gl_FragColor.rgb += min(rc, vec3(3.0)) * uRefK * (0.18 + 0.82 * fr);
                    }`);
              };
              return m;
            };
            o.material = Array.isArray(o.material) ? o.material.map((m, i) => i === 2 ? patch(m) : m) : patch(o.material);
          });
        } else if (window.MIR) window.MIR.k.value = 0;
      }
      window.DOOR = [];
      if (shotCfg.door) {
        const dc = new T.Vector3(...shotCfg.door.near);
        scene.traverse(o => { if (o.isMesh && o.userData.pos && (shotCfg.door.names || []).includes(o.userData.name) && o.userData.pos.distanceTo(dc) < shotCfg.door.r) { o.userData.m0 = o.userData.m0 || o.matrix.clone(); window.DOOR.push(o); } });
      }
    }
    const bg = new T.Color(fr.bg ?? 0x050505);
    scene.background = bg;
    scene.fog = fr.fog ? new T.Fog(bg, fr.fog[0], fr.fog[1]) : null;
    window.R.toneMappingExposure = fr.exposure ?? 1.0;
    window.HEMI.intensity = fr.ambient ?? 0.1;
    window.MOON.intensity = fr.moon ?? 0.05;
    window.BOLT.intensity = (fr.lightning || 0) * 6;
    window.HEMI.color.setHex(fr.lightning ? 0xb8c8ff : 0x8fa4c8);
    window.HEMI.intensity += (fr.lightning || 0) * 2.2;
    for (const l of window.LAMPS) l.intensity = (fr.lamps ?? 0) * l.userData.b * 22;
    // (reel 82) fr.xli: { index: factor }: the shot's lights one by one (a row of candles going out)
    window.XL.forEach((l, i) => { l.intensity = (fr.xl ?? 1) * ((fr.xli && fr.xli[i]) ?? 1) * l.userData.b; });
    const fl = fr.flash;
    if (fl && fl.i > 0) {
      window.FLASH.intensity = fl.i; window.FLASH.angle = fl.angle || 0.42;
      window.FLASH.position.set(...fl.pos); window.FLASH.target.position.set(...fl.target); window.FLASH.target.updateMatrixWorld();
    } else window.FLASH.intensity = 0;
    if (fr.burst && fr.burst.i > 0) {
      window.BURST.intensity = fr.burst.i; window.BURST.distance = fr.burst.r || 40;
      window.BURST.color.set(fr.burst.col || '#ff9a3c'); window.BURST.position.set(...fr.burst.pos);
    } else window.BURST.intensity = 0;
    if (window.DOOR && window.DOOR.length) {
      const h = shotCfg.door.hinge, a = fr.door || 0;
      const R = Array.isArray(shotCfg.door.axis) ? new T.Matrix4().makeRotationAxis(new T.Vector3(...shotCfg.door.axis).normalize(), a) : shotCfg.door.axis === 'x' ? new T.Matrix4().makeRotationX(a) : shotCfg.door.axis === 'z' ? new T.Matrix4().makeRotationZ(a) : new T.Matrix4().makeRotationY(a);
      const M = new T.Matrix4().makeTranslation(h[0], h[1] || 0, h[2]).multiply(R).multiply(new T.Matrix4().makeTranslation(-h[0], -(h[1] || 0), -h[2]));
      for (const o of window.DOOR) o.matrix.copy(M.clone().multiply(o.userData.m0));
    }
    if (window.DOOR2 && window.DOOR2.length) {
      const h = shotCfg.door2.hinge, a = fr.door2 || 0;
      const R = Array.isArray(shotCfg.door2.axis) ? new T.Matrix4().makeRotationAxis(new T.Vector3(...shotCfg.door2.axis).normalize(), a) : shotCfg.door2.axis === 'x' ? new T.Matrix4().makeRotationX(a) : shotCfg.door2.axis === 'z' ? new T.Matrix4().makeRotationZ(a) : new T.Matrix4().makeRotationY(a);
      const M = new T.Matrix4().makeTranslation(h[0], h[1] || 0, h[2]).multiply(R).multiply(new T.Matrix4().makeTranslation(-h[0], -(h[1] || 0), -h[2]));
      for (const o of window.DOOR2) o.matrix.copy(M.clone().multiply(o.userData.m0));
    }
    // extras taken away on this frame (fr.hideExtras: points; anything of an extra within 1 stud)
    for (const m of (window.EXTRAS || [])) m.visible = !(fr.hideExtras || []).some(p => Math.hypot(m.position.x - p[0], m.position.y - p[1] - 0.22, m.position.z - p[2]) < 1.0);
    // (reel 42) or by their index in spec.extras (fr.hideIdx), for props that sit close together
    if (fr.hideIdx) for (const j of fr.hideIdx) if (window.EXTRAS && window.EXTRAS[j]) window.EXTRAS[j].visible = false;
    // (reel 75) an extra moved on this frame (fr.extrasOver: { index: { pos, rot } }), e.g. a board swinging; it stays there after
    if (fr.extrasOver) for (const [j, e] of Object.entries(fr.extrasOver)) { const m = window.EXTRAS && window.EXTRAS[+j];
      if (m) { if (e.pos) m.position.set(...e.pos); if (e.rot) m.rotation.set(...e.rot, 'YXZ'); } }
    // avatars moved and posed per frame (fr.av: [{ i, pos, yaw, pose }]); with fr.av, the ones not listed hide
    if (fr.av && window.AV) {
      for (const g of window.AV) g.visible = false;
      for (const a of fr.av) {
        const g = window.AV[a.i]; if (!g) continue;
        g.visible = true; g.position.set(...a.pos); if (a.rot) g.rotation.set(...a.rot, 'YXZ'); else g.rotation.set(a.pitch || 0, a.yaw || 0, 0, 'XYZ');
        if (a.pose) window.poseAvatar(g, a.pose);
        if (a.face !== undefined && g.userData.setFace) g.userData.setFace(a.face);
      }
    } else if (window.AV) for (const g of window.AV) g.visible = true;
    // creature
    const SK = window.SKIN;
    if (SK) {
      // (the skinned creature: where he stands, then every bone's rest times its Transform)
      SK.outer.visible = !!crFrame && !crFrame.noSkin; // (noSkin: only the mask, skin_frames' "head")
      // (v114: the porcelain mask and hair on his head: the part meshes, placed per frame)
      window.CRG.visible = !!(crFrame && crFrame.parts);
      if (crFrame && crFrame.parts) crFrame.parts.forEach((c, i) => window.CR[i] && window.place(window.CR[i].mesh, c, window.CR[i].gi));
      if (crFrame) {
        const r = crFrame.root;
        SK.outer.position.set(r[0], r[1], r[2]); SK.outer.rotation.set(0, r[3], 0); SK.outer.scale.setScalar(SK.scale);
        for (const name in SK.tb) {
          const b = SK.tb[name], t = crFrame.tr[name];
          b.matrix.copy(b.userData.rest); if (t) b.matrix.multiply(SK.cf(t));
        }
        SK.outer.updateMatrixWorld(true);
        window.GLOW.position.set(...crFrame.glow); window.GLOW.intensity = fr.glow ?? 6;
        if (crFrame.lan) { window.LANTERN.position.set(...crFrame.lan); window.LANTERN.intensity = fr.lantern ?? 9; }
      } else { window.GLOW.intensity = 0; window.LANTERN.intensity = 0; }
    } else {
      window.CRG.visible = !!crFrame;
      if (crFrame) crFrame.forEach((c, i) => window.place(window.CR[i].mesh, c, window.CR[i].gi));
      if (crFrame && window.GLOW_I >= 0) { const g = crFrame[window.GLOW_I]; window.GLOW.position.set(g[0], g[1], g[2]); window.GLOW.intensity = fr.glow ?? 6; }
      else window.GLOW.intensity = 0;
    }
    // (reel 80) falling snow (fr.snow: { n, b }): flakes in a box round the camera, fixed in the world, never inside the house,
    // the garage or under the porch roof
    if (fr.snow && !window.SNOW) {
      const N = 5000, c = document.createElement('canvas'); c.width = c.height = 32;
      const g = c.getContext('2d'), gr = g.createRadialGradient(16, 16, 0, 16, 16, 16);
      gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.45, 'rgba(255,255,255,.85)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
      g.fillStyle = gr; g.fillRect(0, 0, 32, 32);
      const geo = new T.BufferGeometry(); geo.setAttribute('position', new T.Float32BufferAttribute(new Float32Array(N * 3), 3));
      const h = (n) => { const x = Math.sin(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
      window.SNOW = new T.Points(geo, new T.PointsMaterial({ map: new T.CanvasTexture(c), size: 0.17, transparent: true, depthWrite: false, color: 0xc4d0e8 }));
      window.SNOW.frustumCulled = false; window.SNOWR = Array.from({ length: N }, (_, i) => [h(i), h(i + 0.31), h(i + 0.67), 0.7 + 0.6 * h(i + 0.9)]);
      scene.add(window.SNOW);
    }
    if (window.SNOW) {
      window.SNOW.visible = !!fr.snow;
      if (fr.snow) {
        const B = [64, 34, 64], cp = fr.cam.pos, t = fr.f / 30, a = window.SNOW.geometry.attributes.position, n = Math.min(window.SNOWR.length, fr.snow.n || 3000);
        const wrap = (v, c, b) => c - b / 2 + ((((v - c + b / 2) % b) + b) % b);
        window.SNOWR.forEach((r, i) => {
          const x = wrap(r[0] * B[0] + 1.6 * t + 0.5 * Math.sin(t * 1.3 + i), cp[0], B[0]), y = wrap(r[1] * B[1] - 5.2 * r[3] * t, cp[1] + 4, B[1]), z = wrap(r[2] * B[2] + 0.4 * Math.sin(t + i * 2), cp[2], B[2]);
          const inside = (Math.abs(x) < 43 && Math.abs(z) < 31.4) || (x > 39 && x < 67.5 && z > -31.4 && z < 7.4 && y < 17) || (x > -6.4 && x < 10.4 && z > -39.4 && z < -30 && y < 13.5);
          a.setXYZ(i, x, (i >= n || inside || y < 0.5) ? -999 : y, z);
        });
        a.needsUpdate = true; window.SNOW.material.opacity = fr.snow.b ?? 0.8;
      }
    }
    const cam = new T.PerspectiveCamera(fr.cam.fov || 60, window.W / window.H, 0.05, 3000);
    cam.position.set(...fr.cam.pos); cam.lookAt(new T.Vector3(...fr.cam.look));
    if (fr.cam.roll) cam.rotateZ(fr.cam.roll);
    if (window.FX && shotCfg.mirror && window.MIR) {
      const y = window.MIR.y, rc = new T.PerspectiveCamera(cam.fov, cam.aspect, 0.05, 3000);
      const dir = new T.Vector3(); cam.getWorldDirection(dir);
      const up = new T.Vector3(0, 1, 0).applyQuaternion(cam.quaternion);
      rc.position.set(cam.position.x, 2 * y - cam.position.y, cam.position.z);
      rc.up.set(-up.x, up.y, -up.z); rc.up.set(up.x, -up.y, up.z).negate();
      rc.lookAt(rc.position.x + dir.x, rc.position.y - dir.y, rc.position.z + dir.z);
      rc.updateMatrixWorld(); rc.updateProjectionMatrix();
      window.MIR.m.value.set(0.5, 0, 0, 0.5, 0, 0.5, 0, 0.5, 0, 0, 0.5, 0.5, 0, 0, 0, 1).multiply(rc.projectionMatrix).multiply(rc.matrixWorldInverse);
      const k0 = window.MIR.k.value; window.MIR.k.value = 0;
      window.R.clippingPlanes = [new T.Plane(new T.Vector3(0, 1, 0), -y - 0.03)];
      window.R.setRenderTarget(window.MIR.rt); window.R.render(scene, rc); if (window.FRESH) window.R.render(scene, rc);
      window.R.setRenderTarget(null); window.R.clippingPlanes = []; window.MIR.k.value = k0;
    }
    window.R.render(scene, cam);
    if (window.FRESH) { window.FRESH = false; window.R.render(scene, cam); }
  }, [fr, spec.shots[fr.shot], crFrame]);
  const buf = await page.screenshot({ type: 'png', timeout: 0 }); // (no limit: a full-size frame can take over 30 s when several renders share the CPU)
  fs.writeFileSync(`${outDir}/${String(fr.f).padStart(4, '0')}.png`, buf);
  if (fr.f % 10 === 0) { console.log('frame', fr.f, ((Date.now() - t0) / 1000).toFixed(1) + 's'); }
}
await browser.close();

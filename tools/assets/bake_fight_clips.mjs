// Fits Meshy's library clips (made on one rig) onto every body in the game and
// writes one small file of clips per body: art/units/clips/<body>.glb.
//
//   node tools/assets/bake_fight_clips.mjs <clips dir> <source rig dir> [--raw]
//
// <clips dir> holds <action id>.glb, <source rig dir> the same rig's walking.glb,
// running.glb and idle.glb. The bodies share bone names but not bone directions,
// so the fit is measured: each body already has Meshy's own Walk, Run and Idle, and
// the turn between a bone in those and in the source's is the same in every clip.
// --raw writes the clips whole, for choosing the trims below.
import fs from 'fs';
import path from 'path';
import { Document, NodeIO } from '@gltf-transform/core';

const FPS = 20;
const BODIES = ['house_rifleman', 'house_officer', 'house_big_man', 'enemy_spear', 'enemy_rifle', 'enemy_rider', 'british_private'];
const CLIPS = JSON.parse(fs.readFileSync(new URL('./fight_clips.json', import.meta.url)));
const [clipDir, rigDir, rawFlag] = process.argv.slice(2);
const RAW = rawFlag === '--raw';
const UNITS = new URL('../../art/units/', import.meta.url).pathname.replace(/^\/([A-Z]:)/, '$1').replace(/%20/g, ' ');

const mul = (a, b) => [
  a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1],
  a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
  a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3],
  a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2]];
const inv = (q) => [-q[0], -q[1], -q[2], q[3]];
const dot = (a, b) => a.reduce((s, v, i) => s + v * b[i], 0);
const norm = (q) => { const l = Math.hypot(...q); return q.map((v) => v / l); };
const degrees = (a, b) => (2 * Math.acos(Math.min(1, Math.abs(dot(a, b)))) * 180) / Math.PI;
function mix(a, b, w) {               // nlerp: keys are 1/30 s apart
  const s = a.length === 4 && dot(a, b) < 0 ? -1 : 1;
  const r = a.map((v, i) => v * (1 - w) + b[i] * s * w);
  return a.length === 4 ? norm(r) : r;
}

const io = new NodeIO();
async function open(file) {
  const root = (await io.read(file)).getRoot();
  const joints = root.listSkins()[0].listJoints();
  const parent = new Map();
  for (const n of root.listNodes()) for (const c of n.listChildren()) parent.set(c.getName(), n.getName());
  const bones = joints.map((n) => ({ name: n.getName(), parent: parent.get(n.getName()), r: n.getRotation(), t: n.getTranslation() }));
  const anims = new Map(root.listAnimations().map((a) => [a.getName(), a]));
  return { root, bones, anims };
}
function reader(anim) {
  const ch = anim.listChannels().map((c) => {
    const s = c.getSampler();
    const n = s.getOutput().getElementSize();
    return { node: c.getTargetNode().getName(), path: c.getTargetPath(), T: s.getInput().getArray(), V: s.getOutput().getArray(), n };
  });
  const length = Math.max(...ch.map((c) => c.T[c.T.length - 1]));
  return { length, at(c, t) {
    let k = 0;
    while (k < c.T.length - 2 && c.T[k + 1] < t) k++;
    const w = Math.min(1, Math.max(0, (t - c.T[k]) / (c.T[k + 1] - c.T[k] || 1)));
    const get = (i) => Array.from(c.V.slice(i * c.n, i * c.n + c.n));
    return mix(get(k), get(Math.min(k + 1, c.T.length - 1)), w);
  }, ch };
}
// Every bone's rotation in the armature's space, and the hips' place.
function pose(model, rd, t) {
  const loc = new Map(model.bones.map((b) => [b.name, b.r]));
  let hips = model.bones[0].t;
  for (const c of rd.ch) {
    if (c.path === 'rotation' && loc.has(c.node)) loc.set(c.node, rd.at(c, t));
    if (c.path === 'translation' && c.node === 'Hips') hips = rd.at(c, t);
  }
  const g = new Map();
  for (const b of model.bones) g.set(b.name, g.has(b.parent) ? mul(g.get(b.parent), loc.get(b.name)) : loc.get(b.name));
  return { g, hips };
}
const ends = (n) => n === 'head_end' || n === 'headfront';

const rig = {};
for (const [name, file] of [['Walk', 'walking'], ['Run', 'running'], ['Idle', 'idle']]) rig[name] = await open(path.join(rigDir, file + '.glb'));
const sources = {};
for (const c of CLIPS) sources[c.action] ??= await open(path.join(clipDir, c.action + '.glb'));

for (const body of BODIES) {
  const b = await open(path.join(UNITS, body + '.glb'));
  // Measure the fit.
  const fit = new Map(); const seen = []; let shift = [0, 0, 0]; let hs = 0; let hb = 0; let n = 0;
  for (const name in rig) {
    const s = rig[name]; const sr = reader([...s.anims.values()][0]); const br = reader(b.anims.get(name));
    for (let t = 0; t < 0.6; t += 0.1) {
      const p = pose(s, sr, t); const q = pose(b, br, t);
      for (const [bone, g] of p.g) {
        if (ends(bone)) continue;
        const d = mul(inv(g), q.g.get(bone));
        const sum = fit.get(bone) ?? [0, 0, 0, 0];
        const sign = dot(sum, d) < 0 ? -1 : 1;
        fit.set(bone, sum.map((v, i) => v + d[i] * sign));
        seen.push([bone, d]);
      }
      hs += p.hips[1]; hb += q.hips[1]; n++;
      shift = shift.map((v, i) => v + q.hips[i] - p.hips[i]);
    }
  }
  for (const [k, v] of fit) fit.set(k, norm(v));
  shift = shift.map((v) => v / n);
  const worst = Math.max(...seen.map(([k, d]) => degrees(fit.get(k), d)));

  // Write the clips on a bare skeleton (one hidden triangle keeps it a skeleton on import).
  const doc = new Document(); const buf = doc.createBuffer();
  const nodes = new Map(b.bones.map((x) => [x.name, doc.createNode(x.name).setRotation(x.r).setTranslation(x.t)]));
  for (const x of b.bones) if (nodes.has(x.parent)) nodes.get(x.parent).addChild(nodes.get(x.name));
  const arm = doc.createNode('Armature').setScale([0.01, 0.01, 0.01]).addChild(nodes.get('Hips'));
  const acc = (type, a) => doc.createAccessor().setType(type).setArray(a).setBuffer(buf);
  const skin = doc.createSkin().setSkeleton(nodes.get('Hips'));
  const src = b.root.listSkins()[0];
  for (const j of src.listJoints()) skin.addJoint(nodes.get(j.getName()));
  skin.setInverseBindMatrices(acc('MAT4', src.getInverseBindMatrices().getArray().slice()));
  const prim = doc.createPrimitive().setAttribute('POSITION', acc('VEC3', new Float32Array([0, 0, 0, 0.001, 0, 0, 0, 0.001, 0])))
    .setAttribute('JOINTS_0', acc('VEC4', new Uint8Array(12))).setAttribute('WEIGHTS_0', acc('VEC4', new Float32Array([1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0])));
  const holder = doc.createNode('clips').setMesh(doc.createMesh('clips').addPrimitive(prim)).setSkin(skin);
  doc.createScene().addChild(arm.addChild(holder));

  for (const c of CLIPS) {
    const s = sources[c.action]; const rd = reader([...s.anims.values()][0]);
    const from = RAW ? 0 : c.from ?? 0; const to = RAW ? rd.length : Math.min(c.to ?? rd.length, rd.length);
    const speed = RAW ? 1 : c.speed ?? 1;
    const count = Math.max(2, Math.round(((to - from) / speed) * FPS) + 1);
    const T = new Float32Array(count); const H = new Float32Array(count * 3);
    const R = new Map(b.bones.filter((x) => !ends(x.name)).map((x) => [x.name, new Float32Array(count * 4)]));
    const first = pose(s, rd, from).hips; const last = pose(s, rd, to).hips;
    const travel = RAW ? 1 : c.travel ?? 0;
    for (let k = 0; k < count; k++) {
      const w = k / (count - 1); const p = pose(s, rd, from + (to - from) * w);
      T[k] = ((to - from) / speed) * w;
      const g = new Map();
      for (const x of b.bones) {
        if (ends(x.name)) continue;
        g.set(x.name, norm(mul(p.g.get(x.name), fit.get(x.name))));
        let l = g.has(x.parent) ? mul(inv(g.get(x.parent)), g.get(x.name)) : g.get(x.name);
        const a = R.get(x.name);
        if (k && dot(l, Array.from(a.slice(k * 4 - 4, k * 4))) < 0) l = l.map((v) => -v);
        a.set(l, k * 4);
      }
      // Hips: keep the sway, but only `travel` of the ground the clip covers.
      const y = (p.hips[1] * hb) / hs;
      for (const [i, axis] of [[0, 0], [2, 2]]) {
        const drift = first[axis] + (last[axis] - first[axis]) * (c.loop ? w : smooth(p.hips[axis], first[axis], last[axis]));
        H[k * 3 + i] = p.hips[axis] - (RAW ? 0 : first[axis]) - (1 - travel) * (drift - first[axis]) + shift[axis] * 1;
      }
      H[k * 3 + 1] = y;
    }
    if (body === BODIES[0]) {           // for the timings in scenes/unit_figure.gd
      const low = Math.min(...Array.from({ length: count }, (_, k) => H[k * 3 + 1]));
      const down = Array.from({ length: count }, (_, k) => k).find((k) => H[k * 3 + 1] < low + 6);
      const e = count * 3 - 3;
      console.log(`  ${c.name}: ${T[count - 1].toFixed(2)} s, hips lowest from ${T[down].toFixed(2)} s, travels ${((H[e] - H[0]) / 100).toFixed(2)} across, ${((H[e + 2] - H[2]) / 100).toFixed(2)} forward`);
    }
    const anim = doc.createAnimation(c.name); const inp = acc('SCALAR', T);
    const add = (node, p, type, a) => {
      const smp = doc.createAnimationSampler().setInput(inp).setOutput(acc(type, a)).setInterpolation('LINEAR');
      anim.addSampler(smp).addChannel(doc.createAnimationChannel().setTargetNode(nodes.get(node)).setTargetPath(p).setSampler(smp));
    };
    add('Hips', 'translation', 'VEC3', H);
    for (const [k, a] of R) add(k, 'rotation', 'VEC4', a);
  }
  fs.mkdirSync(path.join(UNITS, 'clips'), { recursive: true });
  const out = path.join(UNITS, 'clips', body + '.glb');
  await io.write(out, doc);
  console.log(`${body}: fit within ${worst.toFixed(1)} degrees, ${(fs.statSync(out).size / 1024).toFixed(0)} KB`);
}
// How far along its journey the clip is, so a stumble keeps its shape when shortened.
function smooth(v, a, z) { return Math.abs(z - a) < 1e-3 ? 0 : Math.min(1, Math.max(0, (v - a) / (z - a))); }

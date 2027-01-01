// Fits one body's fighting clips onto another body, when the library clips that
// bake_fight_clips.mjs starts from are not at hand.
//
//   node tools/assets/refit_clips.mjs <from body> <to body>     names in art/units
//   node tools/assets/refit_clips.mjs house_rifleman house_linen_headless
//
// Both bodies have Meshy's own Walk, Run and Idle, so the turn between a bone in the one
// and in the other can be measured there; it is the same in every clip. Writes
// art/units/clips/<to body>.glb, without "_headless".
import fs from 'fs';
import { NodeIO } from '@gltf-transform/core';

const [from, to] = process.argv.slice(2);
const UNITS = new URL('../../art/units/', import.meta.url).pathname.replace(/^\/([A-Z]:)/, '$1').replace(/%20/g, ' ');
const io = new NodeIO();
const mul = (a, b) => [
  a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1],
  a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
  a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3],
  a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2]];
const inv = (q) => [-q[0], -q[1], -q[2], q[3]];
const dot = (a, b) => a.reduce((s, v, i) => s + v * b[i], 0);
const norm = (q) => { const l = Math.hypot(...q); return q.map((v) => v / l); };
const ends = (n) => n === 'head_end' || n === 'headfront';

async function open(file) {
  const doc = await io.read(file); const root = doc.getRoot();
  const parent = new Map();
  for (const n of root.listNodes()) for (const c of n.listChildren()) parent.set(c.getName(), n.getName());
  const joints = root.listSkins()[0].listJoints();
  return { doc, root, joints, bones: joints.map((n) => ({ name: n.getName(), parent: parent.get(n.getName()), r: n.getRotation(), t: n.getTranslation() })),
    anims: new Map(root.listAnimations().map((a) => [a.getName(), a])) };
}
// Key k of every channel: bone rotations in the armature's space, and the hips' place.
function pose(m, anim, k) {
  const loc = new Map(m.bones.map((b) => [b.name, b.r])); let hips = m.bones[0].t;
  for (const c of anim.listChannels()) {
    const out = c.getSampler().getOutput(); const v = out.getElement(Math.min(k, out.getCount() - 1), []);
    const node = c.getTargetNode().getName();
    if (c.getTargetPath() === 'rotation' && loc.has(node)) loc.set(node, v);
    if (c.getTargetPath() === 'translation' && node === 'Hips') hips = v;
  }
  const g = new Map();
  for (const b of m.bones) g.set(b.name, g.has(b.parent) ? mul(g.get(b.parent), loc.get(b.name)) : loc.get(b.name));
  return { g, hips };
}

const a = await open(`${UNITS}${from}.glb`); const b = await open(`${UNITS}${to}.glb`);
const clips = await open(`${UNITS}clips/${from.replace('_headless', '')}.glb`);
const fit = new Map(); const seen = []; let shift = [0, 0, 0]; let ha = 0; let hb = 0; let n = 0;
for (const name of ['Walk', 'Run', 'Idle']) for (let k = 0; k < 18; k += 3) {
  const p = pose(a, a.anims.get(name), k); const q = pose(b, b.anims.get(name), k);
  for (const [bone, g] of p.g) {
    const d = mul(inv(g), q.g.get(bone)); const sum = fit.get(bone) ?? [0, 0, 0, 0]; const s = dot(sum, d) < 0 ? -1 : 1;
    fit.set(bone, sum.map((v, i) => v + d[i] * s)); seen.push([bone, d]);
  }
  ha += p.hips[1]; hb += q.hips[1]; n++; shift = shift.map((v, i) => v + q.hips[i] - p.hips[i]);
}
for (const [k, v] of fit) fit.set(k, norm(v));
shift = shift.map((v) => v / n);
const worst = Math.max(...seen.filter(([k]) => !ends(k)).map(([k, d]) => (2 * Math.acos(Math.min(1, Math.abs(dot(fit.get(k), d)))) * 360) / Math.PI / 2));

for (const anim of clips.anims.values()) {
  const count = Math.max(...anim.listChannels().map((c) => c.getSampler().getOutput().getCount()));
  const poses = Array.from({ length: count }, (_, k) => pose(clips, anim, k));
  for (const c of anim.listChannels()) {
    const out = c.getSampler().getOutput(); const bone = c.getTargetNode().getName();
    const up = b.bones.find((x) => x.name === bone).parent;
    let last = null;
    for (let k = 0; k < out.getCount(); k++) {
      const p = poses[k];
      if (c.getTargetPath() === 'translation') {
        out.setElement(k, [p.hips[0] + shift[0], (p.hips[1] * hb) / ha, p.hips[2] + shift[2]]);
        continue;
      }
      const g = (x) => mul(p.g.get(x), fit.get(x));
      let l = norm(p.g.has(up) ? mul(inv(g(up)), g(bone)) : g(bone));
      if (last && dot(l, last) < 0) l = l.map((v) => -v);
      out.setElement(k, l); last = l;
    }
  }
}
for (const j of clips.joints) {
  const t = b.joints.find((x) => x.getName() === j.getName());
  j.setRotation(t.getRotation()).setTranslation(t.getTranslation());
}
clips.root.listSkins()[0].getInverseBindMatrices().setArray(b.root.listSkins()[0].getInverseBindMatrices().getArray().slice());
const file = `${UNITS}clips/${to.replace('_headless', '')}.glb`;
await io.write(file, clips.doc);
console.log(`${to}: fit within ${worst.toFixed(1)} degrees, ${(fs.statSync(file).size / 1024).toFixed(0)} KB`);

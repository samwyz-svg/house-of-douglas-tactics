// Gives a weapon model its size and origin in the game: turns it, scales it to a
// length in metres and puts the point the hand holds at the origin.
// Usage: node place_model.mjs <in.glb> <out.glb> <scale> <grip x,y,z in the source> <3 rows of the turn, 9 numbers>
import { NodeIO } from '@gltf-transform/core';
const [inP, outP, scale, grip, turn] = process.argv.slice(2);
const s = Number(scale), g = grip.split(',').map(Number), r = turn.split(',').map(Number);
const io = new NodeIO();
const doc = await io.read(inP);
const t = [0, 1, 2].map((i) => -s * (r[i * 3] * g[0] + r[i * 3 + 1] * g[1] + r[i * 3 + 2] * g[2]));
const m = [];
for (let c = 0; c < 3; c++) m.push(s * r[c], s * r[3 + c], s * r[6 + c], 0);
const holder = doc.createNode('model').setMatrix([...m, ...t, 1]);
const scene = doc.getRoot().getDefaultScene() ?? doc.getRoot().listScenes()[0];
for (const n of scene.listChildren()) { scene.removeChild(n); holder.addChild(n); }
scene.addChild(holder);
doc.getRoot().setDefaultScene(scene);
await io.write(outP, doc);

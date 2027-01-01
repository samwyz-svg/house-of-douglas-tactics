// Makes a dog rigged in Meshy light enough for the game: fewer triangles, one small picture,
// thinned-out moves with plain names, and for the guard dog a tan village coat and wider ears
// (the source has the cropped ears of a fighting breed).
// Usage: node slim_dog.mjs in.glb out.glb triangles picture_px [tan]
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { weld, simplifyPrimitive, compactPrimitive, textureCompress, prune, resample } from '@gltf-transform/functions';
import { MeshoptSimplifier } from 'meshoptimizer';
import sharp from 'sharp';

const MOVES = { Running: 'run', Walking: 'walk', dog_run: 'run', dog_dog_over: 'idle', dog_walk: 'walk', dog_beifumo: 'sit', dog_yaoweiba: 'wag' };
const [, , src, dst, triangles, px, tan] = process.argv;
await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(src);
const root = doc.getRoot();
for (const m of root.listMaterials()) {
	m.setNormalTexture(null).setMetallicRoughnessTexture(null).setMetallicFactor(0).setRoughnessFactor(1);
	m.setEmissiveTexture(null).setEmissiveFactor([0, 0, 0]);
}
for (const a of root.listAnimations()) a.setName(MOVES[a.getName()] ?? a.getName());
await doc.transform(weld(), resample({ tolerance: 0.002 }));
const part = root.listMeshes()[0].listPrimitives()[0];
const pos = part.getAttribute('POSITION');
console.log('size', pos.getMin([]), pos.getMax([]));
if (tan) {
	// The ears are whatever stands over the top of the skull; widen each about its own middle.
	const top = pos.getMax([])[1], size = top - pos.getMin([])[1];
	const from = top - size * Number(tan);
	const ears = [[], []];
	for (let i = 0; i < pos.getCount(); i++) {
		const p = pos.getElement(i, []);
		if (p[1] > from) ears[p[0] > 0 ? 1 : 0].push([i, p]);
	}
	for (const ear of ears) {
		const mid = ear.reduce((s, [, p]) => s + p[0] / ear.length, 0);
		for (const [i, p] of ear) {
			const up = (p[1] - from) / (top - from);
			const wide = 1 + 0.9 * Math.sin(Math.PI * Math.min(1, up * 1.15));
			pos.setElement(i, [mid + (p[0] - mid) * wide, from + (p[1] - from) * 0.85, p[2]]);
		}
		console.log('ear points', ear.length, 'middle', mid);
	}
	const t = root.listMaterials()[0].getBaseColorTexture();
	const { data, info } = await sharp(t.getImage()).removeAlpha().raw().toBuffer({ resolveWithObject: true });
	for (let i = 0; i < data.length; i += info.channels) {
		const l = (data[i] + data[i + 1] + data[i + 2]) / 3;
		const k = Math.min(1, Math.max(0, (l - 70) / 70));          // nose, eyes and mouth keep their own colour
		const coat = [l * 0.80, l * 0.59, l * 0.38];
		for (let c = 0; c < 3; c++) data[i + c] = data[i + c] * (1 - k) + coat[c] * k;
	}
	t.setImage(await sharp(data, { raw: info }).jpeg({ quality: 92 }).toBuffer()).setMimeType('image/jpeg');
}
simplifyPrimitive(part, { simplifier: MeshoptSimplifier, ratio: Number(triangles) / (part.getIndices().getCount() / 3), error: 0.02 });
compactPrimitive(part);
await doc.transform(textureCompress({ encoder: sharp, targetFormat: 'jpeg', quality: 85, resize: [Number(px), Number(px)] }), prune());
await io.write(dst, doc);
console.log(dst, part.getIndices().getCount() / 3, 'triangles', root.listAnimations().map((a) => a.getName()));

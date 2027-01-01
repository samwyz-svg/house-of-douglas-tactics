// Slims a downloaded model for the game: fewer triangles, a smaller picture, no normal or
// roughness maps. Only the first part is thinned; parts added by hand are left alone.
// Usage: node slim_model.mjs in.glb out.glb triangles picture_px   (needs @gltf-transform/*, meshoptimizer, sharp)
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { weld, simplifyPrimitive, compactPrimitive, textureCompress, prune } from '@gltf-transform/functions';
import { MeshoptSimplifier } from 'meshoptimizer';
import sharp from 'sharp';

const [, , src, dst, triangles, px] = process.argv;
await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(src);
for (const m of doc.getRoot().listMaterials()) {
	m.setNormalTexture(null).setMetallicRoughnessTexture(null).setMetallicFactor(0).setRoughnessFactor(1);
}
await doc.transform(weld());
const part = doc.getRoot().listMeshes()[0].listPrimitives()[0];
const ratio = Number(triangles) / (part.getIndices().getCount() / 3);
simplifyPrimitive(part, { simplifier: MeshoptSimplifier, ratio, error: 0.03 });
compactPrimitive(part);
await doc.transform(textureCompress({ encoder: sharp, targetFormat: 'jpeg', quality: 85, resize: [Number(px), Number(px)] }), prune());
await io.write(dst, doc);
console.log(dst, doc.getRoot().listMeshes()[0].listPrimitives().map((p) => p.getIndices().getCount() / 3), 'triangles');

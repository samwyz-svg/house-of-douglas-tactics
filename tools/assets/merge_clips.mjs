// Merge Meshy's separate idle / walking / running GLBs into one file with clips Idle, Walk, Run.
// Usage: node merge_clips.mjs <running.glb> <walking.glb> <idle.glb> <out.glb>
import { NodeIO } from '@gltf-transform/core';
const [runP, walkP, idleP, outP] = process.argv.slice(2);
const io = new NodeIO();
const doc = await io.read(runP);
const root = doc.getRoot();
const byName = new Map(root.listNodes().map((n) => [n.getName(), n]));
root.listAnimations().forEach((a) => a.setName('Run'));
for (const [p, name] of [[walkP, 'Walk'], [idleP, 'Idle']]) {
  const src = await io.read(p);
  for (const a of src.getRoot().listAnimations()) {
    const anim = doc.createAnimation(name);
    const buf = root.listBuffers()[0];
    for (const ch of a.listChannels()) {
      const target = byName.get(ch.getTargetNode().getName());
      if (!target) continue;
      const s = ch.getSampler();
      const inp = doc.createAccessor().setType('SCALAR').setArray(s.getInput().getArray().slice()).setBuffer(buf);
      const out = doc.createAccessor().setType(s.getOutput().getType()).setArray(s.getOutput().getArray().slice()).setBuffer(buf);
      const smp = doc.createAnimationSampler().setInput(inp).setOutput(out).setInterpolation(s.getInterpolation());
      anim.addSampler(smp).addChannel(doc.createAnimationChannel().setTargetNode(target).setTargetPath(ch.getTargetPath()).setSampler(smp));
    }
  }
}
await io.write(outP, doc);

import type { Hex } from "./hex";
export { distance } from "./hex";
export const fromKey = (k: string): Hex => { const [q, r] = k.split(",").map(Number); return { q: q!, r: r! }; };

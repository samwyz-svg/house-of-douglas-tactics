import { attack, cls, endTurn, move, reachable, targetsFor, terrainAt, visibleTo } from "./game";
import { distance, fromKey } from "./hexutil";
import { Rng } from "./rng";
import type { GameState, Unit } from "./types";

/** Simple, aggressive Ansar AI: charge the nearest/weakest target, preferring non-square units. */
export function runAI(s: GameState, rng: Rng): void {
  for (const u of s.units.filter(x => x.side === s.active && x.hp > 0)) {
    if (s.outcome !== "ongoing") return;
    const foes = s.units.filter(o => o.hp > 0 && o.side !== u.side && visibleTo(s, o, u.side));
    if (!foes.length) continue;
    const score = (o: Unit) => distance(u.pos, o.pos) + (o.square ? 3 : 0) + o.hp * 0.2 - (o.isCommander ? 2 : 0);
    const goal = [...foes].sort((a, b) => score(a) - score(b))[0]!;

    // move to the reachable hex minimising distance to goal (small preference for good ground)
    const options = [...reachable(s, u).keys()].map(fromKey);
    let best = u.pos, bestScore = distance(u.pos, goal.pos);
    for (const h of options) {
      const sc = distance(h, goal.pos) - (terrainAt(s, h).defense - 1);
      if (sc < bestScore) { bestScore = sc; best = h; }
    }
    if (best !== u.pos) move(s, u, best);

    const targets = targetsFor(s, u);
    if (targets.length && !u.acted) {
      const t = [...targets].sort((a, b) => a.hp - b.hp)[0]!;
      attack(s, u, t, rng);
    }
  }
  endTurn(s);
}
export { cls };

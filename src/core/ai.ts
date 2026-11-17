import { attack, cls, endTurn, foeOf, move, reachable, reinforcements, targetsFor, terrainAt, toggleSquare } from "./game";
import { distance } from "./hex";
import { Rng } from "./rng";
import type { GameState, Unit } from "./types";

const fromKey = (k: string) => { const [q, r] = k.split(",").map(Number); return { q: q!, r: r! }; };

/** Runs the AI units of the active side. Unaware enemies hold; allied Crown troops hold ground and fire (squaring when threatened). */
export function runAI(s: GameState, rng: Rng): void {
  for (const u of s.units.filter(x => x.side === s.active && x.controller === "ai" && x.hp > 0)) {
    if (s.outcome !== "ongoing") return;
    if (u.side === "mahdist" && !u.alert) continue;
    const foes = s.units.filter(o => o.hp > 0 && o.side === foeOf(u.side));
    if (!foes.length) continue;
    const score = (o: Unit) => distance(u.pos, o.pos) + (o.square ? 3 : 0) + o.hp * 0.2 - (o.isCommander ? 2 : 0);
    const goal = [...foes].sort((a, b) => score(a) - score(b))[0]!;

    if (u.side === "crown") { // allies: hold position
      if (cls(u).canSquare && !u.square && distance(u.pos, goal.pos) <= 8) { toggleSquare(u); continue; }
      const t = targetsFor(s, u);
      if (t.length && !u.acted) attack(s, u, [...t].sort((a, b) => a.hp - b.hp)[0]!, rng);
      continue;
    }

    const options = [...reachable(s, u).keys()].map(fromKey);
    let best = u.pos, bestScore = distance(u.pos, goal.pos);
    for (const h of options) {
      const sc = distance(h, goal.pos) - (terrainAt(s, h).defense - 1);
      if (sc < bestScore) { bestScore = sc; best = h; }
    }
    if (best !== u.pos) move(s, u, best, rng);
    if (u.hp <= 0) continue;
    const targets = targetsFor(s, u);
    if (targets.length && !u.acted) attack(s, u, [...targets].sort((a, b) => a.hp - b.hp)[0]!, rng);
  }
}

/** The player has finished: Crown allies act, then the Ansar, then play returns to the player. */
export function endPlayerTurn(s: GameState, rng: Rng): void {
  if (s.outcome !== "ongoing") return;
  runAI(s, rng);
  endTurn(s);
  if (s.outcome !== "ongoing") return;
  reinforcements(s, rng);
  runAI(s, rng);
  endTurn(s);
}

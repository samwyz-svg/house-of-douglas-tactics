import { CLASSES, TERRAIN } from "./data";
import { distance, eq, key, neighbors, type Hex } from "./hex";
import { Rng } from "./rng";
import type { GameState, Scenario, Side, TerrainDef, Unit, UnitClass } from "./types";

export const cls = (u: Unit): UnitClass => {
  const c = CLASSES[u.classId];
  if (!c) throw new Error(`unknown class ${u.classId}`);
  return c;
};

/** Classes unlocked in the slice, standing in for the future tech tree (LMG and SPATS are the earliest techs). */
export const DEFAULT_UNLOCKS = ["lmg", "spats"];

export function createGame(scenario: Scenario, seed = 1, unlocked: string[] = DEFAULT_UNLOCKS): GameState {
  const placements = [...scenario.units, ...(scenario.optional ?? []).filter(o => unlocked.includes(o.classId))];
  const units: Unit[] = placements.map(s => {
    const c = CLASSES[s.classId]!;
    return {
      id: s.id, classId: s.classId, name: s.name, side: s.side, pos: { ...s.pos },
      hp: s.hp ?? 10, ammo: c.ammo, ammo2: c.ammo2 ?? 0, suppression: 0, entrench: 0, square: false, jammed: false,
      moved: 0, acted: false, isCommander: s.isCommander,
    };
  });
  return { scenario, units, turn: 1, active: "crown", outcome: "ongoing", log: [scenario.briefing], seed, unlocked };
}

export const inBounds = (s: GameState, h: Hex) => {
  if (h.r < 0 || h.r >= s.scenario.height) return false;
  const c = h.q + Math.floor(h.r / 2);
  return c >= 0 && c < s.scenario.width;
};
export const terrainAt = (s: GameState, h: Hex): TerrainDef => {
  const id = s.scenario.terrain[h.r]?.[h.q + Math.floor(h.r / 2)];
  return TERRAIN[id ?? "sand"];
};
export const unitAt = (s: GameState, h: Hex) => s.units.find(u => u.hp > 0 && eq(u.pos, h));
const foeOf = (side: Side): Side => (side === "crown" ? "mahdist" : "crown");

/** Hexes a unit can reach this turn, mapped to remaining move points. Entering an enemy-adjacent hex ends movement. */
export function reachable(s: GameState, u: Unit): Map<string, number> {
  const c = cls(u);
  const out = new Map<string, number>();
  if (u.square || u.acted) return out;
  const budget = c.move - u.moved;
  const best = new Map<string, number>([[key(u.pos), budget]]);
  const frontier: { h: Hex; left: number }[] = [{ h: u.pos, left: budget }];
  while (frontier.length) {
    frontier.sort((a, b) => b.left - a.left);
    const { h, left } = frontier.shift()!;
    if (left < (best.get(key(h)) ?? -1)) continue;
    if (!eq(h, u.pos) && adjacentEnemy(s, h, u.side)) continue; // ZOC: must stop
    for (const n of neighbors(h)) {
      if (!inBounds(s, n) || unitAt(s, n)) continue;
      const cost = terrainAt(s, n).moveCost[c.mobility];
      const dh = terrainAt(s, n).height - terrainAt(s, h).height;
      if (dh > 1 && c.mobility !== "foot") continue; // FFT-style: steep climbs bar guns & mounts
      const rem = left - cost;
      if (rem < 0 || rem <= (best.get(key(n)) ?? -1)) continue;
      best.set(key(n), rem);
      out.set(key(n), rem);
      frontier.push({ h: n, left: rem });
    }
  }
  return out;
}

const adjacentEnemy = (s: GameState, h: Hex, side: Side) =>
  neighbors(h).some(n => { const o = unitAt(s, n); return o && o.side !== side; });

export function move(s: GameState, u: Unit, to: Hex): boolean {
  const r = reachable(s, u);
  const left = r.get(key(to));
  if (left === undefined) return false;
  u.moved = cls(u).move - left;
  // leaving a square / digging in resets
  u.entrench = 0;
  u.pos = { ...to };
  return true;
}

export function toggleSquare(u: Unit): boolean {
  if (!cls(u).canSquare || u.acted) return false;
  u.square = !u.square;
  u.acted = true;
  return true;
}

/** Surviving crew of a team weapon: both while strength > 5, one after that. */
export const crewOf = (u: Unit): number => {
  const n = cls(u).crew ?? 1;
  return n > 1 && u.hp <= 5 ? n - 1 : n;
};

/** A silent shooter (air rifle) is unseen by the enemy unless an enemy stands next to it. */
export function visibleTo(s: GameState, u: Unit, side: Side): boolean {
  if (u.side === side || !cls(u).silent) return true;
  return neighbors(u.pos).some(n => { const o = unitAt(s, n); return !!o && o.side === side; });
}

export interface Weapon { attack: number; slot: "ammo" | "ammo2" }

/** Which weapon (if any) a unit can fire at distance d. Primary first; the secondary extends reach. */
export function weaponFor(u: Unit, d: number): Weapon | null {
  const c = cls(u);
  if (u.hp <= 0 || u.jammed || (c.setup && u.moved > 0)) return null;
  const pb = d === 1 && c.pointBlank;
  const prim = c.range > 1 || pb;
  if (prim && d <= (u.square ? Math.min(2, c.range) : c.range) && u.ammo > 0)
    return { attack: c.rangedAttack, slot: "ammo" };
  if (c.range2 && c.attack2 && d <= c.range2 && u.ammo2 > 0 && !u.square)
    return { attack: c.attack2, slot: "ammo2" };
  return null;
}

export function targetsFor(s: GameState, u: Unit): Unit[] {
  if (u.acted || u.hp <= 0) return [];
  return s.units.filter(o => o.hp > 0 && o.side !== u.side && visibleTo(s, o, u.side)).filter(o => {
    const d = distance(u.pos, o.pos);
    return d === 1 || (d > 1 && weaponFor(u, d) !== null);
  });
}

const effAttack = (u: Unit, base: number) => {
  const c = cls(u);
  let a = base;
  a *= 1 - 0.15 * u.suppression;
  a *= 0.4 + 0.06 * u.hp; // strength steps: 10 hp = 100%
  if (crewOf(u) < (c.crew ?? 1)) a *= 0.6; // a lone crewman serves the gun slowly
  return a;
};
const rangedPower = (u: Unit, w: Weapon) =>
  effAttack(u, w.attack) * (u.moved > 0 && cls(u).firePenaltyMoved ? cls(u).firePenaltyMoved! : 1);

function effDefense(s: GameState, u: Unit, ranged: boolean, from: Hex): number {
  const c = cls(u);
  const t = terrainAt(s, u.pos);
  let d = c.defense * t.defense * (1 + 0.15 * u.entrench);
  const att = terrainAt(s, from);
  d *= 1 + 0.12 * Math.max(-2, Math.min(2, t.height - att.height)); // high ground
  if (u.square) d *= ranged ? 1.2 : 1.6;
  return d;
}

function damage(power: number, defense: number, rng: Rng): number {
  const raw = 8 * (power / (power + defense)) * (0.7 + 0.6 * rng.next());
  return Math.max(0, Math.round(raw));
}

function hit(s: GameState, u: Unit, dmg: number, silent = false) {
  u.hp = Math.max(0, u.hp - dmg);
  if (!silent) u.suppression = Math.min(3, u.suppression + (dmg >= 2 ? 1 : 0));
}

export function attack(s: GameState, att: Unit, def: Unit, rng: Rng): string {
  const d = distance(att.pos, def.pos);
  const ac = cls(att), dc = cls(def);
  const ranged = d > 1;
  const lines: string[] = [];

  if (ranged) {
    const w = weaponFor(att, d);
    if (!w) { const m = `${att.name} cannot fire.`; s.log.push(m); return m; }
    if (ac.jamChance && rng.next() < ac.jamChance) {
      att.jammed = true; att.acted = true;
      const m = `${att.name} jams!`;
      s.log.push(m); return m;
    }
    att[w.slot]--;
    const defn = effDefense(s, def, true, att.pos);
    const dmg = damage(rangedPower(att, w), defn, rng);
    hit(s, def, dmg, !!ac.silent);
    lines.push(`${att.name} ${ac.silent ? "fires silently on" : "fires on"} ${def.name}: -${dmg}`);
    if (ac.splash && dmg > 0) {
      const next = neighbors(def.pos).map(h => unitAt(s, h)).find(o => o && o.side === def.side && o !== def);
      if (next) {
        const sd = Math.round(dmg * ac.splash);
        hit(s, next, sd);
        if (sd > 0) lines.push(`Canister spreads to ${next.name}: -${sd}`);
        if (next.hp <= 0) lines.push(`${next.name} is destroyed!`);
      }
    }
  } else {
    // Defensive volley before the shock lands (the Martini-Henry's whole job).
    const vw = att.moved >= 1 ? weaponFor(def, 1) ?? (dc.range > 1 ? weaponFor(def, 2) : null) : null;
    if (vw) {
      def[vw.slot]--;
      const vol = damage(rangedPower(def, vw) * (dc.volley ?? 0.8), effDefense(s, att, true, def.pos), rng);
      hit(s, att, vol, !!dc.silent);
      lines.push(`${def.name} volley into ${att.name}: -${vol}`);
    }
    if (att.hp > 0) {
      const chg = ac.charge && att.moved >= 2 ? ac.charge * (def.square ? 0.8 : 1) : 1;
      // Point-blank weapons (SPATS, SMG) fire instead of striking, when they have ammo.
      const pb = ac.pointBlank ? weaponFor(att, 1) : null;
      if (pb) att[pb.slot]--;
      const power = pb ? rangedPower(att, pb) : effAttack(att, ac.meleeAttack) * chg;
      const dmg = damage(power, effDefense(s, def, false, att.pos), rng);
      hit(s, def, dmg);
      lines.push(`${att.name} ${pb ? "fires point-blank at" : "strikes"} ${def.name}: -${dmg}`);
      if (def.hp > 0) {
        const back = damage(effAttack(def, dc.meleeAttack) * (def.square ? 1.2 : 1), effDefense(s, att, false, def.pos), rng);
        hit(s, att, back);
        lines.push(`${def.name} counters: -${back}`);
      }
    }
  }
  att.acted = true;
  for (const u of [att, def]) if (u.hp <= 0) lines.push(`${u.name} is destroyed!`);
  s.log.push(...lines);
  checkOutcome(s);
  return lines.join(" ");
}

export function endTurn(s: GameState): void {
  const next = foeOf(s.active);
  if (s.active === "mahdist") s.turn++;
  for (const u of s.units) {
    if (u.side !== s.active) continue;
    // units that did not move dig in; everyone recovers one suppression level
    if (u.moved === 0 && !u.acted) u.entrench = Math.min(2, u.entrench + 1);
  }
  s.active = next;
  for (const u of s.units) {
    if (u.side !== next) continue;
    u.moved = 0; u.acted = false;
    u.suppression = Math.max(0, u.suppression - 1);
    u.jammed = false; // cleared by the crew between turns (historically, rather optimistic)
  }
  checkOutcome(s);
}

export function checkOutcome(s: GameState): void {
  if (s.outcome !== "ongoing") return;
  const crown = s.units.filter(u => u.side === "crown" && u.hp > 0);
  const foe = s.units.filter(u => u.side === "mahdist" && u.hp > 0);
  const cmd = s.units.find(u => u.isCommander);
  if (!cmd || cmd.hp <= 0 || crown.length === 0) { s.outcome = "defeat"; s.log.push("The column is lost."); return; }
  const held = s.scenario.objectives.wells.some(w =>
    crown.some(u => eq(u.pos, w) && cls(u).mobility !== "mounted"));
  if (foe.length === 0 || held) { s.outcome = "victory"; s.log.push("The wells are secured."); return; }
  if (s.turn > s.scenario.objectives.turnLimit) { s.outcome = "defeat"; s.log.push("Water has run out."); }
}

export { foeOf };

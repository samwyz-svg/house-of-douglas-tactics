import { CLASSES, TERRAIN } from "./data";
import { distance, eq, key, neighbors, type Hex } from "./hex";
import { Rng } from "./rng";
import type { GameState, Scenario, Side, TerrainDef, Unit, UnitClass } from "./types";

export const cls = (u: Unit): UnitClass => {
  const c = CLASSES[u.classId];
  if (!c) throw new Error(`unknown class ${u.classId}`);
  return c;
};

export function createGame(scenario: Scenario, seed = 1): GameState {
  const units: Unit[] = scenario.units.map(s => {
    const c = CLASSES[s.classId]!;
    return {
      id: s.id, classId: s.classId, name: s.name, side: s.side, pos: { ...s.pos },
      hp: s.hp ?? 10, ammo: c.ammo, suppression: 0, entrench: 0, square: false, jammed: false,
      moved: 0, acted: false, isCommander: s.isCommander,
    };
  });
  return { scenario, units, turn: 1, active: "crown", outcome: "ongoing", log: [scenario.briefing], seed };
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

export function targetsFor(s: GameState, u: Unit): Unit[] {
  if (u.acted || u.hp <= 0) return [];
  const c = cls(u);
  const reach = u.square ? Math.min(2, c.range) : c.range;
  const canShoot = c.range > 1 && u.ammo > 0 && !u.jammed;
  return s.units.filter(o => o.hp > 0 && o.side !== u.side).filter(o => {
    const d = distance(u.pos, o.pos);
    return d === 1 || (canShoot && d <= reach);
  });
}

const effAttack = (u: Unit, ranged: boolean) => {
  const c = cls(u);
  let a = ranged ? c.rangedAttack : c.meleeAttack;
  a *= 1 - 0.15 * u.suppression;
  a *= 0.4 + 0.06 * u.hp; // strength steps: 10 hp = 100%
  return a;
};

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

function hit(s: GameState, u: Unit, dmg: number) {
  u.hp = Math.max(0, u.hp - dmg);
  u.suppression = Math.min(3, u.suppression + (dmg >= 2 ? 1 : 0));
}

export function attack(s: GameState, att: Unit, def: Unit, rng: Rng): string {
  const d = distance(att.pos, def.pos);
  const ac = cls(att), dc = cls(def);
  const ranged = d > 1;
  const lines: string[] = [];

  if (ranged) {
    if (ac.jamChance && rng.next() < ac.jamChance) {
      att.jammed = true; att.acted = true;
      const m = `${att.name} jams!`;
      s.log.push(m); return m;
    }
    att.ammo--;
    const dmg = damage(effAttack(att, true), effDefense(s, def, true, att.pos), rng);
    hit(s, def, dmg);
    lines.push(`${att.name} fires on ${def.name}: -${dmg}`);
  } else {
    // Defensive volley before the shock lands (the Martini-Henry's whole job).
    if (dc.range > 1 && def.ammo > 0 && !def.jammed && att.moved >= 1) {
      def.ammo--;
      const vol = damage(effAttack(def, true) * 0.8, effDefense(s, att, true, def.pos), rng);
      hit(s, att, vol);
      lines.push(`${def.name} volley into ${att.name}: -${vol}`);
    }
    if (att.hp > 0) {
      const chg = ac.charge && att.moved >= 2 ? ac.charge * (def.square ? 0.8 : 1) : 1;
      const dmg = damage(effAttack(att, false) * chg, effDefense(s, def, false, att.pos), rng);
      hit(s, def, dmg);
      lines.push(`${att.name} strikes ${def.name}: -${dmg}`);
      if (def.hp > 0) {
        const back = damage(effAttack(def, false) * (def.square ? 1.2 : 1), effDefense(s, att, false, def.pos), rng);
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

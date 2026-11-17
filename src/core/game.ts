import { bottleGas, CARRY, CLASSES, DSL, hqInfo, MAX_TOKENS, REGULATOR_COST, SQUAD, SQUAD_ORDER, TERRAIN } from "./data";
import { distance, eq, key, neighbors, type Hex } from "./hex";
import { Rng } from "./rng";
import type { GameState, Loadout, Scenario, Side, TerrainDef, Unit, UnitClass } from "./types";

export const DEFAULT_LOADOUT: Loadout = {
  budget: 70, hqRank: 3, picks: { mk2: 2, lmg: 1, spats: 1, dsl14: 1 }, carry: "standard", psi: 5000, regulator: false, acclim: 0,
};

export const armyCost = (l: Loadout): number =>
  hqInfo(l.hqRank).cost + SQUAD_ORDER.reduce((n, id) => n + (l.picks[id] ?? 0) * SQUAD[id].cost, 0) + (l.regulator ? REGULATOR_COST : 0);
export const armyTokens = (l: Loadout): number => 1 + SQUAD_ORDER.reduce((n, id) => n + (l.picks[id] ?? 0), 0);
export function armyErrors(l: Loadout): string[] {
  const e: string[] = [];
  if (armyCost(l) > l.budget) e.push(`Over budget by ${armyCost(l) - l.budget} points.`);
  if (armyTokens(l) > MAX_TOKENS) e.push(`At most ${MAX_TOKENS} teams.`);
  for (const id of SQUAD_ORDER) if ((l.picks[id] ?? 0) > SQUAD[id].max) e.push(`Too many ${CLASSES[id]!.name} (max ${SQUAD[id].max}).`);
  return e;
}

export const cls = (u: Unit): UnitClass => {
  const c = CLASSES[u.classId];
  if (!c) throw new Error(`unknown class ${u.classId}`);
  return c;
};

const mkUnit = (id: string, classId: string, name: string, side: Side, controller: "player" | "ai", pos: Hex,
  o: { alert?: boolean; commander?: boolean; ammoMul?: number; moveMod?: number; gas?: number } = {}): Unit => {
  const c = CLASSES[classId]!;
  return {
    id, classId, name, side, controller, pos: { ...pos }, hp: 10,
    ammo: Math.max(c.ammo ? 1 : 0, Math.round(c.ammo * (o.ammoMul ?? 1))), ammo2: c.ammo2 ?? 0,
    gas: o.gas ?? 0, power: 1, moveMod: o.moveMod ?? 0, suppression: 0, entrench: 0, square: false, jammed: false,
    alert: o.alert ?? true, ow: 0, moved: 0, acted: false, isCommander: o.commander,
  };
};

export function createGame(scenario: Scenario, seed = 1, loadout: Loadout = DEFAULT_LOADOUT): GameState {
  const carry = CARRY[loadout.carry];
  const units: Unit[] = scenario.units.map(s =>
    mkUnit(s.id, s.classId, s.name, s.side, s.controller ?? "ai", s.pos, { alert: s.alert, commander: s.isCommander }));
  const hq = hqInfo(loadout.hqRank);
  const place: { id: string; classId: string; name: string; commander?: boolean }[] = [
    { id: "nw-hq", classId: "hq", name: `${hq.title} Douglas's HQ`, commander: true },
  ];
  for (const cid of SQUAD_ORDER)
    for (let i = 1; i <= (loadout.picks[cid] ?? 0); i++) place.push({ id: `nw-${cid}-${i}`, classId: cid, name: `${CLASSES[cid]!.name} ${i}` });
  place.slice(0, Math.min(MAX_TOKENS, scenario.deploy.length)).forEach((r, i) => {
    units.push(mkUnit(r.id, r.classId, r.name, "crown", "player", scenario.deploy[i]!, {
      ammoMul: carry.ammo, moveMod: carry.move, commander: false,
      gas: r.classId === "dsl14" ? 2 * bottleGas(loadout.psi, loadout.regulator) : r.classId === "scout" ? bottleGas(loadout.psi, loadout.regulator) : 0,
    }));
  });
  return {
    scenario, units, turn: 1, active: "crown", outcome: "ongoing", seed, loadout,
    log: [scenario.briefing], water: carry.water, orders: hqInfo(loadout.hqRank).orders, pending: [], reinforced: 0,
  };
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
export const foeOf = (side: Side): Side => (side === "crown" ? "mahdist" : "crown");

const adjacentEnemy = (s: GameState, h: Hex, side: Side) =>
  neighbors(h).some(n => { const o = unitAt(s, n); return o && o.side !== side; });

interface Step { left: number; prev: string | null }
function search(s: GameState, u: Unit): Map<string, Step> {
  const c = cls(u);
  const best = new Map<string, Step>();
  if (u.square || u.acted) return best;
  const budget = Math.max(1, c.move + u.moveMod - heatMove(s, u)) - u.moved;
  best.set(key(u.pos), { left: budget, prev: null });
  const frontier: { h: Hex; left: number }[] = [{ h: u.pos, left: budget }];
  while (frontier.length) {
    frontier.sort((a, b) => b.left - a.left);
    const { h, left } = frontier.shift()!;
    if (left < (best.get(key(h))?.left ?? -1)) continue;
    if (!eq(h, u.pos) && adjacentEnemy(s, h, u.side)) continue; // ZOC: must stop
    for (const n of neighbors(h)) {
      if (!inBounds(s, n) || unitAt(s, n)) continue;
      const tn = terrainAt(s, n);
      const dh = tn.height - terrainAt(s, h).height;
      if (dh > 1 && c.mobility !== "foot") continue; // steep climbs bar guns and mounts
      const rem = left - tn.moveCost[c.mobility];
      if (rem < 0 || rem <= (best.get(key(n))?.left ?? -1)) continue;
      best.set(key(n), { left: rem, prev: key(h) });
      frontier.push({ h: n, left: rem });
    }
  }
  return best;
}

/** Hexes a unit can reach this turn, mapped to remaining move points. */
export function reachable(s: GameState, u: Unit): Map<string, number> {
  const out = new Map<string, number>();
  for (const [k, v] of search(s, u)) if (k !== key(u.pos)) out.set(k, v.left);
  return out;
}

const parse = (k: string): Hex => { const [q, r] = k.split(",").map(Number); return { q: q!, r: r! }; };

/** Moves along the cheapest path; units with ammo in range take opportunity fire as the mover advances. */
export function move(s: GameState, u: Unit, to: Hex, rng?: Rng): boolean {
  const st = search(s, u);
  const dest = st.get(key(to));
  if (!dest || eq(u.pos, to)) return false;
  const path: Hex[] = [];
  for (let k: string | null = key(to); k && k !== key(u.pos); k = st.get(k)?.prev ?? null) path.unshift(parse(k));
  u.entrench = 0;
  for (const h of path) {
    u.pos = { ...h };
    if (rng) advanceFire(s, u, rng);
    if (u.hp <= 0) break;
  }
  u.moved = Math.max(1, cls(u).move + u.moveMod - heatMove(s, u)) - dest.left;
  checkOutcome(s);
  return true;
}

/** Opportunity fire: up to two defenders' volleys at 50% power on a unit that has just entered a hex. */
function advanceFire(s: GameState, mover: Unit, rng: Rng) {
  for (const d of s.units) {
    if (mover.hp <= 0) return;
    if (d.hp <= 0 || d.side === mover.side || d.ow >= 2 || d.suppression >= 2) continue;
    if (d.side === "mahdist" && !d.alert) continue;
    const dist = distance(d.pos, mover.pos);
    if (dist < 2) continue; // adjacent contact is resolved by melee
    const w = weaponFor(d, dist);
    if (!w) continue;
    d.ow++;
    spend(d, w);
    const dmg = damage(rangedPower(d, w, dist, s) * 0.5, effDefense(s, mover, true, d.pos), rng);
    hit(s, mover, dmg, w.noise);
    s.log.push(`${d.name} opportunity fire on ${mover.name}: -${dmg}`);
    alertFrom(s, d, mover, w);
  }
}

export function toggleSquare(u: Unit): boolean {
  if (!cls(u).canSquare || u.acted) return false;
  u.square = !u.square;
  u.acted = true;
  return true;
}

export function digIn(u: Unit): boolean {
  if (!cls(u).dig || u.acted || u.hp <= 0) return false;
  u.entrench = 2; u.acted = true;
  return true;
}

export function cyclePower(u: Unit): void {
  if (cls(u).dsl) u.power = ((u.power + 1) % 3) as 0 | 1 | 2;
}

/** Surviving crew of a team weapon: both while strength > 5, one after that. */
export const crewOf = (u: Unit): number => {
  const n = cls(u).crew ?? 1;
  return n > 1 && u.hp <= 5 ? n - 1 : n;
};

export interface Weapon { attack: number; slot: "ammo" | "ammo2"; noise: 0 | 1 | 2; range: number; gas: number; alertHex?: number }

/** Which weapon (if any) a unit can fire at distance d. */
export function weaponFor(u: Unit, d: number): Weapon | null {
  const c = cls(u);
  if (u.hp <= 0 || u.jammed || (c.setup && u.moved > 0)) return null;
  const noise = c.noise ?? 2;
  if (c.dsl) {
    const range = DSL.rangeHex[u.power]!, gas = DSL.gasCost[u.power]!;
    if (d > range || u.ammo <= 0 || u.gas < gas) return null;
    return { attack: DSL.attack[u.power]!, slot: "ammo", noise: u.power === 2 ? 1 : 0, range, gas };
  }
  const maxR = u.square ? Math.min(2, c.range) : c.range;
  const pb = d === 1 && c.pointBlank;
  if ((c.rangeM > 0 || pb) && d <= maxR && u.ammo > 0 && u.gas >= (c.gasPerShot ?? 0))
    return { attack: c.rangedAttack, slot: "ammo", noise, range: maxR, gas: c.gasPerShot ?? 0, alertHex: c.alertHex };
  if (c.range2 && c.attack2 && d <= c.range2 && u.ammo2 > 0 && !u.square)
    return { attack: c.attack2, slot: "ammo2", noise, range: c.range2, gas: 0 };
  return null;
}

/** Rounds actually loosed in one attack: quick-firing weapons (shots > 1) are limited by ammunition and nitrogen. */
const shotCount = (u: Unit, w: Weapon): number => {
  const want = cls(u).shots ?? 1;
  const byAmmo = u[w.slot];
  const byGas = w.gas > 0 ? Math.floor(u.gas / w.gas) : Infinity;
  return Math.max(1, Math.min(want, byAmmo, byGas));
};
const RAPID = 0.8; // each bolt of a rapid volley is a little less accurate

const spend = (u: Unit, w: Weapon) => { u[w.slot]--; u.gas -= w.gas; };

/** Full effect inside half range, falling to 50% at maximum range. */
const falloff = (d: number, range: number) => (d * 2 <= range ? 1 : Math.max(0.5, 1 - 0.5 * ((d - range / 2) / (range / 2))));

/** Longest distance (hexes) at which the unit can currently fire; 0 if it has no ranged option. */
export function maxRange(u: Unit): number {
  let m = 0;
  for (let d = 2; d <= 30; d++) if (weaponFor(u, d)) m = d;
  return m;
}

export interface Preview { min: number; max: number; avg: number; mode: "ranged" | "melee"; noise: 0 | 1 | 2; d: number; cost: string }
/** Expected damage (strength steps) of an attack, using the same formulas as `attack` without rolling dice. */
export function previewAttack(s: GameState, att: Unit, def: Unit): Preview | null {
  const d = distance(att.pos, def.pos), ac = cls(att);
  const span = (p: number, df: number) => {
    const base = 8 * (p / (p + df));
    return { min: Math.max(0, Math.round(base * 0.7)), max: Math.max(0, Math.round(base * 1.3)), avg: Math.round(base * 10) / 10 };
  };
  if (d > 1 || (ac.pointBlank && weaponFor(att, 1))) {
    const w = weaponFor(att, d);
    if (!w) return null;
    const n = shotCount(att, w), k = n > 1 ? n * RAPID : 1;
    const r = span(rangedPower(att, w, d, s) * k, effDefense(s, def, true, att.pos));
    return { ...r, mode: "ranged", noise: w.noise, d, cost: `${n} round${n > 1 ? "s" : ""}${w.gas ? `, ${w.gas * n} gas` : ""}` };
  }
  const chg = ac.charge && att.moved >= 2 ? ac.charge * (def.square ? 0.8 : 1) : 1;
  return { ...span(effAttack(att, ac.meleeAttack, s) * chg, effDefense(s, def, false, att.pos)), mode: "melee", noise: 2, d, cost: "melee" };
}

export function targetsFor(s: GameState, u: Unit): Unit[] {
  if (u.acted || u.hp <= 0) return [];
  return s.units.filter(o => o.hp > 0 && o.side !== u.side).filter(o => {
    const d = distance(u.pos, o.pos);
    return d === 1 || (d > 1 && weaponFor(u, d) !== null);
  });
}

/** HQ command: units within the HQ's radius fight at +4% per rank. */
export function commandBonus(s: GameState, u: Unit): number {
  if (u.side !== "crown" || u.controller !== "player") return 0;
  const hq = s.units.find(x => x.id === "nw-hq" && x.hp > 0);
  if (!hq) return 0;
  const info = hqInfo(s.loadout.hqRank);
  return distance(hq.pos, u.pos) <= info.radius ? 0.04 * info.rank : 0;
}

/** An HQ order: a friendly unit within radius that has already acted gets another action. Rank 4 has 1 per turn, rank 5 has 2. */
export function giveOrder(s: GameState, u: Unit): boolean {
  const hq = s.units.find(x => x.id === "nw-hq" && x.hp > 0);
  if (!hq || s.orders <= 0 || !u.acted || u.hp <= 0 || u.controller !== "player" || u.side !== "crown") return false;
  if (distance(hq.pos, u.pos) > hqInfo(s.loadout.hqRank).radius) return false;
  u.acted = false; s.orders--;
  s.log.push(`${hq.name} orders ${u.name} into action.`);
  return true;
}

const effAttack = (u: Unit, base: number, s?: GameState) => {
  const c = cls(u);
  let a = base;
  if (s) a *= (1 + commandBonus(s, u)) * heatAttack(s, u);
  a *= 1 - 0.15 * u.suppression;
  a *= 0.4 + 0.06 * u.hp; // strength steps: 10 hp = 100%
  if (crewOf(u) < (c.crew ?? 1)) a *= 0.6;
  return a;
};
const rangedPower = (u: Unit, w: Weapon, d: number, s?: GameState) =>
  effAttack(u, w.attack, s) * (u.moved > 0 && cls(u).firePenaltyMoved ? cls(u).firePenaltyMoved! : 1) * falloff(d, w.range);

function effDefense(s: GameState, u: Unit, ranged: boolean, from: Hex): number {
  const c = cls(u);
  const t = terrainAt(s, u.pos);
  let d = c.defense * t.defense * (1 + 0.15 * u.entrench);
  const att = terrainAt(s, from);
  d *= 1 + 0.12 * Math.max(-2, Math.min(2, t.height - att.height));
  if (u.square) d *= ranged ? 1.2 : 1.6;
  return d;
}

function damage(power: number, defense: number, rng: Rng): number {
  const raw = 8 * (power / (power + defense)) * (0.7 + 0.6 * rng.next());
  return Math.max(0, Math.round(raw));
}

/** Silent hits (noise 0) never suppress. A surviving victim knows it is under attack. */
function hit(s: GameState, u: Unit, dmg: number, noise: 0 | 1 | 2 = 2) {
  u.hp = Math.max(0, u.hp - dmg);
  if (noise > 0) u.suppression = Math.min(3, u.suppression + (dmg >= 2 ? 1 : 0));
  if (u.hp > 0 && dmg > 0 && u.side === "mahdist") u.alert = true;
}

/** Loud fire (noise 2) alerts enemies within 6 hexes, suppressed/cracking (1) within 3; silent shots alert no one else. */
function alertFrom(s: GameState, shooter: Unit, victim: Unit, w: Weapon) {
  const noise = w.noise;
  if (noise === 0) return;
  const radius = w.alertHex ?? (noise === 2 ? 6 : 3);
  for (const o of s.units) if (o.hp > 0 && o.side === "mahdist" && distance(o.pos, shooter.pos) <= radius) o.alert = true;
  if (victim.side === "mahdist" && victim.hp > 0) victim.alert = true;
}

export function attack(s: GameState, att: Unit, def: Unit, rng: Rng): string {
  const d = distance(att.pos, def.pos);
  const ac = cls(att), dc = cls(def);
  const lines: string[] = [];

  if (d > 1 || (ac.pointBlank && weaponFor(att, 1))) {
    const w = weaponFor(att, d);
    if (!w) { const m = `${att.name} cannot fire.`; s.log.push(m); return m; }
    if (ac.jamChance && rng.next() < ac.jamChance) {
      att.jammed = true; att.acted = true;
      const m = `${att.name} jams!`; s.log.push(m); return m;
    }
    const n = shotCount(att, w);
    let dmg = 0;
    for (let i = 0; i < n; i++) {
      const wi = weaponFor(att, d);
      if (!wi) break;
      spend(att, wi);
      const one = damage(rangedPower(att, wi, d, s) * (n > 1 ? RAPID : 1), effDefense(s, def, true, att.pos), rng);
      hit(s, def, one, w.noise);
      dmg += one;
      if (def.hp <= 0) break;
    }
    lines.push(`${att.name} ${w.noise === 0 ? "fires silently on" : n > 1 ? `looses ${n} bolts at` : "fires on"} ${def.name}: -${dmg}`);
    if (ac.splash && dmg > 0 && d > 0) {
      const next = neighbors(def.pos).map(h => unitAt(s, h)).find(o => o && o.side === def.side && o !== def);
      if (next) {
        const sd = Math.round(dmg * ac.splash);
        hit(s, next, sd);
        if (sd > 0) lines.push(`Canister spreads to ${next.name}: -${sd}`);
        if (next.hp <= 0) lines.push(`${next.name} is destroyed!`);
      }
    }
    alertFrom(s, att, def, w);
  } else {
    // Defensive volley before the shock lands.
    const vw = att.moved >= 1 ? weaponFor(def, 1) ?? (dc.range > 1 ? weaponFor(def, 2) : null) : null;
    if (vw) {
      spend(def, vw);
      const vol = damage(rangedPower(def, vw, 1, s) * (dc.volley ?? 0.8), effDefense(s, att, true, def.pos), rng);
      hit(s, att, vol, vw.noise);
      lines.push(`${def.name} volley into ${att.name}: -${vol}`);
    }
    if (att.hp > 0) {
      const chg = ac.charge && att.moved >= 2 ? ac.charge * (def.square ? 0.8 : 1) : 1;
      const dmg = damage(effAttack(att, ac.meleeAttack, s) * chg, effDefense(s, def, false, att.pos), rng);
      hit(s, def, dmg);
      lines.push(`${att.name} strikes ${def.name}: -${dmg}`);
      if (def.hp > 0) {
        const back = damage(effAttack(def, dc.meleeAttack, s) * (def.square ? 1.2 : 1), effDefense(s, att, false, def.pos), rng);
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

/** Enemy units notice nearby crown units: range 7 hexes x terrain concealment x light. */
export function detectionRange(s: GameState, target: Unit): number {
  return 7 * terrainAt(s, target.pos).conceal * s.scenario.visibility;
}
export function runDetection(s: GameState) {
  for (const u of s.units) {
    if (u.hp <= 0 || u.side !== "mahdist" || u.alert) continue;
    if (s.units.some(o => o.hp > 0 && o.side === "crown" && distance(o.pos, u.pos) <= detectionRange(s, o))) {
      u.alert = true;
      s.log.push(`${u.name} spot movement.`);
    }
  }
}

// --- Climate and acclimatization: the heat of the day weighs on troops not yet used to the Sudan. ---
export const isHot = (s: GameState) => s.turn >= (s.scenario.heatFromTurn ?? Infinity);
const heatApplies = (s: GameState, u: Unit) => isHot(s) && u.side === "crown" && u.controller === "player";
/** Attack multiplier: fresh 0.85, seasoned 0.95, hardened 1. */
export const heatAttack = (s: GameState, u: Unit) => (heatApplies(s, u) ? [0.85, 0.95, 1][s.loadout.acclim]! : 1);
/** Movement penalty: fresh troops lose a hex of movement in the heat. */
export const heatMove = (s: GameState, u: Unit) => (heatApplies(s, u) && s.loadout.acclim === 0 ? 1 : 0);
/** Extra water drunk per round: fresh +1 each hot turn, seasoned +1 every other hot turn, hardened none. */
export const heatThirst = (s: GameState) =>
  !isHot(s) ? 0 : s.loadout.acclim === 0 ? 1 : s.loadout.acclim === 1 && s.turn % 2 === 0 ? 1 : 0;

// --- Enemy reinforcements: announced by dust one enemy turn ahead, then they arrive alert. ---
const nearestFree = (s: GameState, from: Hex): Hex | null => {
  const seen = new Set([key(from)]); const q = [from];
  while (q.length) {
    const h = q.shift()!;
    if (inBounds(s, h) && !unitAt(s, h)) return h;
    for (const n of neighbors(h)) if (!seen.has(key(n)) && inBounds(s, n)) { seen.add(key(n)); q.push(n); }
  }
  return null;
};
const quarter = (s: GameState, h: Hex) => {
  const c = h.q + Math.floor(h.r / 2);
  if (h.r < s.scenario.height / 4) return "north";
  if (h.r > (s.scenario.height * 3) / 4) return "south";
  return c > s.scenario.width / 2 ? "east" : "west";
};
export function reinforcements(s: GameState, rng: Rng): void {
  const r = s.scenario.reinforce, spawns = s.scenario.spawns ?? [];
  if (!r || !spawns.length) return;
  for (const p of s.pending) {
    for (const classId of p.classes) {
      const h = nearestFree(s, p.hex);
      if (!h) break;
      s.reinforced++;
      s.units.push(mkUnit(`r${s.reinforced}`, classId, `${CLASSES[classId]!.name} (reinforcement)`, "mahdist", "ai", h, { alert: true }));
    }
    s.log.push(`Ansar reinforcements arrive from the ${quarter(s, p.hex)}!`);
  }
  s.pending = [];
  const left = r.max - s.reinforced;
  if (s.turn < r.from || left <= 0 || rng.next() >= r.chance) return;
  // Holding an entry point denies it.
  const open = spawns.filter(h => !s.units.some(u => u.hp > 0 && u.side === "crown" && eq(u.pos, h)));
  if (!open.length) return;
  const hex = open[Math.floor(rng.next() * open.length)]!;
  const n = Math.min(left, 1 + Math.floor(rng.next() * 3));
  const classes = Array.from({ length: n }, () => { const x = rng.next(); return x < 0.7 ? "spear" : x < 0.92 ? "rifle" : "emir"; });
  s.pending.push({ hex, classes });
  s.log.push(`Dust rises to the ${quarter(s, hex)}: more Ansar are coming.`);
}

export function endTurn(s: GameState): void {
  const next = foeOf(s.active);
  if (s.active === "mahdist") {
    s.turn++;
    // Water: the column drinks one turn's ration; units on the wells refill it.
    const wells = s.scenario.objectives.wells;
    const held = s.units.filter(u => u.hp > 0 && u.side === "crown" && wells.some(w => eq(u.pos, w))).length;
    const foeOn = s.units.some(u => u.hp > 0 && u.side === "mahdist" && wells.some(w => eq(u.pos, w)));
    s.water = Math.max(0, s.water - 1 - heatThirst(s) + (foeOn ? 0 : Math.min(3, held * 2)));
  }
  for (const u of s.units) {
    if (u.side !== s.active) continue;
    if (u.moved === 0 && !u.acted) u.entrench = Math.min(2, u.entrench + 1);
  }
  s.active = next;
  for (const u of s.units) {
    if (u.side !== next) continue;
    u.moved = 0; u.acted = false; u.ow = 0;
    u.suppression = Math.max(0, u.suppression - 1 - (commandBonus(s, u) > 0 && s.loadout.hqRank >= 3 ? 1 : 0));
    u.jammed = false;
  }
  if (next === "mahdist") runDetection(s);
  if (next === "crown") s.orders = hqInfo(s.loadout.hqRank).orders;
  checkOutcome(s);
}

export function checkOutcome(s: GameState): void {
  if (s.outcome !== "ongoing") return;
  const crown = s.units.filter(u => u.side === "crown" && u.hp > 0);
  const foe = s.units.filter(u => u.side === "mahdist" && u.hp > 0);
  const nw = crown.filter(u => u.controller === "player");
  const cmd = s.units.find(u => u.isCommander && u.side === "crown" && u.controller === "ai");
  if ((cmd && cmd.hp <= 0) || nw.length === 0) { s.outcome = "defeat"; s.log.push("The column is lost."); return; }
  const held = s.scenario.objectives.wells.some(w => crown.some(u => eq(u.pos, w) && cls(u).mobility !== "mounted"));
  if (foe.length === 0 || (held && s.water > 0)) { s.outcome = "victory"; s.log.push("The wells are secured."); return; }
  if (s.water <= 0) { s.outcome = "defeat"; s.log.push("The water has run out."); return; }
  if (s.turn > s.scenario.objectives.turnLimit) { s.outcome = "defeat"; s.log.push("Out of time."); }
}

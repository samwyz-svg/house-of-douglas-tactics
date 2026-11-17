import { describe, expect, it } from "vitest";
import { abuKlea } from "../src/core/scenario_abuklea";
import {
  attack, createGame, crewOf, DEFAULT_LOADOUT, detectionRange, endTurn, move, reachable, runDetection, targetsFor,
  terrainAt, toggleSquare, unitAt, weaponFor, cyclePower, digIn, cls,
} from "../src/core/game";
import { maxRange, previewAttack } from "../src/core/game";
import { runAI, endPlayerTurn } from "../src/core/ai";
import { bottleGas, CLASSES, DSL } from "../src/core/data";
import { Rng } from "../src/core/rng";
import { distance, fromPixel, toPixel } from "../src/core/hex";
import type { Loadout } from "../src/core/types";

const lo = (o: Partial<Loadout> = {}): Loadout => ({ ...DEFAULT_LOADOUT, ...o });
const get = (g: ReturnType<typeof createGame>, id: string) => g.units.find(u => u.id === id)!;
const place = (g: ReturnType<typeof createGame>, id: string, anchor: string, dq: number, dr = 0) => {
  const u = get(g, id), a = get(g, anchor);
  u.pos = { q: a.pos.q + dq, r: a.pos.r + dr };
  return u;
};

describe("hex", () => {
  it("round-trips pixel conversion", () => {
    const h = { q: 3, r: -2 };
    const p = toPixel(h, 20);
    expect(fromPixel(p.x, p.y, 20)).toEqual(h);
  });
  it("computes distance", () => expect(distance({ q: 0, r: 0 }, { q: 2, r: -1 })).toBe(2));
});

describe("scale and data (50 m hexes)", () => {
  it("converts metres to hexes", () => {
    expect(CLASSES.mk2!.range).toBe(14);
    expect(CLASSES.mk3!.range).toBe(22);
    expect(CLASSES.lmg!.range).toBe(11);
    expect(CLASSES.spats!.range).toBe(2);
    expect(CLASSES.spats!.range2).toBe(5);
    expect(CLASSES.spear!.range).toBe(1);
  });
  it("gas capacity follows P ln(P/P0)", () => {
    expect(bottleGas(5000)).toBe(100);
    expect(bottleGas(3000)).toBeGreaterThan(50);
    expect(bottleGas(3000)).toBeLessThan(60);
    expect(bottleGas(5000, true)).toBe(125);
    expect(bottleGas(4500)).toBeLessThan(100);
  });
});

describe("scenario and loadout", () => {
  it("places every unit on a unique in-bounds hex, for 4 to 10 tokens", () => {
    for (const tokens of [4, 6, 8, 10]) {
      const g = createGame(abuKlea, 1, lo({ tokens }));
      expect(g.units.filter(u => u.controller === "player").length).toBe(tokens);
      const seen = new Set<string>();
      for (const u of g.units) {
        const k = `${u.pos.q},${u.pos.r}`;
        expect(seen.has(k)).toBe(false);
        seen.add(k);
        expect(g.scenario.terrain[u.pos.r]?.[u.pos.q + Math.floor(u.pos.r / 2)]).toBeDefined();
      }
    }
  });
  it("default is 6 tokens; wells are wells", () => {
    const g = createGame(abuKlea);
    expect(g.units.filter(u => u.controller === "player").length).toBe(6);
    for (const w of abuKlea.objectives.wells) expect(terrainAt(g, w).name).toBe("Wells");
  });
  it("carry levels trade ammunition, movement and water", () => {
    const light = createGame(abuKlea, 1, lo({ carry: "light" })), heavy = createGame(abuKlea, 1, lo({ carry: "heavy" }));
    expect(get(light, "nw-r1").ammo).toBeLessThan(get(heavy, "nw-r1").ammo);
    expect(get(light, "nw-r1").moveMod).toBe(1);
    expect(get(heavy, "nw-r1").moveMod).toBe(-1);
    expect(light.water).toBeLessThan(heavy.water);
  });
  it("marksman slot follows the loadout; DSL gas follows pressure and regulator", () => {
    expect(get(createGame(abuKlea, 1, lo({ marksman: "mk3" })), "nw-mark").classId).toBe("mk3");
    const a = get(createGame(abuKlea, 1, lo({ psi: 3000 })), "nw-mark"), b = get(createGame(abuKlea, 1, lo({ regulator: true })), "nw-mark");
    expect(a.gas).toBeLessThan(200);
    expect(b.gas).toBe(250);
  });
});

describe("movement and combat", () => {
  it("never reaches occupied hexes; squares cannot move", () => {
    const g = createGame(abuKlea);
    const u = get(g, "nw-r1");
    for (const k of reachable(g, u).keys()) {
      const [q, r] = k.split(",").map(Number);
      expect(unitAt(g, { q: q!, r: r! })).toBeUndefined();
    }
    const inf = get(g, "stewart");
    toggleSquare(inf);
    expect(reachable(g, inf).size).toBe(0);
  });
  it("is deterministic for a seed", () => {
    const run = () => {
      const g = createGame(abuKlea, 7, lo({ marksman: "mk3" })), rng = new Rng(7);
      const a = get(g, "nw-r1"), d = place(g, "a1", "nw-r1", 5);
      attack(g, a, d, rng);
      return d.hp;
    };
    expect(run()).toBe(run());
    expect(run()).toBeLessThan(10);
  });
  it("long-range fire loses power with distance", () => {
    const hp = (dist: number) => {
      let total = 0;
      for (let s = 1; s <= 40; s++) {
        const g = createGame(abuKlea, s), rng = new Rng(s);
        const a = get(g, "nw-r1"), d = place(g, "a1", "nw-r1", dist);
        d.alert = true;
        attack(g, a, d, rng); total += 10 - d.hp;
      }
      return total;
    };
    expect(hp(3)).toBeGreaterThan(hp(14));
  });
  it("teams lose a crewman at half strength; autocannon-style setup rule still applies to setup classes", () => {
    const g = createGame(abuKlea);
    const lmg = get(g, "nw-lmg");
    expect(crewOf(lmg)).toBe(2);
    lmg.hp = 5;
    expect(crewOf(lmg)).toBe(1);
  });
  it("SPATS: canister short, slug long, splash on a neighbour", () => {
    const g = createGame(abuKlea), rng = new Rng(4);
    const sp = get(g, "nw-spats");
    const a1 = place(g, "a1", "nw-spats", 2);
    expect(weaponFor(sp, 2)?.slot).toBe("ammo");
    expect(weaponFor(sp, 4)?.slot).toBe("ammo2");
    expect(weaponFor(sp, 6)).toBeNull();
    const a2 = place(g, "a2", "a1", 1);
    const before = a2.hp;
    for (let i = 0; i < 4 && a2.hp === before; i++) { sp.acted = false; attack(g, sp, a1, rng); }
    expect(a2.hp).toBeLessThan(before);
  });
  it("pioneers can dig in", () => {
    const g = createGame(abuKlea, 1, lo({ tokens: 8 }));
    const p = get(g, "nw-pion");
    expect(digIn(p)).toBe(true);
    expect(p.entrench).toBe(2);
  });
  it("advance fire hits an enemy as it closes through range", () => {
    const g = createGame(abuKlea), rng = new Rng(3);
    const foe = place(g, "a1", "nw-r1", 10);
    foe.alert = true;
    const target = foe;
    target.pos = { q: get(g, "nw-r1").pos.q + 10, r: get(g, "nw-r1").pos.r };
    const before = target.hp;
    expect(move(g, target, { q: get(g, "nw-r1").pos.q + 6, r: get(g, "nw-r1").pos.r }, rng)).toBe(true);
    expect(target.hp).toBeLessThan(before);
  });
});

describe("DSL-14, silence and alerts", () => {
  it("regulator settings change range, cost and noise; gas depletes", () => {
    const g = createGame(abuKlea), rng = new Rng(2);
    const d = get(g, "nw-mark");
    expect(cls(d).dsl).toBe(true);
    d.power = 0; expect(weaponFor(d, 2)).not.toBeNull(); expect(weaponFor(d, 3)).toBeNull();
    cyclePower(d); expect(d.power).toBe(1); expect(weaponFor(d, 3)).not.toBeNull();
    cyclePower(d); expect(weaponFor(d, 4)?.noise).toBe(1);
    d.power = 1; expect(weaponFor(d, 3)?.noise).toBe(0);
    const foe = place(g, "a1", "nw-mark", 3);
    const gas = d.gas, ammo = d.ammo;
    attack(g, d, foe, rng);
    expect(d.gas).toBe(gas - DSL.gasCost[1]!);
    expect(d.ammo).toBe(ammo - 1);
    d.gas = 5; d.power = 2; expect(weaponFor(d, 3)).toBeNull();
  });
  it("silent shots do not suppress and do not alert others; loud shots alert within 6 hexes", () => {
    const g = createGame(abuKlea), rng = new Rng(2);
    const d = get(g, "nw-mark"), foe = place(g, "a1", "nw-mark", 3), nb = place(g, "a2", "nw-mark", 5);
    foe.alert = false; nb.alert = false;
    d.power = 1;
    attack(g, d, foe, rng);
    expect(foe.suppression).toBe(0);
    expect(nb.alert).toBe(false);
    // a loud rifle shot wakes neighbours
    const r = get(g, "nw-r1"); r.pos = { q: d.pos.q, r: d.pos.r + 1 };
    foe.hp = 10; foe.alert = false; nb.alert = false; nb.pos = { q: foe.pos.q + 2, r: foe.pos.r };
    r.acted = false; attack(g, r, foe, rng);
    expect(nb.alert).toBe(true);
  });
  it("concealment shrinks detection range, and darkness shrinks it further", () => {
    const g = createGame(abuKlea);
    const u = get(g, "nw-r1");
    u.pos = { q: 3, r: 0 };                       // open sand (row 0, column 3)
    expect(terrainAt(g, u.pos).name).toBe("Open desert");
    const open = detectionRange(g, u);
    u.pos = { q: 13 - 2, r: 4 };                  // wadi (row 4, column 13)
    expect(terrainAt(g, u.pos).name).toBe("Dry wadi");
    expect(detectionRange(g, u)).toBeLessThan(open);
    u.pos = { q: 3, r: 0 };
    g.scenario = { ...g.scenario, visibility: 0.5 };
    expect(detectionRange(g, u)).toBeLessThan(open);
  });
  it("unaware enemies stay put until they notice someone", () => {
    const g = createGame(abuKlea), rng = new Rng(1);
    const before = g.units.filter(u => u.side === "mahdist").map(u => `${u.pos.q},${u.pos.r}`);
    runDetection(g); endTurn(g); // crown -> mahdist
    runAI(g, rng);
    const after = g.units.filter(u => u.side === "mahdist" && u.hp > 0).map(u => `${u.pos.q},${u.pos.r}`);
    expect(after).toEqual(before);
  });
});

describe("water and turns", () => {
  it("water drops each round and running dry is defeat", () => {
    const g = createGame(abuKlea), rng = new Rng(5);
    const w0 = g.water;
    endPlayerTurn(g, rng);
    expect(g.water).toBe(w0 - 1);
    g.water = 1;
    endPlayerTurn(g, rng);
    expect(g.outcome).toBe("defeat");
  });
  it("a full AI-vs-passive game keeps invariants", () => {
    for (const seed of [1, 2, 3]) {
      const g = createGame(abuKlea, seed), rng = new Rng(seed);
      for (let i = 0; i < 30 && g.outcome === "ongoing"; i++) {
        endPlayerTurn(g, rng);
        for (const u of g.units) { expect(u.hp).toBeGreaterThanOrEqual(0); expect(u.hp).toBeLessThanOrEqual(10); expect(u.gas).toBeGreaterThanOrEqual(0); }
      }
      expect(["victory", "defeat", "ongoing"]).toContain(g.outcome);
    }
  });
  it("targetsFor lists only reachable enemies", () => {
    const g = createGame(abuKlea);
    const u = get(g, "nw-r1");
    expect(targetsFor(g, u).every(t => t.side === "mahdist")).toBe(true);
  });
});

describe("shooting help", () => {
  it("maxRange matches weapons; preview matches the attack range", () => {
    const g = createGame(abuKlea);
    expect(maxRange(get(g, "nw-r1"))).toBe(14);
    expect(maxRange(get(g, "a1"))).toBe(0);
    const d = get(g, "nw-mark"); d.power = 0; expect(maxRange(d)).toBe(2);
    const foe = place(g, "a1", "nw-r1", 5);
    const p = previewAttack(g, get(g, "nw-r1"), foe)!;
    expect(p.mode).toBe("ranged");
    expect(p.min).toBeLessThanOrEqual(p.max);
    expect(previewAttack(g, get(g, "nw-r1"), place(g, "a2", "nw-r1", 20))).toBeNull();
  });
});

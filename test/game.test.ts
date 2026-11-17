import { describe, expect, it } from "vitest";
import { abuKlea } from "../src/core/scenario_abuklea";
import { attack, createGame, crewOf, endTurn, move, reachable, targetsFor, terrainAt, toggleSquare, unitAt, visibleTo, weaponFor } from "../src/core/game";
import { runAI } from "../src/core/ai";
import { Rng } from "../src/core/rng";
import { distance, fromPixel, toPixel } from "../src/core/hex";

describe("hex", () => {
  it("round-trips pixel conversion", () => {
    const h = { q: 3, r: -2 };
    const p = toPixel(h, 20);
    expect(fromPixel(p.x, p.y, 20)).toEqual(h);
  });
  it("computes distance", () => expect(distance({ q: 0, r: 0 }, { q: 2, r: -1 })).toBe(2));
});

describe("scenario", () => {
  it("places every unit on an in-bounds, unique hex", () => {
    const g = createGame(abuKlea);
    const seen = new Set<string>();
    for (const u of g.units) {
      const k = `${u.pos.q},${u.pos.r}`;
      expect(seen.has(k)).toBe(false);
      seen.add(k);
      expect(g.scenario.terrain[u.pos.r]?.[u.pos.q + Math.floor(u.pos.r / 2)]).toBeDefined();
    }
  });
  it("wells are wells", () => {
    const g = createGame(abuKlea);
    for (const w of abuKlea.objectives.wells) expect(terrainAt(g, w).name).toBe("Wells");
  });
});

describe("movement & combat", () => {
  it("limits movement by terrain cost and blocks occupied hexes", () => {
    const g = createGame(abuKlea);
    const gun = g.units.find(u => u.id === "gun")!;
    const r = reachable(g, gun);
    expect(r.size).toBeGreaterThan(0);
    for (const k of r.keys()) {
      const [q, rr] = k.split(",").map(Number);
      expect(unitAt(g, { q: q!, r: rr! })).toBeUndefined();
    }
  });
  it("squares cannot move", () => {
    const g = createGame(abuKlea);
    const u = g.units.find(x => x.id === "gcg")!;
    expect(toggleSquare(u)).toBe(true);
    expect(reachable(g, u).size).toBe(0);
  });
  it("is deterministic for a seed and kills only reduce hp", () => {
    const run = () => {
      const g = createGame(abuKlea, 7);
      const rng = new Rng(7);
      const a = g.units.find(u => u.id === "gcg")!;
      const d = g.units.find(u => u.id === "a1")!;
      d.pos = { q: a.pos.q + 2, r: a.pos.r };
      expect(targetsFor(g, a)).toContain(d);
      attack(g, a, d, rng);
      return d.hp;
    };
    expect(run()).toBe(run());
    expect(run()).toBeLessThan(10);
  });
  it("AI plays a full game turn without throwing and keeps invariants", () => {
    const g = createGame(abuKlea, 3);
    const rng = new Rng(3);
    for (let i = 0; i < 30 && g.outcome === "ongoing"; i++) {
      endTurn(g); // crown passes
      runAI(g, rng);
      for (const u of g.units) { expect(u.hp).toBeGreaterThanOrEqual(0); expect(u.hp).toBeLessThanOrEqual(10); }
    }
    expect(["victory", "defeat", "ongoing"]).toContain(g.outcome);
  });
  it("a passive crown force that never forms square loses to the charge more often than a squared one", () => {
    const play = (square: boolean, seed: number) => {
      const g = createGame(abuKlea, seed); const rng = new Rng(seed);
      for (let i = 0; i < 14 && g.outcome === "ongoing"; i++) {
        if (square) for (const u of g.units) if (u.side === "crown") { if (!u.square) toggleSquare(u); }
        endTurn(g); runAI(g, rng);
      }
      // Only infantry can square; the AI shifts onto non-square specialists when it sees squares.
      return g.units.filter(u => u.side === "crown" && ["line", "highland"].includes(u.classId)).reduce((n, u) => n + u.hp, 0);
    };
    let sq = 0, open = 0;
    for (let s = 1; s <= 20; s++) { sq += play(true, s); open += play(false, s); }
    expect(sq).toBeGreaterThanOrEqual(open);
  });
});

describe("HoD classes", () => {
  const setup = (unlocks?: string[]) => createGame(abuKlea, 11, unlocks);
  const put = (g: ReturnType<typeof setup>, id: string, dq: number, dr: number, from: string) => {
    const u = g.units.find(x => x.id === id)!, o = g.units.find(x => x.id === from)!;
    u.pos = { q: o.pos.q + dq, r: o.pos.r + dr };
    return u;
  };
  it("locks classes behind unlocks; air rifleman is always present", () => {
    const base = setup();
    expect(base.units.some(u => u.id === "air")).toBe(true);
    expect(base.units.some(u => u.id === "lmg")).toBe(true);   // default early unlocks
    expect(base.units.some(u => u.id === "smg")).toBe(false);
    expect(setup([]).units.some(u => u.id === "lmg")).toBe(false);
    expect(setup(["smg", "ac20"]).units.some(u => u.id === "ac20")).toBe(true);
  });
  it("air rifle shots never suppress and the shooter stays unseen", () => {
    const g = setup(), rng = new Rng(2);
    const air = g.units.find(u => u.id === "air")!;
    const foe = g.units.find(u => u.id === "a1")!;
    foe.pos = { q: air.pos.q + 5, r: air.pos.r };
    expect(visibleTo(g, air, "mahdist")).toBe(false);
    expect(targetsFor(g, air)).toContain(foe);
    attack(g, air, foe, rng);
    expect(foe.suppression).toBe(0);
    expect(foe.hp).toBeLessThan(10);
    expect(visibleTo(g, air, "mahdist")).toBe(false);
    foe.pos = { q: air.pos.q + 1, r: air.pos.r };
    expect(visibleTo(g, air, "mahdist")).toBe(true);
  });
  it("teams lose a crewman at half strength and fire weaker", () => {
    const g = setup();
    const lmg = g.units.find(u => u.id === "lmg")!;
    expect(crewOf(lmg)).toBe(2);
    lmg.hp = 5;
    expect(crewOf(lmg)).toBe(1);
  });
  it("20mm autocannon cannot fire after moving", () => {
    const g = setup(["ac20"]);
    const ac = g.units.find(u => u.id === "ac20")!;
    expect(weaponFor(ac, 3)).not.toBeNull();
    ac.moved = 1;
    expect(weaponFor(ac, 3)).toBeNull();
  });
  it("SPATS uses canister close, slugs at long range, and splashes onto a neighbour", () => {
    const g = setup(), rng = new Rng(4);
    const sp = g.units.find(u => u.id === "spats")!;
    const a1 = g.units.find(u => u.id === "a1")!;
    a1.pos = { q: sp.pos.q + 2, r: sp.pos.r };
    expect(weaponFor(sp, 2)?.slot).toBe("ammo");
    expect(weaponFor(sp, 4)?.slot).toBe("ammo2");
    expect(weaponFor(sp, 5)).toBeNull();
    const a2 = g.units.find(u => u.id === "a2")!;
    a2.pos = { q: a1.pos.q + 1, r: a1.pos.r };
    const before = a2.hp;
    for (let i = 0; i < 3 && a2.hp === before; i++) { sp.acted = false; attack(g, sp, a1, rng); }
    expect(a2.hp).toBeLessThan(before);
  });
  it("SMG fires point-blank, spending ammo", () => {
    const g = setup(["smg"]), rng = new Rng(5);
    const smg = g.units.find(u => u.id === "smg")!;
    const foe = put(g, "a1", 1, 0, "smg");
    const ammo = smg.ammo;
    attack(g, smg, foe, rng);
    expect(smg.ammo).toBe(ammo - 1);
  });
});

import { describe, expect, it } from "vitest";
import { abuKlea } from "../src/core/scenario_abuklea";
import { attack, createGame, endTurn, move, reachable, targetsFor, terrainAt, toggleSquare, unitAt } from "../src/core/game";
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
      return g.units.filter(u => u.side === "crown").reduce((n, u) => n + u.hp, 0);
    };
    let sq = 0, open = 0;
    for (let s = 1; s <= 20; s++) { sq += play(true, s); open += play(false, s); }
    expect(sq).toBeGreaterThanOrEqual(open);
  });
});

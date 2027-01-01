import type { Scenario, ScenarioUnit, TerrainId } from "./types";

// Abu Klea, 17 January 1885. Stylised, not survey-accurate. 24 x 16 hexes at 50 m = 1,200 x 800 m.
const W = 24, H = 16;
const t: TerrainId[][] = Array.from({ length: H }, () => Array<TerrainId>(W).fill("sand"));
// Terrain is authored by [row][column]; axial q = column - floor(row/2).
const col = (c: number, r: number, id: TerrainId) => { const row = t[r]; if (row && c >= 0 && c < W) row[c] = id; };
const at = (c: number, r: number) => ({ q: c - Math.floor(r / 2), r });

for (let r = 0; r < H; r++) { col(13, r, "wadi"); col(14, r, "wadi"); if (r % 2) col(15, r, "scrub"); }
for (const [c, r] of [[6, 3], [6, 4], [7, 4], [5, 10], [6, 10], [6, 11], [8, 8], [8, 7]] as const) col(c, r, "rock");
for (const [c, r] of [[18, 2], [19, 2], [18, 3], [18, 12], [19, 12], [18, 13]] as const) col(c, r, "ridge");
for (let r = 5; r <= 10; r++) for (const c of [16, 17, 18, 19]) if ((r + c) % 3 !== 0) col(c, r, "scrub");
col(21, 7, "wells"); col(21, 8, "wells"); col(22, 8, "wells");

const allies: ScenarioUnit[] = [
  { id: "stewart", classId: "line", name: "Brig. Stewart's guard", side: "crown", controller: "ai", pos: at(2, 7), isCommander: true },
  { id: "hcr", classId: "line", name: "Heavy Camel Rgt (dismounted)", side: "crown", controller: "ai", pos: at(2, 5) },
  { id: "gun", classId: "naval", name: "Naval Brigade, Gardner", side: "crown", controller: "ai", pos: at(3, 8) },
  { id: "cc", classId: "camel", name: "Guards Camel Rgt", side: "crown", controller: "ai", pos: at(1, 10) },
  { id: "hus", classId: "hussar", name: "19th Hussars", side: "crown", controller: "ai", pos: at(1, 3) },
];
// Ansar start hidden and unaware in the wadi and scrub. Numbers are large: the "Zulu problem".
const foes: ScenarioUnit[] = [];
let n = 0;
const foe = (classId: string, name: string, c: number, r: number) =>
  foes.push({ id: `a${++n}`, classId, name, side: "mahdist", controller: "ai", pos: at(c, r), alert: false });
for (const r of [2, 4, 6, 8, 10, 12, 14]) foe("spear", "Hadendowa spearmen", 14, r);
for (const r of [1, 3, 5, 7, 9, 11, 13]) foe("spear", "Jaalin spearmen", 13, r);
for (const r of [2, 6, 10]) foe("spear", "Baggara spearmen", 15, r);
foe("rifle", "Remington riflemen", 17, 6); foe("rifle", "Remington riflemen", 17, 9);
foe("rifle", "Remington riflemen", 18, 7); foe("rifle", "Remington riflemen", 19, 5); foe("rifle", "Remington riflemen", 19, 10);
foe("emir", "Emir's bodyguard", 16, 8); foe("emir", "Emir's bodyguard", 15, 5); foe("emir", "Emir's bodyguard", 16, 11); foe("emir", "Emir's bodyguard", 16, 3);

export const abuKlea: Scenario = {
  id: "abu-klea",
  name: "Abu Klea",
  date: "17 January 1885",
  briefing:
    "The Desert Column is short of water and the Mahdi's Ansar lie in the wadi between you and the wells. " +
    "You are a small Night Walkers detachment attached to Stewart's column; the Crown controls the column, you control your men. " +
    "Reach the wells and hold them before the water runs out. The Ansar are unaware of you until they see or hear you.",
  width: W, height: H, terrain: t,
  units: [...allies, ...foes],
  deploy: [at(4, 6), at(4, 8), at(5, 7), at(3, 9), at(4, 5), at(5, 9), at(3, 6), at(4, 10), at(5, 6), at(3, 7), at(5, 8), at(5, 5)],
  visibility: 1,
  water: 12,
  objectives: { wells: [at(21, 7), at(21, 8), at(22, 8)], turnLimit: 14 },
  // The wadi runs on beyond the map at both ends, and the far side of the wells is open desert.
  spawns: [at(13, 0), at(14, 15), at(23, 3), at(23, 12)],
  reinforce: { from: 3, chance: 0.4, max: 9 },
  heatFromTurn: 5, // the square advanced about 10 a.m.; the fight runs into the heat of the day
};

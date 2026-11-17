import type { Scenario, TerrainId } from "./types";

// Abu Klea, 17 January 1885. Stylised, not survey-accurate: the Desert Column advances
// across open sand toward the wells while the Ansar wait in the broken wadi country.
const W = 14, H = 10;
const t: TerrainId[][] = Array.from({ length: H }, () => Array<TerrainId>(W).fill("sand"));
// Terrain is authored by [row][column] (offset layout); axial q = column - floor(row/2).
const col = (c: number, r: number, id: TerrainId) => { const row = t[r]; if (row && c >= 0 && c < W) row[c] = id; };

for (let r = 0; r < H; r++) { col(7, r, "wadi"); col(8, r, r % 2 ? "wadi" : "scrub"); }
for (const [c, r] of [[5, 2], [5, 3], [6, 3], [4, 6], [5, 6], [5, 7]] as const) col(c, r, "rock");
for (const [c, r] of [[10, 1], [10, 2], [11, 2], [10, 7], [11, 7], [10, 8]] as const) col(c, r, "ridge");
for (const [c, r] of [[9, 4], [9, 5], [10, 5], [11, 4]] as const) col(c, r, "scrub");
col(12, 4, "wells"); col(12, 5, "wells");

const at = (c: number, r: number) => ({ q: c - Math.floor(r / 2), r });

export const abuKlea: Scenario = {
  id: "abu-klea",
  name: "Abu Klea",
  date: "17 January 1885",
  briefing:
    "The Desert Column must reach the wells before the water runs out. Brigadier Stewart is down to a few days of water; the Mahdi's Ansar hold the broken ground ahead. " +
    "Form square when the spearmen charge, keep the Gardner gun clear, and protect Stewart. Seize the wells within 14 turns.",
  width: W, height: H, terrain: t,
  optional: [
    { id: "lmg", classId: "lmg", name: "HoD light machine gun team", side: "crown", pos: at(3, 3) },
    { id: "spats", classId: "spats", name: "HoD SPATS gunner", side: "crown", pos: at(3, 5) },
    { id: "smg", classId: "smg", name: "HoD submachine gunner", side: "crown", pos: at(1, 4) },
    { id: "ac20", classId: "ac20", name: "HoD 20mm autocannon team", side: "crown", pos: at(4, 5) },
  ],
  objectives: { wells: [at(12, 4), at(12, 5)], turnLimit: 14 },
  units: [
    { id: "stewart", classId: "line", name: "Brig. Stewart's guard", side: "crown", pos: at(2, 4), isCommander: true },
    { id: "gcg", classId: "highland", name: "Douglas Highlanders", side: "crown", pos: at(2, 5) },
    { id: "hcr", classId: "line", name: "Heavy Camel Rgt (dismounted)", side: "crown", pos: at(2, 3) },
    { id: "gun", classId: "naval", name: "Naval Brigade, Gardner", side: "crown", pos: at(3, 4) },
    { id: "cc", classId: "camel", name: "Guards Camel Rgt", side: "crown", pos: at(1, 6) },
    { id: "hus", classId: "hussar", name: "19th Hussars", side: "crown", pos: at(1, 2) },
    // The one special unit in the base roster: an experimental HoD detachment.
    { id: "air", classId: "airrifle", name: "Air rifleman (Douglas detachment)", side: "crown", pos: at(3, 6) },

    { id: "a1", classId: "spear", name: "Hadendowa spearmen", side: "mahdist", pos: at(8, 3) },
    { id: "a2", classId: "spear", name: "Jaalin spearmen", side: "mahdist", pos: at(8, 5) },
    { id: "a3", classId: "spear", name: "Baggara horse-footmen", side: "mahdist", pos: at(7, 7) },
    { id: "a4", classId: "rifle", name: "Remington riflemen", side: "mahdist", pos: at(10, 4) },
    { id: "a5", classId: "emir", name: "Emir's bodyguard", side: "mahdist", pos: at(9, 6) },
  ],
};

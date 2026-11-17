import type { TerrainDef, TerrainId, UnitClass } from "./types";

const I = Infinity;
export const TERRAIN: Record<TerrainId, TerrainDef> = {
  sand:  { name: "Open desert", height: 0, moveCost: { foot: 1, mounted: 1, camel: 1, gun: 2 }, defense: 1.0, color: "#d9c08a" },
  scrub: { name: "Mimosa scrub", height: 0, moveCost: { foot: 2, mounted: 2, camel: 2, gun: 3 }, defense: 1.25, color: "#a8a35e" },
  rock:  { name: "Rocky ground", height: 1, moveCost: { foot: 2, mounted: 3, camel: 2, gun: 3 }, defense: 1.3, color: "#8a7a62" },
  ridge: { name: "Ridge", height: 2, moveCost: { foot: 2, mounted: 3, camel: 3, gun: I }, defense: 1.4, color: "#6e5f4a" },
  wadi:  { name: "Dry wadi", height: -1, moveCost: { foot: 1, mounted: 2, camel: 1, gun: 3 }, defense: 1.2, color: "#b39a62" },
  wells: { name: "Wells", height: 0, moveCost: { foot: 1, mounted: 1, camel: 1, gun: 1 }, defense: 1.0, color: "#4f8a9a" },
};

export const CLASSES: Record<string, UnitClass> = {
  line: {
    id: "line", name: "Line infantry (Martini-Henry)", side: "crown", mobility: "foot",
    move: 3, range: 3, rangedAttack: 7, meleeAttack: 5, defense: 6, ammo: 6, canSquare: true, glyph: "I",
  },
  highland: {
    id: "highland", name: "Highland infantry", side: "crown", mobility: "foot",
    move: 3, range: 3, rangedAttack: 7, meleeAttack: 7, defense: 7, ammo: 6, canSquare: true, glyph: "H",
  },
  naval: {
    id: "naval", name: "Naval Brigade + Gardner gun", side: "crown", mobility: "gun",
    move: 2, range: 4, rangedAttack: 11, meleeAttack: 3, defense: 4, ammo: 5, jamChance: 0.2, glyph: "G",
  },
  camel: {
    id: "camel", name: "Camel Corps (mounted infantry)", side: "crown", mobility: "camel",
    move: 5, range: 3, rangedAttack: 6, meleeAttack: 4, defense: 5, ammo: 5, glyph: "C",
  },
  hussar: {
    id: "hussar", name: "Hussars (scouts)", side: "crown", mobility: "mounted",
    move: 6, range: 1, rangedAttack: 0, meleeAttack: 7, defense: 4, ammo: 0, charge: 1.3, glyph: "S",
  },
  spear: {
    id: "spear", name: "Ansar spearmen", side: "mahdist", mobility: "foot",
    move: 4, range: 1, rangedAttack: 0, meleeAttack: 9, defense: 4, ammo: 0, charge: 1.5, glyph: "A",
  },
  rifle: {
    id: "rifle", name: "Ansar riflemen (captured Remingtons)", side: "mahdist", mobility: "foot",
    move: 3, range: 3, rangedAttack: 4, meleeAttack: 5, defense: 4, ammo: 4, glyph: "R",
  },
  emir: {
    id: "emir", name: "Emir's bodyguard", side: "mahdist", mobility: "foot",
    move: 4, range: 1, rangedAttack: 0, meleeAttack: 10, defense: 6, ammo: 0, charge: 1.5, glyph: "E",
  },
};

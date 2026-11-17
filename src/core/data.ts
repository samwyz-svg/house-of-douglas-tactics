import { HEX_M, type TerrainDef, type TerrainId, type UnitClass } from "./types";

const I = Infinity;
export const TERRAIN: Record<TerrainId, TerrainDef> = {
  sand:  { name: "Open desert", height: 0, moveCost: { foot: 1, mounted: 1, camel: 1, gun: 2 }, defense: 1.0, conceal: 1.0, color: "#d9c08a" },
  scrub: { name: "Mimosa scrub", height: 0, moveCost: { foot: 2, mounted: 2, camel: 2, gun: 3 }, defense: 1.25, conceal: 0.55, color: "#a8a35e" },
  rock:  { name: "Rocky ground", height: 1, moveCost: { foot: 2, mounted: 3, camel: 2, gun: 3 }, defense: 1.3, conceal: 0.7, color: "#8a7a62" },
  ridge: { name: "Ridge", height: 2, moveCost: { foot: 2, mounted: 3, camel: 3, gun: I }, defense: 1.4, conceal: 0.7, color: "#6e5f4a" },
  wadi:  { name: "Dry wadi", height: -1, moveCost: { foot: 1, mounted: 2, camel: 1, gun: 3 }, defense: 1.2, conceal: 0.5, color: "#b39a62" },
  wells: { name: "Wells", height: 0, moveCost: { foot: 1, mounted: 1, camel: 1, gun: 1 }, defense: 1.0, conceal: 1.0, color: "#4f8a9a" },
};

type Input = Omit<UnitClass, "range" | "range2">;
const hexes = (m: number) => (m <= 0 ? 1 : Math.max(1, Math.round(m / HEX_M)));

// Ranges (m) -> hexes at 50 m/hex. All numbers are balance placeholders; see docs/HOD_ARMOURY.md.
const defs: Input[] = [
  // Crown regulars (AI allies)
  { id: "line", name: "Line infantry (Martini-Henry)", side: "crown", mobility: "foot", move: 4, rangeM: 400,
    rangedAttack: 7, meleeAttack: 5, defense: 6, ammo: 8, canSquare: true, glyph: "I" },
  { id: "naval", name: "Naval Brigade + Gardner gun", side: "crown", mobility: "gun", move: 3, rangeM: 450,
    rangedAttack: 11, meleeAttack: 3, defense: 4, ammo: 6, jamChance: 0.2, glyph: "G" },
  { id: "camel", name: "Camel Corps (mounted infantry)", side: "crown", mobility: "camel", move: 8, rangeM: 300,
    rangedAttack: 6, meleeAttack: 4, defense: 5, ammo: 6, glyph: "C" },
  { id: "hussar", name: "Hussars (scouts)", side: "crown", mobility: "mounted", move: 10, rangeM: 0,
    rangedAttack: 0, meleeAttack: 7, defense: 4, ammo: 0, charge: 1.3, glyph: "S" },

  // The Night Walkers (player). One token = a fire team or section.
  { id: "mk2", name: "Rifle team (Mark 2)", side: "crown", mobility: "foot", move: 4, rangeM: 700,
    rangedAttack: 10, meleeAttack: 4, defense: 6, ammo: 12, volley: 1.0, glyph: "T" },
  { id: "hq", name: "HQ (officer, runner and escort)", side: "crown", mobility: "foot", move: 4, rangeM: 700,
    rangedAttack: 8, meleeAttack: 4, defense: 6, ammo: 10, glyph: "H" },
  { id: "lmg", name: "LMG team (gunner + number two)", side: "crown", mobility: "foot", move: 3, rangeM: 550,
    rangedAttack: 13, meleeAttack: 3, defense: 4, ammo: 10, crew: 2, firePenaltyMoved: 0.6, volley: 1.1, glyph: "M" },
  { id: "spats", name: "SPATS-25 section", side: "crown", mobility: "foot", move: 4, rangeM: 100,
    rangedAttack: 12, meleeAttack: 6, defense: 4, ammo: 6, ammo2: 3, range2M: 250, attack2: 14, splash: 0.5,
    pointBlank: true, glyph: "P" },
  { id: "mk3", name: "Marksman (Mark 3)", side: "crown", mobility: "foot", move: 4, rangeM: 1100,
    rangedAttack: 9, meleeAttack: 2, defense: 4, ammo: 10, noise: 1, glyph: "Q" },
  { id: "dsl14", name: "Marksman (DSL-14 pneumatic)", side: "crown", mobility: "foot", move: 4, rangeM: 150,
    rangedAttack: 6, meleeAttack: 2, defense: 4, ammo: 12, dsl: true, noise: 0, glyph: "D" },
  // DSL-CX: planning figures (300 lb draw, 1 s reset given; ~200 ft-lbs, 400 gr bolt assumed). Quiet, not silent.
  { id: "scout", name: "Scouts (DSL-CX crossbow)", side: "crown", mobility: "foot", move: 6, rangeM: 90,
    rangedAttack: 4, meleeAttack: 3, defense: 4, ammo: 12, noise: 1, alertHex: 2, gasPerShot: 5, shots: 2, glyph: "N" },
  { id: "pioneer", name: "Pioneers (engineers)", side: "crown", mobility: "foot", move: 4, rangeM: 400,
    rangedAttack: 6, meleeAttack: 4, defense: 5, ammo: 10, dig: true, glyph: "E" },

  // Mahdist forces (AI)
  { id: "spear", name: "Ansar spearmen", side: "mahdist", mobility: "foot", move: 8, rangeM: 0,
    rangedAttack: 0, meleeAttack: 9, defense: 4, ammo: 0, charge: 1.5, glyph: "A" },
  { id: "rifle", name: "Ansar riflemen (captured Remingtons)", side: "mahdist", mobility: "foot", move: 4, rangeM: 300,
    rangedAttack: 4, meleeAttack: 5, defense: 4, ammo: 6, glyph: "R" },
  { id: "emir", name: "Emir's bodyguard", side: "mahdist", mobility: "foot", move: 8, rangeM: 0,
    rangedAttack: 0, meleeAttack: 10, defense: 6, ammo: 0, charge: 1.5, glyph: "B" },
];

export const CLASSES: Record<string, UnitClass> = Object.fromEntries(
  defs.map(d => [d.id, { ...d, range: hexes(d.rangeM), range2: d.range2M ? hexes(d.range2M) : undefined }]),
);

/** DSL-14 regulator settings (user's velocities; ranges/energies are estimates, not canon). */
export const DSL = {
  fps: [600, 1000, 1500],
  rangeHex: [2, 3, 4],        // 75 m / 150 m / ~230 m effective at 50 m per hex
  attack: [3, 6, 9],          // ~185 / ~510 / ~1,150 ft-lbs
  gasCost: [4, 11, 25],       // units of a 100-unit bottle (about 25 / 9 / 4 shots)
};

/** Stored gas scales as P ln(P/P0); 5,000 psi unregulated = 100 units per 500 cc bottle. A regulator adds 25%. */
export function bottleGas(psi = 5000, regulated = false): number {
  const e = (p: number) => p * Math.log(p / 14.7);
  return Math.round(100 * (e(psi) / e(5000)) * (regulated ? 1.25 : 1));
}

export const CARRY = {
  light:    { ammo: 0.6, move: 1,  water: 8,  label: "Light" },
  standard: { ammo: 1.0, move: 0,  water: 12, label: "Standard" },
  heavy:    { ammo: 1.4, move: -1, water: 16, label: "Heavy" },
} as const;

/** Command: HQ officers from Lt to Col. Units within `radius` hexes get +4% attack per rank; rank 3+ speeds suppression
 *  recovery; rank 4 and 5 can issue orders (an extra action to a unit that has already acted). */
export const HQ_RANKS = [
  { rank: 1, title: "Lt.", cost: 8, radius: 2, orders: 0 },
  { rank: 2, title: "Capt.", cost: 11, radius: 3, orders: 0 },
  { rank: 3, title: "Maj.", cost: 14, radius: 4, orders: 0 },
  { rank: 4, title: "Lt. Col.", cost: 18, radius: 5, orders: 1 },
  { rank: 5, title: "Col.", cost: 22, radius: 6, orders: 2 },
] as const;

/** Point-buy for the rest of the force (Flames of War style). Costs and limits are balance placeholders. */
export const SQUAD = {
  mk2:     { cost: 8,  max: 4 },
  lmg:     { cost: 12, max: 2 },
  spats:   { cost: 12, max: 2 },
  mk3:     { cost: 12, max: 2 },
  dsl14:   { cost: 11, max: 2 },
  scout:   { cost: 8,  max: 2 },
  pioneer: { cost: 8,  max: 2 },
} as const;
export const SQUAD_ORDER = ["mk2", "lmg", "spats", "mk3", "dsl14", "scout", "pioneer"] as const;
export const REGULATOR_COST = 3;
export const MAX_TOKENS = 12;       // limited by deployment hexes
export const DEFAULT_BUDGET = 70;

export const hqInfo = (rank: number) => HQ_RANKS[Math.min(5, Math.max(1, rank)) - 1]!;

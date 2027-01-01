import type { Hex } from "./hex";

export type Side = "crown" | "mahdist";
export type Mobility = "foot" | "mounted" | "gun" | "camel";
export type Controller = "player" | "ai";

export type TerrainId = "sand" | "scrub" | "rock" | "wadi" | "wells" | "ridge";

export interface TerrainDef {
  name: string;
  height: number;          // FFT-style elevation step
  moveCost: Record<Mobility, number>; // Infinity = impassable
  defense: number;         // multiplier for defender
  conceal: number;         // detection-range multiplier for a unit standing here (lower = harder to spot)
  color: string;
}

/** Scale: one hex = 50 m (centre to centre). Ranges are authored in metres and converted. */
export const HEX_M = 50;

export interface UnitClass {
  id: string;
  name: string;
  side: Side;
  mobility: Mobility;
  move: number;
  rangeM: number;          // 0 = melee only
  range: number;           // derived, in hexes
  rangedAttack: number;
  meleeAttack: number;
  defense: number;
  ammo: number;            // shots (each ranged attack uses 1)
  canSquare?: boolean;
  charge?: number;
  jamChance?: number;
  noise?: 0 | 1 | 2;       // 0 silent, 1 suppressed/cracking, 2 loud (default)
  crew?: number;
  setup?: boolean;
  firePenaltyMoved?: number;
  volley?: number;
  pointBlank?: boolean;
  splash?: number;
  ammo2?: number;
  range2M?: number;
  range2?: number;
  attack2?: number;
  shots?: number;          // bolts/rounds loosed per attack action (quick-firing weapons)
  gasPerShot?: number;     // nitrogen units per shot (DSL-CX crossbow turbine)
  alertHex?: number;       // how far a shot's noise alerts enemies (overrides the noise default)
  dsl?: boolean;           // pneumatic rifle with three power settings and a nitrogen supply
  dig?: boolean;           // can dig in as an action (engineers)
  glyph: string;
}

export interface Unit {
  id: string;
  classId: string;
  name: string;
  side: Side;
  controller: Controller;
  pos: Hex;
  hp: number;              // strength steps, max 10
  ammo: number;
  ammo2: number;
  gas: number;             // nitrogen units (DSL-14)
  power: 0 | 1 | 2;        // DSL-14 regulator setting
  moveMod: number;         // carry level effect on movement
  suppression: number;     // 0..3
  entrench: number;        // 0..2
  square: boolean;
  jammed: boolean;
  alert: boolean;          // enemy awareness
  ow: number;              // opportunity-fire shots used this enemy turn
  moved: number;
  acted: boolean;
  isCommander?: boolean;
}

export interface ScenarioUnit {
  id: string; classId: string; name: string; side: Side; pos: Hex;
  controller?: Controller; alert?: boolean; isCommander?: boolean;
}

export interface Scenario {
  id: string;
  name: string;
  date: string;
  briefing: string;
  width: number;
  height: number;
  terrain: TerrainId[][];  // [row][column] (offset layout); axial q = column - floor(row/2)
  units: ScenarioUnit[];   // allies and enemies; the Night Walkers are added from the roster
  deploy: Hex[];           // Night Walkers deployment hexes, in roster order
  visibility: number;      // 1 = day, lower = dusk/night (scales detection range)
  water: number;           // column water stock in turns
  objectives: { wells: Hex[]; turnLimit: number };
  spawns?: Hex[];          // where enemy reinforcements can appear
  reinforce?: { from: number; chance: number; max: number }; // first turn, chance per enemy turn, total cap (tokens)
  heatFromTurn?: number;   // from this turn on it is the heat of the day
}

export type Carry = "light" | "standard" | "heavy";
export type HqRank = 1 | 2 | 3 | 4 | 5;
export interface Loadout {
  budget: number;                  // points available this battle
  hqRank: HqRank;                  // 1 Lt, 2 Capt, 3 Maj, 4 Lt Col, 5 Col
  picks: Record<string, number>;   // squad class id -> number of teams
  carry: Carry;
  psi: number;                     // DSL-14 charge pressure
  regulator: boolean;              // regulator upgrade
  acclim: 0 | 1 | 2;               // campaign state: 0 fresh from Canada, 1 seasoned, 2 hardened
}

export type Outcome = "ongoing" | "victory" | "defeat";
export interface GameState {
  scenario: Scenario;
  units: Unit[];
  turn: number;
  active: Side;
  outcome: Outcome;
  log: string[];
  seed: number;
  loadout: Loadout;
  water: number;
  orders: number;          // HQ orders left this turn
  pending: { hex: Hex; classes: string[] }[]; // reinforcements announced by dust, arriving next enemy turn
  reinforced: number;      // reinforcement tokens spawned so far
}

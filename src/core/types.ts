import type { Hex } from "./hex";

export type Side = "crown" | "mahdist";
export type Mobility = "foot" | "mounted" | "gun" | "camel";

export type TerrainId = "sand" | "scrub" | "rock" | "wadi" | "wells" | "ridge";

export interface TerrainDef {
  name: string;
  height: number;          // FFT-style elevation step
  moveCost: Record<Mobility, number>; // Infinity = impassable
  defense: number;         // multiplier for defender
  color: string;
}

export interface UnitClass {
  id: string;
  name: string;
  side: Side;
  mobility: Mobility;
  move: number;
  range: number;           // 1 = melee only
  rangedAttack: number;
  meleeAttack: number;
  defense: number;
  ammo: number;            // shots (each ranged attack uses 1)
  canSquare?: boolean;     // can form square (infantry)
  charge?: number;         // melee multiplier if it moved >= 2 hexes before striking
  jamChance?: number;      // mechanical-gun reliability
  silent?: boolean;        // shots make no signature: no suppression, shooter stays hidden
  crew?: number;           // 2 = two-person team (full effect only while both crew live)
  setup?: boolean;         // must not have moved this turn to fire
  firePenaltyMoved?: number; // ranged multiplier if the unit moved this turn
  volley?: number;         // opportunity-fire multiplier vs a charge (default 0.8)
  pointBlank?: boolean;    // uses its ranged weapon (and ammo) when adjacent, instead of melee
  splash?: number;         // fraction of damage dealt to one enemy adjacent to the target
  ammo2?: number;          // secondary ammo (e.g. SPATS slugs)
  range2?: number;         // secondary weapon range
  attack2?: number;        // secondary weapon attack
  glyph: string;
}

export interface Unit {
  id: string;
  classId: string;
  name: string;
  side: Side;
  pos: Hex;
  hp: number;              // strength steps, max 10
  ammo: number;
  ammo2: number;
  suppression: number;     // 0..3
  entrench: number;        // 0..2
  square: boolean;
  jammed: boolean;
  moved: number;           // hexes moved this turn
  acted: boolean;
  isCommander?: boolean;
}

export interface Scenario {
  id: string;
  name: string;
  date: string;
  briefing: string;
  width: number;
  height: number;
  terrain: TerrainId[][];  // [r][q]
  units: ScenarioUnit[];
  optional?: ScenarioUnit[]; // placements for unlockable classes; used only if classId is unlocked
  objectives: { wells: Hex[]; turnLimit: number };
}

export interface ScenarioUnit {
  id: string; classId: string; name: string; side: Side; pos: Hex; hp?: number; isCommander?: boolean;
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
  unlocked: string[];      // class ids unlocked via the (future) tech tree
}

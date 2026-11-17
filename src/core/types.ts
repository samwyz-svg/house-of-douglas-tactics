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
}

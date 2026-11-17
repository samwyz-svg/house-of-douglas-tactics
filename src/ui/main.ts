import { abuKlea } from "../core/scenario_abuklea";
import { cyclePower, cls, crewOf, createGame, DEFAULT_LOADOUT, digIn, inBounds, move, reachable, targetsFor, terrainAt, toggleSquare, unitAt, attack } from "../core/game";
import { endPlayerTurn } from "../core/ai";
import { CARRY, DSL } from "../core/data";
import { Rng } from "../core/rng";
import { fromPixel, key, toPixel, type Hex } from "../core/hex";
import { drawIcon } from "./icons";
import { CLASSES } from "../core/data";
import type { GameState, Loadout, Unit } from "../core/types";

const $ = <T extends HTMLElement>(id: string) => document.getElementById(id) as T;
const canvas = $<HTMLCanvasElement>("c"), ctx = canvas.getContext("2d")!;
const info = $("info"), btnEnd = $<HTMLButtonElement>("end"), btnAct = $<HTMLButtonElement>("act");

const params = new URLSearchParams(location.search);
const seed = Number(params.get("seed") ?? Date.now() % 100000);
let game: GameState, rng: Rng;
let selected: Unit | undefined;
let zoom = 1, panX = 0, panY = 0, base = 10;

// Command points: fielding fewer than 6 tokens banks points, spendable on more than 6 later.
const cpKey = "hod-command-points";
const getCP = () => { try { return Number(localStorage.getItem(cpKey) ?? 0); } catch { return 0; } };
const setCP = (n: number) => { try { localStorage.setItem(cpKey, String(n)); } catch { /* storage unavailable */ } };

const choice: Loadout = { ...DEFAULT_LOADOUT };
function refreshStart() {
  const cp = getCP(), tk = choice.tokens;
  $("tk").textContent = String(tk);
  const extra = Math.max(0, tk - 6);
  $("cp").textContent = `Command points banked: ${cp}. ` + (tk < 6 ? `Fielding ${tk} saves ${6 - tk}.` : extra ? `Fielding ${tk} costs ${extra}.` : "");
  $<HTMLButtonElement>("go").disabled = extra > cp;
}
$("brief").textContent = abuKlea.briefing;
$<HTMLInputElement>("tokens").oninput = e => { choice.tokens = Number((e.target as HTMLInputElement).value); refreshStart(); };
document.querySelectorAll<HTMLButtonElement>(".opt").forEach(b => b.onclick = () => {
  choice.carry = b.dataset.carry as Loadout["carry"];
  document.querySelectorAll(".opt").forEach(x => x.classList.toggle("sel", x === b));
});
document.querySelectorAll<HTMLButtonElement>(".opt2").forEach(b => b.onclick = () => {
  choice.marksman = b.dataset.m as Loadout["marksman"];
  document.querySelectorAll(".opt2").forEach(x => x.classList.toggle("sel", x === b));
});
$("go").onclick = () => {
  const tk = choice.tokens;
  setCP(Math.max(0, getCP() + (6 - tk)));
  game = createGame(abuKlea, seed, { ...choice });
  rng = new Rng(seed);
  $("start").style.display = "none";
  selected = undefined; panX = panY = 0;
  layout();
  zoom = 1.9; // readable on a phone: pan to see the rest of the field
  const mine = game.units.filter(u => u.controller === "player");
  const cx = mine.reduce((a, u) => a + toPixel(u.pos, size()).x, 0) / mine.length;
  const cy = mine.reduce((a, u) => a + toPixel(u.pos, size()).y, 0) / mine.length;
  panX = canvas.clientWidth / 2 - cx - size() * 0.9;
  panY = canvas.clientHeight / 2 - cy - size();
  draw();
  (window as unknown as { __game: GameState }).__game = game;
};
refreshStart();

function layout() {
  const dpr = window.devicePixelRatio || 1;
  const w = canvas.clientWidth, h = canvas.clientHeight;
  canvas.width = w * dpr; canvas.height = h * dpr;
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  if (!game) return;
  const W = game.scenario.width, H = game.scenario.height;
  base = Math.min(w / (Math.sqrt(3) * (W + 0.5)), h / (1.5 * H + 0.5));
  draw();
}

const size = () => base * zoom;
const center = (hx: Hex) => { const p = toPixel(hx, size()); return { x: p.x + panX + size() * 0.9, y: p.y + panY + size() }; };
const hexAt = (x: number, y: number) => fromPixel(x - panX - size() * 0.9, y - panY - size(), size());
function hexPath(x: number, y: number, s: number) {
  ctx.beginPath();
  for (let i = 0; i < 6; i++) {
    const a = Math.PI / 180 * (60 * i - 30);
    const px = x + s * Math.cos(a), py = y + s * Math.sin(a);
    i ? ctx.lineTo(px, py) : ctx.moveTo(px, py);
  }
  ctx.closePath();
}

function draw() {
  if (!game) return;
  const S = size();
  ctx.clearRect(0, 0, canvas.clientWidth, canvas.clientHeight);
  const mine = selected && selected.controller === "player";
  const reach = mine ? reachable(game, selected!) : new Map<string, number>();
  const targets = mine ? targetsFor(game, selected!) : [];
  const wells = new Set(game.scenario.objectives.wells.map(key));
  for (let r = 0; r < game.scenario.height; r++) {
    for (let c = 0; c < game.scenario.width; c++) {
      const hx = { q: c - Math.floor(r / 2), r };
      const t = terrainAt(game, hx);
      const { x, y } = center(hx);
      if (x < -S || y < -S || x > canvas.clientWidth + S || y > canvas.clientHeight + S) continue;
      hexPath(x, y, S - 0.5);
      ctx.fillStyle = t.color; ctx.fill();
      if (t.height !== 0) { ctx.fillStyle = t.height > 0 ? `rgba(255,255,255,${0.08 * t.height})` : "rgba(0,0,0,0.12)"; ctx.fill(); }
      ctx.strokeStyle = "rgba(60,40,10,.35)"; ctx.stroke();
      if (reach.has(key(hx))) { hexPath(x, y, S - 2); ctx.fillStyle = "rgba(80,200,90,.35)"; ctx.fill(); }
      if (wells.has(key(hx))) { ctx.fillStyle = "#fff"; ctx.font = `${S * 0.6}px serif`; ctx.textAlign = "center"; ctx.fillText("≈", x, y + S * 0.2); }
    }
  }
  for (const u of game.units) {
    if (u.hp <= 0) continue;
    const { x, y } = center(u.pos);
    const crown = u.side === "crown", ally = crown && u.controller === "ai";
    ctx.globalAlpha = u.side === "mahdist" && !u.alert ? 0.7 : 1;
    ctx.beginPath(); ctx.arc(x, y, S * 0.62, 0, 7);
    ctx.fillStyle = crown ? (ally ? "#5a6f8f" : "#a3262b") : "#222"; ctx.fill();
    ctx.lineWidth = u === selected ? 3 : 1.5;
    ctx.strokeStyle = u === selected ? "#ffe27a" : crown ? "#f2d6d6" : u.alert ? "#ff8a3a" : "#cfae6a"; ctx.stroke(); ctx.lineWidth = 1;
    drawIcon(ctx, u.classId, x, y, S * 0.62);
    if (u.square) { ctx.strokeStyle = "#fff"; ctx.strokeRect(x - S * 0.7, y - S * 0.7, S * 1.4, S * 1.4); }
    if (u === selected) { ctx.font = `bold ${Math.max(10, S * 0.5)}px Georgia`; ctx.textAlign = "center"; ctx.fillStyle = "#ffe9b0"; ctx.fillText(u.name, x, y - S * 0.95); }
    ctx.globalAlpha = 1;
    ctx.fillStyle = "#7fe08a"; ctx.fillRect(x - S * 0.55, y + S * 0.6, S * 1.1 * (u.hp / 10), 3);
    if (targets.includes(u)) { ctx.beginPath(); ctx.arc(x, y, S * 0.8, 0, 7); ctx.strokeStyle = "#ff4a3a"; ctx.lineWidth = 3; ctx.stroke(); ctx.lineWidth = 1; }
  }
  if (game.outcome !== "ongoing") {
    ctx.fillStyle = "rgba(0,0,0,.65)"; ctx.fillRect(0, 0, canvas.clientWidth, canvas.clientHeight);
    ctx.fillStyle = "#ffe9b0"; ctx.font = "bold 32px Georgia"; ctx.textAlign = "center";
    ctx.fillText(game.outcome === "victory" ? "Victory" : "Defeat", canvas.clientWidth / 2, canvas.clientHeight / 2);
  }
  updateHud();
}

function updateHud() {
  const s = selected;
  const last = game.log.length > 1 ? game.log.slice(-2).join(" · ") : "";
  const aware = game.units.filter(u => u.hp > 0 && u.side === "mahdist" && u.alert).length;
  const foes = game.units.filter(u => u.hp > 0 && u.side === "mahdist").length;
  let desc = `${game.scenario.name}, ${game.scenario.date}. Tap a unit; drag to pan, pinch or wheel to zoom.`;
  if (s) {
    const c = cls(s);
    const dsl = c.dsl ? ` · ${DSL.fps[s.power]} fps · gas ${s.gas}` : "";
    desc = `<b>${s.name}</b> hp ${s.hp}/10 · ammo ${s.ammo}${c.ammo2 ? "+" + s.ammo2 + " slugs" : ""}${dsl}${c.crew ? " · crew " + crewOf(s) + "/" + c.crew : ""} · sup ${s.suppression}${s.square ? " · SQUARE" : ""}${s.jammed ? " · JAMMED" : ""} · ${terrainAt(game, s.pos).name}`;
  }
  info.innerHTML = `Turn ${game.turn}/${game.scenario.objectives.turnLimit} · Water ${game.water} · ${CARRY[game.loadout.carry].label} · Foe ${foes} (${aware} alert)<br>${desc}<br><small>${last}</small>`;
  const can = s && s.controller === "player" && !s.acted;
  btnAct.style.display = can && (cls(s!).canSquare || cls(s!).dig || cls(s!).dsl) ? "" : "none";
  btnAct.textContent = s && cls(s).dsl ? `Power ${s.power + 1}/3` : s && cls(s).dig ? "Dig in" : "Square";
  btnEnd.disabled = game.outcome !== "ongoing";
}

// --- input: tap to act, drag to pan, pinch/wheel to zoom ---
const pts = new Map<number, { x: number; y: number }>();
let moved = false, pinch = 0;
canvas.addEventListener("pointerdown", e => { pts.set(e.pointerId, { x: e.clientX, y: e.clientY }); moved = false; pinch = 0; canvas.setPointerCapture(e.pointerId); });
canvas.addEventListener("pointermove", e => {
  const p = pts.get(e.pointerId); if (!p) return;
  const dx = e.clientX - p.x, dy = e.clientY - p.y;
  if (pts.size === 2) {
    const [a, b] = [...pts.values()];
    const d0 = Math.hypot(a!.x - b!.x, a!.y - b!.y);
    pts.set(e.pointerId, { x: e.clientX, y: e.clientY });
    const [c, d] = [...pts.values()];
    const d1 = Math.hypot(c!.x - d!.x, c!.y - d!.y);
    if (d0 > 0) { zoom = Math.min(4, Math.max(0.6, zoom * d1 / d0)); moved = true; draw(); }
    return;
  }
  if (Math.abs(dx) + Math.abs(dy) > 4) moved = true;
  if (moved) { panX += dx; panY += dy; pts.set(e.pointerId, { x: e.clientX, y: e.clientY }); draw(); }
});
canvas.addEventListener("pointerup", e => {
  const was = pts.size === 1 && !moved;
  pts.delete(e.pointerId);
  if (was) tap(e);
});
canvas.addEventListener("wheel", e => { e.preventDefault(); zoom = Math.min(4, Math.max(0.6, zoom * (e.deltaY < 0 ? 1.15 : 0.87))); draw(); }, { passive: false });

function tap(e: PointerEvent) {
  if (!game || game.outcome !== "ongoing" || game.active !== "crown") return;
  const rect = canvas.getBoundingClientRect();
  const h = hexAt(e.clientX - rect.left, e.clientY - rect.top);
  if (!inBounds(game, h)) { selected = undefined; return draw(); }
  const there = unitAt(game, h);
  if (selected && selected.controller === "player") {
    if (there && targetsFor(game, selected).includes(there)) { attack(game, selected, there, rng); return draw(); }
    if (!there && move(game, selected, h, rng)) return draw();
  }
  selected = there;
  draw();
}

btnAct.onclick = () => {
  if (!selected) return;
  const c = cls(selected);
  if (c.dsl) cyclePower(selected); else if (c.dig) digIn(selected); else toggleSquare(selected);
  draw();
};
btnEnd.onclick = () => { selected = undefined; endPlayerTurn(game, rng); draw(); };
window.addEventListener("resize", layout);
layout();

// --- key: every unit type with its icon ---
const keyBtn = $("key"), keyPanel = $("keypanel");
const groups: [string, string[]][] = [
  ["Night Walkers (you)", ["mk2", "lmg", "spats", "mk3", "dsl14", "scout", "pioneer"]],
  ["Crown allies (AI)", ["line", "naval", "camel", "hussar"]],
  ["Ansar (enemy)", ["spear", "rifle", "emir"]],
];
keyPanel.innerHTML = groups.map(([g, ids]) => `<h3>${g}</h3>` + ids.map(id =>
  `<div class="kr"><canvas width="72" height="72" data-icon="${id}"></canvas><span>${CLASSES[id]!.name}</span></div>`).join("")).join("") +
  `<p class="kn">Dark enemy ring = unaware; orange ring = alert. Square outline = in square. Green bar = strength.</p><button id="keyx">Close</button>`;
keyPanel.querySelectorAll<HTMLCanvasElement>("canvas").forEach(cv => {
  const g = cv.getContext("2d")!, id = cv.dataset.icon!, side = CLASSES[id]!.side;
  g.fillStyle = side === "mahdist" ? "#222" : ["line", "naval", "camel", "hussar"].includes(id) ? "#5a6f8f" : "#a3262b";
  g.beginPath(); g.arc(36, 36, 32, 0, 7); g.fill();
  drawIcon(g, id, 36, 36, 32);
});
keyBtn.onclick = () => { keyPanel.hidden = !keyPanel.hidden; };
$("keyx").onclick = () => { keyPanel.hidden = true; };

import { abuKlea } from "../core/scenario_abuklea";
import { attack, cls, crewOf, createGame, DEFAULT_UNLOCKS, endTurn, inBounds, move, reachable, targetsFor, terrainAt, toggleSquare, unitAt } from "../core/game";
import { runAI } from "../core/ai";
import { Rng } from "../core/rng";
import { fromPixel, key, toPixel, type Hex } from "../core/hex";
import type { Unit } from "../core/types";

const canvas = document.getElementById("c") as HTMLCanvasElement;
const ctx = canvas.getContext("2d")!;
const info = document.getElementById("info")!;
const btnEnd = document.getElementById("end") as HTMLButtonElement;
const btnSq = document.getElementById("sq") as HTMLButtonElement;

const seed = Number(new URLSearchParams(location.search).get("seed") ?? Date.now() % 100000);
const unlockParam = new URLSearchParams(location.search).get("unlock");
const game = createGame(abuKlea, seed, unlockParam ? unlockParam.split(",") : DEFAULT_UNLOCKS);
const rng = new Rng(seed);
let selected: Unit | undefined;
let size = 24, ox = 0, oy = 0;

function layout() {
  const dpr = window.devicePixelRatio || 1;
  const w = canvas.clientWidth, h = canvas.clientHeight;
  canvas.width = w * dpr; canvas.height = h * dpr;
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  const W = game.scenario.width, H = game.scenario.height;
  size = Math.min(w / (Math.sqrt(3) * (W + 0.5)), h / (1.5 * H + 0.5));
  ox = (w - size * Math.sqrt(3) * (W + 0.5)) / 2 + size * Math.sqrt(3) / 2;
  oy = (h - size * (1.5 * (H - 1) + 2)) / 2 + size;
  draw();
}

const center = (hx: Hex) => { const p = toPixel(hx, size); return { x: p.x + ox, y: p.y + oy }; };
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
  ctx.clearRect(0, 0, canvas.clientWidth, canvas.clientHeight);
  const reach = selected && selected.side === "crown" ? reachable(game, selected) : new Map<string, number>();
  const targets = selected && selected.side === "crown" ? targetsFor(game, selected) : [];
  const wells = new Set(game.scenario.objectives.wells.map(key));
  for (let r = 0; r < game.scenario.height; r++) {
    for (let c = 0; c < game.scenario.width; c++) {
      const hx = { q: c - Math.floor(r / 2), r };
      const t = terrainAt(game, hx);
      const { x, y } = center(hx);
      hexPath(x, y, size - 0.5);
      ctx.fillStyle = t.color; ctx.fill();
      if (t.height !== 0) { // crude relief shading until real art lands
        ctx.fillStyle = t.height > 0 ? `rgba(255,255,255,${0.08 * t.height})` : "rgba(0,0,0,0.12)"; ctx.fill();
      }
      ctx.strokeStyle = "rgba(60,40,10,.35)"; ctx.stroke();
      if (reach.has(key(hx))) { hexPath(x, y, size - 2); ctx.fillStyle = "rgba(80,200,90,.35)"; ctx.fill(); }
      if (wells.has(key(hx))) { ctx.fillStyle = "#fff"; ctx.font = `${size * 0.6}px serif`; ctx.textAlign = "center"; ctx.fillText("≈", x, y + size * 0.2); }
    }
  }
  for (const u of game.units) {
    if (u.hp <= 0) continue;
    const { x, y } = center(u.pos);
    const crown = u.side === "crown";
    ctx.globalAlpha = cls(u).silent ? 0.75 : 1;
    ctx.beginPath(); ctx.arc(x, y, size * 0.62, 0, 7);
    ctx.fillStyle = crown ? "#a3262b" : "#222"; ctx.fill();
    ctx.lineWidth = u === selected ? 3 : 1.5;
    ctx.strokeStyle = u === selected ? "#ffe27a" : crown ? "#f2d6d6" : "#cfae6a"; ctx.stroke(); ctx.lineWidth = 1;
    ctx.fillStyle = "#fff"; ctx.font = `bold ${size * 0.7}px Georgia`; ctx.textAlign = "center";
    ctx.fillText(cls(u).glyph + (u.square ? "□" : ""), x, y + size * 0.25);
    ctx.globalAlpha = 1;
    // strength pips
    ctx.fillStyle = "#7fe08a"; ctx.fillRect(x - size * 0.55, y + size * 0.6, size * 1.1 * (u.hp / 10), 3);
    if (targets.includes(u)) { ctx.beginPath(); ctx.arc(x, y, size * 0.8, 0, 7); ctx.strokeStyle = "#ff4a3a"; ctx.lineWidth = 3; ctx.stroke(); ctx.lineWidth = 1; }
  }
  if (game.outcome !== "ongoing") {
    ctx.fillStyle = "rgba(0,0,0,.65)"; ctx.fillRect(0, 0, canvas.clientWidth, canvas.clientHeight);
    ctx.fillStyle = "#ffe9b0"; ctx.font = "bold 32px Georgia"; ctx.textAlign = "center";
    ctx.fillText(game.outcome === "victory" ? "Victory" : "Defeat", canvas.clientWidth / 2, canvas.clientHeight / 2);
  }
  updateHud();
}

function updateHud() {
  const last = game.log.length > 1 ? game.log.slice(-2).join(" · ") : "";
  const s = selected;
  const desc = s
    ? `<b>${s.name}</b> hp ${s.hp}/10 · ammo ${s.ammo}${cls(s).ammo2 ? "+" + s.ammo2 + " slugs" : ""}${cls(s).crew ? " · crew " + crewOf(s) + "/" + cls(s).crew : ""} · sup ${s.suppression}${s.square ? " · SQUARE" : ""}${s.jammed ? " · JAMMED" : ""} · ${terrainAt(game, s.pos).name}`
    : `${game.scenario.name}, ${game.scenario.date}. Tap a unit.`;
  info.innerHTML = `Turn ${game.turn}/${game.scenario.objectives.turnLimit}<br>${desc}<br><small>${last}</small>`;
  btnSq.disabled = !(s && s.side === "crown" && cls(s).canSquare && !s.acted);
  btnSq.textContent = s?.square ? "Break square" : "Form square";
  btnEnd.disabled = game.outcome !== "ongoing";
}

canvas.addEventListener("pointerdown", e => {
  if (game.outcome !== "ongoing" || game.active !== "crown") return;
  const rect = canvas.getBoundingClientRect();
  const h = fromPixel(e.clientX - rect.left - ox, e.clientY - rect.top - oy, size);
  if (!inBounds(game, h)) { selected = undefined; return draw(); }
  const there = unitAt(game, h);
  if (selected && selected.side === "crown") {
    if (there && targetsFor(game, selected).includes(there)) { attack(game, selected, there, rng); return draw(); }
    if (!there && move(game, selected, h)) return draw();
  }
  selected = there;
  draw();
});

btnSq.onclick = () => { if (selected) toggleSquare(selected); draw(); };
btnEnd.onclick = () => {
  selected = undefined;
  endTurn(game);
  if (game.outcome === "ongoing") runAI(game, rng);
  draw();
};
window.addEventListener("resize", layout);
layout();
(window as unknown as { __game: typeof game }).__game = game;

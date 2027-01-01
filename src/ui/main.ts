import { abuKlea } from "../core/scenario_abuklea";
import { armyCost, armyErrors, armyTokens, isHot, cyclePower, cls, crewOf, createGame, DEFAULT_LOADOUT, digIn, giveOrder, inBounds, move, maxRange, previewAttack, reachable, targetsFor, terrainAt, toggleSquare, unitAt, attack } from "../core/game";
import { endPlayerTurn } from "../core/ai";
import { CARRY, CLASSES, DEFAULT_BUDGET, DSL, HQ_RANKS, hqInfo, SQUAD, SQUAD_ORDER } from "../core/data";
import { Rng } from "../core/rng";
import { distance, fromPixel, key, toPixel, type Hex } from "../core/hex";
import { drawIcon } from "./icons";
import type { GameState, Loadout, Unit } from "../core/types";

const $ = <T extends HTMLElement>(id: string) => document.getElementById(id) as T;
const canvas = $<HTMLCanvasElement>("c"), ctx = canvas.getContext("2d")!;
const btnFire = $<HTMLButtonElement>("fire");
const btnOrder = $<HTMLButtonElement>("order");
const keyPanel = $("keypanel");
const info = $("info"), btnEnd = $<HTMLButtonElement>("end"), btnAct = $<HTMLButtonElement>("act");

const params = new URLSearchParams(location.search);
const seed = Number(params.get("seed") ?? Date.now() % 100000);
let game: GameState, rng: Rng;
let selected: Unit | undefined;
let target: Unit | undefined;
let hint = "";
let zoom = 1, panX = 0, panY = 0, base = 10;

// Command points: fielding fewer than 6 tokens banks points, spendable on more than 6 later.
const cpKey = "hod-command-points";
const getCP = () => { try { return Number(localStorage.getItem(cpKey) ?? 0); } catch { return 0; } };
const setCP = (n: number) => { try { localStorage.setItem(cpKey, String(n)); } catch { /* storage unavailable */ } };

const choice: Loadout = { ...DEFAULT_LOADOUT, picks: { ...DEFAULT_LOADOUT.picks } };
function refreshStart() {
  const cp = getCP();
  $("bud").textContent = String(choice.budget);
  const extra = Math.max(0, choice.budget - DEFAULT_BUDGET), saved = Math.max(0, DEFAULT_BUDGET - choice.budget);
  $("cp").textContent = `Command points banked: ${cp}. ` + (saved ? `Taking ${choice.budget} saves ${saved}.` : extra ? `Taking ${choice.budget} costs ${extra}.` : "");
  const errs = armyErrors(choice);
  const cost = armyCost(choice);
  $("total").className = errs.length ? "bad" : "";
  $("total").textContent = `${armyTokens(choice)} teams · ${cost}/${choice.budget} points` + (errs.length ? ` · ${errs[0]}` : "");
  $<HTMLButtonElement>("go").disabled = errs.length > 0 || extra > cp;
  $("hqrow").innerHTML = "HQ officer: " + HQ_RANKS.map(r =>
    `<button class="hq${r.rank === choice.hqRank ? " sel" : ""}" data-r="${r.rank}">${r.title} (${r.cost})</button>`).join("") +
    `<small>${hqInfo(choice.hqRank).radius}-hex command radius, +${4 * choice.hqRank}% attack` +
    `${choice.hqRank >= 3 ? ", faster rally" : ""}${hqInfo(choice.hqRank).orders ? `, ${hqInfo(choice.hqRank).orders} order(s)/turn` : ""}</small>`;
  $("squad").innerHTML = SQUAD_ORDER.map(id => {
    const n = choice.picks[id] ?? 0;
    return `<div class="sq"><span class="nm">${CLASSES[id]!.name} <small>(${SQUAD[id].cost} pts, max ${SQUAD[id].max})</small></span>` +
      `<button data-id="${id}" data-d="-1">−</button><span class="ct">${n}</span><button data-id="${id}" data-d="1">+</button></div>`;
  }).join("");
}
$("hqrow").onclick = e => { const b = (e.target as HTMLElement).closest<HTMLButtonElement>("button.hq"); if (b) { choice.hqRank = Number(b.dataset.r) as Loadout["hqRank"]; refreshStart(); } };
$("squad").onclick = e => {
  const b = (e.target as HTMLElement).closest<HTMLButtonElement>("button[data-id]");
  if (!b) return;
  const id = b.dataset.id!, n = (choice.picks[id] ?? 0) + Number(b.dataset.d);
  choice.picks[id] = Math.max(0, Math.min(SQUAD[id as keyof typeof SQUAD].max, n));
  refreshStart();
};
$("brief").textContent = abuKlea.briefing;
$<HTMLInputElement>("tokens").oninput = e => { choice.budget = Number((e.target as HTMLInputElement).value); refreshStart(); };
$<HTMLInputElement>("reg").onchange = e => { choice.regulator = (e.target as HTMLInputElement).checked; refreshStart(); };
document.querySelectorAll<HTMLButtonElement>(".acc").forEach(b => b.onclick = () => {
  choice.acclim = Number(b.dataset.a) as Loadout["acclim"];
  document.querySelectorAll(".acc").forEach(x => x.classList.toggle("sel", x === b));
});
document.querySelectorAll<HTMLButtonElement>(".opt").forEach(b => b.onclick = () => {
  choice.carry = b.dataset.carry as Loadout["carry"];
  document.querySelectorAll(".opt").forEach(x => x.classList.toggle("sel", x === b));
});
$("go").onclick = () => {
  setCP(Math.max(0, getCP() + (DEFAULT_BUDGET - choice.budget)));
  game = createGame(abuKlea, seed, { ...choice, picks: { ...choice.picks } });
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
  try { if (!localStorage.getItem("hod-help-seen")) { keyPanel.hidden = false; localStorage.setItem("hod-help-seen", "1"); } } catch { /* show help next time */ }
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
  const mr = mine ? maxRange(selected!) : 0;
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
      if (mr > 0 && distance(selected!.pos, hx) <= mr && distance(selected!.pos, hx) >= 1) { hexPath(x, y, S - 1); ctx.fillStyle = "rgba(70,130,230,.18)"; ctx.fill(); }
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
    if (u === target) { ctx.beginPath(); ctx.arc(x, y, S * 0.85, 0, 7); ctx.strokeStyle = "#ffd34a"; ctx.lineWidth = 4; ctx.stroke(); ctx.lineWidth = 1; }
    else if (targets.includes(u)) { ctx.beginPath(); ctx.arc(x, y, S * 0.8, 0, 7); ctx.strokeStyle = "#ff4a3a"; ctx.lineWidth = 3; ctx.stroke(); ctx.lineWidth = 1; }
  }
  for (const p of game.pending) { // dust cloud: reinforcements arrive here next enemy turn
    const { x, y } = center(p.hex);
    ctx.beginPath(); ctx.arc(x, y, S * 0.9, 0, 7); ctx.fillStyle = "rgba(150,110,60,.55)"; ctx.fill();
    ctx.strokeStyle = "#ff8a3a"; ctx.setLineDash([4, 3]); ctx.lineWidth = 2; ctx.stroke(); ctx.setLineDash([]); ctx.lineWidth = 1;
    ctx.fillStyle = "#fff"; ctx.font = `bold ${S * 0.55}px Georgia`; ctx.textAlign = "center"; ctx.fillText(`+${p.classes.length}`, x, y + S * 0.2);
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
  const last = hint || (game.log.length > 1 ? game.log.slice(-2).join(" · ") : "");
  const aware = game.units.filter(u => u.hp > 0 && u.side === "mahdist" && u.alert).length;
  const foes = game.units.filter(u => u.hp > 0 && u.side === "mahdist").length;
  let desc = `${game.scenario.name}, ${game.scenario.date}. Tap a unit; drag to pan, pinch or wheel to zoom.`;
  if (s) {
    const c = cls(s);
    const dsl = c.dsl ? ` · ${DSL.fps[s.power]} fps · gas ${s.gas}` : "";
    desc = `<b>${s.name}</b> hp ${s.hp}/10 · ammo ${s.ammo}${c.ammo2 ? "+" + s.ammo2 + " slugs" : ""}${dsl}${c.crew ? " · crew " + crewOf(s) + "/" + c.crew : ""} · sup ${s.suppression}${s.square ? " · SQUARE" : ""}${s.jammed ? " · JAMMED" : ""} · ${terrainAt(game, s.pos).name}`;
  }
  info.innerHTML = `Turn ${game.turn}/${game.scenario.objectives.turnLimit} · Water ${game.water} · ${CARRY[game.loadout.carry].label} · ${isHot(game) ? "Heat of the day · " : ""}Foe ${foes} (${aware} alert)${game.orders ? ` · Orders ${game.orders}` : ""}<br>${desc}<br><small>${last}</small>`;
  const can = s && s.controller === "player" && !s.acted;
  btnAct.style.display = can && (cls(s!).canSquare || cls(s!).dig || cls(s!).dsl) ? "" : "none";
  btnAct.textContent = s && cls(s).dsl ? `Power ${s.power + 1}/3` : s && cls(s).dig ? "Dig in" : "Square";
  btnEnd.disabled = game.outcome !== "ongoing";
  btnOrder.style.display = game.orders > 0 && selected && selected.controller === "player" && selected.acted && selected.id !== "nw-hq" ? "" : "none";
  btnOrder.textContent = `Order (${game.orders})`;
  btnFire.style.display = target && selected && selected.controller === "player" && !selected.acted ? "" : "none";
  btnFire.textContent = target ? "Fire" : "Fire";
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
  tapHex(hexAt(e.clientX - rect.left, e.clientY - rect.top));
}

function tapHex(h: Hex) {
  if (!game || game.outcome !== "ongoing" || game.active !== "crown") return;
  if (!inBounds(game, h)) { selected = undefined; target = undefined; return draw(); }
  const there = unitAt(game, h);
  const sel = selected && selected.controller === "player" ? selected : undefined;
  if (sel && there && there.side !== sel.side) {
    if (targetsFor(game, sel).includes(there)) {
      if (target === there) return fire();
      target = there; hint = previewText(sel, there);
      return draw();
    }
    target = undefined;
    hint = whyNot(sel, there);
    return draw();
  }
  if (sel && !there && move(game, sel, h, rng)) { target = undefined; hint = ""; return draw(); }
  selected = there; target = undefined;
  hint = there ? "" : "";
  draw();
}

function previewText(a: Unit, d: Unit): string {
  const p = previewAttack(game, a, d);
  if (!p) return "";
  const dmg = p.min === p.max ? `${p.min}` : `${p.min}-${p.max}`;
  return `Target: ${d.name} (hp ${d.hp}, ${p.d} hex${p.d > 1 ? "es" : ""}). Expected damage ${dmg} of ${d.hp} · ${p.cost}${p.noise === 0 ? " · silent" : ""}. Tap it again or press Fire.`;
}

function whyNot(a: Unit, d: Unit): string {
  const dist = distance(a.pos, d.pos), c = cls(a), mr = maxRange(a);
  const who = `${d.name} (hp ${d.hp}, ${dist} hexes away)`;
  if (a.acted) return `${a.name} has already acted this turn. ${who}`;
  if (a.jammed) return `${a.name} is jammed. ${who}`;
  if (c.setup && a.moved > 0) return `${a.name} cannot fire after moving. ${who}`;
  if (mr === 0) return `${a.name} has no ranged shot${a.ammo <= 0 && c.rangeM > 0 ? " (out of ammo)" : ""}; move next to ${d.name} to attack in melee. ${who}`;
  if (dist > mr) return `Out of range: ${who}, but ${a.name} reaches ${mr}. Move closer (green hexes) so the target is inside the blue area.`;
  return `Cannot target ${who}.`;
}

function fire() {
  if (!selected || !target || selected.acted) return;
  attack(game, selected, target, rng);
  target = undefined; hint = "";
  draw();
}

btnAct.onclick = () => {
  if (!selected) return;
  const c = cls(selected);
  if (c.dsl) cyclePower(selected); else if (c.dig) digIn(selected); else toggleSquare(selected);
  draw();
};
btnFire.onclick = fire;
btnOrder.onclick = () => { if (selected && giveOrder(game, selected)) { hint = `${selected.name} acts again.`; } else hint = "No order available: the unit must be inside the HQ's command radius."; draw(); };
btnEnd.onclick = () => { selected = undefined; target = undefined; hint = ""; endPlayerTurn(game, rng); draw(); };
(window as unknown as { __tapHex: typeof tapHex }).__tapHex = tapHex;
window.addEventListener("resize", layout);
layout();

// --- key: every unit type with its icon ---
const keyBtn = $("key");
const groups: [string, string[]][] = [
  ["Night Walkers (you)", ["hq", "mk2", "lmg", "spats", "mk3", "dsl14", "scout", "pioneer"]],
  ["Crown allies (AI)", ["line", "naval", "camel", "hussar"]],
  ["Ansar (enemy)", ["spear", "rifle", "emir"]],
];
const HELP = `<h3>How to play</h3><ol class="hp">
<li><b>Select</b> one of your red units by tapping it. Green hexes show where it can move; the blue area shows how far it can shoot.</li>
<li><b>Move</b> by tapping a green hex. A unit can move and then fire, but not fire and then move.</li>
<li><b>Shoot</b> by tapping an enemy inside the blue area. A red ring marks enemies you can hit. The first tap shows the expected damage; tap it again or press <b>Fire</b>.</li>
<li><b>Can't shoot?</b> Tap the enemy anyway and the bar at the bottom tells you why (out of range, no ammo, jammed, or already acted).</li>
<li><b>Action</b> button: change DSL-14 power, dig in (pioneers) or form square (infantry). <b>End turn</b> lets everyone else move.</li>
<li><b>Dust clouds</b> (+N) mark Ansar reinforcements arriving next turn. Stand on an entry point to deny it.</li>
<li><b>Heat:</b> from mid-morning, troops fresh from Canada fight worse, move a hex less and drink more water. Seasoned and hardened troops suffer less.</li>
<li><b>Win</b> by holding a wells hex (the blue ≈ hexes) before the water meter runs out. Unaware (dim) enemies notice you at about 7 hexes, less in scrub, wadi or rock. Loud shots wake nearby enemies; the DSL-14 on low or medium power does not.</li></ol>`;
keyPanel.innerHTML = HELP + groups.map(([g, ids]) => `<h3>${g}</h3>` + ids.map(id =>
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

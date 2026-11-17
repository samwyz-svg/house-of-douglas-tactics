// Line pictograms for every unit class, drawn on a canvas. Programmer art, but each class reads at a glance.
type Ctx = CanvasRenderingContext2D;

const L = (c: Ctx, x1: number, y1: number, x2: number, y2: number) => { c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2); c.stroke(); };
const O = (c: Ctx, x: number, y: number, r: number, fill = false) => { c.beginPath(); c.arc(x, y, r, 0, Math.PI * 2); fill ? c.fill() : c.stroke(); };

/** Rifle silhouette pointing right, in a -1..1 box. */
function rifle(c: Ctx, u: number, o: { len?: number; thick?: number; bayonet?: boolean } = {}) {
  const len = o.len ?? 0.95;
  c.lineWidth = u * 0.13 * (o.thick ?? 1);
  L(c, -0.7 * u, 0.2 * u, len * u, -0.1 * u);                       // barrel
  c.lineWidth = u * 0.13;
  L(c, -0.7 * u, 0.2 * u, -0.95 * u, 0.5 * u);                      // stock
  L(c, -0.1 * u, 0.1 * u, -0.2 * u, 0.4 * u);                       // grip
  if (o.bayonet) { c.lineWidth = u * 0.08; L(c, len * u, -0.1 * u, (len + 0.35) * u, -0.18 * u); }
}
const dots = (c: Ctx, u: number, n: number) => { for (let i = 0; i < n; i++) O(c, (-0.35 + i * 0.35) * u, 0.78 * u, u * 0.09, true); };

const ICONS: Record<string, (c: Ctx, u: number) => void> = {
  // Night Walkers
  hq:    (c, u) => { c.lineWidth = u * 0.12; L(c, -0.5 * u, 0.9 * u, -0.5 * u, -0.9 * u);                                   // pennant on a staff
                     c.beginPath(); c.moveTo(-0.5 * u, -0.9 * u); c.lineTo(0.5 * u, -0.55 * u); c.lineTo(-0.5 * u, -0.2 * u); c.closePath(); c.fill();
                     L(c, 0.15 * u, 0.9 * u, 0.9 * u, -0.1 * u); L(c, 0.05 * u, 0.55 * u, 0.4 * u, 0.7 * u); },                // sword
  mk2:   (c, u) => { rifle(c, u); dots(c, u, 3); },                                   // rifle + three men
  lmg:   (c, u) => { rifle(c, u, { thick: 1.3 }); c.lineWidth = u * 0.1;
                     L(c, 0.35 * u, -0.02 * u, 0.15 * u, 0.55 * u); L(c, 0.35 * u, -0.02 * u, 0.6 * u, 0.55 * u);   // bipod
                     c.setLineDash([u * 0.12, u * 0.1]); L(c, -0.3 * u, 0.25 * u, -0.3 * u, 0.75 * u); c.setLineDash([]); // belt
                     O(c, -0.3 * u, 0.82 * u, u * 0.1, true); },
  spats: (c, u) => { rifle(c, u, { len: 0.6, thick: 2.4 }); c.lineWidth = u * 0.09;
                     L(c, 0.75 * u, -0.1 * u, 1.0 * u, -0.45 * u); L(c, 0.8 * u, -0.05 * u, 1.05 * u, -0.05 * u); L(c, 0.75 * u, 0 * u, 1.0 * u, 0.35 * u); }, // spread burst
  mk3:   (c, u) => { rifle(c, u, { len: 1.05 }); c.lineWidth = u * 0.1; c.strokeRect(-0.15 * u, -0.38 * u, 0.55 * u, 0.2 * u); }, // long barrel + scope
  dsl14: (c, u) => { rifle(c, u, { thick: 0.7 }); c.lineWidth = u * 0.1; O(c, -0.55 * u, 0.55 * u, u * 0.22);              // gas bottle
                     c.lineWidth = u * 0.07; c.beginPath(); c.arc(1.05 * u, -0.1 * u, u * 0.18, -1, 1); c.stroke(); },        // faint "pfft"
  scout: (c, u) => { c.lineWidth = u * 0.13; c.beginPath(); c.arc(0.1 * u, 0, u * 0.7, -1.2, 1.2); c.stroke();              // crossbow prod
                     L(c, 0.1 * u + Math.cos(-1.2) * 0.7 * u, Math.sin(-1.2) * 0.7 * u, 0.1 * u + Math.cos(1.2) * 0.7 * u, Math.sin(1.2) * 0.7 * u);
                     L(c, -0.8 * u, 0, 0.9 * u, 0); L(c, 0.9 * u, 0, 0.65 * u, -0.18 * u); L(c, 0.9 * u, 0, 0.65 * u, 0.18 * u); },
  pioneer: (c, u) => { c.lineWidth = u * 0.14; L(c, -0.7 * u, 0.8 * u, 0.7 * u, -0.8 * u); L(c, 0.7 * u, 0.8 * u, -0.7 * u, -0.8 * u);   // crossed
                       c.lineWidth = u * 0.12; L(c, 0.35 * u, -0.95 * u, 0.95 * u, -0.45 * u); O(c, -0.7 * u, -0.8 * u, u * 0.2); },  // pick and shovel heads
  // Crown regulars
  line:  (c, u) => { rifle(c, u, { bayonet: true }); dots(c, u, 3); c.lineWidth = u * 0.1; },
  naval: (c, u) => { c.lineWidth = u * 0.12; for (const y of [-0.3, 0, 0.3]) L(c, -0.1 * u, y * u, 0.95 * u, y * u);              // Gardner barrels
                     O(c, -0.45 * u, 0.4 * u, u * 0.38); L(c, -0.45 * u, 0.4 * u, -0.45 * u, 0.4 * u); },
  camel: (c, u) => { c.lineWidth = u * 0.13; c.beginPath(); c.moveTo(-0.9 * u, 0.5 * u); c.lineTo(-0.7 * u, -0.1 * u); c.quadraticCurveTo(-0.45 * u, -0.7 * u, -0.1 * u, -0.1 * u);
                     c.lineTo(0.4 * u, -0.1 * u); c.lineTo(0.7 * u, -0.7 * u); c.lineTo(0.95 * u, -0.6 * u); c.stroke();
                     L(c, -0.6 * u, -0.1 * u, -0.6 * u, 0.7 * u); L(c, 0.3 * u, -0.1 * u, 0.3 * u, 0.7 * u); },
  hussar: (c, u) => { c.lineWidth = u * 0.14; c.beginPath(); c.moveTo(-0.8 * u, 0.8 * u); c.quadraticCurveTo(0.5 * u, 0.5 * u, 0.9 * u, -0.8 * u); c.stroke(); L(c, -0.95 * u, 0.55 * u, -0.5 * u, 0.9 * u); },
  // Ansar
  spear: (c, u) => { c.lineWidth = u * 0.12; L(c, -0.8 * u, 0.8 * u, 0.55 * u, -0.55 * u);
                     c.beginPath(); c.moveTo(0.95 * u, -0.95 * u); c.lineTo(0.35 * u, -0.7 * u); c.lineTo(0.7 * u, -0.35 * u); c.closePath(); c.fill(); },
  rifle: (c, u) => { rifle(c, u); c.lineWidth = u * 0.1; c.beginPath(); c.arc(0.1 * u, -0.55 * u, u * 0.28, 0.6, 5.7); c.stroke(); }, // rifle + crescent
  emir:  (c, u) => { c.lineWidth = u * 0.13; c.beginPath(); c.arc(0, -0.15 * u, u * 0.6, 0.5, 5.8); c.stroke();                       // crescent
                     L(c, 0.75 * u, -0.9 * u, 0.75 * u, 0.9 * u); c.beginPath(); c.moveTo(0.75 * u, -0.9 * u); c.lineTo(0.2 * u, -0.7 * u); c.lineTo(0.75 * u, -0.45 * u); c.fill(); }, // banner
};

export function drawIcon(c: Ctx, classId: string, x: number, y: number, r: number, color = "#fff") {
  const f = ICONS[classId];
  c.save();
  c.translate(x, y);
  c.strokeStyle = color; c.fillStyle = color; c.lineCap = "round"; c.lineJoin = "round";
  if (f) f(c, r * 0.78);
  else { c.font = `bold ${r}px Georgia`; c.textAlign = "center"; c.fillText("?", 0, r * 0.3); }
  c.restore();
}

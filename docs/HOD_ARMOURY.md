# HoD Armoury and Force Notes (from the user's capability summary and ToE)

Source material is the user's own lore. Items marked **[TBC]** are unresolved. Nothing here is implemented in code yet.

## Decisions log
| Topic | Decision |
|---|---|
| First playable slice | Keep **Abu Klea, 1885** |
| Player force | **Night Walkers only**; Crown and native troops are AI allies |
| Rifle issue | **Mark 2 for most riflemen, Mark 3 for DSL-14 designated marksmen** (the ToE currently says all Mark 3; to be corrected) |
| Magazine | **30-round top magazine** on the Mark series. The earlier 10-round box/clip notes are superseded **[TBC: which gen is .45E?]** |
| Force character | Very few, VERY well equipped: "the Zulu problem, multiplied". Challenge is numbers, ammunition and logistics, not gun duels |
| Air rifle | The air rifleman class is the **DSL-14**, nitrogen-fed, silent (confirmed by the user: the ".50" was misremembered) |
| Scale | 50 m hex proposed; rework not yet approved **[TBC]** |
| Map token | One token = a fire team (3) or section (12), c. 14-20 tokens in the fighting echelon |

## Force character and design implications (from the user)
- The Night Walkers are a **skilled engineering brigade**, deployed mainly to **train locals in combat tactics, find water
  and defend wells**. They are not a general line force.
- **Concentration:** the overall force is about 130 men, but only a smaller slice can be concentrated at one place and time
  (remainder guard fixed sites, wagons, water works and so on). Roster of c. 14-20 tokens; each mission has a deployment
  cap (about 6-8 tokens suggested for Abu Klea) **[TBC: what limits concentration]**.
- **Preparation phase:** **per scenario**. Scenario data carries an optional `prep` block (turns, engineering points)
  for digging in, dugouts, charges, water towers and wire; some scenarios have none.
- **Training locals:** campaign layer. Instructors are assigned between missions; trained locals arrive later as stronger
  AI-controlled allies. The player commands the Night Walkers only.
- **Water:** a **core mechanic**. Wells and wagons hold water, units and allies consume it each turn, losing the wells loses
  the mission, and scout/survey actions can find new sources.

- **Armourer's truck (strategic asset):** one per detachment, diesel-electric (has crossed Australia). Not a battle token.
  It sets the supply pool for a mission (ammunition, drums, nitrogen, barrels, demolition stocks) and repairs and refits
  between battles; lost or cut off means a short-supplied next battle. In some scenarios it may appear as a parked asset.
- **Loadout and carry level (user proposal, adopted):** before each engagement the player chooses equipment and carry
  level. Light and fast means less ammunition (so it runs out sooner) and fewer heavy weapons; heavy means more
  ammunition and heavy weapons but slower. Weight comes from the user's data (for example about 3.4 lb per 30 rounds,
  Mark 2 combat load ~12 lb, LMG ~24 lb). Limits: the truck's carrying capacity, and Crown allotment.

## Rulings from the last question round
- **Token cap is a difficulty setting; default 6.** Fielding fewer than 6 saves command points that accumulate and can be
  spent later to field more than 6 in bigger battles.
- **SPATS-25:** both by round type: canister short (full effect adjacent, falling off to 2 hexes), slug long (5 hexes).
- **Heavy carry** slows movement only (no fatigue).
- **Mist-Wagon = the armourer's / supply truck** (the strategic asset; it supplies nitrogen and kit).
- **Mark 3 regulator is an upgrade.** Pressure vs shots uses the stored-gas model below.

## Pressure and gas model (used in code: `bottleGas`)
Stored expansion energy scales as P x ln(P / P0). Relative to a 5,000 psi charge: 4,500 psi = 0.88, 3,000 psi = 0.55,
2,000 psi = 0.34. A regulator is modelled as +25% usable shots per bottle (steadier pressure, less wasted blow-down).
One 500 cc bottle at 5,000 psi unregulated = 100 gas units. Shot cost: low (~600 fps) 4, mid (~1,000 fps) 11, top
(~1,500 fps) 25, i.e. about 25 / 9 / 4 shots per bottle. A unit carries two bottles (200 units). Placeholders.

## Order of battle: point-buy (user request, built)
- Difficulty is a **points budget** (default 70, 40 to 120). Choosing less than 70 banks the difference as command points;
  choosing more spends banked points.
- **HQ is variable:** Lt (8 pts), Capt (11), Maj (14), Lt Col (18), Col (22). Higher rank means a larger command radius
  (2 to 6 hexes), +4% attack per rank for units inside it, faster suppression recovery from Maj, and HQ **orders** (an extra
  action for a unit that has already acted) at Lt Col (1 per turn) and Col (2). If the HQ falls, command bonuses stop.
- **Teams** (placeholder costs/limits): Mark 2 rifle 8 (max 4), LMG 12 (2), SPATS 12 (2), Mark 3 marksman 12 (2),
  DSL-14 marksman 11 (2), scouts 8 (2), pioneers 8 (2). Each marksman team picks its own weapon, so Mark 3 and DSL-14
  teams can be fielded together. Regulator upgrade +3 pts. Up to 12 teams (deployment hexes).

## Cartridge
.45 Douglas Express, shared by rifles and LMG. Type A 300 gr (ranging post calibrated to it); Type B V-steel 275 gr at
2,680 fps, about 4,386 ft-lbs, "barrier blind" (cover and light plate give little protection).

## Rifles (shared action, 30-round top magazine, thumbhole stock, riser rail)
| | Mark 1 | Mark 2 | Mark 3 |
|---|---|---|---|
| Role | long-range service | standard infantry | suppressed precision |
| Barrel / length | 30.6" / ~47" | 26" / ~33" bullpup | 36" integral suppressor / ~38" |
| Weight unloaded / combat | ~10.5 / ~14 lb | ~8.2 / ~12 lb | ~11.5 / ~15 lb |
| Fire modes | safe, single, burst, auto | safe, single, burst (2-3, ~400 rpm), auto (~575 rpm) | safe, single, burst; no auto |
| Optic | ladder iron, 800 yd | 4x fixed + iron backup | 3-10x variable, slewing mount |
| Effective range | ~600 yd | ~800 yd | 1,200+ yd (magnifiers to ~30x practical) |
| Suppression | optional detachable | optional detachable | integral, ~28-32 dB |

Mark 3 regulator is described inconsistently (two positions vs three) **[TBC]**.

## Other weapons
- **LMG:** bullpup, 28" barrel, 100-round belt, iron sights to 600 yd, three barrels per gun, barrel change under 10 s,
  muzzle brake blasts left (number two stands left rear), ~24 lb.
- **SPATS-25:** 25 mm; canister, breaching slug, HE-frag (controlled), AP-25C (controlled); gas or pump with one clearance
  drill; bayonet lug on every barrel. Close range 0-40 m **[TBC vs "man-sized at 100 yd"]**. Awaiting spring proof.
- **DSL-14 rod rifle** (three power settings) and **DSL-CX repeating crossbow** (1 s reset): silent arms drawing
  nitrogen from the **Mist-Wagon** supply **Working assumption (user recalls it as correct): the ".50 air rifle" is the DSL-14.** Its shots draw on Mist-Wagon nitrogen; verify against the DSL-14 specification when available..
- **DSL-14 Pneumatic Precision Rifle. DATA STATUS (latest correction supersedes earlier estimates):** the Project files give
  no caliber, pressure or ballistics. Given figures: 7 mm hardened steel rod in a lead sabot, 6-round drum, three settings
  about 600 / 1,000 / 1,500 fps. **Assumed, not canon:** rod about 7 x 50 mm, roughly 15 g (230 gr) before the sabot
  (arithmetic checked: steel volume gives ~15 g). Estimated muzzle energy: ~185 / ~510 / ~1,150 ft-lbs; estimated effective
  range: 50-75 yd / 100-150 yd / 200-250 yd (300 yd outside limit). At 50 m per hex: ~1 / 2-3 / 4 hexes (max ~5-6).
  Drag sheds rod speed fast; past ~250 yd drop and wind outrun judgement. At the top setting it carries about a quarter of
  the Type B's energy: lethal to a man but does not defeat hard cover as the .45 does. Top setting drains the 500 cc bottle
  quickly; 1,000 fps is the expected working setting. **Charge pressure (user's design intent): about 5,000 psi (~345 bar), at the top of modern hunting-airgun practice.**
  Crude estimate for one 500 cc bottle (isothermal ~100 kJ, assuming 5-8% delivered): top setting ~3-5 shots, 1,000 fps
  ~7-11, 600 fps ~20-30 (two bottles double that); +-50%. Placeholders until real data. A 15 g rod at 1,500 fps would
  exceed the best modern big-bore airguns, so the top setting is a stretch.
  Settings 600 and 1,000 fps are subsonic (speed of sound ~1,125 fps), 1,500 fps is supersonic and therefore not silent.
  **Design intent (user):** built for woody terrain; engages targets at **medium range** and **precludes their awareness of
  the assault** (silent kills keep the enemy unaware). Less suited to open desert but brought along anyway; value depends on
  concealment (scrub, rock, wadi) and on night/dusk conditions (the unit is the Night Walkers).
  Relayed spec notes:
  6-round detachable revolver drum; three regulator settings, about 600 / 1,000 / 1,500 fps; 7 mm hardened steel rod in a
  lead sabot; operator carries two 500 cc nitrogen bottles plus a 5-litre refuel bottle. Companion is the DSL-CX repeating
  crossbow on the same nitrogen supply. Effective range, sighting and weight unknown. **Resolved:** the earlier ".50 air rifle" was a misremembering; the
  air rifleman is the DSL-14 (7 mm rod).
- **DSL-CX repeating crossbow. PLANNING FIGURES, not canon.** Given in the papers: 300 lb draw, one-second reset,
  nitrogen-driven. Assumed: ~14" power stroke and the bolt. Estimates: ~200 ft-lbs at the string (about 55-60% of
  draw x stroke); 300 gr ~550 fps, 400 gr ~470 fps (planning bolt), 600 gr ~390 fps; 6-round cassette (~6 bolts in 6-8 s).
  Effective range 75-100 yd (best inside 60), flat to 50 yd, ~1 ft low at 75, 3-4 ft low at 100; not aimed beyond
  150 yd. Kills a man; will not defeat plate or hard cover like the .45E. Quiet, not silent (limbs, cams, nitrogen
  turbine). Heavy (weight unknown). In game: range 2 hexes (full effect inside 1), attack 4, 12 rounds, 5 nitrogen per
  shot, shots alert enemies only within 2 hexes. **Intent (user): a quick-firing, very heavy draw crossbow**, so each
  attack action looses a rapid volley of 2 bolts (each at 80% power, 5 nitrogen each), limited by cassette rounds and gas.
- **VX-7 Charger** (heavy weapon, 1 in issue, 9,000 rds) **[TBC: role]**.
- **HVN-40:** 40 mm hypervelocity penetrator for existing naval guns. ACN-203 and TRP-450 torpedo in hand at Vickers
  Armstrong; electric rotary cannon family intended; dirigible programme not yet opened.
- **Sidearms:** helical-magazine pistol (40 rounds); .50 pistol (12 rounds).
- **Blades:** Grade 2 Vanadium Damascus standard, Grade 3 (nitrided point) for armour and glass.

## Strengths / weaknesses to turn into mechanics
- One cartridge, interchangeable parts; works with gloves and in the dark; dust/seawater/wet-cold proofed.
- Heavy: 30-round magazine about 3.4 lb of ammunition; Mark 2 combat load ~12 lb, LMG ~24 lb. Tiring and ammunition-costly.
- Silent arms tied to nitrogen supply. HE-frag and AP-25C are controlled natures (limited issue, unsafe in confined spaces).
- Gaps in the papers: body protection, signals, mounted/vehicle doctrine, indirect fire below naval guns.

## Night Walkers ToE (c. 1898) in brief
130 men: 100 fighting (HQ 6; two rifle platoons of 27, each two 12-man sections of three 3-man fire teams plus two SPATS
bearers; scout section of 12; demolition/pioneer 8; heavy weapons and guard 20) plus 30 support and train. About 14,000
rounds of .45E for about 116 long arms (~120 each). Open rulings: 7 new support posts; Train 22 vs 23; rifle/LMG holding
convention; transport and animal scale; commanding officer and platoon lieutenants. Full source is the user's own
ToE document (not duplicated here).

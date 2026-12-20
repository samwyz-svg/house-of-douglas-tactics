# Design Review: What We're Building, and What Other Tactics Games Teach Us

Written after the first playable slice (Abu Klea, point-buy, DSL-14, alerts, water). The goal is to check every major
choice against games that have solved similar problems, and to decide which of their choices fit this game.

## 1. What we are actually building

Stripped of detail, the game is:

- **A small, elite, expensive force against overwhelming numbers** ("the Zulu problem, multiplied"). The Night Walkers
  are about 130 men, an engineering brigade that trains locals, finds water and defends wells, and only part of it can be
  concentrated anywhere.
- **Anachronistic weapons in real history.** HoD kit (Mark 2/3, LMG, SPATS-25, DSL-14, DSL-CX) in the Sudan of 1885
  and 1898, then the Boer War.
- **Logistics and politics as the real opponent.** Ammunition weight, water, nitrogen, the armourer's truck, Crown
  orders and Crown Favour limit what you can do far more than enemy rifles do.
- **A phone game with real art and a real story.**

That combination is unusual. Most "elite few against many" games (XCOM, Into the Breach) make the many dangerous one by
one. Here the many are individually weak, so danger has to come from numbers, attrition and scarcity. That shapes almost
every recommendation below.

## 2. The games worth learning from

| Game | What it chose | Wise for us? |
|---|---|---|
| **Final Fantasy Tactics / Tactics Ogre** | Named individuals, jobs, height, initiative (CT) turn order, a strong political story | **Story, named characters, political intrigue: yes.** CT initiative and isometric 3D art: no. Too much art and too slow on a phone. |
| **Panzer General / Panzer Corps / Order of Battle** | Unit = formation with strength steps; core army carries over; prestige buys replacements | **Yes, and we already use it.** Prestige maps onto Crown Favour. |
| **Unity of Command** | Supply is the game; clean, readable map; short scenarios | **Yes.** Make supply and ammunition visible on the map, not just in numbers. |
| **XCOM (2012, XCOM 2)** | Few elites, overwatch, permadeath, base layer | **Overwatch and injuries: yes** (our advance fire is a form of overwatch). **Raw hit-chance percentages: no.** Players hate a 95% miss. Our damage-range preview is better. **Hard mission timers: use sparingly.** Players disliked them in XCOM 2; our water meter is a timer, so it must feel like logistics, not a stopwatch. |
| **Jagged Alliance 2** | Hired mercenaries with personalities, pay and contracts; gear choice; interrupts | **Very relevant: your force is a mercenary company.** Named men with traits, gear choice per mission and the cost of losing people all fit. |
| **Battle Brothers** | Mercenary company economy, contracts, hex grid, fatigue, morale and rout, permadeath, ammunition for ranged units | **The closest model for the campaign layer and for morale.** Its morale and rout rules are what make fights against large numbers work. |
| **BattleTech (HBS)** | Mercenary company, contracts, faction reputation, salvage, heat as a resource | **Faction reputation maps onto Crown Favour.** Heat is a good model for LMG barrel heat. |
| **Into the Breach** | Tiny maps, enemy intent shown before it acts, little randomness, short missions | **Telegraphed enemy intent and small, readable maps: yes**, especially on a phone. Full determinism: no, war needs some uncertainty. |
| **Shadow Tactics / Desperados III** | Vision cones, noise radii, bodies found raise alarms | **Yes for the DSL-14 and DSL-CX.** Our alert system is invisible to the player today; these games show why it must be drawn on the map. |
| **Combat Mission / Close Combat** | Realistic ranges, line of sight and spotting decide everything | **Spotting and line of sight: yes.** Without them, realistic ranges collapse into "the longest gun wins" (we already saw the Mark 3 win from across the map). Full simulation depth: no, not on a phone. |
| **Ultimate General: Civil War** | Historical battles, morale, ammunition supply wagons, reputation between battles | **Ammunition wagons and morale: yes.** Supports our ammo and truck ideas. |
| **They Are Billions** | Prepare defences, then survive hordes | **Supports our per-scenario prep phase.** An engineering brigade should win by digging in before the wave. |
| **Advance Wars / Wargroove** | Fast turns, very readable units, commander powers | **Commander powers map onto HQ ranks and orders.** Their speed and clarity are the standard to hit on a phone. |
| **Battle for Wesnoth** | Open-source hex tactics, units and scenarios in data files | **Yes: move units and scenarios out of code into data files** so content can grow without engine changes. |
| **The Banner Saga** | Story choices, caravan supplies, morale, losses that stay | **Yes for the political and story layer.** Choices with lasting cost are what make intrigue matter. |

## 3. Our choices, judged

### Keep
1. **Hex grid, strength steps, suppression, entrenchment, zone of control.** Proven across Panzer General and Battle
   Brothers, and readable on a phone.
2. **Logistics as the main constraint** (ammunition, water, nitrogen, carry level, the truck). This is the right answer
   to the "elite few" problem, and few games do it, so it is a real identity.
3. **Damage preview instead of hit percentages.** Better than XCOM's approach.
4. **Overwatch-style advance fire.** Essential when the enemy has to cross open ground.
5. **Per-scenario preparation phase.** Fits an engineering brigade and the They Are Billions rhythm.
6. **TypeScript now, rules separate from rendering.** Lets us iterate and test here; a Godot port stays possible.
7. **Top-down painted tokens** (your artist's style). Far cheaper than FFT-style isometric sprites with facings and
   animation, and it reads well at phone size.

### Change
1. **Add line of sight and spotting, and draw them.** This is the biggest gap. Our ranges are realistic (up to 22 hexes)
   but nothing blocks a shot, so long guns dominate and stealth is invisible. Ridges and rock should block sight; the
   player should see which enemies can see them, and which hexes are concealed.
2. **Add morale and rout.** Fights against hordes are won by breaking units, not by killing every token. Battle Brothers
   and Ultimate General both depend on this. It also cuts enemy token counts and AI turn time on a phone.
3. **Show enemy intent.** Alerted enemy units should show where they are heading (Into the Breach). On a small screen,
   this is worth more than any other UI feature.
4. **Make the token a team with a named leader, not just a team.** Today we lost the FFT side: tokens are anonymous.
   The Battle Brothers and Jagged Alliance answer is that each token is led by a named character with traits and
   experience, and the men inside it are a casualty list with names from your ToE. That gives story weight without
   needing a token per soldier.
5. **Fewer currencies.** We now have points budget, command points, Crown Favour, research, water, ammunition and gas.
   Players cope with about three. Suggested: **Crown Favour** (political: budget, permissions, controlled weapons),
   **Supply** (material: ammunition, nitrogen, water; set by the truck) and **Research** (unlocks). Command points fold
   into Favour.
6. **Separate campaign from skirmish.** Flames of War point-buy suits one-off battles. A campaign should use the
   persistent roster (Panzer General core, Battle Brothers company): losses are permanent, replacements cost Favour, and
   the "budget" is the Crown's allotment of how many teams you may concentrate. HQ rank should be earned by promotion in
   the campaign and bought only in skirmish.
7. **Portrait-shaped, smaller maps.** A 24 x 16 landscape map needs constant panning in portrait. Phone-first maps
   should be taller than wide (for example 14 x 20), or split a battle into phases on smaller maps.
8. **Save and resume.** A phone game must survive being closed mid-battle. We have none.

### Drop or defer
1. **FFT's initiative-based turn order.** Side-by-side turns (Panzer General, Advance Wars) are faster on a phone and
   suit large enemy numbers.
2. **Isometric 3D height.** Keep height as a rule, shown with shading and small markers in top-down view.
3. **Full simulation of every lore figure.** Keep the numbers you've given (velocities, energies, gas) in the docs and
   translate them into a few clear game stats. Players should feel "quiet, short, limited shots", not compute fps.

## 4. Risks

- **Too many systems before anyone has played.** We have built about a dozen interlocking systems and tested them only
  against scripted bots. The next milestone should be human playtesting, not more features.
- **Balance cliff.** Bots lost with 6 teams and won every time with 8. That points to the numbers, not to the design,
  but it needs fixing with real play.
- **Asymmetry can become a turkey shoot.** If HoD weapons are strong and there's no line of sight or morale, battles are
  either trivial or a swarm that overwhelms you. The changes above are what make the middle ground interesting.
- **Tone.** Playing a superior force against Sudanese and later Boer fighters invites a "horde" portrayal. The question
  of perspective is still open. Named emirs, motives and perhaps missions from the other side (as The Banner Saga and
  This War of Mine show, perspective matters) would protect the game's credibility. This is your decision.
- **History is unverified.** The research was blocked from reading sources. Orders of battle and maps must be checked
  before scenarios are finalised.
- **Lore conflicts** remain open (Mark 3 issue in the ToE, the .45E magazine description, some ToE arithmetic).

## 5. Recommended order of work

1. Line of sight and spotting, with vision drawn on the map.
2. Morale and rout; enemy waves that can break.
3. Enemy intent markers.
4. Named team leaders and a named casualty roster from the ToE.
5. Save and resume; portrait map layout.
6. Load your token art (once the files are in the repo).
7. Units and scenarios moved into data files.
8. Human playtest and rebalance.
9. Campaign layer: Crown Favour, Supply, Research; promotion; persistent roster.
10. Verified history pass, then Atbara or Omdurman as the second scenario.
11. Engine decision (stay web or move to Godot) once art and animation needs are known.

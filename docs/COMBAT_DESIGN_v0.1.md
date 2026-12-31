# House of Douglas: Combat System Design v0.1

Dec 9, 2026 · @Samuel Burnes

## Summary

Combat is a turn-based fight of 4 to 6 player units against 36 to 48 enemies, won by firepower, position and breaking enemy morale rather than by killing every enemy. Each unit spends a pool of action points freely on moving and shooting, and every shot is aimed by hand and travels as a real projectile through a voxel world, hitting whatever body part, wall or crate is in its path.

**Reading of the brief.** "2x Phoenix Point style" is read as Phoenix Point style for both the turn structure (free action point spending) and the aiming (free aim, physical shots, body part hits). The mechanics below are an original design built on those two ideas, not a copy of any game's rules, names or numbers.

**Tone reference.** The Sudan campaign of 1898 (Omdurman): a small, well-armed force with machine guns and modern rifles against much larger forces that win by numbers, speed, terrain and courage. In game terms that means:

- The player is always outnumbered, roughly 1 to 6 at minimum and up to 1 to 12.
- Player firepower is far higher per unit, but ammunition, heat and reload time are limited.
- Enemies are dangerous in close combat. A charge that reaches the line can wreck a fire team.
- The fight is usually won when enemy groups break and retreat, not when the last one dies.

**How battles are framed.** The House of Douglas fights inside real campaigns, such as Sudan in 1898, but at their edges: scouting, guarding a supply line, holding a village or rail depot, escorting engineers. The famous named regiments and formations of those battles never appear on screen, and neither do named enemy formations. Both sides use generic units closely modelled on real types (riflemen, spear-armed infantry, riders, machine gun crews) with period-accurate equipment. Historical figures appear as contacts in the social system, not as on-screen commanders of named units, and follow the existing rules for real people.

**Fixed constraints from earlier decisions.** One shared material model for voxels, alloys, armour and ammunition. Rule-based, deterministic ballistics that give identical results on every machine (for later co-op). Jolt only for debris and ragdolls, never for deciding a hit. Weapons come from the crafting workshop.

## Reference weapon: the Lee-Enfield

Every weapon in the game is balanced against one baseline: the **Magazine Lee-Enfield (MLE)**, a bolt-action .303 rifle adopted in November 1895. It is the right rifle for 1898. Its direct predecessor, the Lee-Metford (1888), is nearly identical apart from the barrel rifling and could stand in if a battle needs it. Values marked *assumed* are game choices, not sourced facts.

### Real data

| Property | Value | Source |
| --- | --- | --- |
| Action | Bolt action | [Lee-Enfield](https://en.wikipedia.org/wiki/Lee%E2%80%93Enfield) |
| Cartridge | .303 British | [Lee-Enfield](https://en.wikipedia.org/wiki/Lee%E2%80%93Enfield) |
| Magazine | 10 rounds, detachable box | [Lee-Enfield](https://en.wikipedia.org/wiki/Lee%E2%80%93Enfield) |
| Barrel | 767 mm (30.2 in) | [Lee-Enfield](https://en.wikipedia.org/wiki/Lee%E2%80%93Enfield) |
| Weight | About 4.2 kg (the Lee-Metford family runs 3.4 to 4.3 kg) | [Lee-Metford](https://en.wikipedia.org/wiki/Lee%E2%80%93Metford); MLE exact weight *assumed* |
| Muzzle velocity | About 600 to 620 m/s with period cordite loads | [Lee-Metford](https://en.wikipedia.org/wiki/Lee%E2%80%93Metford) |
| Rate of fire | About 20 aimed shots a minute; 20 to 30 for a well-trained rifleman | [Lee-Metford](https://en.wikipedia.org/wiki/Lee%E2%80%93Metford), [Lee-Enfield](https://en.wikipedia.org/wiki/Lee%E2%80%93Enfield) |
| Effective range | About 500 to 730 m | [Lee-Enfield](https://en.wikipedia.org/wiki/Lee%E2%80%93Enfield), [Lee-Metford](https://en.wikipedia.org/wiki/Lee%E2%80%93Metford) |

### Game stats on the 3-second turn

| Stat | Game value | Reasoning |
| --- | --- | --- |
| Energy | **100** (the unit every other weapon is measured in) | Defines the scale: 100 is about 1,900 ft-lb, the .303's muzzle energy (approximate). A mud brick voxel (resistance 45) needs 2 to stop it. |
| Aimed shot | 2 AP, so 2 shots per turn | 20 to 30 rounds a minute is one shot every 2 to 3 seconds. |
| Magazine | 10 rounds | Real. |
| Reload | 2 rounds per AP loaded singly; full refill 5 AP | *Assumed.* Chargers (stripper clips) came later than 1898. |
| Spread | **1.0** (baseline): inner ring about 0.3 m across at 100 m, kneeling, trained shooter | *Assumed.* Includes the shooter, not only the rifle. |
| Recoil | **1.0** (baseline): no penalty on the next shot | Every other weapon's recoil is a multiple of this. |
| Weight | 4.2 kg rifle plus about 2.5 kg for 100 rounds | 100 rounds of .303 at about 25 g each (*assumed*). Keeps a rifleman at a Light load (Move 18 m). |
| Range | Effective range beyond any playable map | Spread grows linearly with distance; no drop under 100 m. |

### Every other weapon against the baseline

Game energy = real energy divided by 19.1, so the Lee-Enfield's roughly 1,900 ft-lb at the muzzle (215 gr at about 2,000 fps, *approximate*) is 100. Energy figures for the House's weapons come from Samuel's "Night Walkers Weapons: Comparative Ballistics" file: **\[C\]** = canon from the Douglas .45 Express documents, **\[E\]** = an estimate made in that file, provisional until Samuel approves it.

| Weapon | Muzzle energy, ft-lb | Game energy, muzzle | Game energy at optimal range | Shots per turn | Source |
| --- | --- | --- | --- | --- | --- |
| Lee-Enfield .303 (baseline) | about 1,900 | 100 | about 80 at 200 yd (*assumed*) | 2 | Sourced, approximate |
| .45 Express Mk1, Type A (300 gr partition) | 4,000 \[C\] | 209 | 165 at 200 yd | About 3 well-aimed, up to 4 (semi-auto; assumed) | Canon muzzle; range figure \[E\] |
| .45 Express Mk1, Type B (275 gr vanadium steel) | 4,387 \[C\] | 230 | 191 at 200 yd | As Type A | Canon muzzle; range figure \[E\] |
| .45 Express Mk2 "Bulldog" (4x optic) | about 3,700 \[C/E\] | 194 | 152 at 200 yd | TBD | Mixed |
| .45 Express Mk3 (suppressed) | about 4,000 \[E\] | 209 | 165 at 200 yd | As Mk1, plus a 2 to 3 round burst for 1 AP (assumed) | Velocity \[E\]; range 1,200+ yd \[C\] |
| .45 Express LMG | about 3,840 \[E\] | 201 | 159 at 200 yd | up to 29 | \[E\]; range about 600 yd \[C\] |
| VX-7 Charger (mounted, belt-fed) | about 4,000 \[E\] | 209 | 130 at 400 yd | TBD (no rate in files) | \[E\] |
| .45x7 necked-down (7 mm, 175 gr) | about 3,500 \[E\] | 183 | 114 at 400 yd | TBD | \[E\]; range 2,000+ yd \[C\] |
| Spats-25, slug | about 2,200 \[E\] | 115 | 93 at 50 yd | 2 | \[E\] |
| Spats-25, canister (total) | about 1,750 \[E\] | 92 total, about 6 per pellet | 82 total at 10 m | 2 | \[E\] |
| DSL-14 pneumatic rifle (400 gr, subsonic) | about 640 \[E\] | 34 | 31 at 82 yd | TBD | \[E\]; effective 165 yd |
| DSL-CX pneumatic crossbow (400 gr bolt) | about 97 \[E\] | 5 | 5 at 44 yd | TBD | \[E\]; effective about 55 yd |
| .455 Webley revolver | about 226 \[E\] | 12 | 11 at 15 yd | up to 4 | \[E\] |
| 9 mm handgun | about 364 \[E\] | 19 | 18 at 15 yd | up to 4 | \[E\] |
| Spats-12 (canister / armour-piercing) | not in the file | about 8 per pellet / 60 (*assumed*) |  | 2, or 3 by slam fire | Based on the Winchester 1897 |
| Enemy single-shot rifle, unskilled |  | about 90 (*assumed*) |  | about 0.5 | Generic enemy |
| Enemy captured repeater |  | about 50 (*assumed*) |  | 3 to 4 | Elite enemy mobs |
| Maxim-style gun (enemy captured crew) |  | 100 |  | up to 30 | Generic |

**What this means in play.** The House's .45 Express rounds carry about twice the Lee-Enfield's energy, so they punch through about 4 mud brick voxels instead of 2, and Type B ignores most cover. Crossbow bolts and pistol rounds have little energy, so they rely on hitting flesh: their wound damage is set separately from penetration, and cover stops them.

**Express marks.** The Mk1 is **semi-automatic**: one shot per trigger pull, no burst. Its limit is recoil recovery, not the action. Each aimed shot costs 1 AP, and each further shot in the same turn widens spread (second x1.25, third x1.5, fourth x2; *assumed*), so in practice it fires about 3 well-aimed shots a turn against the Lee-Enfield's 2, at about twice the energy. Spread recovers at the start of the unit's turn.

| Mark | Fire | Known extras | Status |
| --- | --- | --- | --- |
| Mk1 | Semi-auto, switchable to bolt action | 11 + 1, stripper clips | Canon from Samuel; being replaced by the Mk2 |
| Mk2 "Bulldog" | Semi-auto; burst unlocked in the campaign | 4x optic, about 800 yd \[C\]; about 95 fps slower than the Mk1 \[C/E\] | Replaces the Mk1 |
| Mk3 | Semi-auto plus controlled 2 to 3 round burst (1 AP per burst, *assumed*) | Integral suppressor, 36 in barrel, 3-10x optic, 1,200+ yd | Long-range suppressed variant |

Clip loading suits a semi-auto: the bolt locks open on the last round, the shooter strips in two clips, and releasing the bolt chambers the 12th round and ejects the clip (as with real clip-fed semi-autos such as the later SKS).

**Mk1 bolt-action mode.** The Mk1 can be switched to manual operation (a gas cutoff), so the shooter works the bolt by hand.

|  | Semi-auto | Bolt action |
| --- | --- | --- |
| Aimed shot | 1 AP, recoil penalty on follow-ups | 2 AP, no follow-up penalty (like the Lee-Enfield) |
| Shots per turn | About 3 well-aimed | 2 |
| Jam chance per shot (*assumed*) | 1%; x3 after going prone in sand or in a dust storm; x2 when heavily fouled | None from dust or fouling |
| Clearing a jam | 2 AP, or switch to bolt mode and carry on | Not needed |
| Switching mode | 1 AP (*assumed*) | 1 AP |

**Why it matters in Sudan.** Desert maps have sand and dust, and semi-auto actions clog. Long fights also foul the gas system. Bolt mode lets a rifleman keep firing reliably at Lee-Enfield pace when the semi-auto starts jamming, and it suits slow, deliberate long-range shooting where ammunition must last. Switching back to semi-auto for a charge is the tactical choice.

**Mk1 feeding and reload.** It takes a replaceable box magazine and can also be loaded from stripper clips, as was common at the time. Capacity is 11 rounds in a removable box magazine (confirmed canon: 11 in the box plus 1 in the chamber, 12 total). Stripper clips hold 6 rounds and always empty completely: as the breech closes, the bolt chambers the last round and ejects the empty clip. So from empty, 2 clips (12 rounds) fill the magazine with 11 and put 1 in the chamber, giving 12 shots before the next reload. A clip only works when it can empty fully (at least 5 free spaces in the magazine plus an empty chamber); smaller top-ups are done by hand.

| Reload method | AP cost | Notes |
| --- | --- | --- |
| Swap a loaded box magazine | 2 | Fastest. Needs a pre-loaded spare magazine. |
| Top up from a stripper clip | 2 per clip of 6 (*assumed*) | Refills in place. From empty: 2 clips = 4 AP, giving 11 in the magazine plus 1 chambered. |
| Single rounds by hand | 1 per 2 rounds | Last resort. |

Team add-ons: a **loader** refills emptied box magazines from stripper clips during the turn at no AP cost to the rifleman, so the rifleman can always use the fast swap. An **ammo bearer** carries extra clips and spare magazines (weight TBD until capacity and round weight are confirmed).

- [ ] Mk1 partial top-ups: this doc only allows a clip when it can empty fully (5+ free spaces and an empty chamber); smaller top-ups are by hand. Keep that rule?

**Express Mk2 "Bulldog".** The Mk2 replaces the Mk1 as the standard rifle. It is the Bulldog with a 4x optic, effective to about 800 yd, and about 95 fps slower than the Mk1 \[C/E\]. (It was once going to be called the Mk1B; that name is dropped.) The name "Bulldog" suggests a shorter, handier rifle, and the lower velocity fits a shorter barrel, but that is not confirmed. Still unknown:

**Mk2 fire modes (decided).** Semi-auto by default, with the Mk1's bolt-action fallback (*assumed* to carry over). **Burst is a campaign unlock**: once earned, the Mk2 gains the Mk3's controlled 2 to 3 round burst (1 AP per burst, recoil widens each round in the burst, uses 2 to 3 rounds; *assumed*, same as Mk3). This is the first example of a weapon upgrade unlocked through campaign play rather than built in from the start. The Spats-25B (semi-auto evolution of the 25A) is the second. The DMHAS armour and the Stalwart Sentinel vest are unlocked the same way.

**No full auto on the rifles (by design).** The Express rifle action could handle fully automatic fire, but it is locked out for this campaign. The **Express LMG** is the family's full-auto, sustained-fire version: the same weapon with a heavier barrel to take the heat and a much larger ammunition load. That gives a clean role split: rifles for aimed fire (and burst, once unlocked), LMGs for suppression. In-world, the House keeps full auto off the rifles so riflemen don't empty their ammunition in the first minutes of a fight. Full auto on rifles could be a later unlock outside this campaign.

- [ ] Mk2 barrel length
- [ ] Mk2 weight, for the Move model
- [ ] Mk2 magazine: same 11 + 1 with 6-round clips?
- [ ] Does the Mk2 keep the Mk1's bolt-action switch?
- [ ] What unlocks Mk2 burst: a research node, a historical contact, a new workshop part (for example a selector and buffer), or a mix?

**Drag realism setting.** The canon drop figures imply a ballistic coefficient near 0.65; a real .458 in, 300 gr bullet is nearer 0.30, which would leave about 25% less energy at 200 yd. The game uses **canon by default** and offers a **realistic drag** option. Both are precomputed energy-by-distance tables, so the result stays identical on every machine.

**Open checks.** The Spats-25 slug estimate (about 2,200 ft-lb) is below a typical modern 12-gauge slug (roughly 2,400 ft-lb), and canister at about 6 per pellet is weaker than this doc assumed earlier. Both are \[E\] values worth a second look.

### Cartridge lineage: the .45 Douglas Express

The .45 Douglas Express is designed as a compromise between the [.45-70 Government](https://en.wikipedia.org/wiki/.45-70) and the [.450 Nitro Express](https://en.wikipedia.org/wiki/.450_Nitro_Express). Both parents use a .458 in bullet. The canon Type A load sits between them in energy and recoil, but above both in velocity.

| Cartridge | Year | Case length | Bullet | Velocity | Energy | Recoil momentum (bullet gr x fps, relative) |
| --- | --- | --- | --- | --- | --- | --- |
| .45-70, 1873 service load | 1873 | 53.5 mm | 405 gr lead | 1,350 fps | 1,638 ft-lb | 0.74 |
| .45-70, modern strong 300 gr load | modern | 53.5 mm | 300 gr | 2,275 fps | 3,449 ft-lb | 0.93 |
| **.45 Douglas Express, Type A \[C\]** | c. 1898 | not in files | 300 gr partition | 2,450 fps | 4,000 ft-lb | **1.00** |
| .450 Nitro Express | 1898 | 83 mm | 480 gr | 2,150 fps | about 4,910 ft-lb | 1.40 |

**Verdict.** The energy (4,000 ft-lb) is between the parents but leans strongly toward the .450 Nitro Express: about 81% of it and 2.4 times the 1873 .45-70. Recoil sits comfortably in the middle. The velocity is the outlier: 2,450 fps is faster than either parent and faster than even modern hot .45-70 loads, which needs smokeless powder at high pressure in a strong action. That is plausible for an advanced alt-history workshop, but it is a light-bullet, high-velocity design rather than a true midpoint. A true midpoint would be roughly a 400 gr bullet at about 1,900 to 2,000 fps (about 3,200 to 3,500 ft-lb). The canon values are unchanged; this is a note for Samuel.

**One data file.** The baseline lives in a single data file (a Godot resource), and every weapon stores its values relative to it. A balance change to the Lee-Enfield, such as energy 100 to 110, then moves every weapon at once. Workshop-built weapons calculate their values the same way, from parts and materials, against the same baseline.

## The House's detachment (player side)

The player's 4 to 6 units are a tactical slice of the House's 130-man Sudan detachment (c. 1898), as defined in Samuel's company files. Those files are the source of truth for the player side; where this doc disagrees with them, the conflict is listed at the end of this section.

| Element | Men | Contents |
| --- | --- | --- |
| Detachment HQ | 6 | CO (unnamed), Lt Vale, CSM Hesketh, Sgt Bell, 2 orderlies |
| 1st and 2nd Platoons | 27 each | 2 rifle sections of 12; fire teams of an LMG gunner plus 2 riflemen; 2 SPATS bearers per section |
| Scout Section | 12 | First Nations and Métis core under Sgt Lavalley, with equal pay and full standing |
| Demolition and Pioneer | 8 | Pike, Morley, Sayer (all Royal Engineers) plus 5 sappers; 4 SPATS for breaching |
| Heavy Weapons and Guard | 20 | VX-7 crew of 4, 4 compound LMG teams, magazine and water guard |
| Support and Train | 30 | Transport, technical, signals, medical, water works, camp (off the battlefield) |

### What a battle deployment looks like

The named NCOs and officers (Vale, Hesketh, Bell, Lavalley, Pike, Morley, Sayer) are the natural **heroes**. Everyone else fights in **teams**. A typical deployment of 5 units:

| Unit | Drawn from | Weapons | Job in the fight |
| --- | --- | --- | --- |
| Hero: an officer or NCO | HQ | Express Mk3 rifle | Command abilities (Rally, Fire Control), long-range shots |
| Fire team | Rifle section | Express LMG + 2 Express rifles | The base of fire; suppresses mobs |
| SPATS team | Rifle section's SPATS bearers | SPATS 25 mm, rifles | Stops riders and charges up close |
| Scout pair | Scout Section | DSL-CX crossbows, rifles | Silent kills, spotting, flanking |
| Demolition team | Demolition and Pioneer | Charges, SPATS for breaching | Breach walls, prepare obstacles, blow positions |

The VX-7 Charger crew and the compound LMG teams are set-piece units for defensive battles.

### Weapons in combat terms

AP costs use the 3-second turn. Where the files give no number, the entry says **TBD** instead of inventing one.

| Weapon | From the files | Combat model |
| --- | --- | --- |
| .45 Douglas Express Mk3 rifle | 36 in barrel with integral suppressor; single shot or controlled 2 to 3 round burst; 3-10x optic with 2x magnifier; effective past 1,200 yd; Type B vanadium steel-core round defeats barriers | Single shot 1 AP, burst 2 AP. Optic gives the tightest long-range spread in the game. Suppressed: firing does not reveal the shooter beyond short range. Type B is the armour-piercing rifle round. Weight TBD. |
| .45 Douglas Express LMG | Bullpup, belt-fed (100-round box) with magazine backup, integral bipod, about 575 rounds a minute, effective to about 600 yd | About 29 rounds per turn at most. Bipod set-up 1 AP. A 100-round box lasts 3 to 4 turns of full fire. This replaces the generic "Maxim-style" gun used elsewhere in this doc; the numbers are almost the same. |
| SPATS 25 mm | Hits hardest up close (inverse range scaling); hits every exposed body location; needs Heroic Standing 2+; ammunition is canister, OC pepper and slug | As in the Spats section. Up close the pattern covers the whole body, so the ray model naturally hits every exposed zone. |
| DSL-CX pneumatic crossbow | Silent; 1,500 reusable bolts; every scout carries one | Silent (no suppression, no position reveal); bolts recoverable after battle. **Provisional \[E\] energy in the baseline table; rate of fire TBD.** |
| DSL-14 pneumatic rifle | Exchange air bottles; designated marksman rifle | Quiet marksman rifle; air bottles as its ammunition. **Provisional \[E\] energy in the baseline table; rate of fire TBD.** |
| VX-7 Charger | Belt-fed .45 crew-served gun with 9,000 rounds; crew of 4 | Heavy crew weapon for set pieces. **Provisional \[E\] energy in the baseline table; rate of fire TBD.** |
| Demolitions | 250 lb dynamite, 150 lb blasting powder, caps, hand-crank magneto exploder | Placed charges remove voxels by material. The magneto allows **command detonation**: place a charge one turn, fire it later for 1 AP from up to a wire's length away. |

### Conflicts with this doc (for Samuel)

- [ ] SPATS 25 mm ammunition: the files list canister, OC pepper and slug; earlier in this thread it was canister and armour-piercing. Which set? (OC pepper would be a non-lethal suppression round.)
- [ ] The Spats-12 is not in the company files. Keep it as standard issue, or drop it?
- [ ] The files put 2 SPATS bearers in each rifle section rather than separate shotgun teams. Should the game use both (bearers in sections plus a dedicated SPATS team), or only the files' layout?
- [ ] What is Heroic Standing, and how is it earned? It gates the SPATS and looks like a progression stat this doc needs.
- [ ] Express Mk3 rifle action and weight: needed for the load model (a 36 in suppressed barrel is long and heavy).
- [ ] Range: the Express is effective past 1,200 yd (about 1,100 m), far beyond a playable voxel map. Maps of 200 to 300 m are realistic in Godot; long-range fire beyond that would need a separate off-map mechanic.
- [ ] DSL-CX, DSL-14 and VX-7 now have provisional \[E\] energy and range; approve those, and add rate of fire, weight and capacity.

## Turns and action points

Each side takes a full turn in sequence (player, then enemy), and every unit has **4 Action Points (AP)** per turn that it can spend in any order and split across several actions. There is no fixed "move then shoot" pair.

### Time scale: one turn is 3 seconds

One turn covers about 3 seconds of in-world time, so **1 AP is about 0.75 seconds**. Every AP cost below comes from how long the action takes for real. Rates of fire are approximate period figures for trained users.

| Weapon type | Real rate (approx.) | AP cost | Shots per turn |
| --- | --- | --- | --- |
| Single-shot breechloader, trained | 10 to 12 aimed shots a minute | Fire 1, reload 3 | 1 |
| Single-shot rifle, unskilled warrior | 4 to 6 a minute | Fire 1, reload takes the rest of the turn and part of the next | 1 every other turn |
| Bolt-action magazine rifle | 15 to 25 aimed a minute | 2 per aimed shot; reload as the Lee-Enfield baseline | 2 |
| Lever-action repeater | about 30 a minute at short range | 1 per shot | 3 to 4, low energy |
| Revolver | fast to fire, slow to reload | 1 per shot, 4 to reload | up to 4, then a full turn to reload |
| Maxim-style machine gun (about 600 a minute) | about 10 rounds a second | 2 per 15-round burst, 2 to set up on a tripod | up to 30 |

| Action | AP cost | Notes |
| --- | --- | --- |
| Move one leg | 1 per leg | A quarter of the unit's Move (see Movement and load). Wounds and rough terrain shrink it. |
| Fire | from the weapon table | Workshop parts set the exact value. |
| Reload | from the weapon table | Belts and magazines are set in the workshop. Loaders cut it. |
| Brace / set up | 1 to 2 | Bipod, tripod or crew weapon. Needed before full-accuracy fire. |
| Overwatch | all remaining, min 2 | Covers a cone. Fires at the first enemy to enter it, using the AP left. |
| Use item | 1 | Grenade, bandage, signal, demolition charge. |
| Melee | 1 to 2 | Bayonet, sword, rifle butt. |
| Charge (enemy mobs) | whole turn | A sprint of up to about 20 m; the mob does not fire. |

### Movement and load

Each unit has one fixed **Move** number: the distance it covers in a full turn of moving. Move comes only from the weight the unit carries, so it is easy to read and identical on every machine. Spending AP on other actions leaves less of the turn for moving: each AP spent elsewhere removes a quarter of Move. The ground shows the reachable area as a ring.

**Weight comes from the workshop.** A weapon's or armour plate's weight is the volume of each part times its material's density, so the alloy choice matters: a titanium-rich part is much lighter than a steel one of the same size. Ammunition, water and kit add their own weight.

| Load per person | Move per turn | Notes |
| --- | --- | --- |
| Light, up to 15 kg | 18 m | Rifle, ammunition, light kit. |
| Medium, 15 to 25 kg | 16 m | Rifle plus armour, or a light machine gun. |
| Heavy, 25 to 35 kg | 12 m | Machine gun body, or heavy armour. |
| Very heavy, 35 to 45 kg | 8 m | Machine gun plus tripod. No sprinting. |
| Overloaded, over 45 kg | 4 m | Cannot charge or climb. |

A soldier's strength trait shifts the band limits by up to 5 kg either way. Distances are rounded to whole voxels.

**Picking up, setting up and packing up take time.**

- Pick up a dropped weapon or ammunition: 1 AP, and the new load applies at once. So grabbing a light machine gun and jogging off with it leaves 3 AP of movement at the slower, heavier speed.
- Set up a tripod or crew weapon: 2 AP. A deployed weapon cannot move; it can only turn within its arc.
- Pack up: 2 AP. Then the team moves at its carrying speed.
- Hand an item to an adjacent ally: 1 AP.

**Teams move together, at the pace of the most loaded member.** The team's Move is the lowest Move among its members, so spreading the load evens it out. Loadouts are split in the workshop or barracks before battle, and items can be handed over in battle for 1 AP. Example: a machine gun team where the gunner carries the gun (14 kg) and the ammo bearer carries the tripod and belts moves at 16 m. If the bearer falls, the gunner must pick up the tripod and the team drops to 8 m.

**Nerve** is the second resource. Each unit has a Nerve bar (about 10 to 20 points). Heroes spend Nerve on special abilities, and suppression, wounds and nearby deaths drain it (see Suppression and morale). It replaces any "luck" or random hit chance stat, so the player always knows what a unit can still do.

**Unspent AP** carries nothing to the next turn, but units that end a turn with 2 or more AP and no enemy in sight recover 1 Nerve. This rewards holding a line instead of always spending everything.

**Enemy turn.** Enemies act by group (a mob of up to 12), not one by one, so 48 enemies take about 4 to 6 mob activations, not 48. See Enemy AI.

## Aiming and ballistics

The player aims every shot by hand at any point in the world, and each bullet is traced as a ray through the voxel grid, so it hits what is physically in its path. There is no hit percentage. Instead the screen shows a **spread cone**: an inner ring where about half the shots land and an outer ring that holds all of them.

### How a shot is resolved

1. The player picks a target point (a body part, a wall, a barrel). The game shows the spread rings and every body part and voxel they overlap.
2. Spread size comes from weapon accuracy, stance (standing, kneeling, prone, braced), wounds, suppression and distance.
3. Each projectile picks a deviation inside the cone from a **seeded random generator**. The seed is the match seed plus the shot number, so every machine computes the same deviation.
4. The projectile is stepped voxel by voxel (a 3D grid walk) from muzzle to maximum range. Bullet drop is ignored under 100 m, which covers almost every map.
5. At each solid voxel or body part, penetration is checked (below). The bullet stops, passes through with less energy, or deflects.
6. The result (hits, damage, voxels damaged) is final. Only then do visuals play: tracer, impact effect, Jolt debris and ragdoll.

### Penetration and deflection

Every material (mud brick, timber, stone, sandbag, sheet iron, Vanadium Steel, TriMetal, flesh) has the same few numbers: **resistance** (energy lost per voxel), **hardness** (chance to deflect at shallow angles) and **durability** (hit points per voxel). A bullet carries an **energy** value from its cartridge and barrel. Passing a voxel subtracts that voxel's resistance. If energy hits zero the bullet stops. If the impact angle is shallower than the material's hardness threshold, it deflects with half its energy. All values are integers, so the result is identical on every machine.

Example: a rifle bullet with 100 energy passes one door plank (resistance 20) and hits a man behind it with 80 energy. The same bullet against a mud brick wall (resistance 45 per voxel, 3 voxels thick) stops inside it.

### Body parts

Each soldier has 6 hit zones: head, torso, left arm, right arm, legs, and carried gear (weapon or pack). Zones are simple boxes and capsules locked to a fixed combat pose, not to the live animation, so hits never depend on frame timing.

| Zone | Effect when disabled |
| --- | --- |
| Head | Heavy damage, usually a kill. Helmets and armour reduce it. |
| Torso | Main health pool. |
| Weapon arm | Spread grows by half. Heavy weapons cannot be fired. |
| Other arm | No two-handed reload; reload costs +1 AP. |
| Legs | Move legs halved. Cannot charge. |
| Gear | Weapon jams or ammunition pouch is lost; explosives may go off. |

### Determinism, in practice

Godot's floating point maths is not guaranteed identical across CPUs and operating systems, especially for sine, cosine and square root. So the combat simulation uses **integer or fixed-point maths only** (positions in millimetres, angles from a lookup table). Rendering and Jolt can use floats freely because they never feed back into the result.

## Cover and destruction

Cover is not a tag on a tile. It is whatever voxels stand between the shooter and each body part, judged by the same penetration rules as the shot itself. When aiming, the game shows each enemy body part as **visible**, **behind soft cover** (a bullet would get through) or **behind hard cover** (it would not).

### Terrain for the Sudan tone

| Material | Stops rifle bullets | Notes |
| --- | --- | --- |
| Thorn hedge (zariba) | No | Blocks movement and charges, not bullets. The classic defensive ring. |
| Mud brick | Yes, if 2+ voxels thick | Crumbles fast under machine gun fire. |
| Timber, doors | No | Hides you, does not protect you. |
| Stone | Yes | Slow to destroy. Explosives needed. |
| Sandbags | Yes | Placeable by the player's units in deployment. |
| Sheet iron, rail cars | Partly | Stops pistol rounds, not rifle rounds. Deflects at shallow angles. |
| Sand dunes, ditches | Yes | Terrain voxels. Cannot be shot through, can be dug or blasted. |

Placeable sandbags and the zariba give the player a short **fortify phase** before some battles, which is where the "small force holds a line" fantasy comes from.

### Destruction

Every hit removes durability from the voxels it touches. A voxel at zero durability is removed. Explosives remove voxels in a sphere, with each voxel's resistance soaking part of the blast, so a charge breaches mud brick but only scars stone.

**Collapse** is checked with a simple rule: after destruction, any group of voxels no longer connected to the ground falls and becomes rubble on the voxels below. The simulation decides the outcome; Jolt only animates the falling chunks and dust. Rubble is low cover and rough ground (costs extra movement).

**Feasibility note.** Full structural stress (beams sagging, partial bends) is out of scope. Connected-to-ground is cheap, deterministic and readable, and enough for houses, walls and towers.

## Suppression and morale

Morale is the main win condition: most enemy groups are beaten by breaking them, and the player's own units fail by losing Nerve before they lose health. Both sides use the same rules.

### Suppression

- Any bullet that passes within 1.5 m of a unit, or hits its cover, adds **suppression points**, even if it does no damage. Machine gun bursts add the most per AP spent.
- Suppression above half the unit's Nerve: next turn the unit has **1 AP less** and its spread grows.
- Suppression above full Nerve: the unit is **pinned**. It can only crawl one leg, reload or return fire wildly.
- Suppression drops by half at the start of the unit's own turn.

This gives machine guns their historical job: a gun firing at a group it barely hurts can still stop the group from advancing.

### Nerve (individual)

Nerve drains when the unit is wounded, sees a friend die nearby, is flanked, or is charged in melee. It recovers when the unit rests (2+ AP unspent, no enemy in sight), when a hero uses a rally ability, or when the battle tide turns (an enemy group breaks). A unit at zero Nerve **falters**: it acts on its own (falls back to cover, may drop a heavy weapon) for one turn.

### Band morale (enemy groups)

Enemy groups (bands, see next section) share one **band morale** value. It falls when members die, when the leader or standard bearer falls, and under heavy suppression. Thresholds:

| Band morale | Band behaviour |
| --- | --- |
| High | Advances or charges as ordered. |
| Shaken | Goes to ground, fires from cover, will not charge. |
| Broken | Retreats toward the map edge; members may surrender. |

A broken band leaves the fight but is not dead: the mission can count it as routed. This keeps big fights short and makes the leader the priority target, which is a decision the player has to make every turn.

### Charges

Some enemies fight best in close combat and attack by charging: a band with high morale can spend its whole turn running up to double move toward the player. Contact deals heavy melee damage and a big Nerve hit to everyone in the target team. The player's counter is to break the band before contact, with overwatch, machine gun suppression and obstacles like the thorn hedge. This is the core tension of the setting.

## Enemy AI and keeping big fights fast

Enemies fight as **mobs** of up to 12 warriors around one leader, so a battle of 36 to 48 enemies is 4 to 6 decisions per turn, not 48. The target is an enemy turn of **under 20 seconds** at 48 enemies, with a fast-forward button that shows only the outcome.

### Two levels of AI

1. **Band level (the thinking).** Each band scores a short list of orders and picks the best: advance, charge, hold and fire, flank, take cover, rally, retreat. Scores use simple, readable inputs: distance to the player, band morale, how much fire the player can put on the route, nearby cover, and what the other bands are doing (so they don't all charge the same gun).
2. **Soldier level (the doing).** Each soldier follows the band order with fixed rules: move to a free spot near the band's goal, prefer cover, shoot the best visible target with a simple aim rule (aim at the torso, add spread). No per-soldier planning.

### Mobs and volley fire

Most enemies are mobs of unskilled warriors, so each band is a **mob unit**: one unit made of many bodies that moves, fires and breaks together. A battle's enemy force is a few of these mobs, so 48 enemies play like 4 to 6 units.

- **One action, many shots.** A mob fires a **volley**: every member with a rifle and a line of sight fires at once, as a single action of the mob. Each member's shot has very wide spread, so few bullets hit, but every bullet is still traced through the voxels and counts toward suppression.
- **Volume over aim.** A mob of 8 old rifles might land 1 or 2 hits per volley, but it pours enough near misses onto a position to pin a team that stays in the open. The player's answer is hard cover, range, and breaking the mob before its volleys add up.
- **Health as bodies.** A mob loses members as they are hit. Each loss lowers its volley size and its morale, so firepower falls off visibly as the player wins.
- **Morale drives everything.** A mob with high morale advances and volleys; shaken, it goes to ground and fires less; broken, it runs. Its leader and standard keep it together.
- **Cheap to compute.** A volley of 8 is 8 voxel ray walks, which is trivial. Mobs share one path, one decision and one morale value, so the cost grows with the number of mobs, not the number of warriors.

Skilled enemies (marksmen, captured gun crews) stay small units with real aim, so they stand out as priority threats inside a crowd of mobs.

### Mob size (tunable)

Max mob size is one tuning value, **set to 12 for playtesting**, with 6 to 8 as the fallback. A mob's headcount drops as it takes hits. Volleys scale with headcount: every member with a firearm and line of sight fires, so a full mob of 12 fires 12 shots and each loss removes one. At 12, a battle of 36 to 48 enemies is 3 to 4 mobs plus 1 or 2 small skilled units; at 8 it is 5 to 6 mobs. Set pieces can add a rare **banner mob** of 16 to 20 around a great leader: one unit, two activations per turn, and breaking it shakes every mob that can see it.

| Effect | Mobs of 12 | Mobs of 6 to 8 |
| --- | --- | --- |
| Shots per volley | 12 every other turn, about 6 a turn on average | 6 to 8 |
| Enemy turn | 3 to 4 activations, fastest | 5 to 6 activations |
| Tactics | Fewer, bigger threats; less flanking from many sides | More groups that flank and split the player's fire |
| Readability | About 6 x 4 voxel cells per mob; reads as one block, but hard to fit behind cover | Fits in buildings and ditches; more groups to track |
| As a target | Dense: one machine gun burst or charge of explosives hits many bodies | Spread out: area weapons are worth less |
| Morale | Each loss is a smaller share, so it breaks later | Breaks sooner |

**Balancing mobs of 12 against the player's machine guns.** With 3-second turns, the enemy side as a whole roughly matches the player's volume of fire, but no single mob matches a machine gun.

- **Per mob, no parity.** A full mob of 12 unskilled riflemen fires about 6 shots a turn on average; one Maxim-style gun fires up to 30. That matches the history: one gun was worth a company of riflemen.
- **Per side, rough parity.** Three rifle mobs of 12 put out about 18 rounds a turn, and 36 on a turn when all three volley. The player's side (one machine gun, a rifle team, two heroes) puts out about 35 to 40. The enemy's real edge is numbers and charges.
- **Volleys suppress more than they kill.** Old rifles have very wide spread: a volley of 12 lands about 1 to 3 hits on a team in the open at medium range, and almost none against hard cover. Its main effect is suppression.
- **The machine gun's limits.** 2 AP to set up, about 8 turns of fire per belt, a full turn to change belts alone, and overheating after about 3 turns of sustained fire. Against a dense mob of 12, a well-aimed burst hits 3 to 5 bodies. Without its loader, ammo bearer or barrel hand, the gun goes quiet at the worst moment.
- **Morale by share.** Mobs are shaken after losing a quarter of their starting headcount and broken after losing half, so big mobs are never unbreakable.
- **Elite repeater mobs.** A rarer mob armed with captured lever-action repeaters fires 3 to 4 shots per member per turn, about 36 to 48 for a mob of 12, at short range and low energy. Decided: this is an elite mob type for set pieces, while default mobs keep realistic single-shot rates.
- **Playtest targets.** A team in the open is pinned by 2 volleys. A dug-in team survives 4 or more. A well-sited machine gun breaks a charging mob of 12 in 2 turns of fire across open ground.

### Enemy types (v1 set)

| Type | Role | Weakness |
| --- | --- | --- |
| Spear and sword infantry | Charge and melee, the bulk of most bands | Open ground, suppression |
| Old rifles | Mass inaccurate fire from cover | Poor range and penetration |
| Riders | Fast flankers, reach the line in 1 to 2 turns | Large target, horses panic under fire |
| Leader / standard bearer | Raises band morale; its death drops it hard | Must stand where the band can see it |
| Marksmen with modern rifles | Dangerous single shots at heroes | Few, fragile |
| Captured gun crew (rare) | A mirror of the player's machine gun | Static, a priority target |

### Readability

- Each band has a colour and a banner icon above its leader. Soldiers show a small band marker.
- Bands the player can see show an **intent arrow** for their next order (advance, charge, flank) at the start of the player's turn, so the player plans against threats instead of guessing.
- The enemy turn plays bands one after another with all members moving together, and the camera only cuts to shots that hit player units.

### Performance at 36 to 48 enemies

| Cost | Worst case per enemy turn | Why it holds |
| --- | --- | --- |
| Mob decisions | 4 to 10 mobs, about 7 orders scored each | Under a millisecond in total. |
| Pathfinding | One flow field per mob (4 to 10) on a 64 x 64 grid | Members fill formation slots around the mob's path, so 48 warriors cost the same as a handful of paths. |
| Volleys | 48 rifles fire: 48 ray walks of up to 150 voxels, about 7,000 voxel checks | A few milliseconds even in GDScript. |
| Line of sight | About 48 shooters x 6 player bodies, cached per turn | A few hundred ray walks, same cost class as volleys. |
| Destruction | A volley touches 2 to 6 voxel chunks | Voxel damage is applied at once in the simulation; chunk meshes rebuild in a batch after each activation, a few per frame. |
| Rendering | 48 to 60 animated characters | Fine in Godot with low-poly models, shared materials and LOD. Ragdolls capped at about 12 active Jolt bodies; older ones freeze into static bodies. |
| Playback time | 4 to 8 activations of about 2 to 3 seconds | About 16 to 20 seconds; fast-forward and instant resolution of mobs the player cannot see cut it to a few seconds. |

All AI choices use the seeded random generator, so co-op clients get identical enemy turns. **Feasibility:** nothing here is heavy for a current PC. The real risk at 48 enemies is screen clutter, not CPU, which is why mob banners, colours and intent arrows matter.

## Heroes, teams and how they grow

The player fields 4 to 6 units. A unit is either a **hero** (one named character who grows through abilities) or a **team** (a crew that starts as one person and grows by adding members as it levels up, such as a loader or ammo bearer for a gunner).

### Teams: start with one, grow by members

A team always acts as one unit: one pool of 4 AP, one shared Nerve bar, one move order. Each body is placed on the map and can be hit on its own. On level up, the team picks either a **new member** (up to 3 extra) or an upgrade for an existing member.

| Added member | What it changes in combat | Cost and risk |
| --- | --- | --- |
| Loader | Belt or magazine change costs 1 AP instead of a full turn, so the gun keeps firing every turn. | One more body to hit. Gunner cannot reload alone if the loader falls. |
| Ammo bearer | +2 magazines or belts carried. Can resupply an adjacent unit for 1 AP. Gunner moves 1 leg further (weight moved off). | Carries ammunition: a hit to the bearer's pack can explode or scatter it. |
| Spotter | Long-range spread down by a quarter. Marks a target so the gunner ignores its soft cover for one shot. Sees further. | Must have line of sight, so stands exposed. |
| Barrel hand | Swaps a hot barrel for 1 AP, so machine guns keep firing past their heat limit. | Needs a spare barrel from the workshop (weight, cost). |
| Guard | Gets one free close-range shot at the first enemy that charges the team. Reduces Nerve lost to melee contact. | Adds no firepower at range. |

**What growing costs.** Every member makes the team stronger and also bigger: more bodies in the line of fire, a wider footprint that is harder to fit behind cover, and slower movement (the team moves at its slowest member's pace). Losing a member drains team Nerve and removes that member's bonus at once, so a three-person machine gun team that loses its loader still fires but reloads slowly. Fallen members can be replaced at base with a fresh recruit; the slot the team earned is kept.

**Example.** A Maxim-style gunner alone: 2 AP to set up, then 2 AP per 15-round burst, so up to 30 rounds a turn. A 250-round belt lasts about 8 turns of full fire, but changing it alone costs the whole turn, and the gun overheats after about 3 turns of sustained fire. A loader cuts the belt change to 1 AP. An ammo bearer carries 2 more belts. A barrel hand (or water for a water-cooled design) keeps it firing past the heat limit.

### Heroes: grow by abilities

Heroes stay one person and level into abilities paid for with Nerve. Examples (names are placeholders):

| Ability | Nerve | Effect |
| --- | --- | --- |
| Steady Hand | 2 | Next shot's spread is halved. |
| Rally | 3 | Nearby units within 10 m regain 4 Nerve and lose pinned. |
| Fire Control | 3 | One adjacent team gains +1 AP this turn. |
| Hold the Line | 4 | Until next turn, units within 8 m cannot be pinned. |
| Point Blank | 1 | Once per turn, a shot at a charging enemy within 3 m costs 0 AP. |
| Sapper's Eye | 2 | Shows voxel durability and the best breach point; demolition charges cost 1 AP less. |

Heroes are where the social system can connect later: a hero's background and contacts can unlock abilities, such as an engineer hero trained by an in-world inventor.

## Elite units

Both sides field a few elite units: small in number, genuinely skilled, and each worth about a whole mob. On the player's side they are the heroes; on the enemy side they are riders, champions and marksmen. Elites follow the same rules as everyone else (4 AP, 3-second turns, Move from load), but with better numbers.

| Unit | Size | Move per turn | Strength | Weakness |
| --- | --- | --- | --- | --- |
| Allied hero | 1 | From load, usually 16 to 18 m | Tight spread, high Nerve (about 18 vs 12), faster reloads, abilities | One body: a lucky volley can take them out |
| Enemy riders | 2 to 4 | 40 m at a gallop, 24 m at a trot while firing | Reach the line in 1 to 2 turns; charge contact knocks targets down and drains Nerve | Few, big targets, no cover; only heavy suppression turns them |
| Enemy champion | 1 | 16 m | Strong in melee; nearby mobs gain morale | Killing him shakes every mob that saw it |
| Enemy marksmen | 2 | 16 m | Accurate modern rifles; hunt heroes | Fragile, few |
| Elite repeater mob | up to 12 | 16 m | 3 to 4 shots per member per turn at short range | Low energy rounds; poor at range |

**How many.** The player brings 2 or 3 heroes in a squad of 4 to 6 units. A typical enemy force adds 1 to 3 elite units to its mobs (for example one rider group of 3 and a marksman pair), within the 36 to 48 headcount.

### The Ottawa Scouts

The House's Scout Section (a First Nations and Métis core under Sgt Lavalley, with full standing and equal pay per the company files) are key specialists: the House's eyes, its silent killers and its flankers. In-game text keeps them tribe-neutral; their kit and abilities are a professional unit's equipment, not stereotype.

**Design note: an updated woodland doctrine.** The scouts' fighting style is inspired by Huron-Wendat and allied methods of the French and Indian War era, brought up to date for 1898. Wendat fighters from Détroit and Sandusky helped defeat Braddock's column at the Monongahela in 1755 ([Wyandot people](https://en.wikipedia.org/wiki/Wyandot_people)). Canada's Department of National Defence describes that way of war, *la petite guerre*, as small groups using terrain to stay hidden, surprising or encircling the enemy, and withdrawing before a counterattack; fighters travelled light, bows stayed in use for surprise because gunfire alerted the enemy, and hatchets and clubs were used hand to hand ([DND history](https://www.canada.ca/en/department-national-defence/services/military-history/history-heritage/popular-books/aboriginal-people-canadian-military/warfare-pre-columbian-north-america.html)) \[S\]. The same source records Iroquoian warriors in 1609 wearing armour of wood and bark, and that firearms made open-field fighting too costly \[S\].

In game terms (built 30 Dec 2026: ambush, strike and withdraw, axe and shield; numbers in data/rules.json and docs/HOW_TO_PLAY.md):

- **Ambush.** A scout's first attack from concealment gets tight spread and causes extra Nerve loss to the target's mob (*assumed*).
- **Silent weapons.** The DSL-CX plays the role the bow played: it kills without alerting the rest of the enemy.
- **Hit and withdraw.** Scouts can move after attacking at no extra cost once per turn (*assumed*), so they strike and pull back before a mob can charge.
- **Light load.** Scouts stay at a Light load (Move 18 m) and are the only unit that can cross rough terrain without slowing (*assumed*).

**Language.** The scouts' common tongue is Ojibwe. In play, their callouts cannot be understood by the enemy, so scout orders and spotting never alert a mob, and the dialogue system gets its own flavour. Any in-game Ojibwe text or voice lines must be written or reviewed by a fluent speaker or a community language consultant; this doc contains none.

**Vanadium Steel edges.** The scouts' hand axes and knives are made of the finest Vanadium Steel (the House's Carnegie-licensed alloy), and the section takes pride in them. Their stats come from the same material numbers as everything else (Vanadium Steel: wear resistance 1.5 against period steel 1.0); all effects *assumed*:

| Effect | Period steel blade | Vanadium Steel blade |
| --- | --- | --- |
| Cutting damage | Baseline | +20% |
| Edge loss per hit (damage falls as the edge dulls) | Baseline | Two-thirds as fast (wear resistance 1.5) |
| Breakage chance on a hard hit (armour plate, stone) | 2% | 1% |
| Against cloth and leather | Normal cut reduction | Armour's cut reduction counts 20% less (a leather coat's 50% becomes 40%) |
| Chopping timber or thorn hedge (axe) | 2 AP per voxel | 1 AP per voxel |

The axe can clear a gap in a thorn hedge or cut through a door in one or two actions, which makes scouts the fastest way through soft obstacles without explosives.

| Item | In play (*assumed* values) | Notes |
| --- | --- | --- |
| DSL-CX pneumatic crossbow | Silent: no suppression on the target's mob, no position reveal; bolts use cutting damage | Every scout carries one (company files) |
| Hand axe | Melee 1 AP with cutting damage; thrown 1 AP to about 10 m; chops a timber voxel or a gap in a thorn hedge for 2 AP | Modelled on the [tomahawk](https://en.wikipedia.org/wiki/Tomahawk): Algonquian in origin, iron trade heads of about 260 to 570 g on a shaft under 61 cm \[S\] |
| Leather shield | Facing the attacker, blocks half of blade and spear hits, thrown spears and long-range pellets; resistance 8, so no protection from rifle rounds; readying it from the back costs 1 AP; about 2 to 3 kg | An updated revival: older woodland armour and shields were given up once firearms arrived; the scouts bring back a light leather shield for close work against blades and spears |

With the shield on the arm a scout cannot use the crossbow; with it slung, the crossbow is ready. That makes the choice each turn: shoot silently, or close in with axe and shield.

- [ ] Shield size and material?
- [ ] Axe: trade-style tomahawk or a House-made design?
- [ ] Which scout abilities to keep: ambush, hit and withdraw, rough-terrain movement, tracking?

* [ ] Who will write or review Ojibwe lines (a fluent speaker or a community consultant), and is there a budget for it before release?

### Riders

Riders use the same fixed Move model: the horse carries the load, so the rider's kit barely matters. A gallop is a whole-turn move of about 40 m (a horse covers 12 to 15 m a second). Ending a gallop next to a player unit is a **charge**: a free melee strike, the target is knocked prone, and the whole team loses Nerve.

**Riders are more skilled than the enemy's riflemen.** Riding and close fighting are an old, practised tradition for them, while firearms are new. So riders get high Nerve (about 18, like a player hero), win most melee exchanges, and fire carbines from the saddle with better aim than mob riflemen (though still worse than player marksmen). They are harder to suppress: their suppression threshold is a third higher than a mob's. Their weak points stay: few in number, large targets in the open, unable to use cover, and stopped by obstacles and area fire.

Horse and rider are separate hit-zone sets. Killing the horse leaves the rider on foot, shaken, wherever it fell. Suppression above the rider's full Nerve (not half, as for others) makes the horse refuse to charge and veer off.

**Counterplay.**

- **Overwatch interrupts.** Overwatch checks the rider's path step by step and fires mid-gallop; a hit horse stops where it is hit.
- **Obstacles.** Riders cannot cross a thorn hedge, and rubble, ditches and buildings slow them to a walk.
- **Brace.** A unit with bayonets can brace for 1 AP: if charged, it strikes first.
- **Suppression and area fire.** A machine gun burst across their line or a grenade stops a charge more reliably than aimed shots.
- **The team guard** gets its free shot at the first rider that charges.

### Spats shotgun teams: the close-range answer

The House's shotgun teams start with the **Spats-25A**, a one-person 25 mm (1 inch) pump-action shotgun. It is modelled on the real Soviet [KS-23](https://en.wikipedia.org/wiki/KS-23), a 23 mm pump-action weighing about 3.85 kg with a 3+1 shell tube, scaled up to 25 mm with a 5-round magazine plus one in the chamber. The Spats is brutal inside about 25 m, weak at range and against hard cover, and kicks hard.

| Stat | Spats-25, canister | Spats-25, armour-piercing |
| --- | --- | --- |
| Projectiles | 16 large pellets per shell | One hardened penetrator (steel, or TriMetal from the foundry) |
| Energy (rifle bullet = 100) | About 6 per pellet, 92 total \[E\] | About 115 \[E\], and hard: it does not deflect and loses only half the normal energy in doors, sheet iron and armour plate |
| Effective range | About 25 m; pellets rarely wound past 35 m | About 100 m |
| Pattern | About 0.6 m across at 10 m, 1.8 m at 30 m | Single projectile |
| Gun weight | About 5 kg | Same |
| Shell weight | About 100 g (approximate) | Same |
| Tube | 6 shells (5 + 1 in the chamber) | Same |

- **Rate of fire.** Fire 1 AP and pump 1 AP, so 2 shots per turn at most. Loading the tube takes 1 AP per shell, so refilling an empty magazine takes 6 AP, a turn and a half.
- **Pellets are real projectiles.** Each pellet is traced as its own ray through the voxels with the same penetration rules, so a timber door or mud brick wall stops canister. The armour-piercing round is the answer to cover and armour.
- **Knockback and shock.** A target hit by 4 or more pellets, or by an armour-piercing round, is knocked prone. A horse hit by 3 or more pellets stops its charge where it is. Every pellet hit adds suppression.
- **Strong against big and dense targets.** A horse and rider catch most of a pattern. Against a packed mob of 12, one shell can hit 3 or 4 bodies.
- **Recoil.** Firing standing widens the next shot's spread by half and costs the shooter 1 Nerve. Kneeling, prone or resting on cover removes the penalty.
- **Overwatch.** Spats overwatch covers a short, wide cone (about 20 m) and fires once per 2 AP left. Because overwatch checks a gallop step by step, it fires at riders at point-blank range.
- **Carrying it.** The gun plus 12 shells is about 6 kg, so a Spats gunner usually stays at a Light or Medium load (Move 16 to 18 m) and can move to meet a charge.
- **Team growth (optional, like any weapon).** A Spats gunner fights fine alone. A **loader** loads 2 shells per AP instead of 1, so the tube is full again after one shot. An **ammo bearer** carries 24 extra shells (about 2.4 kg). A **second gunner** doubles the overwatch shots.
- **Cost.** 16 rays per shell is cheap: a team firing 4 shells is 64 ray walks, less than one enemy volley turn.

#### Spats-12: the standard-issue version

The **Spats-12** is the same 5+1 pump design in ordinary 12-gauge, for everyday work, and what most other members of a shotgun team carry along with rifles or submachine guns. Its reference is John Browning's pump gun, assumed here to be the [Winchester Model 1897](https://en.wikipedia.org/wiki/Winchester_Model_1897), which fits the 1898 setting: a 12-gauge pump with 5 in the tube plus 1 in the chamber, about 3.6 kg, and a 20 in (51 cm) barrel in its riot and trench versions. (If you meant the modern Browning BPS, the numbers barely change.)

Like the 1897, the Spats-12 has no trigger disconnector, so it can **slam fire**: holding the trigger fires each time the pump closes. In game, slam fire puts 3 shots out for 2 AP with double spread, the close-range "room broom" option.

**Lore.** In the game world, John Browning helped the House design both Spats guns, which is why the Spats-12 shares its action with his real pump gun. He is a candidate historical contact for the later social system, portrayed as close to the real man as possible. His name is never used as a product name (the guns stay "Spats"), and he is on the pre-release legal check list with the other historical figures.

| Stat | Spats-12, canister | Spats-12, armour-piercing |
| --- | --- | --- |
| Projectiles | 9 pellets | One hardened penetrator |
| Energy (rifle bullet = 100) | About 8 per pellet (assumed) | About 60, does not deflect |
| Effective range | About 20 m | About 75 m |
| Gun weight | About 3.6 kg, 51 cm barrel | Same |
| Shell weight | About 45 g | Same |
| Rate | Fire 1 AP, pump 1 AP, or slam fire 3 shots for 2 AP; load 1 shell per AP | Same |

#### Sample Spats team as it grows

Each new member brings a different role and weapon, using the team-growth system. The team moves at its most loaded member's pace.

| Level | Member added | Weapon | Role in the team |
| --- | --- | --- | --- |
| Start | Gunner | Spats-25 | Stops charges and riders; armour-piercing for cover |
| 2 | Loader | Spats-12 | Loads the Spats-25 at 2 shells per AP and fires when the big gun is empty |
| 3 | Rifleman | Bolt-action rifle | Reach beyond 25 m, so the team is not helpless at range |
| 4 | Guard | Submachine gun (pistol calibre, short bursts, about 50 m) | Free shot at the first charger; volume of fire up close |

A full team of 4 carries about 10 to 14 kg each and moves 16 to 18 m a turn.

### AI and production cost

Elites act as single units with a short order list (riders: scout, flank, charge an isolated or suppressed target, pull back to regroup). That adds 1 to 3 decisions a turn, which costs nothing noticeable.

Horses are the expensive part: a rigged four-legged model with walk, gallop, rear and death animations, rider poses for mounting and firing, and a larger footprint (about 1 x 3 m) that needs its own pathfinding clearance. Horse ragdolls are hard to make look right, so horses use canned death animations. In v0.1 riders are placeholder shapes, which is enough to test charges against overwatch.

## Workshop weapons in combat

Combat never stores a hand-typed "damage 7, accuracy 65%". Every combat number a weapon has is calculated from the parts and materials chosen in the workshop, so a design change always shows up on the battlefield.

| Workshop choice | Combat stats it drives |
| --- | --- |
| Cartridge (calibre, powder load) | Bullet energy, recoil (spread growth in bursts), ammunition weight |
| Barrel length and material | Energy (longer = more), base spread, heat capacity, weight |
| Action (bolt, lever, semi-auto, belt-fed) | AP per shot, burst size, jam chance under heat |
| Feed (magazine, clip, belt) | Rounds before reload, reload AP |
| Mount (shoulder, bipod, tripod) | Set-up AP, braced spread, move penalty |
| Bullet material (lead, steel core, TriMetal core) | Penetration (resistance it ignores), deflection angle, cost |
| Frame and furniture material | Weight, durability when the weapon zone is hit |

### Heat

Automatic weapons gain heat per round fired and lose some each turn. Over the limit, spread grows and jam chance rises; far over it, the barrel is damaged. **TriMetal** barrels soak heat slowly and tolerate high temperatures, so a TriMetal gun fires longer bursts before trouble. **Vanadium Steel** is cheaper, tough and a good all-round choice. This is where the foundry pays off in a fight.

### Reliability from materials: the House's machine gun alloy

**Lore.** The House is known for the alloy in its light machine gun. At its first public test the Express LMG fired 5,000 rounds without a failure; the next year it fired 25,000 without a failure. For comparison, a clean Gardner gun in British trials managed about 4 malfunctions per 10,000 rounds ([Gardner gun](https://en.wikipedia.org/wiki/Gardner_gun)). The alloy is TriMetal (confirmed by Samuel): high temperature tolerance, high wear resistance, slow heat soak. The LMG also carries the House's recoil compensator, built in two places: a muzzle device on the barrel and an absorber in the stock.

**Reliability comes from the material model, not a bonus.** Every alloy the foundry makes has three numbers that also drive armour and voxels: **wear resistance**, **heat tolerance** (temperature before trouble) and **heat soak** (how slowly it heats). A weapon's reliability stats are calculated from the materials of its barrel and action:

- Jam chance per shot = the action's base jam chance / wear resistance, times dust and fouling multipliers.
- Heat limit (rounds of sustained fire) = heat tolerance x heat soak x barrel mass factor.
- Barrel life (rounds before accuracy degrades) = base barrel life x wear resistance.

| Material | Wear resistance | Heat tolerance | Heat soak | Clean jam chance (LMG action) | Heat limit, heavy barrel | Barrel life |
| --- | --- | --- | --- | --- | --- | --- |
| Period gun steel (baseline) | 1.0 | 1.0 | 1.0 | about 0.04% (Gardner-like) | about 400 rounds (about 14 turns) | about 10,000 rounds |
| Vanadium Steel | 1.5 | 1.2 | 1.1 | about 0.027% | about 530 rounds | about 15,000 rounds |
| TriMetal | 20 | 2.0 | 2.5 | about 0.002% (under 1 in 25,000) | about 2,000 rounds (about 70 turns) | 200,000+ rounds |

All multipliers are *assumed*, chosen so TriMetal reproduces the canon 25,000-round test and period steel matches the historical figures in Historical calibration.

**What it means in play.**

- The Express LMG effectively never jams or overheats within a battle, even in sand (sand still multiplies jam chance, but from a tiny base). Its limit is ammunition: a 100-round box lasts 3 to 4 turns of full fire, so the loader and ammo bearer matter more than any barrel hand.
- Captured enemy guns and early House prototypes made of period steel jam and overheat as history did, which makes the House's reliability visible by contrast.
- Alloys made in the foundry can be tested and compared on the same three numbers, so a cheaper alloy is a real trade-off rather than a flat downgrade.

### Recoil compensation: barrel and stock

The two compensators are separate workshop parts that feed the same recoil model as every other weapon. Recoil in the game does two things: it widens spread on each follow-up shot or burst round (muzzle climb), and it costs Nerve and accuracy when firing unbraced (felt recoil).

| Part | Reduces | Effect (*assumed*) | Cost (*assumed*) |
| --- | --- | --- | --- |
| Muzzle compensator (barrel) | Muzzle climb | Spread growth per burst round or follow-up shot cut by 35% | +0.4 kg; louder side blast and bigger muzzle flash, so the gun is easier to spot |
| Stock absorber | Felt recoil | Unbraced penalty halved; recoil Nerve cost removed | +0.6 kg |
| Both together | Both | Burst spread growth about 0.65 of an uncompensated gun; can fire short bursts from the hip with a small penalty | +1.0 kg |

**Against historical machine guns.** A Maxim needed a heavy tripod and a 4 to 6 man crew to stay on target. The compensated, bipod-mounted Express LMG keeps bursts tight with a much lighter mount, so one gunner (plus a loader for ammunition) can hold a sector, and it can even fire on the move in an emergency. That, plus TriMetal reliability, is why the House's LMG punches above its weight.

**Other weapons (decided).** Compensators can go on the Express rifles and the Spats-25, but each must be custom designed in the workshop for that weapon and proved on the test range; the LMG's parts do not transfer. In play that means a design project (research time and materials) per weapon before the part can be fitted.

**Spats-25 ported barrel.** A stock option for the Spats-25: holes near the muzzle vent gas upward and sideways. Effects (*assumed*): the standing recoil penalty drops from +50% spread to +25%, and the 1 Nerve recoil cost is removed. Costs: a louder, brighter shot (easier to spot) and concussion that costs 1 Nerve to any teammate within 2 m of the muzzle when it fires.

**Spats-25 barrel options.** All values are *assumed* and come from the shared model: more barrel mass soaks recoil and heat, a longer barrel adds velocity, and the alloy's density sets the weight.

| Barrel | Recoil and rise | Energy and range | Canister pattern | Handling | Weight |
| --- | --- | --- | --- | --- | --- |
| Standard | Baseline | Baseline | Baseline | Baseline | Gun about 5 kg |
| Ported | Standing penalty halved; no recoil Nerve cost | Unchanged | Unchanged | Louder, brighter; 1 Nerve concussion to teammates within 2 m | +0.1 kg |
| Heavy | Recoil and rise down about a third; more shots before heat matters | Unchanged | Unchanged | Turning to a new target outside the current arc costs +1 AP | +1.2 kg |
| Long | Slightly less felt recoil | Energy +10%, effective range +25% | About 20% tighter | +1 AP to aim at a new target; cannot fire from inside a 1-voxel-wide doorway or window without stepping into it | +0.8 kg |

**Combinations.** Porting can be added to any barrel (ported heavy or ported long). Heavy and long can be combined into one heavy long barrel, with both sets of effects and +2.0 kg. Each combination is a custom workshop design, built and tested like the compensators.

**Spats-25B: semi-auto with pump mode (campaign unlock).** The 25B is an evolution of the pump Spats-25A, unlocked through campaign play; the 25A is the starting model, and "Spats-25" elsewhere in this doc means the 25A. The 25B fires semi-automatically and can be switched to manual pump action, like the Express rifles' bolt-action fallback. Same 5+1 magazine, same rounds, same barrel options. All values *assumed*.

|  | Semi-auto | Pump mode |
| --- | --- | --- |
| Shot | 1 AP | 1 AP fire + 1 AP pump (as Spats-25) |
| Shots per turn | Up to 4, so a full magazine empties in about 1.5 turns | 2 |
| Recoil stacking | Each follow-up in the same turn adds +50% spread unbraced (+25% ported) | None between shots |
| Jam chance per shot | 0.5% clean; x3 in sand or when fouled | Near zero |
| Low-power rounds (OC pepper, if kept) | May not cycle the action (see below) | Always work |
| Switching mode | 1 AP | 1 AP |
| Weight | About 5.5 kg (+0.5 kg for the gas system) | Same |

Compensators and barrel options work the same way on the 25B, and they matter more there: a stock absorber and a heavy or ported barrel are what make semi-auto fire controllable. Pump mode is the reliable fallback for sand, fouling and low-power rounds.

**Why the pump mode exists (confirmed by Samuel).** Lighter rounds sometimes do not fully cycle the semi-auto action. Rule: each load has a recoil impulse calculated from its projectile mass and velocity; below the action's cycling threshold, a semi-auto shot can fail to eject and feed (a 1 AP clearing action, or switch to pump).

| Load | Fails to cycle in semi-auto (*assumed*) |
| --- | --- |
| Canister (full load) | Never |
| Armour-piercing | Never |
| Slug (if kept) | Never |
| Reduced or light canister (workshop design) | 15% |
| OC pepper (if kept) | 40% |

The workshop shows the cycling margin when a new load is designed, so the player knows before battle which rounds need pump mode.

- [ ] What unlocks the Spats-25B: a research node, a historical contact, a new workshop part (gas system), or a mix?

**Spats-25C (rumoured, not designed).** There is talk in-world of a 25C with a replaceable drum magazine. It has no stats and is not in the first campaign or the prototype. If designed later, a drum would change the model in three ways: more rounds per load than the 5+1 tube, a slower swap than a box but far faster than loading shells one by one, and extra weight and bulk that lower Move and make the gun clumsier in cover. It is a good candidate for the player to design themselves in the workshop.

### Armour

Armour plates use the same material numbers as walls. A TriMetal breastplate is just a few voxels' worth of very hard, high-resistance material strapped to the torso zone, so the same penetration rule decides whether a bullet gets through. Armour weight shortens move legs.

## Armour and clothing

Everyone starts in cloth: whatever they are wearing. Against rifles cloth protects almost nothing, so in the base game the fight is decided by cover, not armour. Cloth and leather matter only against weak projectiles and blades. All values *assumed*, in the same energy units as the Lee-Enfield baseline (100).

### Clothing as material

| Clothing | Who wears it | Resistance (energy lost) | Cut reduction | Thrust reduction |
| --- | --- | --- | --- | --- |
| Light cotton | Most enemy warriors | 1 | 10% | 0% |
| SEAS uniform (merino, stormcloth) | House troops | 2 | 20% | 5% |
| SEAS leather panels (kangaroo leather) | House troops, where fitted | 4 | 40% | 15% |

**Starting armour: hard leather and buff coats.** House troops start with hard leather or whatever buff coats and similar period gear are available. Real [buff coats](https://en.wikipedia.org/wiki/Buff_coat) were oil-tanned cowhide 1.5 to 5.6 mm thick, weighing 1.9 to 3.4 kg; they gave some protection against sword cuts, were ineffective against thrusts, and stopped firearms only when bullets were spent \[S\].

| Hard leather / buff coat | Value (*assumed*, from the sourced behaviour) |
| --- | --- |
| Resistance | 6: stops spent bullets, canister pellets beyond about 20 m, and some crossbow bolts at long range |
| Cut reduction | 50% |
| Thrust reduction | 10% |
| Covers | Torso and upper arms; skirts to the upper thigh on long coats |
| Weight | 2 to 3.5 kg |

The Ottawa Scouts' leather shield is covered under Elite units.

### What gets through

| Threat | Against cloth | Note |
| --- | --- | --- |
| Lee-Enfield (100), enemy rifles (about 90) | Passes through cloth with almost no loss | Cloth is irrelevant. |
| .45 Express (about 200 to 230) | Passes through cloth and often through the whole body | Can hit a second man behind the first in a dense mob. |
| Spats canister (about 6 per pellet) | Each pellet loses 1 to 4; leather can stop pellets at the edge of the pattern at long range | Close range: cloth does nothing. |
| Pneumatics and pistols (5 to 34) | Small loss; leather matters for the crossbow | Bolts and blades use cutting damage (below). |
| Spears and swords | Cloth and leather reduce cuts more than thrusts | A spear thrust mostly ignores cloth. |

### Wounds without armour

Damage equals the energy **deposited** in a body zone, not the bullet's total energy. A bullet that passes straight through deposits only part of its energy and keeps the rest.

- Flesh resistance (*assumed*): torso about 60, limbs about 30, head about 40. A Lee-Enfield round through the torso deposits about 60 and exits with about 40.
- **Type A** (partition, expanding) deposits more and rarely exits: more damage per hit, less over-penetration.
- **Type B** (vanadium steel core) passes through more easily: less damage per body, but it defeats barriers and can hit the next man. This matches the real problem of clean-passing .303 bullets that led the British to use hollow-point rounds at [Omdurman](https://en.wikipedia.org/wiki/Battle_of_Omdurman).
- Crossbow bolts and blades use a separate **cutting** damage value (from the bolt head or blade) instead of energy, so a crossbow bolt is lethal to an unarmoured man even with low energy; cloth and leather reduce it by their cut or thrust reduction.
- Body zones keep their effects from Aiming and ballistics (head: usually lethal; legs: halved movement; arms: spread or reload penalties).

### Armour above cloth: the House's armour line

Cloth stays the default for everyone. The pieces below are campaign unlocks (decided: not available at the start, when hard leather and buff coats are the best on offer), from Samuel's armour files (DMHAS, Stalwart Sentinel, Field Kit chapter, Warden list). The files give construction and roles but **no weights, areal density or test data**, so every number below is *assumed*, derived from the energy model and, for the Stalwart, from its L3+ rating against 7x57 Mauser (about 2,000 ft-lb, roughly 105 game energy, *approximate*).

| Item | Construction (from files) | Covers | Resistance (*assumed*) | Weight (*assumed*) |
| --- | --- | --- | --- | --- |
| DMHAS Tier 1 Linothorax | Stormcloth shell over TriMetal wire mesh, jute lining, quilted padding | Torso | 15; cuts -70%, thrusts -40% | about 3 kg |
| DMHAS Tier 2 Ti-V Brigandine | Overlapping titanium-vanadium lamellar plates in a kangaroo leather and Stormcloth carrier; separate heart plate | Torso above the belt | 70; 110 over the sternum and heart (triple overlap) | about 7 kg |
| DMHAS Combat Helmet | Single-piece Ti-V shell, leather cradle, hearing inserts | Head (not face) | 40; hearing inserts prevent concussion Nerve loss from heavy guns | about 1.5 kg |
| Stalwart Sentinel plated vest | Five laminated plates (chromide strike face, TriMetal core, titanium backer), Ti-W mesh hinges | Torso, front and back, no gaps when kneeling or prone | 120 | about 12 kg |

**What it stops (with these assumed values).**

- Linothorax alone: pellets at range, pistol rounds, crossbow bolts at long range, most blade cuts. Rifles pass through.
- Linothorax plus Brigandine: old enemy rifles (about 90) stopped over the heart and mostly stopped elsewhere at range; a close Lee-Enfield-class hit gets through outside the heart zone.
- Stalwart Sentinel: stops every period rifle round including 7x57 Mauser. It does **not** reliably stop the House's own .45 Express (about 200 to 230); Type B goes through.
- Nothing covers arms, legs, neck or groin, so free aim at limbs is how both sides beat armour.

**Type A versus Type B against armour.** Expanding Type A rounds lose 50% more energy against hard plate (*assumed*): deadly on flesh, poor on armour. Steel-core Type B loses 40% less (*assumed*): the round for armoured or entrenched targets.

**Move.** A rifleman with Linothorax, Brigandine and helmet carries about 18 to 20 kg in total (Medium load, Move 16 m). With the Stalwart vest he reaches about 24 to 26 kg (Heavy load starts at 25 kg, Move 12 m).

**Galvanic isolation.** The files require Ti and TriMetal plates to be kept apart from Duralumin parts. In the workshop, a design that mixes them without isolation loses durability between battles.

**Not armour.** The Fighting Tunic (Stormcloth, recoil pad, high collar), Stormcoat, Waxed Wool Field Tunic, Field Boots (Duralumin shank), Merino Field Trousers (optional leather knee plate) and the Ti-V Sporran count as clothing at the SEAS row above. Tunics and cloaks worn over armour add nothing.

### Armour questions for Samuel

- [ ] What unlocks each armour tier (Linothorax, Brigandine, helmet, Stalwart Sentinel): research nodes, contacts, foundry alloys, or a mix? Do they unlock together as the DMHAS or one piece at a time?
- [ ] Weights and thicknesses for each piece, to replace the assumed values.
- [ ] Should the Stalwart Sentinel stop the House's own .45 Express? With these values it does not.
- [ ] Is there any limb, neck or groin protection, or are those always open?
- [ ] Should enemy leaders or riders have mail or quilted armour, and should horses have any protection?

## Historical calibration

The real Sudan battles mostly back the design: entrenched rifles and machine guns stopped massed charges well short of the line, charges that did reach contact were short and brutal, and sand jammed machine guns. Two current assumptions are off: rifle jam rates are too high in clean conditions, and machine gun overheating is too fast. Each finding below is marked **\[S\]** (stated in the linked source) or **\[I\]** (inferred by Claude from sources, not stated).

### What happened

| Event | What the sources say | Tag |
| --- | --- | --- |
| [Omdurman, 1898](https://en.wikipedia.org/wiki/Battle_of_Omdurman) | British artillery opened at about 2,750 m. Infantry fired from behind a thorn zariba and trenches. No attacker got closer than about 50 m. The frontal attack cost the Mahdists about 4,000 casualties; British losses for the whole battle were 47 killed and 382 wounded. | \[S\] |
| [Maxim at Omdurman](https://warhistory.org/2019/11/27/the-maxim-in-battle/) | Six Maxims at about 600 rounds a minute; an observer called it "not a battle, but an execution". (Other accounts give more guns; the count is uncertain.) | \[S\], count uncertain |
| [Maxim gun](https://en.wikipedia.org/wiki/Maxim_gun) | 550 to 600 rounds a minute, 250-round belt, gun 27.2 kg, crew of 4 to 6 plus men for ammunition and water. Water cooling allowed long sustained fire; the air-cooled light model needed a pause after about 400 rounds. At Shangani (1893), 700 men with 5 Maxims held off about 5,000. | \[S\] |
| [Abu Klea, 1885](https://en.wikipedia.org/wiki/Battle_of_Abu_Klea) | A Gardner gun fired about 70 rounds and jammed in the sand while its crew was cut down. A gap opened at a corner and the square broke; attackers got inside but were driven out. The battle lasted about 15 minutes: 74 British killed, about 1,100 Mahdist dead. | \[S\] |
| [Gardner gun trials](https://en.wikipedia.org/wiki/Gardner_gun) | In clean British trials, about 4 malfunctions per 10,000 rounds, but the mechanism proved vulnerable to desert sand and dust. | \[S\] |
| [Martini-Henry](https://en.wikipedia.org/wiki/Martini%E2%80%93Henry) | About 12 rounds a minute, effective to about 400 yd. Thin rolled-brass cartridges could stick or tear in the chamber, made worse by black powder fouling. Parliament asked about [cartridge failures in the Sudan](https://api.parliament.uk/historic-hansard/commons/1885/mar/10/army-war-in-the-soudan-martini-henry) in March 1885. Replaced by the Lee-Metford for its higher rate of fire. | \[S\] |
| [21st Lancers at Omdurman](https://www.historynet.com/ambush-at-abu-sunt-the-21st-lancers-at-the-battle-of-omdurman/) | About 320 riders charged what looked like a few hundred men; over 2,000 waited in a hidden dry stream bed 4 to 6 ft deep. The clash lasted under 2 minutes: 21 killed, 50 wounded, 119 of 320 horses killed or wounded. Unhorsed men were killed in the press; some lances and swords shattered. | \[S\] |
| [Winchester 1897](https://en.wikipedia.org/wiki/Winchester_Model_1897) | Buckshot of nine 00 pellets; slam fire made it very effective up close ("trench broom"). | \[S\] |
| Mud brick against rifle bullets | A [study of adobe ballistic resistance](https://repository.tudelft.nl/record/uuid:d132ebef-8315-4eee-88bc-aeefd4d442bd) exists, but no usable figures were found in the sources read. | Not found |

### Calibration notes for the game

- **Charges against a prepared line should fail before contact.** Omdurman's frontal attack never got within 50 m of an entrenched line with rifles, Maxims and artillery. The playtest target of breaking a mob of 12 in 2 turns of machine gun fire across open ground fits. \[I\]
- **Contact is short and lethal both ways.** Abu Klea (15 minutes) and the Lancers (under 2 minutes, a third of horses hit) support big Nerve and damage swings on contact, and support hidden ditches as terrain that hides mobs and wrecks riders. \[I\]
- **Most killing happens beyond our maps.** Artillery opened at 2,750 m, and rifles and Maxims fired far beyond a 200 to 300 m voxel map. A simple **approach phase** before a battle could thin and shake mobs according to the player's long-range assets, so the on-map fight starts at the last few hundred metres. \[I\]
- **Jams: rare when clean, common in sand.** A clean Gardner managed about 4 malfunctions per 10,000 rounds; in Sudan dust one jammed after 70. Suggested model: a very low clean rate (about 0.05% per shot), multiplied heavily (x20 to x50) by blowing sand or a weapon left in sand. \[I from S\]
- **Machine gun heat: slower than this doc assumed.** An air-cooled Maxim could fire about 400 rounds before a pause. A heavy-barrel Express LMG should then manage about 12 to 14 turns of full fire, not 3; the 100-round box (a reload every 3 to 4 turns) is the real limit. \[I from S\]
- **Crew-served guns really were crewed.** Maxims had 4 to 6 men plus ammunition and water carriers, which matches the team-growth members (loader, ammo bearer, barrel hand or water). \[S\]
- **Older enemy rifles should foul and jam more.** Martini-era cartridges stuck and tore; captured older rifles in Mahdist hands should have a higher jam rate than House weapons. \[I\]
- **Mahdist rifle accuracy is not sourced here.** The doc's low-accuracy volley assumption is a game choice, not a documented figure. \[I\]

### Where the doc disagrees with history (for Samuel)

None of Samuel's canon values conflict with these sources. The conflicts are with assumptions made in this doc:

- [ ] Mk1 semi-auto jam chance of 1% per shot is about 20 times the clean-condition rate implied by the Gardner trials. Lower it to about 0.05% clean, with sand as the big multiplier?
- [ ] Machine gun overheating after about 3 turns is too fast; history suggests about 400 rounds (12 to 14 turns). Change it?
- [ ] Should an approach phase represent the long-range fire that did most of the killing at Omdurman?
- [ ] Mud brick resistance (45 per voxel) is still a guess; no sourced numbers were found.

## v0.1 combat prototype

The first playable slice is one small map, 4 player units against about 40 enemies in mobs, with placeholder art. It proves the four things that make or break the design: free aim through voxels, deterministic penetration, suppression breaking a charge, and an enemy turn that stays fast.

### In the slice

- One map of 64 x 64 x 16 voxels: a village edge with mud brick houses, a thorn hedge, a ditch and open ground.
- Player: 1 hero (Express rifle, Rally and Steady Hand), 1 hero (Express rifle, Point Blank), 1 fire team of 3 (Express LMG gunner and 2 riflemen), 1 Spats-25A team of 2 (gunner and loader, the loader optional).
- Enemies: about 40, built from the max mob size setting so both sizes can be playtested. At 12: 2 spear mobs and 1 rifle mob of 12, plus a marksman pair. At 8: 3 spear mobs and 2 rifle mobs of 8. Each mob has a leader. Plus one group of 3 riders as placeholder shapes, to test charges against overwatch.
- Turns, 4 AP, Nerve, free aim with spread rings, voxel ray bullets, 5 materials, body parts, suppression, band morale, charges, simple voxel removal by gunfire and one demolition charge.
- Weapons defined as data files using the workshop stat rules, with no workshop screen yet.
- Win by routing or killing all bands; lose if all player units fall or falter.

### Left out on purpose

Collapse of floating voxels, horse models and animation, heat beyond a simple counter, campaign, crafting UI, co-op networking, final art, ragdolls (simple death animation instead).

### Build approach

- **Godot 4, current stable**, which ships Jolt as a built-in physics option, so no extra physics addon is needed for debris later.
- **Simulation separate from presentation.** All combat rules live in plain code that never reads the scene tree or floats from physics. The visual layer only plays back results. This is what makes co-op and replays possible later, and it must be in place from day one because it is very hard to retrofit.
- **Own simple voxel mesher** (chunks of 16 voxels, one mesh per chunk, rebuilt when a voxel changes). A map this size does not need a voxel engine addon, and avoiding one avoids a custom Godot build.
- **Automated tests** for the rules: fire the same shot from the same seed and check the exact same hits, so determinism is checked on every change.

### Build order

1. Voxel map, chunk mesher, camera, unit placement.
2. Turn loop, AP, movement on the walkable grid.
3. Free aim UI, voxel ray bullets, materials, penetration, body parts, damage.
4. Voxel damage and removal.
5. Suppression, Nerve, band morale.
6. Band AI, flow fields, charges, intent arrows.
7. Teams with members, hero abilities.
8. Tuning pass and playtest by Samuel.

### Feasibility and risks

| Risk | Why it matters | Plan |
| --- | --- | --- |
| Determinism across machines | Floats can differ between CPUs; co-op would desync | Integer and fixed-point maths in the simulation only; test with seeded replays |
| Enemy turn length at 36 to 48 | Slow turns kill outnumbered fights | Band-level AI, flow fields, fast-forward |
| Voxel rebuild cost | Big explosions touch many chunks | Small chunks, rebuild only changed ones, spread rebuilds across frames |
| Readability of free aim | Players must trust what the rings show | Show every body part and voxel the rings overlap before firing |
| Art | AI-generated characters need rigs and animations | Placeholder capsules in v0.1; art pipeline is a separate task |

Everything in the slice is standard Godot work with no unproven technology. The hardest part is discipline: keeping the simulation deterministic and separate, not any single feature.

## Open questions for Samuel

- [ ] Is "2x Phoenix Point style" right as read here (free AP spending plus free aim)? Or did you mean something else, such as two actions per turn?
- [ ] Can heroes also gain attendants (a hero with a personal loader), or do only teams grow by members?
- [ ] Should fallen team members and heroes die permanently, or be wounded and out for a few missions?
- [ ] How long should a typical battle take: about 20 minutes, or longer set-piece fights of 45+ minutes?
- [ ] Is the short fortify phase (placing sandbags and thorn hedges before some battles) wanted?
- [ ] Is 4 AP per turn the right feel, or do you want finer control (for example 8 smaller points)?
- [ ] Should the v0.1 prototype be built next, in the house-of-douglas-tactics repo?

* [ ] How dense is TriMetal compared with steel? This sets how much a TriMetal gun or breastplate slows its carrier.
* [ ] Should Move stay tied to AP (moving less when you shoot more), or be a separate allowance you can always use in full?

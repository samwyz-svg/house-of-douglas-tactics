# Confirmed design decisions

Short form of what Samuel has decided. Detail lives in the scope and combat docs.

## Identity and setting
- The House of Douglas is a mercenary company. Alternate-history industrial
  (Gilded Age) era. No magic; every edge comes from engineering.
- The House fights at the edges of real campaigns (first: Sudan, 1880s-1898).
  Enemies approximate real unit types and equipment; no named historical units
  appear on screen. Enemies carry historically accurate weapons.
- Historical figures (e.g. Tesla, Carnegie) are portrayed as close to the real
  people as possible. Their names are never product names. John Browning helped
  design House weapons in-world; his name never appears on a product.
- Free and AI-generated art, Steam release goal (with AI disclosure).

## Combat
- Turn-based squad tactics: 4-6 player units vs 36-48 enemies. Firepower and
  position against numbers (Omdurman-style asymmetry).
- Free AP spending plus free aim, real projectiles, body parts. 4 AP per turn,
  one turn is about 3 s of in-world time.
- Some "heroes" are small teams (fire team, LMG pair, Spats team) that grow as
  they level.
- Enemies fight in bands (max size tunable, start at 12) raining
  low-accuracy volleys. Elite enemies: riders (skilled, strong melee, hard to
  suppress), champions, marksmen.
- Move per turn is fixed by carried weight; teams move at the pace of their most
  loaded member.
- Materials behave realistically (a bullet through a door loses energy).
  Deterministic rule-based ballistics; physics engine for visuals only.

## Weapons and gear (highlights)
- Baseline: Lee-Enfield = energy 100. All weapons stored relative to it.
- Express Mk1: semi-auto, 11+1, 6-round stripper clips. Mk2 "Bulldog" (4x
  optic) replaces it; burst is a campaign unlock. Mk3: suppressed, long range,
  burst. Full auto only on the LMG.
- House LMG: famous TriMetal alloy, public 5,000 and 25,000-round tests with no
  failures, recoil compensator at muzzle and stock.
- Spats-25A: one-person 25 mm pump shotgun (5+1, canister and AP rounds), the
  close-range counter to riders. 25B semi-auto is an unlock; 25C drum is only a
  rumour. Spats-12 is the 12-gauge standard issue.
- Starting armour: hard leather / buff coat. DMHAS and Stalwart Sentinel are
  unlocks.
- Ottawa Scouts: First Nations / Métis scout section, ambush doctrine, DSL-CX
  crossbows, leather shields, hand axes, Vanadium Steel blades. Full standing, no
  stereotypes; Ojibwe lines need fluent-speaker review.

## Crafting and materials
- KSP-style designer for guns (and later vehicles) from an in-world tech pool.
- Foundry: mix alloys and test them. TriMetal (high heat tolerance, high wear
  resistance, slow heat soak) for gun parts and armour. Vanadium Steel (with a
  touch of Ti and W), licensed from Carnegie.

## Look
- Uniform: cotton shirt, linen coat, slouch hat, red scarf; triaxially woven
  merino hooded cape coat carried rolled, doubles as a bedroll.
- Emblem: red winged heart on hat, cape and sleeve.

## Sudan campaign (December 2026)
- The player leads a group of mercenaries taking contracts from each faction, to
  gain wealth and status. Models: MechWarrior Mercenaries and BattleTech, Mount &
  Blade, and other games about a rising mercenary lord.
- Each faction has a favor tracker.
- The villages' contract starts as a conversation: a request to limit collateral
  damage. The villages take no part in slavery.
- The Ottoman Sultan can be the mercenaries' patron. He gets no public credit, and
  accepts peace as his victory.
- Companies with the right skills can also offer services to the villages and other
  employers, such as digging clean wells or filtering water.
- Camp has a personnel board for hiring whoever is available: engineers, doctors,
  extra soldiers, armorers.
- Possibly: contracts with researchers back home.
- Say the Mahdists wanted independence or self-rule.
- Other factions become playable later, so design documents say "the player", not
  "the House".
- Sudan is one of several campaigns, and is treated with respect and accuracy.
- The proposal built on this: [sudan-contracts-plan.md](sudan-contracts-plan.md).

## Later (post-launch or after the first playable)
- Social system: meet people, trade knowledge, combine contacts for new tech.
  Needs a House rep, a British Empire rep and local faction reps. Diplomatic
  victory possible but very hard.
- Water missions are a frequent type (guarding or threatening supplies; best
  answer is building oversized water projects for villages).
- Co-op, 4X strategic layer (an expansion).

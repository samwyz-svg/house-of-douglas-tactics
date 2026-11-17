# House of Douglas: Tactics — Design Document (v0.1)

A turn-based tactical RPG for phones, between *Final Fantasy Tactics* (named characters, height, jobs, story)
and *Panzer General* (unit types, supply, prestige, core army carried between battles), set in the late-Victorian
colonial wars. You command the fictional **Douglas Highlanders** inside real campaigns with real politics.

## Pillars
1. **Real history, fictional family.** Battles, dates, commanders and political pressures are researched; the Douglas
   officers and regiment are invented so characters can have arcs without falsifying the record.
2. **Technology is the progression.** Martini-Henry and the jam-prone Gardner give way to Maxims, Lee-Metford/Enfield,
   gunboats, heliographs, pom-poms. Each unlock is paid for in Crown Favour and Research.
3. **Politics is a second battlefield.** Between battles: Parliament, the War Office, the press, rival generals.
4. **Period tactics, not generic fantasy.** The square, the volley, the charge, entrenchment, smokeless powder.

## Campaigns
Recommended order gives a natural technology arc (the core army carries over, Panzer General style):

| # | Campaign | Years | Tone / hook | Tech arc |
|---|----------|-------|-------------|----------|
| 1 | **The Sudan** | 1884–85 (Gordon Relief), 1896–98 (Reconquest) | Desert Column, Abu Klea, Abu Kru, Gubat, Atbara, Omdurman. The 1885 failure then the 1898 revenge. | Martini-Henry, Gardner, camels, squares → Maxim, Lee-Metford, Nile gunboats, 21st Lancers |
| 2 | **The Second Boer War** | 1899–1902 | Black Week, Magersfontein (Highland Brigade), relief of Ladysmith/Kimberley, Roberts and Kitchener, then the guerrilla war and blockhouses | smokeless Mauser vs. Lee-Enfield, trenches, pom-poms, balloons, armoured trains |

Other c.1889 suggestions (candidates for DLC/later campaigns): **Matabele Wars 1893–96** (Maxim guns vs. massed impis,
the Shangani Patrol), **Tirah / NW Frontier 1897** (mountain warfare, strong height mechanics), **Boxer Rising 1900**
(multinational, naval landing). The Sudan → Boer pair is the strongest for the "better weapons and Crown support" arc.

## Core battle rules (implemented in `src/core`)
- **Hex grid, FFT-style height.** Terrain has elevation; steep climbs bar guns and mounts; high ground improves defence.
- **Panzer-style strength steps** (10 per unit), ammo, suppression, entrenchment (units that hold still dig in).
- **Zone of control:** entering a hex next to an enemy ends movement.
- **Ranged fire** costs ammo, jam chance on mechanical guns (Gardner: 20%).
- **Melee/charge:** movers with a `charge` stat hit harder after moving 2+ hexes; defenders with rifles get an
  opportunity volley first. **Square**: infantry can form square (cannot move, +defence, better counters, reduced
  charge effect, range 2). Forming/breaking square uses the unit's action.
- **Win/lose (Abu Klea slice):** hold the wells before turn limit, or destroy the enemy; lose if the commander falls.

## House of Douglas (HoD) weapons and classes
The HoD universe is deliberately anachronistic; these are in `src/core/data.ts` and tested.

- **Standard HoD rifle:** a slightly faster .45-70 using smokeless nitro/brown powder, stiff but not hateful recoil.
  Currently a modest attack bump on the Douglas Highlanders (7 -> 8) over Martini-Henry line infantry.
- **Douglas .45 Express (the standard HoD rifle), rules plan:** 10-round removable box magazine, also fed by stripper
  clips. Doctrine is early-WW1: **clips are the norm** (top the magazine up quickly and cheaply, keep a steady aimed
  rate), and **spare pre-loaded boxes are carried as the emergency option** (fastest reload, for a burst when a charge
  arrives or a position is rushed). Planned model: ammo = rounds in box + clip reserve + spare boxes; clip top-up costs a
  fraction of an action, a box swap costs less but spends a spare; *rapid fire* spends extra rounds for more power.
  Not yet implemented (needs the ammo/supply rework below).
- **Air rifleman** (the DSL-14 Pneumatic Precision Rifle, 7 mm steel rod, nitrogen-fed; the earlier ".50" label was a misremembering; sniper, totally quiet): range 5, attack 10, 4 shots. Shots never suppress the target,
  and the shooter stays **unseen by the enemy unless an enemy stands adjacent**. The enemy AI can't target an unseen unit.
  This is the one special unit in the base roster (an experimental Douglas detachment).
- **Light machine gun team** (gunner + ammo bearer): 2 crew, ammo 8, strong volley; fires at 70% after moving.
  Below half strength one crewman is lost and the gun fires at 60%.
- **20mm autocannon team:** 2 crew, range 4, attack 13, must not move to fire. Heavy (gun mobility: no steep climbs).
- **SPATS gunner** (25mm shotgun + pistol): canister to range 2 (splashes 50% onto an enemy next to the target, can fire
  point-blank), and 3 tungsten/titanium **slugs** reaching range 4 with attack 14. Pistol/melee 6 as fallback.
- **Submachine gunner:** range 2, move 4, fires point-blank, strong opportunity fire against charges.

**Sidearms (lore, not yet implemented):** the standard pistol has a helical magazine of 40 rounds; an alternate .50 pistol
carries 12 rounds ("not a magnum, but slow and deadly at close range"). Planned as officer/loadout choices.

**Availability:** the tech tree isn't built yet. For now `createGame(scenario, seed, unlocked)` takes a list of unlocked
classes; the slice unlocks LMG and SPATS by default (the earliest techs), and `?unlock=lmg,spats,smg,ac20` in the URL
sets the list. The air rifleman is always present. Later, unlocks are paid for in Research and Crown Favour.

Emergent behaviour worth noting: the AI avoids squares, so squaring your infantry pushes the charge onto your
non-square specialists. Protect them with the square, don't just rely on it.

> **Superseded in part:** see `docs/HOD_ARMOURY.md` for the user's weapon data, force size (Night Walkers) and decisions;
> the placeholder classes above will be reworked to match it.

## Meta layer (planned)
- **Crown Favour** (political capital) — earned by victories, press coverage, patrons; spent on reinforcements,
  new equipment, freedom of action. Lost to casualties, scandals, delay.
- **Research / Technology** — projects (Maxim guns, heliograph, field telegraph, Lee-Metford rifles, gunboats,
  medical corps) with prerequisites tied to real dates; some require Favour, some require battle experience.
- **Intrigue events** between missions (e.g. the Gordon relief delay, Wolseley "ring" vs. Roberts "ring", Kitchener
  and the press, the concentration-camp controversy) with choices that change resources and scenario setup.
- **Characters:** Douglas officers with traits and promotion paths; jobs (line, Highland, gunner, scout, staff).
- **Core army** persists with veterancy and equipment; wounded/dead matter.

## Implementation status (rework 1)
Built: 50 m hexes with metre-based ranges; 24 x 16 Abu Klea; pan/zoom; Night Walkers roster (up to 10 tokens, default 6,
difficulty slider with banked command points in localStorage); carry levels (ammo, move, water); water as a core meter;
DSL-14 with three power settings, nitrogen gas, and a pressure/regulator model; SPATS canister and slug; alert and
detection with terrain concealment; opportunity (advance) fire; AI Crown allies that hold ground; Ansar start unaware.
Not yet built: preparation phase, equipment choices beyond carry level and marksman, night/dusk scenarios, local training,
the armourer's truck as a campaign asset, regulator toggle in the UI, "body discovered" alerts, Omdurman.
Balance: checked only against scripted bots (6 tokens loses to a naive advance, 8 tokens wins); needs human playtesting.

## Reinforcements and acclimatization (built)
- **Enemy reinforcements:** from a scenario's start turn, each enemy turn has a chance to announce a wave with a dust
  cloud on an entry point (map edges, wadi ends). The wave (1-3 tokens, mostly spearmen, sometimes riflemen or an
  emir's guard) arrives alert on the next enemy turn. A per-battle cap limits the total. A crown unit standing on an entry
  point denies it. Abu Klea: from turn 3, 40% per turn, 9 tokens maximum.
- **Acclimatization:** campaign state with three levels (fresh from Canada, seasoned, hardened). From the scenario's
  "heat of the day" turn, fresh troops fight at 85%, move a hex less and drink an extra water each round; seasoned troops
  fight at 95% and drink extra every other round; hardened troops are unaffected. Crown regulars are already used to the
  climate.
- **Campaign opening (planned):** the campaign starts with the Canadians struggling to acclimatize. The first missions
  should teach heat, water and fatigue, and acclimatization rises as missions are completed (and perhaps through
  training with local guides between missions).

## Roadmap
1. ✅ Vertical slice: Abu Klea, 8 unit classes, AI, tests, phone-ready canvas UI.
2. Second Sudan scenario (Omdurman) to prove the tech/unit delta; save/load; scenario data in JSON.
3. Meta layer: Favour/research screen and a briefing/dialogue system.
4. Real art & audio pipeline (see below); swap canvas renderer for a sprite/atlas renderer (Phaser or PixiJS).
5. Boer War campaign; wrap with Capacitor for iOS/Android.

## Technology choice
**TypeScript + Vite; game logic fully separated from rendering** (`src/core` has no DOM). It runs in any phone
browser today (installable as a PWA), and can be wrapped with Capacitor for the App Store / Play Store. If you later
prefer Godot/Unity for art tooling, `src/core` is a readable rules spec to port.

## Art and story — an honest note
This repo currently uses programmer art (coloured hexes, letter tokens). **High-quality art can't be generated by
the code here.** Realistic options, which we should choose between before building more:
- Commission an illustrator/pixel artist for unit sprites, terrain tiles and portraits (best quality, controllable).
- Use licensed/CC0 asset packs for prototyping (e.g. generic desert tiles) and replace later.
- AI-assisted concept art with human cleanup (check licensing and consistency; style drift is a real risk).
- Period public-domain material (Victorian engravings, photographs, maps) for UI frames, event art and loading screens.
The renderer will be built around an asset manifest so art can be dropped in without touching rules.

Story is something I can draft at depth (historically researched campaign scripts, character bible, branching
political events); it should be cross-checked against sources before shipping.

## Open questions for you
- Art route (above), and rough budget/timeline?
- Tone: how should the game treat colonial conflict (e.g. perspective of Mahdist/Boer characters, the concentration
  camps, the war's moral framing)? A mature, multi-perspective approach is feasible but needs a decision.
- Single-player only, or also hot-seat/online?
- Monetisation (premium vs. free)? It affects scope and platform choices.

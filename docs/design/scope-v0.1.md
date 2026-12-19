# House of Douglas: Scope v0.1

Dec 8, 2026 · Samuel

## Pitch and pillars

You command the House of Douglas, a mercenary company that takes contracts and fights turn-based squad battles in fully destructible voxel environments. Between fights you research new technology and engineer your own weapons from it. There is no magic: every edge comes from engineering.

1. **Engineer your arsenal.** Players mix their own alloys in a foundry, shape them into parts and design weapons (later vehicles) from them, then push those designs to absurd extremes. This is the game's signature system.
2. **Everything breaks.** Walls, floors and cover are voxels. Explosives and heavy weapons open new lines of fire and new paths.
3. **Heroes and fire teams.** 4 to 6 units per battle. Some are single heroes, some are 2 to 3 person teams that move and act as one.
4. **Run the company.** Between battles you pick contracts, manage money and materials, and heal and refit your units. A full 4X campaign layer comes later as an expansion.

## Setting

The House of Douglas is a mercenary company in a world of advanced engineering, firearms and fast technological change, with no magic. Its name is its brand: a company that sells victory to whoever pays, and builds its own reputation, assets and arsenal over the campaign.

- **Tone:** serious by default, with room for the player to get wild through what they build.
- **Technology:** guns, explosives, vehicles and machines are the heart of the fiction. Research is how the world moves forward.
- **Open:** the world itself (era, map, rival factions, who hires the House) is still to be written. The examples so far (Carnegie licensing steel, Tesla working with Carnegie) point to an alternate-history Gilded Age, where inventors and industrialists are contacts the House can deal with. Historical figures such as Tesla and Carnegie appear as close to the real people as possible: their real expertise, personalities and known history, placed in an alternate timeline. Some appear only in the lore (Carnegie licenses steel, for example); others can be met as contacts. A short world brief is the first writing task after this scope is agreed.

## Core loop

One loop runs the whole game: take a contract, fight it, collect pay and salvage, then research, craft and heal before the next one. A session is one or two loops; a battle takes about 20 to 40 minutes.

*Diagram: Every contract feeds the next: fight, get paid, refit, choose again (core loop · 4 steps, repeated each contract)*

The battle is the centre. Everything else exists to change what you bring to the next fight.

## Tactical combat

Battles are turn-based on a 3D voxel grid where one voxel is one movement cell (about 1 m). Gameplay reads the same grid the player sees, so destruction changes cover, line of sight and paths immediately.

**Turn structure**

- Player phase, then enemy phase. Each unit has 2 action points: move, shoot, use an item, or overwatch.
- Cover comes from solid voxels next to a unit: half cover (1 voxel high) or full cover (2 voxels high). Blow the wall away and the cover is gone.
- Line of sight and hit chance are computed by tracing through the voxel grid, not through physics, so results are exact and repeatable.

**Heroes and fire teams**

- A hero is one character. A fire team is 2 to 3 soldiers that occupy one cell, move together and share one set of action points.
- A team's health is its members. Each casualty lowers the team's firepower or removes an ability, so a damaged team is still useful but weaker.
- Crew-served weapons such as a 2-person light machine gun team spend an action to set up, then gain suppression and accuracy. Moving breaks the setup.

**Destruction**

- Every voxel has a material with hit points: wood, brick, concrete, steel.
- Explosives and heavy weapons damage voxels in a radius or along a line. Some weapon traits (see crafting) punch through walls.
- First version: voxels left floating with no support fall and break. Full structural simulation (buildings that sag and topple) is deferred.
- Falling debris and dust are visual only (Jolt physics and Effekseer). They never decide a gameplay outcome.

## Materials and ballistics

World materials behave the way you expect: a bullet through a wooden door comes out slower and a little off line, steel plate stops it or sends it skipping off, and brick crumbles under sustained fire. This is computed by game rules based on real-world behaviour, not by a full physics simulation, so every result is exact, repeatable and safe for co-op later.

**One material model for everything**

- Voxels in the world, crafted alloys, armour plates and ammunition all use the same property set: density, hardness, toughness, thickness, heat tolerance and flammability.
- A wooden door, a TriMetal armour plate and a Vanadium Steel bullet core are all rows in the same table. What players learn in the foundry is exactly what applies on the battlefield.
- A voxel can be thinner than its cell (a door, a sheet-metal wall), so thin materials behave like thin materials.

**How a shot is resolved**

1. The shot carries energy (from the weapon), calibre, and the hardness of its penetrator (from the ammunition's alloy).
2. It is traced cell by cell through the voxel grid along its line of fire.
3. At each material, the game compares the penetrator with the material's thickness, density and hardness:
   - **Passes through:** loses energy, and is deflected by a small angle.
   - **Ricochets:** at a shallow angle against a hard material, it glances off on a new line.
   - **Stops:** the remaining energy damages that voxel.
4. Whatever reaches a unit hits with its remaining energy, reduced again by their armour, which uses the same model.
5. Any randomness, such as the exact deflection, comes from the seeded generator, so the same shot always gives the same result.

**The player sees it before firing:** the shot preview draws the predicted path and shows expected damage, for example "through door: about 60% damage". In a tactics game, rules the player can read matter more than hidden realism.

**Where Jolt is used, and where it isn't**

| Custom rules (decide outcomes) | Jolt physics (visual only) |
| --- | --- |
| Bullet penetration, deflection and ricochet | Falling debris and broken voxel chunks |
| Voxel damage and collapse | Ragdolls when units fall |
| Explosion damage and grenade arcs | Shell casings, knocked-over props, dust |

Jolt simulates solid objects colliding and falling. It does not model a bullet passing through materials. Godot's built-in Jolt is also not set up to guarantee identical results on every machine, which co-op requires. So Jolt makes the world look physical, and the rules engine decides what happens.

**Version 1 vs later**

- Version 1: penetration, energy loss, deflection, ricochet, armour, and about 8 world materials (wood, plaster, brick, concrete, sheet metal, steel plate, glass, earth).
- Later: spall and fragments from hard impacts, fire spreading through flammable materials, and wear on weapon parts from heat and use.
- The test range doubles as the tuning tool: shoot every material with every ammunition type and check the numbers feel right.

## Weapon crafting and research

Weapons are assembled from parts, and the final stats and behaviours come from the combination. Research unlocks new parts. This is where players "get wild", so it gets the most design attention.

**Part slots (first version)**

| Slot | Examples | What it changes |
| --- | --- | --- |
| Action | bolt, semi-auto, rotary, pump | shots per action, reliability |
| Barrel | short, long, multi-barrel, rifled | range, accuracy, spread |
| Feed | magazine, drum, belt, hopper | ammo capacity, reload cost |
| Ammunition | ball, armour-piercing, incendiary, explosive | damage type, voxel damage |
| Mount | stock, bipod, vehicle mount, shoulder brace | recoil, setup needs, mobility |
| Module | optic, under-barrel launcher, stabiliser | extra ability or bonus |

**Rules that make it wild but playable**

- Every part adds weight, cost and reliability effects. Overbuilt weapons work but jam, overheat or need a fire team to carry.
- Some parts carry traits that change behaviour, not just numbers: punch through walls, ricochet, chain explosions, area denial. Traits stack, which is where absurd builds come from.
- Weapons are data (parts and traits), so new parts are added without new code in most cases.
- Each part has a 3D mesh with snap points, so the weapon on screen looks like what you built.

**Research**

- A small tech tree of about 30 to 40 nodes for the first version, in 3 or 4 branches such as ballistics, explosives, materials and machines.
- Research points come from completed contracts and salvage from battles. Salvage from enemy weapons can unlock parts early.

## The design workshop: foundry, parts and test range

Crafting works in three layers, like a design-and-test sandbox: make materials in the foundry, shape them into parts, assemble parts into a weapon or vehicle, then prove it on the test range. Each layer uses a small number of simple stats, so the system feels deep without simulating real metallurgy or physics.

**1. Foundry: alloys from ingredients on hand**

- The player mixes a base metal (iron, aluminium, copper, titanium) with additives (carbon, vanadium, nitrogen, chromium) and rare in-world materials such as TriMetal, in percentages.
- Each alloy gets 6 properties: wear resistance, toughness, weight, heat tolerance (the temperature it survives), heat soak (how fast it heats up under sustained fire) and cost.
- Behind the scenes every ingredient pushes properties along simple curves with sweet spots. For example, a little carbon makes steel harder, but too much makes it brittle, so toughness collapses.
- The formulas are hidden. A furnace test shows measured values with a margin, and repeat tests narrow it. Good recipes are saved under a name the player gives them.
- Worked example, TriMetal: the signature material for gun parts and armour. It has very high heat tolerance, very high wear resistance and slow heat soak. A TriMetal barrel keeps firing long after a steel one would overheat, and TriMetal armour holds up to repeated hits. The trade-off is that it is scarce and expensive, so the player decides where it matters most.
- Worked example, Vanadium Steel (with a touch of titanium and tungsten): the dependable workhorse. The House doesn't own this recipe; it licenses the process from Carnegie. Vanadium adds toughness and wear resistance, tungsten holds hardness when hot, and titanium refines the grain. It is tougher than TriMetal but heats up faster, a little heavier because of the tungsten, and far cheaper, so it suits most parts in most weapons.

**2. Parts: a template plus a material**

- A part is a shape (barrel, receiver, armour plate, wheel) made from an alloy. The alloy sets its stats: a hard, heat-resistant barrel fires longer before overheating; a light alloy saves weight but wears faster.

**3. Assembly: snap parts together**

- A 3D workbench where parts snap onto attach points, with live readouts: weight, recoil, reliability, cost.
- Limits make choices matter: carry weight per unit type, power and heat budgets, and parts that only fit certain mounts.

**4. Test range**

- A small sandbox map with target dummies and voxel walls of each material. Fire the design and read accuracy, damage, wall penetration, recoil and jam rate.
- The range runs on the same rules engine as battles, so what you measure is exactly what happens in a fight.

**Version 1 vs later**

| In version 1 | Later |
| --- | --- |
| Foundry with about 8 ingredients and 6 properties | More ingredients, heat treatment, multi-step processes |
| Weapon parts and assembly | Vehicle designer (chassis, engine, armour, turret, wheels or tracks) |
| Weapon test range | Vehicle test track |
| Pre-built vehicles, if any, as fixed units | Player-designed vehicles in battle, taking several cells |

Vehicles are deferred because a vehicle in battle spans several voxel cells, needs its own movement and damage rules, and needs its own designer. That is a large feature on its own. Unlike Kerbal Space Program, designs are never simulated with real physics; they are scored by stats, because the battles are turn-based.

## Between battles, and the 4X expansion

Version 1 has a light company layer between battles. The full 4X strategic layer is a post-launch expansion, and the code is structured so it can plug in later.

**Version 1: the company screen**

- Contract board: pick from 2 to 4 offered jobs, each with a map, objective, pay and risk.
- Money and materials pay for crafting, recruits and healing. Research points feed the tech tree.
- Barracks: heal wounded units, replace fallen fire-team members, assign weapons.
- Workshop: build and modify weapons.
- Campaign: about 15 to 25 contracts, with a few fixed story contracts at key points.

**Expansion: 4X layer (after launch)**

- A region map of provinces. Explore through fog, take provinces by winning contracts, earn income and materials from held ground, and build one facility per province.
- Rival mercenary companies expand on their own. Clashes become tactical battles, with an auto-resolve option.
- Deferred within the expansion: diplomacy, large procedural maps, logistics and supply lines.

**What keeps the door open in version 1**

- The contract board reads contracts from a generator, not a fixed list. The 4X map later becomes another source of contracts.
- Battles take a description in (map, enemies, objective) and hand a result back (casualties, salvage, pay). Nothing in the battle code knows where the contract came from.

## Social system (later)

After launch, the House meets people, trades for what they know and puts them to work together. Combinations of people unlock things neither could alone. It comes after the 4X expansion or alongside it, because the region map is where most contacts would be found.

- **Meet people:** engineers, metallurgists, quartermasters, fixers and rival officers, met through contracts and, later, provinces on the 4X map.
- **Trade for knowledge:** pay, do a job, or share a recipe to gain a contact's knowledge, such as a foundry ingredient, an alloy recipe, a research shortcut or a licence (the same way the House licenses Vanadium Steel from Carnegie).
- **Put them together:** assign two or more contacts to the workshop or foundry. Certain pairings unlock new parts, alloys or traits that neither could produce alone. Samuel's example: what if Tesla and Carnegie worked together? Portrayed as close to the real men as possible, the pairing could unlock electrically treated alloys or powered weapon parts.
- **Relationships:** contacts like or distrust each other and the House, which changes what they will share and what pairings work.

  **Character behaviour rule:** historical contacts respond to the same stimuli the real people did. Each has a data profile, written from the historical record:
  - Traits, such as proud, secretive, idealistic or ruthless in business.
  - Motives, such as recognition, funding for their own projects, control of their patents, or profit.
  - Likes and dislikes toward other contacts and kinds of offers, such as cash versus credit, or partnership versus employment.
  - Reaction rules: the game scores each offer, rival or opportunity against the profile, and the contact accepts, bargains, refuses or walks out. For example, an inventor whose motive is credit for his ideas may refuse a deal where the House takes the patent, however much it pays.

  Profiles are plain data, so adding a new figure means writing a profile and some dialogue, not new code. Each profile lists its historical sources so the portrayal stays close to the real person.

**What version 1 does to keep room for it**

- Every unlock (research node, recipe, part, licence) is a data entry with a "source" field. In version 1 the only source is research; later a contact can be a source too.
- Workshop and foundry actions accept optional "staff" slots, unused in version 1, so contacts can later add bonuses or unlocks.
- Licences are tracked as owned data from the start, since Vanadium Steel already needs one.

**Depicting real people**

- Figures who died long ago, like Tesla (1943) and Carnegie (1919), are commonly used in games. Using their names and likenesses as characters is generally lower risk than using living people. This is not legal advice; get a short legal check before release.
- Names that are also company trademarks (Tesla, Carnegie institutions) should be used for the people only, never as a product or brand name in game, such as a "Tesla Rifle".
- Keep real biographies and expertise accurate, and mark the game as alternate-history fiction in the store page and credits, since invented dialogue and events will be put in their mouths.
- Portraits generated with AI from historical photos still count as AI content for Steam's disclosure.

## Progression

Units grow through experience and gear; the company grows through research and reputation.

- **Heroes** level up and pick from a small skill tree per class (about 8 to 10 skills, 2 choices per tier). Classes for version 1: assault, marksman, engineer, support, plus one heavy-weapons class.
- **Fire teams** gain veterancy as a team. Losing a member costs some veterancy, and replacements arrive green.
- **Permadeath** is on by default with an option to turn it off. A downed unit can be revived in the same battle.
- **Company reputation** rises with completed contracts and unlocks better-paying jobs.
- **Gear** comes from the workshop, so a weak unit with a great weapon is a real option.

## Tech stack

The game is built in the current stable Godot 4 with GDScript, a custom voxel grid for battles, and a handful of MIT-licensed addons. Terrain3D is dropped: it is heightmap terrain and cannot carve holes through walls.

**Voxel options**

| Option | Fit for this game | Verdict |
| --- | --- | --- |
| Custom voxel grid (chunked meshes built in code) | Battle maps are small (about 64 x 64 x 16 cells), block-shaped, and gameplay needs exact per-cell data | Recommended. Full control, deterministic, no engine changes. Hot loops can move to C++ later if speed requires it |
| [Voxel Tools](https://voxel-tools.readthedocs.io/en/latest/getting_the_module/), GDExtension edition | Works with official Godot 4.4.1 or later. Built for huge and smooth worlds | Fallback. The docs call it newer and less tested than the module edition |
| Voxel Tools, module edition | Most mature version of the same tool | Avoid. Needs a custom-compiled Godot engine |
| Godot GridMap | Built in, easy to edit by hand | Prototype only. Not designed for frequent runtime destruction |

**Addons and tools**

| Need | Pick |
| --- | --- |
| Enemy AI | [LimboAI](https://github.com/limbonaut/limboai) (behaviour trees) |
| Turn and phase flow | [Godot State Charts](https://github.com/derkork/godot-statecharts) |
| Camera | [Phantom Camera](https://github.com/ramokz/phantom-camera) |
| Dialogue and briefings | [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) |
| Menus, options, pause | [Maaack's Game Template](https://github.com/Maaack/Godot-Game-Template) |
| Saves | [Safe Resource Loader](https://github.com/derkork/godot-safe-resource-loader) |
| Debris physics (visual only) | Jolt, built into Godot 4.4 and later |
| Particle effects | [EffekseerForGodot4](https://github.com/effekseer/EffekseerForGodot4) |
| Pathfinding | Godot's built-in AStar3D on the voxel grid |
| Reference project | [godot-tactical-rpg](https://github.com/ramaureirac/godot-tactical-rpg) |

Pandora and GLoot are left out: weapons and parts fit Godot's own Resource files, and there is no grid inventory to manage.

**Built for co-op later**

- All game state lives in plain data, separate from what is drawn on screen.
- Every player and AI action is a command object (move, shoot, set up). One rules engine applies commands to the state.
- Randomness uses a seeded generator stored in the state, and physics never decides an outcome.
- With those three rules, co-op later means sending commands between players (for example through Steam networking) and every machine computes the same result. Saves and replays come from the same design for free.

## Art pipeline

Characters and weapons start as AI-generated concepts, become 3D models through image-to-3D tools, and get rigged and cleaned up before they go in the game. Environments are voxels, which are simple to build and match the destruction.

1. **Concept and portraits.** Generate character sheets (front, side, back) and portraits with an image model such as ChatGPT. Keep one written style guide and reuse the same prompt base so the cast looks consistent.
2. **Image to 3D.** Turn the character sheet into a mesh with an image-to-3D service (Meshy, Tripo and Rodin are current examples). Results are rough, so plan on cleanup.
3. **Cleanup in Blender.** Reduce the polygon count, fix hands and faces, unify materials, and set the scale. This is the step that takes the most hands-on time.
4. **Rigging and animation.** Auto-rig humanoids with Mixamo and use its animation library for walk, run, crouch, aim, fire and hit reactions.
5. **Weapons.** Parts are simple hard-surface shapes. Model them in Blender (AI concepts as reference), each with snap points for assembly.
6. **Environments.** Build voxel props and buildings from a small palette of materials; free voxel and texture packs fill gaps.

**Steam disclosure.** Steam requires a disclosure for AI-generated content that ships in the game and that players see, such as art and text. It goes on the store page. AI used only as a development tool is not the focus. ([source](https://www.gamingonlinux.com/2026/01/valve-tweak-steam-ai-disclosure-form-for-developers-to-clarify-its-for-content-consumed-by-players)) Check each AI tool's commercial-use terms before relying on it.

## Version 1 vs later

Version 1 is tactical battles, weapon crafting, research and the company screen. Co-op, the 4X layer and the social system come after launch. Each phase ends with a playable build, and nothing moves forward until its gate passes.

*Diagram: Version 1 ships tactics and crafting; co-op and 4X follow (milestones · 4 phases to version 1, 2 after launch)*

The prototype gate is the most important: if one map with 3 units isn't fun to fight on, crafting and content won't fix it. No dates yet; they depend on how many hours a week Samuel can playtest.

## Risks and open questions

The biggest risks are art volume and the voxel tech, so both are tested first before content is built.

| Risk | Why it matters | Plan |
| --- | --- | --- |
| Art consistency and volume | AI-to-3D output varies and needs cleanup; a Steam game needs dozens of characters, weapons and props | Lock a style guide early. Prove the pipeline on 3 characters before committing to it |
| Voxel performance | Rebuilding meshes after explosions can stutter in GDScript | Keep maps small, rebuild only changed chunks, move meshing to C++ if needed |
| Crafting balance | Stacking traits can break the game | Budget limits (weight, reliability, cost) and a test harness that simulates builds |
| Enemy AI with destruction | AI must understand that cover can disappear | Score positions every turn from the current grid; no baked cover data |
| Scope creep | 4X, co-op and big campaigns each add months | Both stay out of version 1; architecture rules keep them possible |
| Samuel can't run builds yet | Playtesting needs Godot on Samuel's computer | Install Godot as the first setup step; Claude writes and builds, Samuel plays and judges |

**Open questions**

- [ ] The world: era, region, who hires the House, and the rival companies.
- [ ] Art style: realistic proportions or stylised? This drives every AI prompt.
- [ ] Camera: fixed isometric angle or free rotation?
- [ ] Windows only at launch, or also Linux and Steam Deck?

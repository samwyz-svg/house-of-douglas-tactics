# Improvement ideas: graphics, gameplay, tools and prompts

Researched 2026-12-27 by Claude for the Godot project on `main` (Godot 4.6.3, Compatibility renderer, XCOM-family free
aim, 4-6 House units against 36-48 enemies in mobs, rule-based ballistics through materials, weapon foundry).
Nothing here is decided. Each idea is tagged:

- **When:** *Now* fits the burn-down to first playable without slowing it; *Next* belongs right after first playable;
  *Later* waits for the campaign layer.
- **Size:** S, M or L, as in `docs/BURNDOWN.md`.

Sources are listed at the end. Where a source was a vendor blog or the claim is unverified, the text says so.

## Decisions (Samuel, 2026-12-27)

| Idea | Decision |
|---|---|
| Shoot-through preview with material segments (top ten #1) | **Skip** |
| One flow field per mob, volleys resolved per mob (#3) | **Yes**, it fits the planned volley fire |
| Morale with cascades, banners and rally (#4) | **Yes** |
| Godot MCP server so Claude can run scenes and screenshot (#10 here, #5 in the chat list) | **Yes** |
| Ballistics camera (#9) | **Yes, on critical hits only** (no options menu needed) |
| Everything else | **After** the items above |

## Top ten, in order

| # | Idea | When | Size | Why |
|---|---|---|---|---|
| 1 | Shoot-through preview that shows every material segment and remaining energy | Now (part of B5) | M | The ballistics system is the game's showpiece; players must read it before they trust it |
| 2 | Keep hit percentages visible | Now (B5) | S | Jagged Alliance 3 hid them and was criticised for it; Phoenix Point kept per-bullet odds |
| 3 | One shared flow field per mob, and volleys resolved per mob | Now (B7) | M | Keeps the 48-enemy turn under the 20 s target |
| 4 | Morale events with cascades, banners and rally | Next (A2) | M | Fights against many are won by breaking them (Battle Brothers' design goal) |
| 5 | Mob intent shown before the enemy moves | Next | S | The Into the Breach lesson: show the threat, then let the player answer it |
| 6 | Switch the Windows build to Forward+; keep Compatibility as a low-spec option | Next (with A8) | S to switch, M to tune | The adobe quality bar needs ambient occlusion, bounce light, fog and lightmap baking |
| 7 | Engineer actions in battle: knock loopholes, sandbag, build zariba, demolition | Next | M | Uses destruction for the House's identity as engineers, not only for damage |
| 8 | Deterministic replays and shareable seeds | Next | S | The integer sim already makes this nearly free; it also helps bug reports and co-op later |
| 9 | Ballistics camera for notable shots | Next | M | The moment that sells the game in trailers and screenshots |
| 10 | A Godot MCP server so Claude can run scenes and take screenshots | Now | S | Lets Claude check its own work instead of waiting for Samuel's PC |

## Graphics

### G1. Forward+ for the Windows build (Next, S then M)
`project.godot` uses `gl_compatibility` for desktop and mobile. On Godot's own documentation, SDFGI and volumetric fog are
Forward+ features, LightmapGI baking needs a Vulkan renderer (Forward+ or Mobile), and Compatibility renders at lower
precision (RGBA8). Godot 4.6 adds a very simple SSAO to Compatibility, which helps, but the adobe quality bar
(`docs/art/quality-bar/`) is built on soft contact shadows, warm bounce light and haze.

- Switch the desktop renderer to Forward+, keep Compatibility as a "low graphics" fallback for old GPUs.
- Re-check the quality-bar shots after switching, since materials and light energy look different between renderers.
- Bake lightmaps for static compound pieces if dynamic GI is too slow; destructible pieces stay dynamic.

### G2. A lighting recipe for the Sudan (Next, M)
- Low, warm sun with a physical sky and light haze; long shadows read better from a tactics camera.
- Ambient occlusion and bounce light are what make mud brick look like mud brick.
- Dust as a gameplay-visible effect: volumetric fog or particle sheets where a mob charges, after an explosion, and
  around riders. Dust can later block sight, which ties visuals to rules.
- Heat shimmer at midday as a screen-space distortion near the ground (cheap, and it tells the player "it's hot").
- Time of day per mission. Many historical fights began at dawn (the Atbara assault and the first attacks at Omdurman
  were early morning, per the research notes), which gives each map a distinct light for free.

### G3. Readability layer on top of realism (Now to Next, M)
A free-aim game with real projectiles lives or dies on whether the player can read the battlefield.

- Silhouette outlines for units hidden behind walls (an "x-ray" outline in team colour), so cover never hides who is
  where. Godot's usual approaches are an inverted-hull next-pass material or a screen-space outline from depth and normals.
- One marker per mob (a banner icon with strength and state: steady, wavering, broken), not twelve health bars.
- Shot preview drawn as a line split into coloured segments: open air, wood, mud brick, flesh, with the percentage of
  energy left after each. The scope already promises "through door: about 60% damage"; draw it on the line itself.
- Cover icons on the ground ring when you hover a cell, and a clear charge-reach ring around mobs that can reach you.

### G4. Destruction that reads (Next, M)
- Pre-fractured stages per wall piece (intact, holed, rubble), already planned with Blender Cell Fracture.
- Bullet-hole decals and plaster spall on walls. Check which renderer supports decals before relying on them in
  Compatibility.
- Debris and dust stay visual only (as the scope already says), but let dust linger a turn so the player sees what broke.

### G5. Crowds without the cost (Next, M)
48 skinned, animated enemies is a lot for a tactics camera that can see the whole field.

- Level of detail on the infantry kit, and fewer bones for distant figures.
- For distant mob members, bake a few loops into vertex-animation textures and draw them with MultiMesh, while the
  front rank and anyone the camera is close to keep full skeletons.
- Variety from few meshes: shader parameters for cloth dye, fading, dust and sweat, and a few swappable heads and
  shields. Twelve men in a mob should not look like twelve copies.

### G6. A ballistics camera (Next, M)
When a shot passes through two or more materials, kills a mob leader or ricochets, cut to a short slow-motion follow of
the projectile through each material, with the energy number ticking down. It shows off the system that makes this
game different, and it is the image players will share. Decision: on critical hits only.

### G7. Period UI dressing (Later, S)
- Period typefaces under the SIL Open Font Licence (for example the IM Fell family on Google Fonts) for headings, a
  clean sans for numbers.
- After-battle reports styled as a newspaper front page or a field telegram. They double as the reputation display
  (see P9).

## Gameplay

### P1. Show the odds (Now, S)
Jagged Alliance 3 removed hit percentages and reviewers singled that out as its worst decision; Phoenix Point kept odds
while calculating every bullet's real path. Keep the number visible, per body zone, next to the shot line. Free aim
should feel like skill with information, not a lottery.

### P2. Free aim that is quick to use (Now to Next, M)
- Snap aim to body zones with one click, with optional fine aim for players who want it (Phoenix Point's two modes).
- Show the spread cone and, for hard surfaces, the predicted ricochet line.
- Free aim matters most when enemies have parts worth targeting: a shield arm, a rider's horse, a banner bearer.

### P3. Morale as the main way to win (Next, M)
Battle Brothers' developers built morale so that battles are won by breaking and scattering the enemy, with every
weighty event (an ally killed nearby, a leader falling, being flanked) triggering a check.

- Mob morale: losses, the banner falling, the emir killed, and enfilade fire each push a mob toward wavering and broken.
- Cascades: a mob breaking near another forces that one to check too. This is how a well-placed volley turns a charge.
- Rally: champions and banners rally broken mobs, which gives the player priority targets.
- House Nerve stays individual, as the combat doc already plans.

### P4. Make 48 enemies fast (Now, M)
- One flow field per mob goal, rebuilt only when walls break, instead of a path per man. Godot forum and Photon
  material both point to flow fields for many units with a shared destination.
- Resolve each mob's volley as one roll distributed across the targets, then play it back as many muzzle flashes. The
  sim stays exact and fast; the screen still shows a volley.
- An enemy-turn speed control and "skip to my turn" (keep the 20 s target).

### P5. Show the enemy's intent (Next, S)
Before the enemy phase, or as the player's turn starts, draw where each mob means to go and what it will attack. It
turns surprises into decisions. Hidden or unaware enemies stay hidden (see P6).

### P6. Bring over the best ideas from the TypeScript prototype (Next, S each)
The prototype on PR #1 tested these; they fit the Godot scope:

- Dust-cloud warnings one turn before reinforcements arrive, and holding an entry point denies it.
- Water as a mission resource (the scope already lists water missions as frequent).
- Heat and acclimatization: fresh troops tire and drink more at midday.
- Alert and stealth for the Ottawa Scouts: silent weapons don't alert nearby enemies, loud shots do.

### P7. The engineers' own actions (Next, M)
The House are engineers, and the map is destructible. Give them verbs that use both:

- Knock a loophole: turn a full wall into a firing port that gives cover and a line of fire.
- Fill and stack sandbags, cut and drag thorn bush into a zariba (Tofrek was fought around an unfinished zariba).
- Place a demolition charge (A5 in the burn-down) to open a new path or drop a roof.
- A short preparation phase before some fights, when the enemy is still out of sight.

### P8. Contracts with momentum (Later, L)
Wartales reviewers liked the freedom but said contracts dry up once a region is clear and reputation had little effect.

- Regional pressure that changes over time (a siege tightening, water running short), so there is always a reason to move.
- A main thread through the campaign, as Wartales' developers themselves later suggested adding.
- Reputation with teeth: who will hire the House, prices, and access to contacts such as Carnegie and Tesla.

### P9. Reputation through the press (Later, M)
Victorian war correspondents made and broke reputations. After each battle, a front page reports what happened. A
costly win can read as a scandal; a well-run defence makes the House famous. It is a natural way to show reputation and
to hand out story beats.

### P10. Hard but fair (Next, S)
Menace's developers said they wanted to avoid the arbitrary punishment players felt in Battle Brothers. Keep deaths
meaningful, but make every loss traceable to information the player had: odds shown, intent shown, injuries before death
on lower difficulties, and an Ironman option for those who want it.

### P11. Replays and seeds (Next, S)
The sim is deterministic and integer-only. Saving only the player's inputs and the seed gives:

- replays and a "watch that again" button;
- bug reports that reproduce exactly;
- shareable map seeds and a daily challenge;
- the same foundation that lockstep co-op needs later.

### P12. The foundry as a sandbox (Later, L)
The weapon designer is the signature system. Ideas from games built around making things:

- A test range that is free to use, with the same materials as the battlefield.
- Design codes: export a weapon as a short string to share on forums.
- Contracts that reward a particular design ("hold the wells with four men"), so building is part of the campaign.

## Tools and pipeline

| Tool | What it's for | Licence and notes |
|---|---|---|
| A Godot MCP server (several exist; Godot MCP Runtime runs without the editor window) | Lets Claude run scenes, read the scene tree and take screenshots | Community projects; check each repository before use. Highest value for the least work |
| LimboAI | Behaviour trees and state machines for mob AI | Has builds for Godot 4.6+ |
| Phantom Camera | Tactics camera, action cameras, the ballistics camera | Targets Godot 4.4+ |
| Dialogue Manager (or Dialogic 2) | Briefings, letters, contacts | Dialogue Manager is MIT |
| Terrain3D | Large outdoor ground when maps grow | MIT |
| gdUnit4 | Richer tests alongside the current headless runner | Already listed in `docs/tech/engine-and-tools.md` |
| GodotSteam | Steam features | Already listed; status not checked in this research |
| TRELLIS.2 | Image to 3D, self-hosted | MIT (per secondary sources); the cleanest licence of the image-to-3D options |
| Meshy, Tripo | Hosted image to 3D | Commercial rights only on paid plans (per their own and secondary sources) |
| Hunyuan3D | Image to 3D | Avoid until the licence is checked: sources report territory exclusions and non-commercial terms |
| Poly Haven, ambientCG | Textures and HDRIs | CC0; the infantry kit already uses CC0 scanned fabric |
| Sonniss GDC bundles | Sound effects | Royalty-free, no attribution reported; the 2024 bundle bans AI training. Read each year's licence |
| Freesound | Sound effects | Licence per file; prefer CC0 |
| ElevenLabs Music, Suno | AI music | ElevenLabs reports licensed training data; one guide reports a carve-out for some game uses. Suno grants commercial rights on paid plans but faces label lawsuits. Verify before use |
| Met Open Access, Library of Congress, Wikimedia Commons | Period photographs, engravings, maps for reference and loading screens | Met Open Access images are CC0; check each item elsewhere |

**Steam disclosure.** Valve rewrote its AI disclosure rules in January 2026: only AI content that players see, hear or
interact with needs disclosing (art, sound, story), not tools used behind the scenes such as code assistants.
Live-generated content needs described guardrails. The scope's "Steam release with AI disclosure" fits this.

**In this session.** Claude can also reach Hugging Face from here (the Samwyz2 account is connected), which may allow
running TRELLIS.2 or similar models through Hugging Face Spaces. Not yet tried.

## Prompts, ready to paste

### For ChatGPT or Gemini: mob variation sheet
> Reference sheet for a 3D game, plain light background, front view only, full body, eight variations of the same
> 1880s eastern Sudan spear fighter for a crowd: vary headwear and hair, shield shape, cloth colour and wear, belt
> and amulets, build and age. Same scale and pose for all eight so they can be compared. Muted, sun-bleached colours,
> realistic period clothing. Respectful and dignified, no caricature. Original designs, no named real people or units.
> Follow the corrections table in `docs/reference/research_notes/tofrek_visual_briefing_gemini.md`.

### For ChatGPT or Gemini: modular wall kit with damage stages
> Environment reference sheet for a 3D game: a Nile-side mud-brick village wall kit, each piece 1 m wide and 2.5 m
> tall. For each of four pieces (plain wall, wall with doorway, wall with small window, corner) show three damage
> stages side by side: intact, holed by gunfire, collapsed to rubble. Show brick courses under cracked plaster. Low
> warm sun from the left, plain background, a 1 m scale bar. Match the look in `docs/art/quality-bar/`.

### For ChatGPT: after-battle newspaper
> Write a short front page for a fictional 1885 London illustrated weekly reporting a battle fought by a mercenary
> company called the House of Douglas. Inputs: [battle name, date, House losses, enemy losses, outcome, one notable
> moment]. A headline, a subhead and three short paragraphs in period style but plain enough for a modern player. Tone
> depends on the outcome: praise for a clean victory, sharp questions for a costly one. Treat the House's opponents
> as soldiers with their own cause, not as a faceless horde. Write five versions for different outcomes.

### For ChatGPT or Gemini: loading-screen engraving
> A wide (16:9) illustration in the style of a Victorian wood engraving from an illustrated newspaper: a small column of
> soldiers in slouch hats and linen coats marching past a mud-brick village on the Nile at dawn, palms and a felucca
> behind. Fine crosshatching, black ink on off-white paper, no text, no logos. Original scene.

### For ElevenLabs sound effects (or as a brief for a sound designer)
> Martini-Henry volley from twelve rifles at 50 m, black powder, slightly ragged timing, open desert, no reverb tail.
> A 25 mm pump shotgun firing canister, then working the pump. A pneumatic precision rifle: soft thump and hiss, no
> crack. A heavy repeating crossbow: string slap and mechanical reset under one second. A light machine gun short
> burst with muzzle brake. A thorn hedge being pushed through. A distant crowd advancing over sand, rising.

### For Claude (next coding tasks)
- "Add a shot preview in Godot that draws the traced line in segments by material, with the remaining energy after
  each, using the same `sim/` trace the shot will use."
- "Resolve a mob's volley as one deterministic roll distributed across targets, and add a test that the same seed
  always gives the same hits."
- "Install and test a Godot MCP server so you can run `scenes/battle.tscn` and take a screenshot."

## Risks and open questions
- Switching to Forward+ raises the minimum GPU. Keep the Compatibility fallback and test on Samuel's PC first.
- AI-generated art and audio need disclosure on Steam and a licence check per tool and per plan.
- Portrayal of the Sudanese forces: the prompts above ask for dignified, non-caricatured designs; that should stay a
  standing rule for every art and writing request.
- Several sources were reviews or vendor pages. Licences especially must be read at the source before shipping.

## Sources
- Godot internal rendering architecture (4.6): https://docs.godotengine.org/en/4.6/engine_details/architecture/internal_rendering_architecture.html
- Godot 4.6 dev snapshot 3 (Compatibility SSAO): https://godotengine.org/article/dev-snapshot-godot-4-6-dev-3/
- Godot 4.6 dev snapshot 2 (motion vectors): https://godotengine.org/article/dev-snapshot-godot-4-6-dev-2/
- Godot LightmapGI docs: https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/using_lightmap_gi.html
- LightmapGI in Compatibility PR: https://github.com/godotengine/godot/pull/85120
- Phoenix Point free aim: https://www.gamesradar.com/phoenix-point-adds-every-feature-an-xcom-2-fan-could-ask-for and https://phoenixpoint.wiki.fextralife.com/Combat
- Jagged Alliance 3 reviews: https://eip.gg/reviews/jagged-alliance-3/ and https://rpgcodex.net/article.php?id=12213
- Menace (Overhype): https://www.pcgamer.com/au/the-next-game-from-the-battle-brothers-devs-keeps-its-spirit-and-transplants-it-into-an-xcom-like/ and https://www.digitec.ch/en/page/overhypes-new-tactical-title-where-menace-convinces-and-where-it-doesnt-41518
- Battle Brothers dev blog on morale: https://battlebrothersgame.com/?p=883
- Wartales reviews: https://www.pcgamer.com/wartales-review-the-mercenary-life-isnt-flashy-but-it-is-rewarding and https://www.wikipedia.org/wiki/Wartales
- Flow fields: https://doc.photonengine.com/quantum/current/addons/flow-fields/overview and https://forum.godotengine.org/t/i-tried-making-a-flowfield/117540
- Outlines in Godot: https://github.com/EXPWorlds/Godot-Cel-Shader and https://jazzfool.github.io/post/godot-outlines-pt2
- Godot MCP servers: https://raw.githubusercontent.com/Erodenn/godot-mcp-runtime/main/README.md and https://forum.godotengine.org/t/beckett-zero-sidecar-mcp-server-for-godot-4-2-the-ai-sees-and-optionally-playtests-your-game/141177
- LimboAI: https://www.godotengine.org/asset-library/asset/4852 · Phantom Camera: https://github.com/ramokz/phantom-camera
- Steam AI disclosure (Jan 2026): https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/ and https://www.videogameschronicle.com/news/valve-has-significantly-rewritten-steams-rules-for-how-developers-much-disclose-ai-use
- AI 3D licences (vendor and secondary): https://www.tripo3d.ai/blog/commercial-use-ai-3d-models and https://andrew.ooo/answers/best-ai-3d-model-generators-for-game-assets-2026/
- Sonniss bundles: https://bedroomproducersblog.com/2026/03/16/sonniss-gdc-2026-bundle/ and https://licenseorg.com/guide/music-audio/sonniss
- AI music licensing: https://licenseorg.com/blog/ai-music-licensing-suno-elevenlabs and https://app.cinevva.com/guides/ai-music-generators-games

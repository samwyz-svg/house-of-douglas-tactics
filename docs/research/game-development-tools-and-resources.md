# Game-development tools and research resources

**Purpose:** a curated shortlist of external tools, codebases, asset libraries and community discussions that may help develop *House of Douglas Tactics*.

**Project fit:** Godot 4.6.3, GDScript, Compatibility renderer, turn-based squad tactics. These are research leads, not approved dependencies. Do not add an addon, replace an existing subsystem, or restructure the project solely because a resource appears here. First compare it with the current implementation and test compatibility in an isolated branch.

## Recommended first investigations

These appear to offer the best near-term value. Compatibility and licensing should still be checked against the exact version selected.

- [LimboAI](https://github.com/limbonaut/limboai) — behavior trees and hierarchical state machines, with debugging tools and custom GDScript tasks. Potentially useful for enemy decision-making and more complex AI. Check the exact Godot 4.6.3 build/release: GDExtension and module compatibility differ between releases.
- [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) — branching dialogue, conditions, mutations, localization and dialogue testing. Potential fit for contracts, patrons, recruitment and campaign events. The project documents Godot 4.6 support; verify the current release before adoption.
- [GUT (Godot Unit Test)](https://github.com/bitwes/Gut) — GDScript unit testing, test doubles and command-line/JUnit support. Could complement the project's existing simulation and gameplay tests, rather than replace them.
- [Khronos glTF Validator](https://github.com/KhronosGroup/glTF-Validator) — validates glTF/GLB assets. Worth evaluating for an automated asset-ingestion or CI check before models enter the game.
- [Quaternius Universal Animation Library 2](https://quaternius.com/packs/universalanimationlibrary2.html) — a CC0 animation pack with 130+ animations. Compare its clips and skeleton conventions against the current character rig and known gaps, especially two-handed rifle handling and spear thrusts.
- [Poly Haven](https://polyhaven.com/) — CC0 PBR materials, textures, HDRIs and models. Useful for environment and material production; retain source/asset provenance in the project.

## Tactical-game examples and frameworks

Study these for implementation patterns and architecture. They are not assumed to be drop-in solutions.

- [Godot Tactical RPG](https://github.com/ramaureirac/godot-tactical-rpg) — a 3D tactical RPG demo for Godot 4/GDScript, with grid movement, attacks, camera and controller support. Useful as a focused reference; not a complete production framework.
- [Tactical Slash](https://github.com/sion-rgb/tactical-slash) — a 3D turn-based Godot tactics project featuring a grid, line-of-sight, attacks, healing and AI.
- [Godot TBS Framework](https://github.com/aroelke/godot-tbs-framework) — a C# turn-based strategy framework with factions/alliances, unit resources, AI behaviors and objectives. Its C# orientation means it is primarily an architectural reference for this GDScript project.
- [The Liquid Fire — Godot Tactics RPG tutorial series](https://theliquidfire.com/2023/11/09/godot-tactics-rpg-01-intro-setup/) — a tutorial series useful for comparing tactical-game architecture and implementation choices.
- [Grid Tactics Foundation](https://store.godotengine.org/asset/mesh-lab/grid-tactics-foundation/) — Godot 4.6/GDScript grid foundation with A*, movement flood fill, waypoint movement and headless tests. The listed scope does not include combat, AI or line-of-sight; inspect before deciding whether any part fills a real gap.

## AI, camera, terrain and audio addons

- [Phantom Camera](https://github.com/ramokz/phantom-camera) — camera following, transitions and framing behaviors for Godot 4.
- [Terrain3D](https://github.com/TokisanGames/Terrain3D) — GDExtension terrain editing with heightmaps, textures, foliage and LOD. It may be excessive for discrete, authored tactical battlefields; evaluate only if terrain production becomes a bottleneck.
- [GDT Terrain Generator](https://github.com/wondrkid00/GDT-Terrain-Generator) — procedural terrain generation for Godot 4.6+, including heightmap workflows and LOD. Investigate only if procedural terrain is actually required by the campaign design.
- [Resonate](https://github.com/hugemenace/resonate) — audio management features including pooling, spatial audio and crossfades. The project's maintenance/home has reportedly moved; verify the current canonical repository, release and Godot compatibility before use.

## Procedural layout research

These are more useful as design references than as direct battlefield generators.

- [Edgar.Godot](https://github.com/RickyYCheng/Edgar.Godot) — seeded, graph/template-based procedural layouts with room connections, minimaps and fog-of-war features. It is oriented toward 2D dungeon layouts, but its graph and constraint ideas may inform camp, village or interior generation.
- [Dungeon Template Library for Godot](https://github.com/krazyjakee/DungeonTemplateLibrary-Godot) — a C++ GDExtension for procedural islands, mazes and dungeon-like layouts. Check platform/build requirements and whether its output model fits the project.

## Art, animation and historical reference

- [Quaternius Universal Animation Library 2](https://quaternius.com/packs/universalanimationlibrary2.html) — CC0 animation source; inspect actual clips and rig compatibility rather than assuming the pack covers every required action.
- [Poly Haven](https://polyhaven.com/) and its [license information](https://polyhaven.com/license) — CC0 scanned materials and other assets. Record the source asset and any processing performed.
- [David Rumsey Map Collection](https://www.davidrumsey.com/) — a large digitized historical map collection, including maps of Africa. Useful for geographic and visual research; check item-level rights and provenance before incorporating any image into the game.
- [Suakin and defences, January 1885](https://commons.wikimedia.org/wiki/File:Suakin_and_defences,_January_1885.png) — a specific historical map reference hosted on Wikimedia Commons. Check the file page for source and reuse terms.

## Community discussions and lessons

- [r/godot — tactical RPG framework discussion](https://www.reddit.com/r/godot/comments/1r5s960/) — a developer discussion of tactical-RPG resources and the work involved in understanding a framework.
- [r/godot — tactical RPG architecture discussion](https://www.reddit.com/r/godot/comments/1s7q4bi/) — useful cautionary discussion about UI/gameplay coupling and AI bypassing gameplay rules. A recurring architectural lesson is to make AI use the same rule interfaces as player actions, rather than granting it a shortcut around them.
- [r/godot — addon and dialogue discussion](https://www.reddit.com/r/godot/comments/1udw3n4/) — another community discussion worth reviewing for addon and dialogue-system perspectives.
- [r/godot — dialogue and save/load discussion](https://www.reddit.com/r/godot/comments/1s7q4bi/) — the architecture discussion above is also relevant when considering how to keep battle state, presentation and persistence separate. Treat Reddit advice as experience reports, not authoritative documentation.

## Gaps worth researching next

The list above does not yet solve several game-specific needs. These deserve targeted research rather than adopting a generic framework by default:

1. **Procedural personnel generation:** names, backgrounds, skills, experience, traits, relationships and plausible recruitment pools for the campaign's setting.
2. **Campaign economy:** contract generation, payroll, supplies, equipment upkeep, patron funding, liquidity and the consequences of losing a patron.
3. **Historical equipment data:** a maintainable source of weapon, clothing, armor and equipment specifications with provenance and confidence levels.
4. **Animation production pipeline:** retargeting, rig validation, animation naming, import settings and coverage of the game's actual weapon actions.
5. **Save-game persistence and migration:** versioned campaign saves, data validation and safe migration as company and campaign systems evolve.

## Suggested evaluation process

Before installing anything, have a developer:

1. Inspect the current repository and identify what is already implemented.
2. State the specific unmet requirement the resource would address.
3. Check the exact release against Godot 4.6.3, GDScript and the Compatibility renderer.
4. Review license, maintenance activity, platform/build requirements and dependency footprint.
5. Prototype in an isolated branch and compare against a small project-owned implementation.
6. Recommend adoption only when the measured benefit outweighs integration and maintenance costs.

### Initial evaluation tasks

- Compare LimboAI with the current enemy AI and state logic.
- Compare Dialogue Manager with the existing dialogue approach and campaign needs.
- Assess GUT as a supplement to existing automated tests.
- Prototype glTF Validator as a model-import/CI quality gate.
- Inventory Quaternius UAL2 clips against the current character rig and outstanding animation gaps.
- Check Poly Haven assets and licenses for specific environment/material needs.

**No dependency adoption is implied by this document.** This is a research backlog and link collection; proposed tools remain unapproved until reviewed against the live project.

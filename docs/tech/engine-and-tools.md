# Engine and tools

## Engine
Godot 4 (GDScript). A like-for-like render test against Wicked Engine looked
near-identical; Wicked's ray-traced extras gave a different look rather than a
better one, and setup was much harder. Decision: stay on Godot. Write-up:
[wicked-vs-godot-render-test.md](wicked-vs-godot-render-test.md).

## Code rules
See `docs/README.md`: deterministic integer sim in `sim/`, every tunable number
in `data/` with sources, every rule tested headless.

## Addons (candidates, not all adopted)
- Physics: Jolt (Godot built-in option).
- Ground: Terrain3D; destructible walls as modular pieces (Blender Cell
  Fracture style pre-broken stages).
- Particles: Effekseer for Godot.
- Steam: GodotSteam. Tests: gdUnit4. Textures: Material Maker.
- AI: LimboAI; turn flow: Godot State Charts; camera: Phantom Camera;
  dialogue: Godot Dialogue Manager; menus: Maaack's Godot Game Template.
- Pathfinding, grid and line of sight: Godot built-ins (AStar, raycasts).

## 3D modelling
- Buildings: our own Python generator (real mud-brick courses, plaster skin,
  brick-level damage, rubble) plus a Godot triplanar shader. This set the
  quality bar (see `../art/`). Known gaps: generated textures, slightly puffy
  bricks, faint seams, too many triangles (needs LODs).
- Sculta (code-based CAD) was tried and rejected for buildings: flat colours
  read as "Roblox". Fine for simple hard-surface pieces.
- Blender is on Samuel's PC and can be driven from Claude when it's open.

## Art generation
Only tools and models whose licence allows commercial release (for example
FLUX.1 schnell, not FLUX.1 dev).

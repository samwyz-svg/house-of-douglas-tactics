# Adobe look test: Godot 4.6 vs Wicked Engine (2026-12-18)

Same building corner, same damage-stage kit, same textures, same two kneeling figures, same camera positions, same sun direction and colour, same haze and grade settings. Wicked Engine built from source (commit 1b9a8f0, v0.72.162) and rendered on the cloud machine's CPU through the Mesa lavapipe software Vulkan driver.

- `side_by_side/` : Godot | Wicked like-for-like | Wicked best-effort, one sheet per shot. Start here.
- `like_for_like/` : Wicked with the same feature set Godot used (shadow maps, SSAO, screen-space GI, fog, bloom, MSAA 4x + FXAA).
- `best_effort/` : Wicked's own extras: ray-traced soft sun shadows, ray-traced AO, screen-space GI, TAA, volumetric sunlight in the haze.
- `source/` : the headless renderer, the material converter, the shot lists and the small engine patch needed for the software driver.

## Verdict

At our quality bar, Wicked can match the Godot image but does not beat it, and it costs a lot more effort. The like-for-like renders are very close to Godot. The best-effort set gives crisper, more accurate contact shadows and deeper crevice shading, but the shaded areas go darker and the sun glare in the doorway shot washes out. That's a different look rather than a better one. Recommendation: stay on Godot.

## Image quality

- **Like-for-like:** near-identical framing, shadows and brick detail. Wicked's sky and haze are a little greyer, and colours slightly less warm. Wicked has no AgX tonemapper, so I used ACES, and its sky gradient works differently. Rubble edges show hard texture seams where Godot's triplanar shader blended them.
- **Best-effort:** the ray-traced sun shadows are the clear win: sharper at contact, softer with distance, no shadow-map shimmer. Ray-traced AO darkens the deep corners more convincingly. Shadow fill goes darker than in Godot. Volumetric sunlight adds real dust-haze glare in the doorway shot (shot 4), which may or may not be wanted.
- **Not shown (failed on the software driver):** Wicked's DDGI probe GI produced black probes, and its path tracer crashed. Both need a real GPU to judge fairly, for example Samuel's PC.

## How hard the setup was

| | Godot 4.6 | Wicked |
|---|---|---|
| Get the engine | download one binary | clone + compile C++ (~7 min on 4 cores, plus ~1 min of shader compiling on first run) |
| Headless render | built in (`--headless` + a 75-line GDScript) | wrote a ~200-line C++ program, because there's no headless or offscreen mode |
| glTF import | built in | importer lives in the Editor app, so I compiled it into my program |
| Triplanar adobe shader | custom shader, 50 lines | no custom-shader path for this, so I wrote a converter that bakes UVs + vertex colours (damp foot, dust, colour variation) into the glTF |
| Software GPU (lavapipe) | worked first time | 4 fixes: bindless descriptor limits, waiting for background pipeline builds, trimming hundreds of shader variants (it hit the 15 GB RAM limit), a hidden "event pump" the app must call |
| Gotchas | none notable | a directional light with range 0 gives no light; sun units differ by a factor of pi; normal-map strength is not imported |

**Render speed** on the cloud CPU: like-for-like ~2 s per frame, best-effort ~3 s per frame (1600x1100). Both engines are usable for look tests here; neither number says anything about speed on a real GPU.

## Import problems

1. Wicked's standard material has no triplanar projection, so the adobe walls needed baked UVs. The bake is per triangle (dominant axis), so there are visible seams on rubble that Godot's blend hides.
2. glTF `normalTexture.scale` is ignored; set in code instead.
3. glTF scenes are Y-up right-handed; Wicked flips Z on import, so every camera and the sun needed their Z negated.

## What each engine would cost us going forward

- **Godot:** editor, docs and community are large; GDScript is quick to iterate; Terrain3D, Jolt and Effekseer plugins already chosen. No hardware ray tracing (it uses SDFGI/VoxelGI instead). Our pipeline already exists and meets the bar.
- **Wicked:** maintained mainly by one developer; C++ (with Lua scripting); smaller community and fewer tutorials. Built-in strengths are ray-traced shadows/AO/reflections, DDGI and a path tracer, which matter mostly on RTX-class GPUs, and it already ships Jolt physics. Choosing it means writing more engine glue ourselves (tools, import, UI), rewriting the prototype, and a smaller hiring/help pool.

## Fairness notes

- The damage-stages camera (shot 5) wasn't saved in the Godot project, so I matched it by eye.
- Sun intensity was scaled by pi (Wicked's lighting units) and sky exposure set to 0.65 so lit and shaded areas measure about the same brightness as Godot's. Everything else uses look.gd's values.
- The engine patch (`source/wicked_lavapipe_workarounds.patch`) only affects the software driver. The shader-variant trim is switched on by an environment variable.

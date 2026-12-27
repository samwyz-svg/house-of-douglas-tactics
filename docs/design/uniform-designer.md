# Uniform designer

Samuel's decisions (2026-12-27): factions must not all wear House dress, so players design uniforms. **Full simulation**, with everything player-editable: colour and fabric per piece, headgear and cut, insignia and emblem, and equipment colours. Build the **web page first**, then the Godot screen alongside the faction creator.

Prototype: `tools/uniform_designer/designer.html`. Build it with `python3 tools/uniform_designer/build.py OUT.html`; this copies the data from `data/uniforms/` into the page.

## Data (`data/uniforms/`)

| File | What it holds |
|---|---|
| `fabrics.json` | 15 cloths with weight (g/m²), warmth, breathability, resistance, durability and cost |
| `dyes.json` | 15 colours with how much sunlight each turns into heat, and how visible each is on desert, scrub, veldt and woods |
| `pieces.json` | 7 slots (headgear, coat, legs, legwear, neck, rolled coat, webbing) and about 45 pieces, each with cloth area, the body zones it covers, its share of the body's surface and the shade it gives |
| `presets.json` | 25 period looks, c. 1879 to 1898, each marked canon, well known or check |

Every number is an estimate from general textile knowledge, not a measurement. The "check" presets need sources before they count as accurate.

## Rules (the same in the page and, later, the sim)

- **Weight:** cloth area × g/m², plus webbing in kg. This adds to each man's load, so it feeds the existing Move bands (`move_bands`, `base_kit_kg`).
- **Heat (0 to 100):** 12 + Σ cover × (warmth × 6 + sun absorption × 0.5) × (1.3 − breathability / 10) − shade × 4.
  - Each 20 points above 45 costs one more water ration per turn in the heat of the day.
  - At 70 or more, fresh troops lose one Move at midday until they're acclimatised. This ties into the acclimatisation rule.
- **Night cold (0 to 100):** 80 − 6 × (Σ cover × warmth + 0.45 × the rolled coat's warmth, since it's worn at night). At 55 or more, Nerve recovers more slowly after dark.
- **Visibility:** the cover-weighted average of each colour's visibility on the current terrain. It scales the distance at which the enemy spots the man, alongside the stealth and alert rules.
- **Protection:** each fabric's resistance, added up per body zone it covers. It's subtracted like armour in `apply_body_hit`. Cloth stops only a few points, so it matters against spent rounds, fragments and blades, not a rifle round at full energy.
- **Wear:** the cover-weighted durability sets how fast a uniform wears out over a campaign.

Sample results: Prussian blue wool scores heat 95 and 7.6 kg; British khaki drill scores 28; the House field order 34; the Mahdist jibba 14. That's the ordering the period would suggest.

## Hussar dress and bandoliers

- **Frogging:** rows of horizontal braid across the chest (Brandenburgs), each with end loops and a toggle, in any braid colour, 3 to 18 rows. One option adds Hungarian knots on the sleeves. Frogging adds a little weight and cost, more for gold or silver, and makes the man a little easier to see.
- **Dolman:** a short, close-fitting hussar jacket with a standing collar (coat slot).
- **Pelisse:** the fur-trimmed over-jacket slung from the left shoulder (rolled-coat slot). It's put on at night, so it counts toward night warmth.
- **Bandolier slot:** worn over the webbing, so a man can have both. The options are a single bandolier (50 rounds), two crossed (100 rounds), a waist cartridge belt (40) and a cavalry pouch belt (20). Reloading from a bandolier costs no extra AP (assumed). The Boer preset now wears crossed bandoliers.

## Kilts and other skirts

Samuel (2026-12-27): kilts and other men's skirt-like garments, all in the legs slot.

- **Kilt (little kilt):** about eight yards of tartan, so it weighs more than trousers. Knees are bare. Wear it with the sporran and garter flashes from Finery.
- **Great kilt (belted plaid):** the upper part thrown over the left shoulder and pinned with a brooch. It covers torso and legs and doubles as a blanket.
- **Fustanella:** the Greek and Albanian many-pleated white skirt.
- **Sulu:** the Fijian wrap with a saw-tooth hem.
- **Lungi, dhoti and sarong:** wraps from South Asia, the Malay world and the Red Sea coast.
- **Hakama:** the Japanese pleated divided skirt.

A new **tartan** fabric draws a sett over the chosen ground colour. The Highland 1898 preset now wears a dark green tartan kilt. Long wraps hide the legwear under them.

## Finery

Samuel (2026-12-27): "sashes and epaulettes too and any other such frippery".

- **Sashes:** an officer's sash over the shoulder with tassels, a waist sash knotted at the side, or a wide cummerbund, in any colour.
- **Shoulders:** fringed bullion epaulettes, worsted epaulettes, brass shoulder scales, shoulder wings or twisted shoulder cords. Lace and metal come in gold, silver, brass or white worsted.
- **Plumes:** a hackle at the side, a tall upright plume or a falling horsehair plume, in any colour.
- **Medal ribbons:** 0 to 6.
- **Extras:** a gorget, a sabretache (hussar's flat bag), gauntlets, cuff lace, and a sword with its knot.

Each item adds weight, cost (more in metal) and visibility. Together with frogging and cords they make a **Dash** score from 0 to 10. At 3 or more, nearby men take +1 Nerve within 10 m (+2 at 7 or more), but enemy marksmen pick the man out first. A sabretache carries maps and orders, so it's worth a little Intel if it's captured. All of these effects are assumed.

## Citation cords

A shoulder cord choice (Samuel, 2026-12-27), with colours gold, silver, red, green and red, yellow and green, blue, white and black:

| Cord | Where | What it means | Effect (assumed) |
|---|---|---|---|
| Fourragère | Left shoulder, looped under the arm, with a metal ferrule | Unit cited for gallantry. A real award only from 1916; the House adopts it early. | +1 Nerve while the unit stays together |
| Double fourragère | Same, two cords | Two citations | +2 Nerve |
| Aiguillette | Right shoulder, looped cords with metal tips | Staff officer or aide-de-camp, worn in many armies of the period | Enemy marksmen pick him out first |
| Lanyard | Shoulder to whistle or pistol | NCOs and gunners | None |

## Paper doll in Godot

Samuel's approach: one base model, with clothing parts swapped in. The Infantryman v4 GLB is already built that way: 24 separate meshes skinned to one 65-bone skeleton (Hat, HatBand, Tunic, Sleeves, Buttons, Trousers, Puttees, Boots, Neckerchief, Bedroll, Belt, Buckle, four braces, front and rear pouches, Pack, Canteen, plus Head, Hands, Eyes, Eyebrows). Each designer slot maps onto these meshes and is tinted by its fabric and colour. The model has no body under the clothes, so a base body split into zones (torso, upper arms, forearms, thighs, shins, feet) is needed before shorter cuts such as the bolero or kilt can be worn without holes.

## In the game (later)

- A uniform is a JSON file with its pieces, emblem, rank marks, skin tone and patches. The page's Copy JSON button produces exactly this.
- A faction picks a uniform per role (line, marksman, officer). Characters can override pieces (body type comes from the character creator, see `body_builds` in `data/rules.json`).
- **3D:** the Infantryman v4 kit already has a slouch hat, tunic, trousers, puttees, scarf, webbing, pack and bedroll as separate meshes, so colour and fabric can be swapped with material tints and the scanned textures. All the other headgear and cuts (helmets, kepi, fez, turban, kilt, sarouel, jibba, frock and so on) need new meshes. That's the larger part of the Godot work.

## Open questions for Samuel

1. Should armour pieces (buff coat, mail, the House's own plates if any) live in the designer, or stay separate in `data/armour`?
2. Can a faction mix regulation and field dress (for example scarlet in barracks, khaki on campaign), with the game swapping by mission?
3. Should a uniform cost money from the faction's treasury, and wear out on campaign?

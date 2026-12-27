# Meshy prompt library (reviewed)

Source: a prompt library Samuel brought from Gemini (2026-12-27), reviewed by
Claude against the House canon and the decisions already made. Changes from
the original are listed at the end.

**Decision in force:** whole figure per preset first (Samuel's choice). The
slot prompts in section 2 are for the later paper doll, not for now.

## Rules for every Meshy prompt
- Feed Meshy neutral costume plates or turnarounds (front, side, back, plain
  light background, even light), never the oil portraits. Portraits stay as UI art.
- Ask for flat, even albedo: no baked sun shadows, no baked brim shadow. The
  oil-paint shader and the game lights do the drama.
- Period is c. 1885 to 1898. Never write "WW1", "WWI" or "modern".
- A-pose for anything that will be rigged.

## 1. Whole figures (build these first)
| Preset | Prompt |
|---|---|
| House European service | infantry soldier c. 1885, A-pose, olive-grey felted wool field jacket with four pockets and brass buttons, hooded wool cape coat with shoulder cape and red piping, red winged-heart emblem on hat, cape and sleeve, olive felt slouch hat with red band, red neckerchief, brown leather belt, wool trousers and puttees, brown ankle boots, stylised realistic game character, even lighting |
| House desert service (proposed) | infantry soldier c. 1885, A-pose, sand-khaki cotton drill coat with four pockets and brass buttons, khaki drill breeches and puttees, stone felt slouch hat with cloth neck curtain, red neckerchief, small red winged-heart emblem on hat and sleeve, brown canvas webbing and pouches, grey wool cape coat rolled and strapped across the body, stylised realistic game character, even lighting |
| House scout | First Nations scout c. 1885, A-pose, long braids, olive felt slouch hat with beaded band and red winged heart, hooded wool cape coat, red scarf, field jacket, brown leather belt, repeating crossbow slung on the back, dignified, stylised realistic game character, even lighting |
| House officer | field officer c. 1885, A-pose, sand-khaki service coat, slouch hat, short cape, leather map case, binoculars in a case, revolver holster, clean silhouette, stylised realistic game character, even lighting |

## 2. Slot pieces (later, for the paper doll)
| Slot | Prompt | Tip |
|---|---|---|
| Headgear | slouch hat c. 1885, stone or olive felt, red cloth band, stitched brim, game-ready prop | Chin strap tight to the brim, never floating. |
| Cape coat | hooded wool cape coat with shoulder cape, red piping, open hood | Hood open enough not to cut into itself. |
| Coat | cotton drill field coat c. 1885, four buttoned pockets, brass buttons | Generate on a base body; arms in A-pose. |
| Webbing | brown leather or canvas belt with cartridge pouches, canteen, holster | Straps snug to a standard torso. |
| Legwear | ankle boots with wrapped puttees, dusty tan leather | Flat soles for ground snapping. |
| Pack | canvas pack with rolled blanket on top, leather straps | Flat attachment points at the back. |

## 3. Theatre palettes (same cut, new colours)
- European service: olive-grey felted wool, brown leather, red accents.
- Desert service: sun-bleached khaki drill, stone hat, dusty brown leather, light wear.
- Scrub: pale bone khaki, faded rust scarf, chalky dust on boots and puttees.
- Night raid: dark umber and charcoal, dull brass, low-contrast webbing.

## 4. Emblems and props
- Canadian shoulder patch: dark square patch with an embroidered orange maple leaf.
- House crest: red winged heart, stitched relief, flat back.
- Props: rolled blanket, canteen, leather pistol holster, folded scarf.

## Changes made to the Gemini version
- "WW1-era" removed: the setting is 1885 to 1898.
- "Bake brim shadow in texture" removed: it contradicts the flat-albedo rule.
- Image-to-3D from oil portraits dropped: Meshy works from even-lit plates.
- Capelet: Gemini had a lightweight khaki capelet worn in the desert; the
  proposed desert dress carries the grey cape coat rolled. Open question.
- "Highland / Frontier Marksman" and "Veteran Scout" folded into the House
  scout and the whole-figure presets, to match the designer's presets.

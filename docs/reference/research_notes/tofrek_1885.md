# Tofrek, 22 March 1885 (research for the first playable map)

Collected 19 Dec 2026 for `data/battles/tofrek.json` and `sim/maps/tofrek.gd`.
Sources disagree on several details; both versions are noted.

## What happened

- **Where:** a clearing in thick thorn and mimosa scrub, about 5 to 6 miles
  inland from Suakin on the Red Sea coast. The column took about 6 hours to
  cover 6 miles and halted about 2 miles short of its original site. [W] [R]
- **The camp:** three enclosures of cut thorn bush about 4 ft high. A central
  stores enclosure about 120 yd square for the transport and supplies, and two
  redoubts about 65 yd square at its south-west and north-east corners, each
  with 2 Gardner guns placed to give flanking fire along the main walls. [R]
  The north-east redoubt was largely finished by about 14:00; work had moved
  to the southern one, which was not finished. Sandbag entrenchments were
  started inside. [W]
- **Working parties** were outside cutting scrub on the west side when the
  attack came. The transport animals waited outside on the east side. [W]
- **The attack:** cavalry scouts reported the enemy massing to the south and
  west at about 14:45 [W] (about 14:00 in [R]). The scouts galloped back into
  the clearing with the attackers close behind. The first rush came from the
  west, the south and west walls were overrun, and the attackers then drove
  the stampeding animals toward the stores enclosure and attacked from the
  east. [W] [R]
- **How long:** about 20 to 25 minutes of close fighting. [W] [R]
- **The attackers:** Beja (Hadendowa) warriors of Osman Digna, more than 2,000.
  They had few firearms and fought mostly with swords and spears. Over 1,000
  dead (up to about 2,000 by [R], from a count of about 1,600 bodies). [W] [R]
- **The scrub:** dense enough to limit fields of fire badly. A cavalry
  pennant showed above it to a man 5 ft 8 in tall, so it was a little over
  head height. [R]

## How the game uses it

- One 96 m map cannot hold a camp about 200 m across, so the map shows the
  south-west corner **compressed**: the half-built south-west redoubt (held by
  the House), the corner of the finished stores enclosure with crates and
  sacks, and the scrub west and south.
- The House is a fictional mercenary company marching with the column. Real
  units are never named or shown; the rest of the camp's garrison is
  off-map.
- Two House teams start outside cutting scrub. Enemies come in waves out of
  the scrub: west first, south next turn, a late band later. A band that has
  just stepped out does not charge that turn (game choice, so the player
  gets one turn to react).
- **Transport is a deliberate alternate-history change** (Samuel, 19 Dec
  2026). The real column's transport was camels and mules. In the game it is
  horses, horse-drawn freight wagons and one two-ton truck. Trucks are scarce
  and wagons suit soft sand and scrub better, so the camp has three wagons and
  a single truck, parked east of the House's redoubt as a rare prize. Wagons
  are timber with iron axles (stop pistol rounds, not rifle rounds); the
  truck's cast iron engine block and its load stop rifle rounds, its sheet
  iron cab does not.
- **The herd** (10 horses in the stores enclosure) panics when a horse is hit,
  a shot is fired within 10 m, a bullet lands within 3 m, or an enemy comes
  within 10 m. Then it bolts north each enemy turn, weaving round obstacles,
  and leaves the map, as the real animals fled toward Suakin. No trampling yet.
- Enemies are approximations per the combat doc: sword-and-spear bands and a
  few riflemen. No horsemen. The camp's Gardner-type guns are not in this
  build.
- Scrub (`scrub` in `data/materials.json`) is walkable at half speed, hides
  men and barely slows a bullet (resistance 4 per 0.5 m, assumed).

## Sources

- [W] Wikipedia, "Battle of Tofrek": https://en.wikipedia.org/wiki/Battle_of_Tofrek
- [R] 1st Royal Tank Regiment history pages, "The Battle of Tofrek 22 March 1885": https://1rtr.net/tofrek.html
- Not yet read (blocked from the build machine): C. Royle, *The Egyptian Campaigns 1882 to 1885*, ch. XLIX, "The attack on McNeill's zeriba" (Project Gutenberg #41744).

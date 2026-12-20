# How to play: first playable (Tofrek, 1885)

One fight, based on the real battle of Tofrek near Suakin (22 March 1885). The
House of Douglas (5 units: olive-coated soldiers in slouch hats and red scarves) holds
the half-built south-west corner of a thorn-hedge camp in a clearing in the
scrub. Two of your teams start outside, cutting scrub. 63 enemies come out of
the scrub in waves: from the west on the first enemy turn, from the south on
the second, and a late band after that (spearmen and riflemen in pale robes; the
coloured dot above each head shows which band). You cannot see into the scrub. Get everyone
behind the hedge and break the bands. Background: `docs/reference/research_notes/tofrek_1885.md`.

Prototype characters (one generation pass) and bare-bones controls only. Graphics and UI come later.

## Controls

| Do this | How |
|---|---|
| Select a House unit | Left-click it, or **Tab** for the next unit with AP left |
| Move | Left-click the ground. The coloured squares show how far: green 1 AP, yellow 2 AP, orange 3 to 4 AP. A line shows the path |
| Shoot | Hover an enemy to see the hit chance (or expected hits for the machine gun burst), then left-click it |
| Reload | **F** or the Reload button |
| Switch weapon | **X** (teams with two kinds of weapon: Spats team and Scout pair) |
| End turn | **Space** or the End turn button. The enemy then moves and attacks |
| Camera | **WASD** pan, **Q/E** rotate, mouse wheel zoom, right-drag orbit, **Home** reset |
| Test range | **F1** (Tab there to come back) |

## Rules in this build

- Each unit has **4 AP** a turn. Moving costs 1 AP per quarter of the unit's
  Move (set by what it carries: the fire team's machine gun slows it to 12 m).
- Every bullet is traced through the voxels. Sandbags, crates and stone soak
  up energy; the thorn hedge stops charges but not bullets. Scrub hides men
  and halves their speed but barely slows a bullet.
- Units next to cover (sandbags, walls) crouch: they show less of themselves
  and shoot a little steadier. The status panel says "(in cover)".
- A band that has just come out of the scrub forms up; from the next turn,
  once close, it **charges** at double speed and strikes. Riflemen stand and
  fire when they can see you. Bands must go round the hedge, through its gaps.
- The camp's transport (an alternate-history change: horses, three wagons and
  one rare two-ton truck) is cover. Wagons stop pistol rounds only; the
  truck's engine block and loads stop rifle rounds. Shooting near the horses,
  or enemies getting close, makes the herd **bolt** north off the map.
- A band that loses **half its men breaks** and runs for the north edge.
- **Win**: every band broken or dead, including the late one. **Lose**: every House unit down.
  "Fight again" restarts.

## What to look for when testing

1. Is it clear what to click, and what each unit can do?
2. Does moving feel right (distances, the coloured squares, the path line)?
3. Do the hit chances feel believable at short and long range?
4. Is the fight too easy or too hard? Do the charges feel dangerous?
5. Anything that breaks, gets stuck, or is confusing.

Known limits: teams are one figure each (their extra members add health),
no overwatch or suppression yet, no throwing spears, horses don't trample,
and friendly fire is on (bullets hit whoever is in the way).

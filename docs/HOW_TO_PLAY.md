# How to play: first playable (village edge)

One fight. The House of Douglas (5 units, green figures with a red sash and a
flat hat) holds a thorn hedge near the south edge of a Sudanese village. About
50 enemies come at you in 6 mobs (pale figures; the colour on top of the head
shows which mob). Break the mobs before they reach you.

Stand-in figures and bare-bones controls only. Graphics and UI come later.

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
- Every bullet is traced through the voxels. Mud brick, sandbags and stone
  soak up energy; the thorn hedge stops charges but not bullets. Walls chip
  and can be holed.
- Units next to cover (sandbags, walls) crouch: they show less of themselves
  and shoot a little steadier. The status panel says "(in cover)".
- Spear mobs advance and, once close, **charge** at double speed and strike.
  Riders gallop up to 40 m. Rifle mobs and marksmen stand and fire when they
  can see you.
- A mob that loses **half its men breaks** and runs for the north edge.
- **Win**: every mob broken or dead. **Lose**: every House unit down.
  "Fight again" restarts.

## What to look for when testing

1. Is it clear what to click, and what each unit can do?
2. Does moving feel right (distances, the coloured squares, the path line)?
3. Do the hit chances feel believable at short and long range?
4. Is the fight too easy or too hard? Do the charges feel dangerous?
5. Anything that breaks, gets stuck, or is confusing.

Known limits: teams are one figure each (their extra members add health),
no overwatch or suppression yet, no throwing spears or rider revolvers yet,
and friendly fire is on (bullets hit whoever is in the way).

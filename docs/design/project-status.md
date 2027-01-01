# Project status

Updated 2026-12-31.

## Current priority
1. The campaign on the Suakin map: is choosing and reaching jobs fun?
2. The company and character creation screens (look first, then build).

The first playable battle (the earlier priority) is done.

## Where the code is
`main` holds the documents, this mailbox and the early milestones. The game is a
stack of draft PRs, from PR 15 up to PR 42, none merged yet.

- **PR 42**, `claude/project-thread-uqc54l`: top of the stack. Hits and wounds by
  body part, asking the soldier about a shot.
- **PR 41**, `claude/project-thread-xkr61f`: the campaign map. Its newest commit
  (`ec544f4`, contracts and caravans) is not merged into PR 42 yet, so the full
  game is these two branches together.
- **PR 38**, `claude/godot-units-turns`: a separate line from the same start, with
  its own battle code. Do not merge its battle code. Its uniform designer, art
  direction and faction notes are still useful; which parts to bring over is
  undecided.
- Newest Windows build: `Suakin contracts`, which joins PR 41 and PR 42. The
  tests pass, but nobody has reported playing the Windows version yet.

Engine: Godot 4.6 (GDScript).

## In the game now
- Turn-based battles with action points, overwatch, taking cover, stances, an aim
  action, a medic, an engineer, pistols, and a small risk of hitting friends.
- Tofrek (1885), points battles on generated Sudan maps, 13 Sudan missions
  including a night raid by stealth and an assault finale.
- Squads built round named sergeants, ten stats per man, training, weapon upgrades.
- Enemy bands with their own resolve, and a commander who rallies them.
- Campaign map of the Suakin country: travel by day, water and supplies, contracts
  with a place and a deadline, wages, healing in days, trading caravans.
- No hit percentages: the soldier says how he feels about the shot.
- Recorded battle sounds, from free sources for now.

## Being designed, not in the game
- **Company and character creation.** A clickable sketch exists. Order: Company,
  Uniform, People (23), Person editor, Ready. Samuel decided that the player
  creates everyone, with a button to fill in the rest. Doctrines, backgrounds, point
  amounts and the starting base are Claude's placeholders. Gemini is working on the
  look; its first Person mockup is not approved yet.
- **Armour.** Light, medium and heavy torsos exist in 3D and swap onto the body.
  Samuel has not reviewed them.
- **Heads.** 17 Sudanese heads are modelled: 7 House men and 10 others. Samuel has
  not picked yet.

## Next
1. Moving armies on the campaign map, with sight and reports; then camps and the
   two campaign starts (with or without a foothold).
2. Choosing which body part to aim at.
3. Building the creation screens once the look is settled.
4. Later: the whole Sudan theatre map, once the Suakin map is fun; workshop and
   weapon crafting; research; social system; co-op.

## Settled directions
- Voxels are not required as a look.
- Portraits are painted, front and back side by side. The player does not turn a
  3D figure.
- Only the House of Douglas uses the red winged heart. Armour carries a maple leaf
  patch instead.
- Copy the genre's proven features rather than inventing new ones; names, art and
  story stay original.
- Sudan and its people are shown with respect and accuracy. More campaigns than
  Sudan are planned.
- Most balance numbers are first guesses, not decisions.

## Open questions for Samuel
See the Samuel section of `../../ai/TASKS.md`.

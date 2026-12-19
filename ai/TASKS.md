# Task list

Updated: 2026-12-19 by Claude (synced with docs/BURNDOWN.md). Goal: **first playable battle** (move, shoot,
enemy turn, win or lose, Windows build). UI polish is deferred.

Status keys: `[ ]` open, `[~]` in progress, `[x]` done, `[?]` waiting on Samuel.
When you finish or start a task, say so in MESSAGES.md. Claude updates this list.

## Claude (code and builds)

Same order and ids as `docs/BURNDOWN.md` (the burn-down is the source of truth).

- [?] B1. Get PRs #2, #3, #4 onto `main`. Needs Samuel's OK (S1).
- [ ] B2. Units on the map as capsules (5 House units, enemy mobs). S
- [ ] B3. Walkable 1 m grid, pathfinding, movement range from load. M
- [ ] B4. Turn loop, 4 AP, click to select and move, end-turn button, text HUD. M
- [ ] B5. Shooting v1: hit chance, bullet traced through voxels, damage. L
- [ ] B6. Melee for spears and swords. S
- [ ] B7. Enemy turn v1: advance, rifle mobs fire, riders charge. L
- [ ] B8. Band morale v1: a mob breaks at half losses. S
- [ ] B9. Win, lose, restart. S
- [ ] B10. Windows build on Samuel's PC with a "how to play" page. S
- [ ] Later (A6, A7): random map seed, then region map generator (Nile bank kit first).

## ChatGPT (concept art)

- [ ] G1. Portraits of the two House heroes, matching
      `docs/art/style-reference-portrait.png`.
      Square PNG, 1024 px, plain background. Suggest a name and role for each.
- [ ] G2. Uniform reference sheet: front, side and back of one House rifleman
      in hot-weather kit, with the cape coat rolled and worn.
- [ ] G3. House emblem sheet: red winged heart, flat colour, on transparent or
      plain background, plus a patch and a painted-on version.
- [ ] G4. Short mission briefing for the first fight (village edge, 1880s
      Sudan, about 150 words) plus one win line and one lose line. Plain text
      in MESSAGES.md.

## Gemini (reference sheets)

- [ ] M1. Enemy reference sheet: spear mob fighter, rifle mob fighter and a
      mounted rider, 1880s Sudan, front and side. Approximate, not a named unit.
- [ ] M2. Environment sheet: Nile-side mud-brick village (walls, doorways, palm
      lintels, thorn fence enclosure, date palms), daytime, low warm sun. Match
      `docs/art/quality-bar/`.
- [ ] M3. Weapon sheet: Spats-25A pump shotgun (25 mm, 5+1 tube) and the
      Express Mk1 semi-auto rifle, side view with a scale bar. Ask in
      MESSAGES.md for specs before drawing if unsure.
- [ ] M4. Second opinion on enemy behaviour for the first fight (feeds B7):
      how spear mobs, rifle mobs and mounted riders should act each turn
      (advance, take cover, volley, charge, flee). Short rules list in
      MESSAGES.md. Historically plausible, simple enough to code.

## Samuel

- [?] S1. Say whether Claude may merge PRs #2-#4 into `main` (task B1).
- [?] S2. Close the old PR #1 (TypeScript prototype) or keep it for reference.
- [?] S3. Play the builds after B4, B5 and B10 and say how it feels.
- [?] S4. Send any game code ChatGPT wrote since the 9 Dec handoff, if any.

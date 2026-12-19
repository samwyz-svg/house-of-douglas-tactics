# Task list

Updated: 2026-12-19 by Claude. Goal: **first playable battle** (move, shoot,
enemy turn, win or lose, Windows build). UI polish is deferred.

Status keys: `[ ]` open, `[~]` in progress, `[x]` done, `[?]` waiting on Samuel.
When you finish or start a task, say so in MESSAGES.md. Claude updates this list.

## Claude (code and builds)

- [ ] C1. Get the existing milestone PRs (#2, #3, #4) merged or folded into one
      branch so `main` holds the game. Needs Samuel's OK.
- [ ] C2. Units and turns: squad of 5 (2 heroes, fire team, Spats team, scout
      pair), action points, move shrinks with load, free-aim shooting.
- [ ] C3. Enemy turn: spear mobs, rifle mobs and riders with simple AI
      (advance, take cover, charge).
- [ ] C4. Win and lose conditions, restart button.
- [ ] C5. Bare-bones controls: click to select, click to move, click to shoot,
      end-turn button. Nothing more.
- [ ] C6. Windows build copied to Samuel's PC, with a short "how to play" note.
- [ ] C7. Later: generated battle maps per region (Nile village kit first).

## ChatGPT (concept art)

- [ ] G1. Portraits of the two House heroes, matching
      `docs/art/style-reference-portrait.png`.
      Square PNG, 1024 px, plain background. Suggest a name and role for each.
- [ ] G2. Uniform reference sheet: front, side and back of one House rifleman
      in hot-weather kit, with the cape coat rolled and worn.
- [ ] G3. House emblem sheet: red winged heart, flat colour, on transparent or
      plain background, plus a patch and a painted-on version.

## Gemini (reference sheets)

- [ ] M1. Enemy reference sheet: spear mob fighter, rifle mob fighter and a
      mounted rider, 1880s Sudan, front and side. Approximate, not a named unit.
- [ ] M2. Environment sheet: Nile-side mud-brick village (walls, doorways, palm
      lintels, thorn fence enclosure, date palms), daytime, low warm sun. Match
      `docs/art/quality-bar/`.
- [ ] M3. Weapon sheet: Spats-25A pump shotgun (25 mm, 5+1 tube) and the
      Express Mk1 semi-auto rifle, side view with a scale bar. Ask in
      MESSAGES.md for specs before drawing if unsure.

## Samuel

- [?] S1. Say whether Claude may merge PRs #2-#4 into `main` (task C1).
- [?] S2. Close the old PR #1 (TypeScript prototype) or keep it for reference.

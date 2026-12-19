# Project status

Updated 2026-12-19.

## Current priority
**Get it playable.** One battle you can actually play: move, shoot, enemy turn,
win or lose, as a Windows build. Bare-bones controls only. UI polish is "way
down the line".

## Where things are
- Engine: Godot 4.6 (GDScript), staying on Godot after a Wicked Engine test.
- Code: milestones 0, 1 and 1b are built (data files, tests, Windows export,
  village map, tactics camera, smoothed look). Units and turns are next.
- Art: environment quality bar set by the adobe look test (see `../art/`).
  Characters may stay rough for now. Portraits and concept art come from image
  AIs; only commercially licensed tools.

## Direction changes since the early docs
- Voxels are no longer required as a look. Destructibility stays: modular
  wall pieces about 1 m wide with staged damage (intact > holed > rubble), and
  craterable ground. Not cubes. (Proposed; awaiting Samuel's final OK on the
  1 m size.)
- Battle maps should be procedurally generated per region (Nile village kit first).
- UI reference: Dropnauts for clarity and feature set, but cleaner, fewer
  buttons. Stay original.
- Not exactly XCOM 2, but in that family: AP squad tactics with free aim.

## Roadmap (short)
1. First playable battle (units, turns, enemy AI, win/lose, build). Step list: `../BURNDOWN.md`.
2. Generated maps per region.
3. Workshop / weapon crafting, research.
4. Later: social system, co-op, 4X expansion layer.

## Open questions for Samuel
- OK to merge the code PRs (#2-#4) into `main`?
- Close the old TypeScript prototype PR #1?
- Confirm the 1 m destructible wall-piece size.

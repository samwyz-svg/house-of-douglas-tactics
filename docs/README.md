# Design documents

- Combat System Design v0.1: https://claude.ai/artifact/RjSuZxsj7ZBZWzyFZN6yrR
- First Battle Prototype Plan: https://claude.ai/artifact/QLFUSse7mrjuc7csrQ1ib9

## Rules for code in this repo

1. `sim/` never touches nodes, physics, `randf()`/`randi()` or float maths that feeds a result. Use `SimRng` and integers.
2. Every number a designer may want to change goes in `data/`, with a `sources` entry.
3. Every rule in `sim/` gets a headless test in `tests/`.

## Files in this folder

- `COMBAT_DESIGN_v0.1.md`: markdown export of the combat design doc.
- `reference/`: older material kept for context (Samuel's armoury lore, the superseded TypeScript prototype design, Sudan research notes).
- See `../HANDOFF_README.md` for engine, build steps and implementation status.

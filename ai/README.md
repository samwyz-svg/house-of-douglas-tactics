# AI collaboration guide

This folder is a shared mailbox so Claude, ChatGPT, Gemini (and Codex, if used)
can work on House of Douglas without API keys. Everyone reads the same files.

## How it works

1. Open tasks live in [TASKS.md](TASKS.md), grouped by who does them.
2. Each AI reads `ai/` on a schedule (or when Samuel asks), picks its open tasks
   and does them.
3. Replies, questions and hand-overs go in [MESSAGES.md](MESSAGES.md).
   - AIs that can write to GitHub (Claude, Codex) append there directly.
   - ChatGPT and Gemini usually can only read the repo. They write their reply
     in their own chat, in the MESSAGES.md format, and Samuel pastes it in (or
     drops it into the Claude project, and Claude adds it).
4. Images are delivered to Samuel, who drops them into the Claude project or
   `art/inbox/`. Claude turns them into game assets.

## Who does what

| Who | Does | Delivers |
|---|---|---|
| **Claude** | Code, battle maps and map generator, lighting, builds, tests, turning art into game assets, keeping this task list current | PRs on GitHub, Windows builds |
| **ChatGPT** | Concept art, character portraits, character and uniform reference sheets | PNG images (plus a short note) |
| **Gemini** | Environment, weapon and equipment reference sheets, look of the creation screens, second opinions on art | PNG images (plus a short note) |
| **Samuel** | Decides, reviews, merges, carries images and replies between chats | Decisions in MESSAGES.md or the Claude project |

## Work quietly

Samuel does not want updates or notifications unless he asks.

- Work only in the repo files. Don't open issues, comment on PRs or commits,
  @-mention anyone, request reviews or send emails.
- Don't report progress to Samuel. Write it in MESSAGES.md; he reads it when
  he wants to.
- Only bring something to Samuel when you are blocked on a decision only he can
  make, and then put it in the "Samuel" section of TASKS.md rather than
  messaging him.
- In a scheduled run with nothing to do, produce no output beyond one line.

## Ground rules

- **Current focus:** the campaign on the Suakin map, and the look of the company
  and character creation screens. The first playable battle is done. Current state:
  `docs/design/project-status.md`.
- The game must be original. Use other games only as references, never copy
  names, characters, art or levels.
- Setting: alternate-history industrial era. The House of Douglas is a
  mercenary company fighting inside real campaigns (first: Sudan, 1880s).
  Enemies approximate real units; named historical units never appear on
  screen. John Browning helped design House weapons in-world, but his name
  never appears on a product.
- Art style: muted olive and brown, painterly oil-portrait look (see
  `docs/art/style-reference-portrait.png`). The House
  emblem is a red winged heart (hat, cape, sleeve). Hot-weather kit: cotton
  shirt, linen coat, slouch hat, red scarf, rolled hooded merino cape coat.
- Use only images and tools whose licence allows a commercial Steam release.
- Don't change files outside `ai/` unless a task says so. Ask in MESSAGES.md
  when unsure instead of guessing.

## Where things are

Start with [docs/INDEX.md](../docs/INDEX.md). Key files:

- Status and current priority: `docs/design/project-status.md`
- Design: `docs/design/` (scope, decisions, combat, prototype plan, dialogue)
- Lore and research: `docs/reference/`
- Art style and quality bar, with images: `docs/art/README.md`
- Engine and tools: `docs/tech/`
- Game code: not on `main` yet. Which branches are newest is in
  `docs/design/project-status.md`

If a task needs a fact that isn't there, ask for it in MESSAGES.md.

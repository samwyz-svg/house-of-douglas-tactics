## Which battle the battle scene opens. Set by the setup screen before it
## changes scene; empty means the Tofrek scenario.
class_name BattleChoice
extends RefCounted

## Skirmish options: {seed, limit, enemy_pct}. See Skirmish.make.
static var skirmish: Dictionary = {}
## The campaign this battle belongs to, or null.
static var campaign: Campaign = null

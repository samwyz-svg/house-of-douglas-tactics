## Which battle the battle scene opens. Set by the setup screen before it
## changes scene; empty means the Tofrek scenario.
class_name BattleChoice
extends RefCounted

## Skirmish options: {seed, limit, enemy_pct}. See Skirmish.make.
static var skirmish: Dictionary = {}
## The campaign this battle belongs to, or null.
static var campaign: Campaign = null
## Does the camp open the contracts campaign (contracts.gd) or the four linked battles?
static var contracts := false
## The night raid the raid scene opens: {map, party}, see StealthSim.prepare. In a
## campaign the party comes from Campaign.raid_options.
static var raid: Dictionary = {}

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
## Art test: the House's plain rifle teams look like Texan mercenaries (same rules).
## Start the game with "-- texans" to open Tofrek like this.
static var texans := false


## The line-up the player last chose for this battle, [picks, squads]; empty ones mean
## the battle's own.
static func saved_squads(lineup_key: String) -> Array:
	var cfg := ConfigFile.new()
	cfg.load(BattleDirector.SETTINGS)
	return cfg.get_value("squads", lineup_key, [{}, {}])


## Where the campaign goes on after a battle.
static func campaign_scene() -> String:
	return "res://scenes/%s.tscn" % ("world_map" if campaign is WorldCampaign else "camp")

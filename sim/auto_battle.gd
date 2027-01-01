## A campaign battle the player leaves to his men. It is the same battle he would have
## fought, on the same map with the same people, but the computer plays the House
## (mission_player.gd). What it costs is booked by Campaign.finish like any other battle.
## Settings: "auto_battle" in data/campaign.json. No scene tree.
##
## Order of calls: new, fight, book. fight takes some seconds and may run on a thread of its
## own, as long as nobody touches the campaign meanwhile. The same campaign in the same state
## always gives the same result, so loading a save does not help.
class_name AutoBattle
extends RefCounted

const AutoPlayer := preload("res://sim/auto_player.gd")
const MineBot := preload("res://sim/mine_bot.gd")
const MissionPlayer := preload("res://sim/mission_player.gd")

var campaign: Campaign
var def: Dictionary
var sim: BattleSim
var stop := false                 # set it to give up between two turns; then don't book
var went: Array = []              # the names of the units that were sent
var _lineup: Array
var _data: GameData               # the campaign's own; a battle changes its copy


## lineup: [picks, squads] as for BattleSim.set_lineup, or empty ones for the usual one.
func _init(c: Campaign, lineup := [{}, {}]) -> void:
	campaign = c
	def = c.def["auto_battle"]
	_lineup = lineup
	_data = c.data


## Plays the battle to its end.
func fight() -> void:
	if campaign.in_mine():
		_go_down()
		return
	_set_up()
	while sim.outcome == BattleSim.ONGOING and sim.turn <= int(def["max_turns"]) and not stop:
		play_turn(sim, campaign.next_battle().get("battle", "") == "tofrek")
		sim.end_turn()


## The old mine.
func _go_down() -> void:
	campaign.data = GameData.load_all()
	campaign.data.difficulty = _data.difficulty
	var options := campaign.mine_options()
	var made := MineSim.prepare(campaign.data, options)
	var s := MineSim.open(campaign.data, made["grid"], made["layout"])
	campaign.send_down(s, options["party"])
	went = options["party"].map(func(p): return p["name"])
	s.house_wound_pct = int(def["wound_pct"])
	sim = s
	while s.outcome == BattleSim.ONGOING and s.turn <= int(campaign.data.mine["auto_turns"]) and not stop:
		MineBot.turn(s)
		s.end_turn()


func _set_up() -> void:
	campaign.data = GameData.load_all()
	campaign.data.difficulty = _data.difficulty
	var key := "tofrek"
	var grid: VoxelGrid
	if campaign.options().is_empty():
		key = campaign.next_battle()["battle"]
		grid = MapLibrary.for_battle(key, campaign.data)
	else:
		key = Skirmish.KEY
		grid = Skirmish.make(campaign.data, campaign.options())["grid"]
	campaign.set_up(key)
	var s := BattleSim.create(campaign.data, key, grid)
	if not _lineup[0].is_empty():
		s.set_lineup(_lineup[0], _lineup[1])       # refused if someone in it can't come any more
	campaign.send(s)
	went = s.living(BattleSim.HOUSE).filter(func(u): return s.roster.has(u.id)).map(func(u): return u.name)
	s.house_wound_pct = int(def["wound_pct"])
	MissionPlayer.man_guns(s)
	s.start_battle()
	sim = s


## One turn of the House, whatever the battle asks for. run_in: teams caught outside the
## redoubt at Tofrek make for it first.
static func play_turn(s: BattleSim, run_in := false) -> void:
	if s.goal != null:
		MissionPlayer.play_turn(s)
		return
	for u in s.living(BattleSim.HOUSE):
		if run_in and u.cell.x < 23:
			AutoPlayer.run_in(s, u)
		AutoPlayer.play(s, u, true)


## Books the battle, once it is fought. Returns the report of Campaign.finish.
func book() -> Dictionary:
	if sim.outcome == BattleSim.ONGOING:           # his men never got it done
		sim.outcome = BattleSim.LOST
	var report := campaign.finish(sim, true)
	campaign.data = _data
	return report


## Enemies out of the fight, and enemies there were: [out, all].
func enemy_losses() -> Array:
	var all := sim.units.filter(func(u): return u.side == BattleSim.ENEMY)
	return [all.filter(func(u): return not u.alive).size(), all.size()]

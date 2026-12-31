## Auto battle: the battle the player leaves to his men.
extends TestBase

const PATH := "user://test_auto_battle.json"

var data: GameData


func _world(save_path := "") -> WorldCampaign:
	data = GameData.load_all()
	var c := WorldCampaign.start_world(data, 5, save_path)
	c.accept(0, "fair")
	var at := c.journey.place_at(c.s["contract"]["at"])
	c.s["map"]["at"] = [at.x, at.y]
	c.journey.clear_goal()
	return c


## Ready to book, with this outcome, without the wait for a real fight.
func _cut_short(c: Campaign, outcome: int, lineup := [{}, {}]) -> AutoBattle:
	var a := AutoBattle.new(c, lineup)
	a._set_up()
	a.sim.outcome = outcome
	return a


func test_a_whole_battle_is_fought_and_booked() -> void:
	var c := _world(PATH)
	var before := c.data
	check(c.can_march(), "at work")
	var a := AutoBattle.new(c)
	var thread := Thread.new()                  # as the screen does it
	thread.start(a.fight)
	thread.wait_to_finish()
	var r := a.book()
	check(r["auto"] and not r["again"], "it says it was an auto battle")
	check_eq(c.s["battle"], 1, "one battle fought")
	check(c.s["contract"].is_empty(), "the contract is done with")
	check(c.data == before, "the campaign has its own data back")
	check_eq(r["dead"].size(), c.s["people"].filter(func(p): return p["dead"]).size(), "the dead stay dead")
	check_eq(r["wounded"].size(), c.s["people"].filter(func(p): return c.state(p) == "wounded").size(), "and the wounded are in bed")
	check(a.enemy_losses()[0] > 0 and a.enemy_losses()[0] <= a.enemy_losses()[1], "they did fight")
	var again := WorldCampaign.load_world(data, PATH)
	check(again != null and again.s["battle"] == 1 and again.s["last"]["auto"], "and it is saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var c2 := _world()
	var b := AutoBattle.new(c2)
	b.fight()
	check_eq(str(b.book()), str(r), "the same battle gives the same result")


func test_no_bonus_unless_the_settings_say_so() -> void:
	var r := _cut_short(_world(), BattleSim.WON).book()
	check(r["won"] and r["bonus"]["names"].is_empty() and r["bonus"]["pay"] == 0, "no bonus")
	var c := _world()
	c.def["auto_battle"]["bonuses"] = true
	check(not _cut_short(c, BattleSim.WON).book()["bonus"]["names"].is_empty(), "nobody was lost, so there is one")


func test_out_of_time_is_lost() -> void:
	var a := _cut_short(_world(), BattleSim.ONGOING)
	check(not a.book()["won"], "lost")


func test_wounds_are_worse() -> void:
	var a := _cut_short(_world(), BattleSim.ONGOING)
	var us: BattleSim.Unit = a.sim.living(BattleSim.HOUSE).filter(func(u): return u.kind == "team")[0]
	var foe: BattleSim.Unit = a.sim.units[a.sim.bands[0].members[0]]
	var hp := us.hp
	a.sim._wound(us, 20, foe)
	check_eq(hp - us.hp, 20 * int(a.def["wound_pct"]) / 100, "his wound")
	foe.waiting = false
	hp = foe.hp
	a.sim._wound(foe, 10, us)
	check_eq(hp - foe.hp, 10, "but not theirs")


func test_the_chosen_squads_go() -> void:
	var a := _cut_short(_world(), BattleSim.WON)
	var house := a.sim.living(BattleSim.HOUSE)
	var nco: BattleSim.Unit = house.filter(func(u): return u.nco)[0]
	var picks := {nco.id: nco.members}
	for u in house.filter(func(x): return x.squad == nco.id):
		picks[u.id] = u.members
	var fewer := _cut_short(_world(), BattleSim.WON, [picks, {}])
	check(picks.size() > 0 and picks.size() < a.went.size(), "a smaller line-up")
	check_eq(fewer.went.size(), picks.size(), "only those")
	var bad := _cut_short(_world(), BattleSim.WON, [{9999: 5}, {}])
	check_eq(bad.went, a.went, "one that can't go is replaced by the usual one")


func test_the_four_battles_too() -> void:
	data = GameData.load_all()
	var c := Campaign.start(data, 5, "")
	check(_cut_short(c, BattleSim.WON).book()["won"], "the convoy")
	var a := AutoBattle.new(c)                 # Tofrek, on the hand-built map
	a._set_up()
	AutoBattle.play_turn(a.sim, true)
	a.sim.end_turn()
	check(a.sim.turn == 2 or a.sim.outcome != BattleSim.ONGOING, "Tofrek gets going")
	a.book()
	check_eq(c.s["battle"], 2, "booked")

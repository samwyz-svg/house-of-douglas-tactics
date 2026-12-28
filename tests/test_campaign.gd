## The campaign: who can go, what a battle costs, money, and what carries over.
extends TestBase

const PATH := "user://test_campaign.json"

var data: GameData


func _new(seed_value := 5, save_path := "") -> Campaign:
	data = GameData.load_all()
	return Campaign.start(data, seed_value, save_path)


## The next battle in deployment, as the battle scene makes it.
func _sim(c: Campaign) -> BattleSim:
	var o := c.options()
	var key := "tofrek"
	var grid: VoxelGrid
	if o.is_empty():
		grid = MapLibrary.for_battle(key, data)
	else:
		key = Skirmish.KEY
		var made := Skirmish.make(data, o)
		grid = made["grid"]
		check_eq(made["battle"].get("mission", made["layout"]["site"]), c.next_battle().get("mission", c.next_battle().get("site", "")), "the site asked for")
	c.set_up(key)
	return BattleSim.create(data, key, grid)


func _picks(s: BattleSim) -> Dictionary:
	var out := {}
	for u in s.living(BattleSim.HOUSE):
		out[u.id] = u.members
	return out


func _unit(s: BattleSim, key: String) -> BattleSim.Unit:
	for id in s.roster:
		if s.units[id].key == key:
			return s.units[id]
	return null


## Sends the default line-up and ends the battle at once with this outcome.
func _fight(c: Campaign, outcome: int, downed: Array = []) -> Dictionary:
	var s := _sim(c)
	check_eq(s.lineup_problem(_picks(s)), "", "battle %d has a line-up that can go" % c.s["battle"])
	c.send(s)
	s.start_battle()
	for key in downed:
		s._wound(_unit(s, key), 9999, s.units[s.bands[0].members[0]])
	s.outcome = outcome
	return c.finish(s)


func test_four_wins() -> void:
	var c := _new()
	var money: int = c.s["money"]
	for i in 4:
		check(not c.over(), "battle %d is on" % i)
		var r := _fight(c, BattleSim.WON)
		money += r["pay"] - r["wages"]
		check_eq(c.s["money"], money, "paid")
		check(r["dead"].is_empty() and r["wounded"].is_empty(), "nobody was hurt")
	check(c.over() and c.s["wins"] == 4, "done")
	check_eq(c.ending(), c.def["endings"][4])


func test_the_wounded_miss_one_battle_and_the_dead_all() -> void:
	var c := _new()
	_fight(c, BattleSim.WON, ["nco_bell", "rifle_team"])
	var bell: Dictionary = c.people("nco").filter(func(p): return p["unit"] == "nco_bell")[0]
	bell["dead"] = false                          # whatever the dice said
	bell["back"] = 2
	check_eq(c.state(bell), "wounded")
	var hurt: Array = c.people("man").filter(func(p): return c.state(p) != "fit")
	check_eq(hurt.size(), 5, "the whole rifle team is out")
	var s := _sim(c)
	var id := _unit(s, "nco_bell").id
	check(s.units[id].waiting, "Bell is not in the line-up")
	check_eq(s.lineup_problem({id: 1}), "Sgt Bell is wounded")
	check_eq(s.pools["man"], c.people("man").size() - 5, "nor are they")
	c.s["battle"] = 2
	check_eq(c.state(bell), "fit", "back for the third")
	bell["dead"] = true
	check_eq(c.state(bell), "dead", "but not from the grave")


func test_cannot_field_more_men_than_are_fit() -> void:
	var c := _new()
	for p in c.people("man").slice(3):
		p["dead"] = true
	for p in c.people("scout"):
		p["back"] = 1
	var s := _sim(c)
	check_eq(s.lineup_problem(_picks(s)), "", "the default makes do with three men")
	s.budget = 0
	var bell := _unit(s, "nco_bell").id
	var rifles := _unit(s, "rifle_team").id
	check_eq(s.lineup_problem({bell: 1, rifles: 3}), "", "all three")
	check(s.lineup_problem({bell: 1, rifles: 4}) != "", "there is no fourth")
	check(s.lineup_problem({bell: 1, _unit(s, "scout_pair").id: 2}) != "", "no scouts")
	check_eq(s.lineup_problem({_unit(s, "hero_marksman").id: 3, bell: 1}), "", "the Officer is not one of the three")


func test_everyone_who_went_is_a_casualty_of_a_defeat() -> void:
	var c := _new()
	var r := _fight(c, BattleSim.LOST, ["hero_marksman", "nco_bell", "rifle_team", "fire_team"])
	check_eq(r["dead"].size() + r["wounded"].size(), 9, "Officer, Bell, five rifles, two at the gun")
	check(r["wounded"].has("Officer"), "the Officer never dies")
	check_eq(r["pay"], int(c.def["battles"][0]["pay_lost"]), "less pay")
	check(not c.over() and c.s["battle"] == 1, "and on to the next")


func test_other_rules_for_defeat() -> void:
	var c := _new()
	c.def["on_defeat"] = "end"
	_fight(c, BattleSim.LOST)
	check(c.over(), "over")
	c = _new()
	c.def["on_defeat"] = "again"
	var money: int = c.s["money"]
	check(_fight(c, BattleSim.LOST, ["nco_bell"])["again"], "it does not count")
	check_eq([c.s["battle"], c.s["money"], c.people("nco", "fit").size()], [0, money, 4], "nothing changed")


func test_no_ncos_no_company() -> void:
	var c := _new()
	for p in c.people("nco").slice(1):
		p["back"] = 2
	_fight(c, BattleSim.WON, ["nco_bell"])
	check(c.s["broken"] and c.over(), "nobody left to lead")
	check_eq(c.ending(), c.def["broken"])


func test_spending() -> void:
	var c := _new()
	c.s["money"] = 1000
	var points := c.limit()
	for i in 5:
		c.buy("stores")
	check_eq(c.limit(), points + 30, "no more than three loads")
	check(c.buy("surgeon") and not c.buy("surgeon"), "one surgeon")
	check(c.buy("man") and c.buy("scout"), "new men")
	check_eq([c.people("man").size(), c.people("scout").size()], [15, 3])
	check_eq(c.s["money"], 1000 - 90 - 40 - 25 - 30, "paid for")
	_fight(c, BattleSim.WON)
	check(not c.s["surgeon"] and c.s["stores"] == 0, "both were for one battle")
	c.s["money"] = -5
	check(not c.buy("man"), "no credit")
	var names := {}
	for i in 60:
		c._add(c._new_name("man"), "man")
	for p in c.s["people"]:
		check(not names.has(p["name"]), "%s twice" % p["name"])
		names[p["name"]] = true


func test_a_surgeon_saves_lives() -> void:
	var dead := [0, 0]
	var c := _new()
	var s := _sim(c)
	var fresh := JSON.stringify(c.s)
	for i in 60:
		for with in 2:
			c.s = JSON.parse_string(fresh)
			c.s["battle"] = 0                         # JSON has no whole numbers
			c.s["surgeon"] = with == 1
			for u in s.units:
				if u.side == BattleSim.HOUSE and not u.waiting:
					u.alive = true
					u.hp = u.hp_max
			c.send(s)
			for u in s.living(BattleSim.HOUSE):
				u.alive = false
				u.hp = 0
			s.outcome = BattleSim.LOST
			s.shot_counter = i
			dead[with] += c.finish(s)["dead"].size()
	check(dead[1] < dead[0] * 0.75, "%d dead with him, %d without" % [dead[1], dead[0]])


func test_veterans_are_steadier() -> void:
	var c := _new()
	var s := _sim(c)
	c.send(s)
	var before := _unit(s, "rifle_team").nerve_max
	for p in c.people("man"):
		p["xp"] = int(c.def["xp_per_battle"])
	s = _sim(c)
	c.send(s)
	check_eq(_unit(s, "rifle_team").nerve_max, before + 1)
	check_eq(c.nerve_bonus([{"xp": 990}]), int(c.def["nerve_max_bonus"]), "up to a point")


func test_saved_and_loaded() -> void:
	var c := _new(9, PATH)
	_fight(c, BattleSim.WON, ["rifle_team"])
	var l := Campaign.load_saved(data, PATH)
	check(l != null, "loads")
	check_eq(JSON.stringify(l.s), JSON.stringify(c.s), "just as it was")
	check_eq(l.options(), c.options(), "the same battle next")
	var r := _fight(l, BattleSim.WON)
	check(r["bonus"]["pay"] > 0, "nobody was lost, and that pays")
	check_eq(r["pay"], int(c.def["battles"][1]["pay_won"]) + r["bonus"]["pay"], "and it plays on")
	var old: Dictionary = c.s.duplicate(true)
	old.erase("raid")
	for p in old["people"]:
		p.erase("xp")
	var o := FileAccess.open(PATH, FileAccess.WRITE)
	o.store_string(JSON.stringify(old))
	o.close()
	check_eq(JSON.stringify(Campaign.load_saved(data, PATH).s["people"].map(func(p): return p["xp"])),
		JSON.stringify(c.s["people"].map(func(p): return p["xp"])), "a save from before XP still loads")
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	check(Campaign.load_saved(data, PATH) == null, "a damaged save is not used")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	check(Campaign.load_saved(data, PATH) == null, "nor a missing one")

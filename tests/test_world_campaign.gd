## The contracts campaign on the map: places and deadlines, days, wells and caravans.
extends TestBase

const PATH := "user://test_world.json"

var data: GameData


func _new(seed_value := 5, save_path := "") -> WorldCampaign:
	data = GameData.load_all()
	return WorldCampaign.start_world(data, seed_value, save_path)


## Puts the company on this place without the walk.
func _put(c: WorldCampaign, key: String) -> void:
	var at := c.journey.place_at(key)
	c.s["map"]["at"] = [at.x, at.y]
	c.journey.clear_goal()


func _fight(c: WorldCampaign, outcome: int, hurt := 0) -> Dictionary:
	var made := Skirmish.make(data, c.options())
	c.set_up(Skirmish.KEY)
	var sim := BattleSim.create(data, Skirmish.KEY, made["grid"])
	c.send(sim)
	sim.start_battle()
	for u in sim.living(BattleSim.HOUSE).filter(func(x): return x.kind == "team").slice(0, hurt):
		sim._wound(u, 9999, sim.units[sim.bands[0].members[0]])
	sim.outcome = outcome
	return c.finish(sim)


func test_every_offer_has_its_words_and_places() -> void:
	var c := _new()
	check_eq(c.s["offers"].size(), 4, "one from each employer")
	for o in c.def["offers"]:
		check(c.text["offers"].has(o["key"]), "%s has a text" % o["key"])
		check(not c.work["places"].get(o["key"], []).is_empty(), "%s has a place" % o["key"])
		for k in c.work["places"].get(o["key"], []):
			check(c.journey.def["places"].has(k), "%s: %s is on the map" % [o["key"], k])
		check(o.has("site") != o.has("mission") and (o.get("mission", "") == MineSim.KEY or c.enemy_for(o.duplicate(true)) > 0), "%s is a battle" % o["key"])
	for side in c.def["sides"] + c.def["employers"]:
		check(c.text["sides"].has(side), "%s has a name" % side)


func test_offers_can_be_reached_in_time() -> void:
	for seed_value in 12:
		var c := _new(seed_value + 1)
		var spots: Array = c.s["offers"].map(func(o): return o["at"])
		for o in c.s["offers"]:
			check(o["until"] >= c.day() + c.journey.days_to(o["at"]) + 3, "%s leaves days to spare" % o["key"])
			check_eq(spots.count(o["at"]), 1, "one job at %s" % o["at"])


func test_march_fight_and_come_back() -> void:
	var c := _new()
	var o: Dictionary = c.s["offers"][0].duplicate(true)
	check(c.accept(0, "fair"), "signed")
	check_eq(c.s["offers"].size(), 3, "the others stay open")
	if o["at"] != "suakin":
		check(not c.can_march(), "not from here")
	c.s["map"]["supplies"] = 14
	c.journey.set_goal(c.journey.place_at(o["at"]))
	var days := c.journey.forecast()["days"] as int
	for i in days:
		c.end_day()
	check(c.at_work() and c.can_march(), "there after %d days" % days)
	var before: int = c.s["money"]
	var r := _fight(c, BattleSim.WON, 2)
	check(r["won"] and r["wages"] == 0, "no wages on the day")
	check_eq(c.s["money"], before + r["pay"], "paid")
	check(c.s["contract"].is_empty(), "done with")
	check_eq(c.journey.here(), o["at"], "still there")
	var hurt: Array = c.s["people"].filter(func(p): return c.state(p) == "wounded")
	check(hurt.size() + r["dead"].size() > 0, "somebody was hurt")
	for p in hurt:
		check_eq(p["back"], c.day() + 9, "nine days in bed")


func test_too_late() -> void:
	var c := _new()
	c.accept(0, "fair")
	var side: String = c.s["contract"]["employer"]
	c.s["contract"]["until"] = c.day()
	c.end_day()
	check(c.s["contract"].is_empty(), "it is gone")
	check_eq(c.s["favor"].get(side, -2), -2, "and he minds")


func test_offers_come_and_go() -> void:
	var c := _new()
	c.s["money"] = 5000
	var seen := {}
	for i in 40:
		c.s["map"]["supplies"] = 10
		c.end_day()
		check(c.s["offers"].size() <= 4 and c.s["offers"].all(func(o): return o["until"] >= c.day()), "only open ones")
		for o in c.s["offers"]:
			seen[o["key"]] = true
	check(seen.size() >= 6, "new work turns up, got %d" % seen.size())


func test_pay_day() -> void:
	var c := _new()
	check_eq(c.pay_day(), 5)
	var before: int = c.s["money"]
	for i in 4:
		c.end_day()
	check_eq(c.day(), 5)
	check_eq(c.s["money"], before - c.wages(), "wages once in five days")
	check_eq(c.pay_day(), 10)


func test_debt_ends_it() -> void:
	var c := _new()
	c.s["money"] = -99
	while c.day() < 5:
		c.end_day()
	check(c.over() and c.s["why"] == "debt", "over")
	check(c.end_day().is_empty() and c.day() == 5, "and time stops")


func test_a_new_well() -> void:
	var c := _new()
	check(not c.dig_well(), "not at a good well")
	_put(c, "trinkitat")
	check(c.dig_well(), "at a dry landing")
	check(not c.dig_well(), "one at a time")
	check_eq(c.state(c.people("engineer")[0]), "away")
	for i in 4:
		c.end_day()
	check_eq(c.journey.well_known("trinkitat"), "sweet")
	check_eq(c.s["favor"]["villages"], 2)
	check_eq(c.state(c.people("engineer")[0]), "fit")


func test_towns() -> void:
	var c := _new()
	check(c.in_town() and c.hire(0), "people for hire in Suakin")
	_put(c, "handub")
	check(not c.hire(0) and not c.buy("surgeon"), "not at a well")


func test_caravans() -> void:
	var c := _new()
	check_eq(c.s["caravans"].size(), 3)
	var arrived := false
	for i in 25:
		var before := c.caravan_at(0)
		c._move_caravans()
		check(c.journey.can_stand(c.caravan_at(0)), "on land")
		check(Vector2(before).distance_to(Vector2(c.caravan_at(0))) * c.journey.cell_miles() <= 12.01, "no further than a day")
		arrived = arrived or c.s["caravans"][0]["from"] == "dissibil"
	check(arrived, "it gets there and turns back")
	c.s["caravans"][0]["at"] = c.s["map"]["at"].duplicate()
	c.s["caravans"][0]["told"] = false
	c.s["caravans"][0]["food"] = 6
	c.s["map"]["supplies"] = 5
	check_eq(c.caravan_near(), 0)
	var money: int = c.s["money"]
	check_eq(c.trade(3), 3)
	check_eq(c.s["money"], money - 21)
	check_eq(c.s["map"]["supplies"], 8)
	check(c.ask_news() != "" and c.ask_news() == "", "one piece of news a trip")
	check(c.journey.well_known("hashin") != "doubtful", "about a well")


func test_dying_on_the_march_takes_a_real_man() -> void:
	var c := _new()
	var before := c.headcount()
	c.s["map"]["at"] = [150, 120]
	c.s["map"]["water"] = 0
	c.s["map"]["strain"] = 4
	c.end_day()
	check_eq(c.headcount(), before - 1)


func test_save_and_load() -> void:
	var c := _new(9, PATH)
	c.accept(1, "fair")
	c.journey.set_goal(c.journey.place_at("tokar"))
	c.end_day()
	var back := WorldCampaign.load_world(data, PATH)
	check(back != null, "it loads")
	check(is_equal_approx(back.s["map"]["spare"], c.s["map"]["spare"]), "the same marching left over")
	back.s["map"]["spare"] = c.s["map"]["spare"]       # JSON keeps fewer digits
	check_eq(back.s["map"], c.s["map"], "same journey")
	check_eq(back.s["contract"], c.s["contract"], "same contract")
	check_eq(back.s["caravans"], c.s["caravans"], "same caravans")
	c.end_day()
	back.end_day()
	check_eq(back.s["map"]["at"], c.s["map"]["at"], "and the same next day")
	check_eq(back.s["offers"], c.s["offers"], "with the same offers")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

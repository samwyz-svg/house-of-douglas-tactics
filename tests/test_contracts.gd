## The contracts campaign: offers, favor, people for hire and the well.
extends TestBase

const PATH := "user://test_contracts.json"

var data: GameData


func _new(seed_value := 5, save_path := "") -> Contracts:
	data = GameData.load_all()
	return Contracts.fresh(data, seed_value, save_path)


## Puts this contract on the table and signs for it.
func _take(c: Contracts, key: String, terms := "fair") -> void:
	c.s["offers"] = [Contracts._whole(c.def["offers"].filter(func(o): return o["key"] == key)[0].duplicate(true))]
	check(c.accept(0, terms), "signed for %s" % key)


## Sends the default line-up and ends the battle at once with this outcome.
func _fight(c: Contracts, outcome: int, killed: Array = []) -> Dictionary:
	var made := Skirmish.make(data, c.options())
	c.set_up(Skirmish.KEY)
	var sim := BattleSim.create(data, Skirmish.KEY, made["grid"])
	var picks := {}
	for u in sim.living(BattleSim.HOUSE):
		if sim.roster.has(u.id):
			picks[u.id] = u.members
	check_eq(sim.lineup_problem(picks), "", "%s has a line-up that can go" % c.s["contract"]["key"])
	c.send(sim)
	sim.start_battle()
	for key in killed:
		for u in sim.units:
			if u.key == key and u.alive:
				u.alive = false
				break
	sim.outcome = outcome
	return c.finish(sim)


func test_every_offer_has_its_words_and_a_battle() -> void:
	var c := _new()
	for o in c.def["offers"]:
		check(c.text["offers"].has(o["key"]), "%s has a text" % o["key"])
		check(c.text["sides"].has(o["employer"]), "%s has an employer" % o["key"])
		check(o.has("site") != o.has("mission"), "%s is one kind of battle" % o["key"])
		check(o.get("mission", "") == MineSim.KEY or c.enemy_for(Contracts._whole(o.duplicate(true))) > 0, "%s has an enemy" % o["key"])
	check_eq(c.text["ladder"].size(), c.def["ladder"].size(), "a name for every rung")
	for t in c.def["terms"]:
		check(c.text["terms"].has(t), t)


func test_every_offer_can_be_fought() -> void:
	for o in GameData.load_all().contracts["offers"].filter(func(x): return x.get("mission", "") != MineSim.KEY):      # see test_mine.gd
		var c := _new()
		_take(c, o["key"])
		var r := _fight(c, BattleSim.WON)
		check(r["won"] and c.s["battle"] == 1 and c.s["contract"].is_empty(), "%s is booked" % o["key"])


func test_a_new_company_sees_only_small_work() -> void:
	var c := _new()
	check_eq(c.s["offers"].size(), 3, "one from each employer")
	check(c.s["offers"].all(func(o): return o["status"] == 0), "nothing big yet")
	c.s["renown"] = 14
	check_eq(c.status(), 2)
	c._new_offers()
	check(c.s["offers"].all(func(o): return o["status"] >= 1), "a known company gets better work")


func test_pay_and_favor() -> void:
	var c := _new()
	_take(c, "british_convoy")
	var wages := c.wages()
	var r := _fight(c, BattleSim.WON)
	check(r["bonus"]["pay"] > 0, "nobody was lost, and that pays")
	check_eq(c.s["money"], 100 + 230 + r["bonus"]["pay"] - wages, "paid")
	check_eq(c.s["favor"], {"villages": 0, "british": 1, "mahdists": -1})
	check_eq(c.s["news"].size(), 2, "with a reason for each")
	check_eq(c.s["renown"], 2)
	_take(c, "villages_farm")
	_fight(c, BattleSim.LOST)
	check_eq(c.s["favor"], {"villages": -1, "british": 1, "mahdists": -2}, "a defeat pleases nobody")
	check_eq(c.s["renown"], 2)


func test_terms() -> void:
	var c := _new()
	var o: Dictionary = c.def["offers"].filter(func(x): return x["key"] == "villages_farm")[0]
	check_eq(c.deal(o, "fair")["pay_won"], 170)
	check_eq(c.deal(o, "money")["pay_won"], 200)
	check_eq(c.deal(o, "money")["favor"]["villages"], 1)
	check_eq(c.deal(o, "goodwill")["pay_won"], 130)
	check_eq(c.deal(o, "goodwill")["favor"]["villages"], 3)
	c.s["favor"]["villages"] = 5
	check_eq(c.deal(o, "fair")["pay_won"], 190, "friends pay better")
	check(not c.terms_for({"employer": "merchant"}).has("goodwill"), "he has none to give")


func test_an_employer_can_turn_away() -> void:
	var c := _new()
	c.s["favor"]["british"] = -5
	c.wait()
	check(not c.s["offers"].any(func(o): return o["employer"] == "british"), "no more British work")
	check_eq(c.s["offers"].size(), 2)


func test_giving_a_contract_back() -> void:
	var c := _new()
	_take(c, "british_convoy")
	check(not c.accept(0, "fair"), "one at a time")
	c.back_out()
	check_eq(c.s["favor"]["british"], -2)
	check(c.s["offers"].is_empty() and c.next_battle().is_empty(), "it is gone")
	check(not c.can_march(), "and there is nowhere to go")


func test_villagers_killed_cost_favor_and_pay() -> void:
	var c := _new()
	_take(c, "villages_captives")
	var r := _fight(c, BattleSim.WON, ["captive", "captive"])
	check_eq(r["pay"], 270 + r["bonus"]["pay"] - 40)
	check_eq(c.s["favor"]["villages"], 3 - 2)
	check_eq(r["lines"].size(), 1)


func test_the_well() -> void:
	var c := _new()
	check(c.dig_well(), "sunk")
	check_eq(c.s["money"], 60)
	check_eq(c.s["favor"]["villages"], 2)
	check(not c.dig_well(), "one at a time")
	var engineer: Dictionary = c.people("engineer")[0]
	check_eq(c.state(engineer), "away")
	_take(c, "villages_farm")
	check_eq(c.limit(), 125, "less water to haul")
	_fight(c, BattleSim.WON)
	check_eq(c.state(engineer), "fit", "he is back")


func test_hiring() -> void:
	var c := _new()
	c.s["money"] = 1000
	var trades := {}
	for seed_value in range(1, 30):
		for who in _new(seed_value).s["board"]:
			trades[who["trade"]] = true
	check(trades.has_all(["man", "scout", "fighter", "doctor", "armorer"]), "all kinds turn up: %s" % [trades.keys()])
	c.s["board"] = [c._candidate("man", c._rng(1)), c._candidate("doctor", c._rng(2)), c._candidate("armorer", c._rng(3)), c._candidate("fighter", c._rng(4))]
	var who: Dictionary = c.s["board"][0].duplicate(true)
	var wages := c.wages()
	check(c.hire(0), "hired")
	var p: Dictionary = c.s["people"][-1]
	check(p["name"] == who["name"] and p["stats"] == who["stats"] and p["job"] == who["job"], "the man you saw is the man you get")
	check_eq(c.wages(), wages + 5)
	check(c.hire(0) and c.hire(0) and c.hire(0), "the others too")
	check_eq(c.wages(), wages + 5 + 12 + 8 + 10)
	check(not c.can_buy("surgeon"), "there is a doctor")
	var up: String = data.upgrades.keys()[0]
	check(c.upgrade_cost(up) < int(data.upgrades[up]["cost"]), "the armorer does it for less")
	c.s["board"] = []
	c._new_board()
	check(not c.s["board"].any(func(x): return x["trade"] in Contracts.ONE_OF), "nobody the company has already")
	c.people("medic")[0]["dead"] = true
	c._new_board()
	check(c.s["board"].any(func(x): return x["trade"] == "medic"), "a dead medic can be replaced")


func test_local_people_come_to_a_company_they_trust() -> void:
	var c := _new()
	check(not c.s["board"].any(func(x): return x["local"]), "not yet")
	c.s["favor"]["villages"] = 2
	var seen := 0
	for i in 5:
		c.s["battle"] = i
		c.s["board"] = []
		c._new_board()
		seen += c.s["board"].filter(func(x): return x["local"]).size()
	check(seen > 0, "now they do")


func test_the_end() -> void:
	var c := _new()
	c.s["money"] = -50
	c.wait()
	check(c.over() and c.s["why"] == "debt", "too deep in debt")
	check(c.ending() != "", "with an ending")
	c = _new()
	for p in c.people("nco"):
		p["back"] = 1
	_take(c, "british_convoy")
	check(not c.can_march(), "nobody to lead them")
	c.back_out()
	c.wait()
	check(not c.over() and not c.people("nco", "fit").is_empty(), "but they get better")
	for p in c.people("nco"):
		p["dead"] = true
	c.wait()
	check(c.over() and c.s["why"] == "leaders", "nobody left to lead")


func test_saved_and_loaded() -> void:
	var c := _new(9, PATH)
	c.dig_well()
	c.hire(0)
	c.accept(1, "fair")
	var back := Contracts.load_contracts(data, PATH)
	check_eq(back.s, c.s, "the same campaign")
	check_eq(back.wages(), c.wages())
	check_eq(back.options(), c.options())
	DirAccess.remove_absolute(PATH)
	check(Contracts.load_contracts(data, PATH) == null, "nothing there")

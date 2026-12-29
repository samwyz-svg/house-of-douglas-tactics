## What a soldier answers when asked about a shot: it must follow the true odds.
extends TestBase


func _speech() -> Dictionary:
	return GameData.load_all().speech


func _est(chance: float, kill: float, expected := 0.0, rounds := 1) -> Dictionary:
	return {"chance": chance, "kill": kill, "expected": expected, "rounds": rounds}


func test_the_answer_follows_the_odds() -> void:
	var sp := _speech()
	var pips := func(c): return Confidence.answer(sp, {"chance": c}, {}, false, 0)["pips"]
	check_eq([1.0, 0.9, 0.89, 0.5, 0.3, 0.1, 0.09, 0.0].map(pips), [5, 5, 4, 3, 2, 1, 0, 0], "surer as the chance rises")


func test_he_says_what_a_hit_would_do() -> void:
	var sp := _speech()
	var ids := func(est): return Confidence.answer(sp, est, {}, false, 0)["ids"]
	check_eq(ids.call(_est(0.5, 0.5)), ["feel_3a", "kill_should"], "every hit kills, however unlikely the hit")
	check_eq(ids.call(_est(1.0, 0.1)), ["feel_5a", "kill_not"], "a sure hit that seldom kills")
	check_eq(ids.call(_est(0.0, 0.0)), ["feel_0a"], "nothing more to say without a hope")
	check_eq(ids.call(_est(1.0, 0.9, 7.0, 15)), ["feel_5a", "rounds_half", "kill_should"], "of a burst, how much lands")


func test_he_asks_to_aim_only_when_it_helps() -> void:
	var sp := _speech()
	var asks := func(now, then): return Confidence.answer(sp, now, then, false, 0)["ids"].has("aim_better")
	check(asks.call(_est(0.6, 0.0), _est(0.8, 0.0)), "it helps")
	check(not asks.call(_est(0.8, 0.0), _est(0.81, 0.0)), "hardly")
	check(not asks.call(_est(0.6, 0.0), {}), "he can't")


func test_every_line_can_have_a_voice() -> void:
	var sp := _speech()
	var ids := {}
	var lines: Array = sp["rounds"] + sp["kill"] + [sp["aim"], sp["aim_burst"]]
	for f in sp["feel"]:
		lines += f["lines"]
	for l in lines:
		check(not ids.has(l["id"]), "%s is used once" % l["id"])
		ids[l["id"]] = true
		check(l["me"] != "" and l["us"] != "" and not (l["me"] + l["us"]).contains("%"), "%s: said by a man or a team, without percentages" % l["id"])
	check(Confidence.answer(sp, _est(0.8, 0.8), {}, true, 0)["text"].begins_with("We "), "a team says we")

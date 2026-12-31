## Travel on the campaign map: roads, wells, water, food and what going without costs.
extends TestBase

const PATH := "user://test_journey.json"


func _new(seed_value := 5, save_path := "") -> Journey:
	return Journey.fresh(GameData.load_all(), seed_value, save_path)


func test_every_place_stands_on_land_and_can_be_reached() -> void:
	var j := _new()
	check_eq(j.def["places"].keys().filter(func(k): return not j.ground["places"].has(k)), [], "places without a square")
	for key in j.def["places"]:
		check(j.can_stand(j.place_at(key)), "%s is on land" % key)
		if key != "suakin":
			check(j.set_goal(j.place_at(key)), "%s can be reached" % key)


func test_a_day_on_the_road_is_a_days_march() -> void:
	var j := _new()
	j.set_goal(j.place_at("handub"))
	var f := j.forecast()
	check_eq(f["days"], 1, "days to Handub")
	j.set_goal(j.place_at("dissibil"))
	var miles := j.route_miles()
	check(miles > 40 and miles < 50, "about 43 miles to Dissibil, got %.1f" % miles)
	f = j.forecast()
	check(f["days"] in [4, 5], "days to Dissibil, got %d" % f["days"])
	var walked := j.end_day()
	check(walked.size() > 0 and j.at() == f["camps"][0], "the first camp is where the forecast put it")
	check_eq(j.s["day"], 2, "day")


func test_the_forecast_changes_nothing() -> void:
	var j := _new()
	j.set_goal(j.place_at("erkowit"))
	var before := j.s.duplicate(true)
	var route := j.route()
	j.forecast()
	check_eq(j.s, before, "state")
	check_eq(j.route(), route, "route")


func test_the_sea_is_no_road() -> void:
	var j := _new()
	check(not j.set_goal(Vector2i(j.cols() - 1, 5)), "cannot march into the sea")
	check(j.s["goal"].is_empty(), "and no goal is left behind")
	for c in j.reach():
		check(j.can_stand(c), "tonight's camp %s is on land" % c)


func test_wells_fill_up_and_open_country_does_not() -> void:
	var j := _new()
	j.s["water"] = 1
	j.set_goal(j.place_at("handub"))
	j.end_day()
	check_eq(j.s["water"], 4, "full at Handub")
	j = _new()
	j.s["at"] = [60, 60]
	j.end_day()
	check_eq(j.s["water"], 3, "a day's water used in open country")


func test_a_doubtful_well_is_tested_once_and_counted_dry_before() -> void:
	var seen := {}
	for seed_value in 40:
		var j := _new(seed_value)
		j.s["at"] = [167, 53]                  # between Suakin and Hashin
		j.s["water"] = 1
		j.set_goal(j.place_at("hashin"))
		j.end_day()
		check_eq(j.here(), "hashin", "one day to Hashin")
		var found := j.well_known("hashin")
		seen[found] = j.s["water"]
		check_eq(j._test("hashin"), found, "it stays what it was")
	seen.sort()
	check_eq(seen, {"dry": 0, "poor": 1, "sweet": 4}, "water left at the end of the day")
	var j := _new()
	j.s["at"] = [167, 53]
	j.s["water"] = 0
	j.set_goal(j.place_at("hashin"))
	check_eq(j.forecast()["dry_day"], 1, "the forecast does not trust it")


func test_thirst_slows_then_kills_but_never_everyone() -> void:
	var j := _new()
	j.s["at"] = [60, 60]
	j.s["water"] = 0
	var full := j.march()
	j.end_day()
	check(j.march() < full, "slower after a day without water")
	check_eq(j.s["men"], 14, "nobody dies on the first day")
	j.end_day()
	check_eq(j.s["men"], 13, "one dies on the second")
	for i in 30:
		j.end_day()
	check_eq(j.s["men"], 5, "the last few hold on")
	var home := j.nearest_water()
	check(home != "" and j.set_goal(j.place_at(home)), "and can still reach water")
	for i in 40:
		j.end_day()
	check_eq(j.s["water"], 4, "they got there")


func test_rest_heals_and_food_is_bought_at_the_market() -> void:
	var j := _new()
	j.s["strain"] = 3
	j.end_day()
	check_eq(j.s["strain"], 1, "a day's rest")
	check_eq(j.buy(99), 14 - 7, "buys no more than can be carried")
	check_eq(j.s["money"], 200 - 7 * 5, "and pays for it")
	j.s["at"] = [60, 60]
	j.s["supplies"] = 0
	check_eq(j.buy(1), 0, "no market in open country")


func test_a_saved_journey_goes_on_as_it_was() -> void:
	var a := _new(9, PATH)
	a.set_goal(a.place_at("sinkat"))
	a.end_day()
	var b := Journey.load_saved(GameData.load_all(), PATH)
	check(b != null, "it loads")
	for i in 3:
		a.end_day()
		b.end_day()
	check_eq(b.at(), a.at(), "place")
	check_eq(b.s["water"], a.s["water"], "water")
	DirAccess.remove_absolute(PATH)
	check(Journey.load_saved(GameData.load_all(), PATH) == null, "nothing to load")

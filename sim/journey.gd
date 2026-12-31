## Travel on the campaign map: the company crosses real ground a day at a time and lives
## on the water and food it carries. Numbers: data/campaign_map.json; the ground:
## data/map/. No scene tree. The state is one plain dictionary, saved after every change.
##
## Order of calls: fresh or load_saved; then set_goal, clear_goal, buy and end_day in any
## order. forecast says what a march would be like without making it.
class_name Journey
extends RefCounted

const SAVE := "user://journey.json"
const FORECAST_DAYS := 60

var def: Dictionary
var ground: Dictionary
## {seed, day, at: [column, row], goal: [column, row] or [], spare, water, supplies, money,
## men, strain, tested: {place: sweet, poor or dry}, news: [what happened on the last day]}.
## spare = marching left over from yesterday, too little for the next square.
var s: Dictionary
var path := SAVE                   # "" = never written (tests, tools and forecasts)
var company: WeakRef = null        # to the WorldCampaign whose money and people these are, if any
var _star: AStarGrid2D
var _route: Array[Vector2i] = []   # squares still to walk
var _careful := false              # a forecast: count no well that might be dry


static func fresh(d: GameData, seed_value: int, save_path := SAVE) -> Journey:
	var j := Journey.new()
	j._open(d, save_path)
	var start: Dictionary = j.def["start"]
	var at := j.place_at(start["place"])
	j.s = {"seed": seed_value, "day": 1, "at": [at.x, at.y], "goal": [], "spare": 0.0, "water": int(j.def["water_days"]),
		"supplies": int(start["supplies"]), "money": int(start["money"]), "men": int(start["men"]), "strain": 0, "tested": {}, "news": []}
	j.save()
	return j


## The saved journey, or null if there is none that can be read.
static func load_saved(d: GameData, save_path := SAVE) -> Journey:
	if not FileAccess.file_exists(save_path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	if not json.data.has_all(["seed", "day", "at", "goal", "spare", "water", "supplies", "money", "men", "strain", "tested", "news"]):
		return null
	var j := Journey.new()
	j._open(d, save_path)
	return j if j._resume(json.data) else null


## Goes on from this state, as it came out of a file. False if it makes no sense on this map.
func _resume(state: Dictionary) -> bool:
	s = state
	for key in ["seed", "day", "water", "supplies", "money", "men", "strain"]:     # JSON has no whole numbers
		s[key] = int(s[key])
	for key in ["at", "goal"]:
		s[key] = s[key].map(func(v): return int(v))
	if not can_stand(at()) or not (s["goal"].is_empty() or can_stand(goal())):
		return false
	_plan()
	return true


func _open(d: GameData, save_path: String) -> void:
	def = d.campaign_map
	path = save_path
	ground = _ground(def["map"])
	_star = AStarGrid2D.new()
	_star.region = Rect2i(0, 0, cols(), rows())
	_star.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_star.update()
	for y in rows():
		for x in cols():
			var c := Vector2i(x, y)
			if can_stand(c):
				_star.set_point_weight_scale(c, weight(c))
			else:
				_star.set_point_solid(c)


static func _ground(key: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("%s/map/%s.json" % [GameData.DATA_DIR, key]))


func _owner() -> WorldCampaign:
	return null if company == null else company.get_ref()


func money() -> int:
	return s["money"] if _owner() == null else _owner().s["money"]


func save() -> void:
	if _owner() != null:
		_owner().save()
		return
	if path == "":
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("cannot save the journey: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(s, "\t"))


# --- the ground ------------------------------------------------------------------------------

func cols() -> int:
	return int(ground["cols"])


func rows() -> int:
	return int(ground["rows_n"])


func cell_miles() -> float:
	return ground["cell_miles"]


## The letter of this square, "s" outside the map.
func letter(c: Vector2i) -> String:
	return ground["rows"][c.y][c.x] if c.x >= 0 and c.y >= 0 and c.x < cols() and c.y < rows() else "s"


func can_stand(c: Vector2i) -> bool:
	return def["ground"].has(letter(c))


func weight(c: Vector2i) -> float:
	return def["ground"][letter(c)]


func place_at(key: String) -> Vector2i:
	var p: Array = ground["places"][key]
	return Vector2i(int(p[0]), int(p[1]))


## The place on this square or right beside it, or "".
func place_near(c: Vector2i) -> String:
	for key in def["places"]:
		var d := (place_at(key) - c).abs()
		if maxi(d.x, d.y) <= 1:
			return key
	return ""


func at() -> Vector2i:
	return Vector2i(s["at"][0], s["at"][1])


func goal() -> Vector2i:
	return at() if s["goal"].is_empty() else Vector2i(s["goal"][0], s["goal"][1])


func here() -> String:
	return place_near(at())


# --- orders ----------------------------------------------------------------------------------

## False if the company cannot walk there.
func set_goal(c: Vector2i) -> bool:
	if not can_stand(c):
		return false
	var before: Array = s["goal"]
	s["goal"] = [c.x, c.y]
	_plan()
	if _route.is_empty():
		s["goal"] = before
		_plan()
		return false
	s["spare"] = 0.0
	save()
	return true


func clear_goal() -> void:
	s["goal"] = []
	s["spare"] = 0.0
	_route = []
	save()


func _plan() -> void:
	_route = []
	if not s["goal"].is_empty() and goal() != at():
		_route = _star.get_id_path(at(), goal()).slice(1)


## The squares still to walk.
func route() -> Array[Vector2i]:
	return _route.duplicate()


## Miles on the ground, whatever they are like to walk.
func route_miles() -> float:
	var sum := 0.0
	var from := at()
	for c in _route:
		sum += Vector2(from).distance_to(Vector2(c)) * cell_miles()
		from = c
	return sum


## Road miles the company covers today.
func march() -> float:
	return float(def["march"]) * (int(def["strain"]["slow_pct"]) / 100.0 if s["strain"] >= int(def["strain"]["slow_at"]) else 1.0)


func _step_cost(from: Vector2i, to: Vector2i) -> float:
	return Vector2(from).distance_to(Vector2(to)) * cell_miles() * weight(to)


## Every square the company could be on tonight: {square: road miles used}.
func reach() -> Dictionary:
	var out := {at(): 0.0}
	var open: Array[Vector2i] = [at()]
	var most := march()
	while not open.is_empty():                 # few squares, so it may look at some twice
		var c: Vector2i = open.pop_front()
		for y in range(-1, 2):
			for x in range(-1, 2):
				var n := c + Vector2i(x, y)
				if n == c or not can_stand(n) or (x != 0 and y != 0 and not (can_stand(c + Vector2i(x, 0)) and can_stand(c + Vector2i(0, y)))):
					continue
				var cost: float = out[c] + _step_cost(c, n)
				if cost <= most + 0.001 and cost < out.get(n, INF) - 0.0001:
					out[n] = cost
					open.append(n)
	return out


# --- wells and food ----------------------------------------------------------------------------

## What the player knows about the water here: good, doubtful, sweet, poor, dry or none.
func well_known(key: String) -> String:
	return s["tested"].get(key, def["places"][key]["well"])


## What a doubtful well turns out to be. Always the same in one campaign.
func _test(key: String) -> String:
	var d: Dictionary = def["doubtful"]
	var roll := SimRng.new(SimRng.mix(s["seed"]) ^ SimRng.mix(key.hash())).range_int(100)
	if roll < int(d["sweet_pct"]):
		return "sweet"
	return "poor" if roll < int(d["sweet_pct"]) + int(d["poor_pct"]) else "dry"


## Fills up at this place, if it can.
func _drink(key: String) -> void:
	var known := well_known(key)
	if known == "doubtful":
		if _careful:
			return
		known = _test(key)
		s["tested"][key] = known
		s["news"].append({"sweet": "The well at %s is good.", "poor": "The well at %s gives only a little water.", "dry": "The well at %s is dry."}[known] % name_of(key))
	match known:
		"good", "sweet":
			s["water"] = int(def["water_days"])
		"poor":
			s["water"] = maxi(s["water"], int(def["doubtful"]["poor_days"]))


func name_of(key: String) -> String:
	return def["places"][key]["name"]


func market() -> bool:
	return here() != "" and def["places"][here()].get("market", false)


## How many of these days of food the company can pay for and carry.
func can_buy(days: int) -> int:
	return maxi(0, mini(mini(days, int(def["supply_days"]) - s["supplies"]), money() / int(def["supply_price"]))) if market() else 0


func buy(days: int) -> int:
	var n := can_buy(days)
	s["supplies"] += n
	(s if _owner() == null else _owner().s)["money"] -= n * int(def["supply_price"])
	save()
	return n


# --- the day -----------------------------------------------------------------------------------

## Marches towards the goal, or rests if there is none. Returns the squares walked.
func end_day() -> Array[Vector2i]:
	s["news"] = []
	var resting := _route.is_empty()
	var walked := _walk()
	var camp := here()
	if camp != "":
		_drink(camp)
	var tonight := well_known(camp) if camp != "" else "none"
	var thirsty := false
	if not tonight in ["good", "sweet"]:       # at a good well they drink without touching their own
		thirsty = s["water"] == 0
		s["water"] = maxi(0, s["water"] - 1)
	var hungry: bool = s["supplies"] == 0
	s["supplies"] = maxi(0, s["supplies"] - 1)
	_wear(thirsty, hungry, resting)
	s["day"] += 1
	save()
	return walked


func _walk() -> Array[Vector2i]:
	var walked: Array[Vector2i] = []
	if _route.is_empty():
		s["spare"] = 0.0
		return walked
	var left: float = march() + s["spare"]
	var from := at()
	var rest := 0.0                            # with the goal nearly in sight they push on
	for i in _route.size():
		rest += _step_cost(from if i == 0 else _route[i - 1], _route[i])
	if rest <= left + float(def["push_on"]):
		left = maxf(left, rest)
	while not _route.is_empty() and _step_cost(from, _route[0]) <= left + 0.001:
		left -= _step_cost(from, _route[0])
		from = _route.pop_front()
		walked.append(from)
		var key := place_near(from)
		if key != "":
			_drink(key)
	s["at"] = [from.x, from.y]
	s["spare"] = left
	if _route.is_empty():
		s["goal"] = []
		s["spare"] = 0.0
		if here() != "":
			s["news"].push_front("The company has reached %s." % name_of(here()))
	return walked


func _wear(thirsty: bool, hungry: bool, resting: bool) -> void:
	var st: Dictionary = def["strain"]
	if thirsty:
		s["strain"] += int(st["thirst"])
		s["news"].append("There was no water today.")
	if hungry:
		s["strain"] += int(st["hunger"])
		s["news"].append("There was no food today.")
	if resting and not thirsty and not hungry:
		s["strain"] -= int(st["rest"])
	s["strain"] = clampi(s["strain"], 0, int(st["most"]))
	if (thirsty or hungry) and s["strain"] >= int(st["die_at"]) and s["men"] > int(st["keep"]):
		s["men"] -= 1
		s["news"].append("%s has died on the march." % ("A man" if _owner() == null else _owner().lose_man()))


## fit, worn (slower) or dying.
func condition() -> String:
	var st: Dictionary = def["strain"]
	if s["strain"] >= int(st["die_at"]):
		return "dying"
	return "worn" if s["strain"] >= int(st["slow_at"]) else "fit"


## The march to the goal as far as the player can know it: {days, camps: [square each
## night], dry_day, hungry_day: how many days from now it first goes without, 0 = never}.
## A well that might be dry is counted as dry.
func forecast() -> Dictionary:
	var out := {"days": 0, "camps": [], "dry_day": 0, "hungry_day": 0}
	var j := Journey.new()
	j.def = def
	j.ground = ground
	j.path = ""
	j._careful = true
	j.s = s.duplicate(true)
	j._route = _route.duplicate()
	while not j._route.is_empty() and out["days"] < FORECAST_DAYS:
		j.end_day()
		out["days"] += 1
		out["camps"].append(j.at())
		if out["dry_day"] == 0 and j.s["news"].has("There was no water today."):
			out["dry_day"] = out["days"]
		if out["hungry_day"] == 0 and j.s["news"].has("There was no food today."):
			out["hungry_day"] = out["days"]
	return out


## The shortest way between two squares, without the first.
func path_between(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	return _star.get_id_path(from, to).slice(1)


## About how many days the company needs to get there, 0 if it is there.
func days_to(key: String) -> int:
	if here() == key:
		return 0
	var sum := 0.0
	var from := at()
	for c in path_between(at(), place_at(key)):
		sum += _step_cost(from, c)
		from = c
	return maxi(1, ceili((sum - float(def["push_on"])) / march()))


## Finds out about a doubtful well without going there.
func reveal(key: String) -> void:
	s["tested"][key] = _test(key)


## The nearest place, by days on foot, where there is certain to be water: "" if none.
func nearest_water() -> String:
	var best := ""
	var least := INF
	for key in def["places"]:
		if not well_known(key) in ["good", "sweet"]:
			continue
		var sum := 0.0
		var from := at()
		for c in _star.get_id_path(at(), place_at(key)).slice(1):
			sum += _step_cost(from, c)
			from = c
		if sum < least and (sum > 0.0 or place_at(key) == at()):
			least = sum
			best = key
	return best

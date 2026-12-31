## The contracts campaign played on the campaign map. Every offer is somewhere, and open
## only until a certain day; the company marches there and fights. Wages, wounds and the
## engineer's digging are counted in days. Caravans go to and fro on their roads. Numbers:
## "work" and "caravans" in data/campaign_map.json, on top of contracts.json.
##
## Order of calls: start_world or load_world; then accept, back_out, dig_well, trade,
## ask_news and hire as the player likes, journey.set_goal and end_day to travel, and the
## battle scene as in Campaign once can_march() is true.
class_name WorldCampaign
extends Contracts

const WORLD_SAVE := "user://world.json"

## Besides what Contracts keeps, s has: map, the state of the journey; quiet {employer: the
## first day he may have something new}; seen, the latest offers; caravans [{from, to, at: [column, row],
## rest, food, told}]; digging {place, day} or {}; last_day, the day of the last battle.
## An offer also has: at, the place; until, the last day it can be done.
var journey: Journey
var work: Dictionary


static func start_world(d: GameData, seed_value: int, save_path := WORLD_SAVE) -> WorldCampaign:
	var c := WorldCampaign.new()
	c._begin(d, _world_settings(d), seed_value, "")
	c._common(d)
	c.path = save_path
	c.s["money"] = int(d.campaign_map["start"]["money"])
	c.journey = Journey.fresh(d, seed_value, "")
	c.s.merge({"renown": 0, "favor": {}, "news": [], "contract": {}, "offers": [], "board": [], "staff": {}, "wells": 0, "dug": false, "why": "",
		"map": c.journey.s, "quiet": {}, "seen": [], "caravans": [], "digging": {}, "last_day": 0})
	c.journey.company = weakref(c)
	c.journey.s["men"] = c.headcount()
	for side in c.def["sides"]:
		c.s["favor"][side] = 0
	c._set_out()
	c._fill_offers()
	c._new_board()
	c.save()
	return c


## The saved campaign, or null if there is none that can be read.
static func load_world(d: GameData, save_path := WORLD_SAVE) -> WorldCampaign:
	var c := WorldCampaign.new()
	c._common(d)
	if not c._restore(d, _world_settings(d), save_path) or not c.s.has_all(["renown", "favor", "contract", "offers", "board", "staff", "map", "quiet", "seen", "caravans", "digging", "last_day"]):
		return null
	var spare = c.s["map"].get("spare", 0.0)       # the one number that is not whole
	c.s = _whole(c.s)
	c.s["map"]["spare"] = float(spare)
	c.journey = Journey.new()
	c.journey._open(d, "")
	if not c.journey._resume(c.s["map"]):
		return null
	c.journey.company = weakref(c)
	return c


func _common(d: GameData) -> void:
	text = d.contracts_text
	work = d.campaign_map["work"]


static func _world_settings(d: GameData) -> Dictionary:
	var out := _settings(d)
	out.merge(d.campaign_map["work"]["contracts"], true)
	out["offers"] = out["offers"] + d.campaign_map["work"]["offers"]
	out["name"] = d.campaign_map["name"]
	return out


# --- days --------------------------------------------------------------------------------------

func day() -> int:
	return s["map"]["day"]


func now() -> int:
	return day()


func _healed() -> int:
	return day() + int(work["doctor_heal_days" if s["staff"].has("doctor") else "heal_days"])


## Wages are paid every few days, not by the battle.
func _wages_due() -> int:
	return 0


## The next day wages are paid.
func pay_day() -> int:
	var span := int(work["pay_day"])
	return (day() / span + 1) * span


func lineup_key() -> String:
	return "world_%d_%d" % [s["seed"], s["battle"]]


## Everyone alive who marches with the company.
func headcount() -> int:
	return s["people"].filter(func(p): return not p["dead"]).size()


func fit_count() -> int:
	return s["people"].filter(func(p): return state(p) == "fit").size()


## Thirst or hunger takes one of the men. Returns his name.
func lose_man() -> String:
	var all: Array = s["people"].filter(func(p): return not p["dead"] and p["trade"] in ["man", "scout"])
	if all.is_empty():
		return "Nobody"
	var p: Dictionary = all[_rng(0xD1E).range_int(all.size())]
	p["dead"] = true
	return p["name"]


## Marches or rests until tomorrow, and everything else on the map moves too. Returns the
## squares walked. What happened is in journey.s.news, and changes of favor in s.news.
func end_day() -> Array[Vector2i]:
	if over():
		return []
	s["news"] = []
	s["map"]["men"] = headcount()
	var walked := journey.end_day()
	var tell: Array = s["map"]["news"]
	for p in s["people"]:
		if p["back"] <= day():
			p.erase("away")
	_dig_on(tell)
	_move_caravans()
	if day() % int(work["pay_day"]) == 0:
		s["money"] -= wages()
		tell.append("Pay day: £%d in wages." % wages())
	_drop_late(tell)
	_fill_offers()
	if day() % int(work["board_days"]) == 0:
		_new_board()
	_check()
	save()
	return walked


# --- contracts ------------------------------------------------------------------------------------

func _drop_late(tell: Array) -> void:
	for o in s["offers"].filter(func(x): return x["until"] < day()):
		_hush(o["employer"])
	s["offers"] = s["offers"].filter(func(x): return x["until"] >= day())
	var c: Dictionary = s["contract"]
	if not c.is_empty() and c["until"] < day():
		_please(c["employer"], int(def["back_out_favor"]), text["reasons"]["late"] % offer_name(c))
		tell.append("The day for \"%s\" has passed." % offer_name(c))
		_hush(c["employer"])
		s["contract"] = {}


## This employer has nothing new for a day or more.
func _hush(side: String) -> void:
	s["quiet"][side] = day() + _rng(side.hash()).between(int(work["quiet"][0]), int(work["quiet"][1]))


## One offer from every employer who has none out and is on speaking terms.
func _fill_offers() -> void:
	for side in def["employers"]:
		if s["favor"].get(side, 0) <= int(def["shun_at"]) or day() < int(s["quiet"].get(side, 0)) \
				or (s["offers"] + [s["contract"]]).any(func(o): return o.get("employer", "") == side):
			continue
		var rng := _rng(0x0FFE + side.hash() % 9973)
		var o := _pick(side, s["seen"], rng)
		var at := _where(o["key"], rng)
		if at == "":
			continue
		var days := journey.days_to(at)
		o["at"] = at
		o["until"] = day() + days + rng.between(int(work["slack"][0]), int(work["slack"][1]))
		for key in ["pay_won", "pay_lost"]:
			o[key] = o[key] * int(work["pay_pct"]) / 100
		o["pay_won"] += days * int(work["pay_per_day"])
		s["offers"].append(o)
		s["seen"].append(o["key"])
		s["seen"] = s["seen"].slice(-6)


## A place this work can be at where there is none yet, near enough if possible; "" if all are taken.
func _where(key: String, rng: SimRng) -> String:
	var free: Array = work["places"][key].filter(func(k): return not (s["offers"] + [s["contract"]]).any(func(o): return o.get("at", "") == k))
	if free.is_empty():
		return ""
	var near := free.filter(func(k): return journey.days_to(k) <= int(work["far_days"]))
	if near.is_empty():
		free.sort_custom(func(a, b): return journey.days_to(a) < journey.days_to(b))
		return free[0]
	return near[rng.range_int(near.size())]


func accept(i: int, terms: String) -> bool:
	if not super(i, terms):
		return false
	s["offers"].remove_at(i)
	save()
	return true


func back_out() -> void:
	if s["contract"].is_empty():
		return
	_hush(s["contract"]["employer"])
	super()


## Is the company where the signed contract is?
func at_work() -> bool:
	return not s["contract"].is_empty() and journey.here() == s["contract"]["at"]


func can_march() -> bool:
	return super() and at_work()


## Called once a battle is booked: the contract is done with, and the others stay.
func _new_camp() -> void:
	if not s["contract"].is_empty():
		_hush(s["contract"]["employer"])
	s["contract"] = {}
	s["last_day"] = day()


## The wells help by having water in them.
func limit_for(offer: Dictionary) -> int:
	return super(offer) - s["wells"] * int(def["well"]["points"])


# --- towns ---------------------------------------------------------------------------------------

func in_town() -> bool:
	return journey.here() != "" and def_place(journey.here())["looks"] in ["port", "town"]


func def_place(key: String) -> Dictionary:
	return journey.def["places"][key]


func can_buy(what: String) -> bool:
	return in_town() and super(what)


func hire_problem(i: int) -> String:
	return super(i) if in_town() else "only in a town"


func upgrade_problem(key: String) -> String:
	var why := super(key)
	return "only in a town" if why == "" and not in_town() else why


# --- the well --------------------------------------------------------------------------------------

func well_problem() -> String:
	var at := journey.here()
	if at == "" or journey.well_known(at) in ["good", "sweet"]:
		return "no need for one here"
	if not s["digging"].is_empty():
		return "one at a time"
	return super()


## The engineer stays behind to dig, and catches up when it is done.
func dig_well() -> bool:
	if well_problem() != "":
		return false
	s["money"] -= int(def["well"]["cost"])
	var p: Dictionary = people(ENGINEER, "fit")[0]
	p["back"] = day() + int(work["dig_days"])
	p["away"] = true
	s["digging"] = {"place": journey.here(), "day": p["back"]}
	save()
	return true


func _dig_on(tell: Array) -> void:
	var d: Dictionary = s["digging"]
	if d.is_empty() or d["day"] > day():
		return
	s["map"]["tested"][d["place"]] = "sweet"
	s["digging"] = {}
	s["wells"] += 1
	s["renown"] += int(def["well"]["renown"])
	_please("villages", int(def["well"]["favor"]), text["reasons"]["well"])
	tell.append("The new well at %s has good water." % journey.name_of(d["place"]))


# --- caravans ----------------------------------------------------------------------------------------

func _set_out() -> void:
	var k: Dictionary = journey.def["caravans"]
	var rng := _rng(0xCA7A)
	for road in k["roads"]:
		var way := journey.path_between(journey.place_at(road[0]), journey.place_at(road[1]))
		var at: Vector2i = way[rng.between(way.size() / 6, way.size() / 2)]
		s["caravans"].append({"from": road[0], "to": road[1], "at": [at.x, at.y], "rest": 0, "food": int(k["food"]), "told": false})


func caravan_at(i: int) -> Vector2i:
	var at: Array = s["caravans"][i]["at"]
	return Vector2i(at[0], at[1])


func _move_caravans() -> void:
	var k: Dictionary = journey.def["caravans"]
	for i in s["caravans"].size():
		var c: Dictionary = s["caravans"][i]
		if c["rest"] > 0:
			c["rest"] -= 1
			continue
		var from := caravan_at(i)
		var left := float(k["march"])
		var way := journey.path_between(from, journey.place_at(c["to"]))
		while not way.is_empty() and journey._step_cost(from, way[0]) <= left:
			left -= journey._step_cost(from, way[0])
			from = way.pop_front()
		c["at"] = [from.x, from.y]
		if way.is_empty():
			var back: String = c["from"]
			c["from"] = c["to"]
			c["to"] = back
			c["rest"] = int(k["rest"])
			c["food"] = int(k["food"])
			c["told"] = false


## The nearest caravan close enough to talk to, or -1.
func caravan_near() -> int:
	var best := -1
	var least := float(journey.def["caravans"]["near_miles"]) / journey.cell_miles() + 0.01
	for i in s["caravans"].size():
		var d := Vector2(caravan_at(i)).distance_to(Vector2(journey.at()))
		if d <= least:
			least = d
			best = i
	return best


## How many of these days of food the caravan nearby would sell.
func can_trade(days: int) -> int:
	var i := caravan_near()
	if over() or i < 0:
		return 0
	return maxi(0, mini(mini(days, s["caravans"][i]["food"]), mini(int(journey.def["supply_days"]) - s["map"]["supplies"], s["money"] / int(journey.def["caravans"]["price"]))))


func trade(days: int) -> int:
	var n := can_trade(days)
	if n > 0:
		s["caravans"][caravan_near()]["food"] -= n
		s["map"]["supplies"] += n
		s["money"] -= n * int(journey.def["caravans"]["price"])
		save()
	return n


## What the caravan nearby knows about a well nobody was sure of; "" if nothing. Once a trip.
func ask_news() -> String:
	var i := caravan_near()
	if i < 0 or s["caravans"][i]["told"]:
		return ""
	s["caravans"][i]["told"] = true
	var line := "They have nothing new to tell."
	for key in journey.def["places"]:
		if journey.well_known(key) == "doubtful":
			journey.reveal(key)
			line = "They say the well at %s %s." % [journey.name_of(key), {"sweet": "is good", "poor": "gives a little water", "dry": "is dry"}[journey.well_known(key)]]
			break
	s["map"]["news"].append(line)
	save()
	return line

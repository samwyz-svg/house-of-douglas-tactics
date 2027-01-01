## Sets up a points battle: a generated map, the House's roster with a points
## limit, and an enemy force bought from its own points list. The result is an
## ordinary battle entry (like data/battles/tofrek.json), so BattleSim needs no
## special rules. The same options always give the same battle.
class_name Skirmish
extends RefCounted

const KEY := "skirmish"
const COMPASS := {"n": "north", "e": "east", "s": "south", "w": "west"}
const COLOURS := ["#c9452e", "#d9a22b", "#3f7fbf", "#e07b39", "#8b5a2b", "#7d4fa8", "#4f9d69", "#c75d8f", "#5bb5b0", "#a3a847", "#e8d9b0", "#777f8f", "#2f5d50", "#f0a6a0", "#5a3d7a", "#b5d36a"]


## options: {seed, limit, enemy_pct, region, site, mission}; the last three may be left out. mission: a key of
## data/missions.json, see Missions. Registers the battle as
## data.battles["skirmish"] and returns {grid, layout, battle}.
## map: what RegionMap.build gave for this seed, if the caller still has it.
static func make(data: GameData, options: Dictionary, map := {}) -> Dictionary:
	if options.get("mission", "") != "":
		return Missions.make(data, options, map)
	var seed_value := int(options.get("seed", 1))
	var region: String = options.get("region", "sudan")
	var limit := int(options.get("limit", 240))
	var made: Dictionary = map if not map.is_empty() else RegionMap.build(data, seed_value, region, options.get("site", ""))
	if made.is_empty():
		return {}
	var layout: Dictionary = made["layout"]
	var rng := SimRng.new(SimRng.mix(seed_value) ^ SimRng.mix(0xA44))
	var enemy_limit := roundi(data.enemy_share(limit * int(options.get("enemy_pct", 100)) / 100.0))
	var force := buy_force(data, region, enemy_limit, rng)
	var site: Dictionary = {}
	for s in data.skirmish["regions"][region]["sites"] + data.missions["missions"].map(func(x): return {"key": x["site"], "name": x["name"], "text": x["text"]}):
		if s["key"] == layout["site"]:
			site = s
	if data.kit_places["places"].has(layout["site"]):
		site = data.kit_places["places"][layout["site"]]
	var b := {
		"key": KEY,
		"name": "%s, map %d" % [site["name"], seed_value],
		"map": "generated",
		"options": options.duplicate(),
		"seed": seed_value,
		"budget": limit,
		"house": _house(data, limit, layout),
		"bands": _place_bands(data, force["bands"], layout, rng),
		"warband": force["name"],
		"enemy_points": force["points"],
		"deploy": {"camp": layout["camp"], "zone": "the camp"},
		"win": "The bands are broken and the House still holds its ground.",
		"lose": "The House is overrun.",
	}
	var ways: PackedStringArray = []
	for e in layout["edges"]:                       # only the sides a band really comes from
		if b["bands"].any(func(band): return band["exit"] == e):
			ways.append(COMPASS[e])
	var last := ways[-1]
	ways.remove_at(ways.size() - 1)
	b["briefing"] = "%s The enemy is in the scrub to the %s%s, with %d points against your %d." % [
		site["text"], (", ".join(ways) + " and ") if ways.size() > 0 else "", last, force["points"], limit]
	if layout.has("herd"):
		b["herd"] = {"count": 8, "at": layout["herd"], "exit": _quiet_edge(layout)}
	data.battles[KEY] = b
	return {"grid": made["grid"], "layout": layout, "battle": b}


## The bands of a battle built by hand, with as many men as the difficulty gives them.
static func hand_built(data: GameData, bands: Array) -> Array:
	for bd in bands:
		bd["count"] = maxi(1, roundi(data.enemy_share(int(bd["count"]))))
	return bands


# --- the enemy's points ----------------------------------------------------------------

## Points for a band of this many men, with or without a leader among them.
static func band_cost(data: GameData, unit: String, men: int, leader := false) -> int:
	var p: Dictionary = data.units[unit]["points"]
	var cost := int(p["cost"]) + (men - int(p["min_men"])) / int(p["step_men"]) * int(p["step_cost"])
	return cost + (int(data.units["mahdist_leader"]["points"]["cost"]) if leader else 0)


## What the enemy brings in any battle, by the same price list.
static func battle_cost(data: GameData, battle: Dictionary) -> int:
	var sum := 0
	for bd in battle["bands"]:
		sum += band_cost(data, bd["unit"], int(bd["count"]), bd.get("leader", false))
	return sum


## Spends up to limit points on one kind of warband. A list that leaves too much
## unspent (the cap on men can do that) is thrown away and rolled again.
## Returns {name, points, bands: [{unit, count, leader}]}.
static func buy_force(data: GameData, region: String, limit: int, rng: SimRng) -> Dictionary:
	var lists: Array = data.skirmish["regions"][region]["warbands"]
	var list: Dictionary = lists[rng.range_int(lists.size())]
	var best := {"points": -1}
	for i in 12:
		var f := _roll_force(data, list, limit, rng)
		if f["points"] > best["points"]:
			best = f
		if best["points"] * 100 >= limit * 97:
			break
	return best


static func _roll_force(data: GameData, list: Dictionary, limit: int, rng: SimRng) -> Dictionary:
	var weights: Dictionary = list["weights"]
	var bodies := int(data.skirmish["max_enemy_bodies"])
	var left := limit
	var bands: Array = []
	# A band at a time, as big as the dice say and the points allow.
	while bands.size() < COLOURS.size():
		var unit := _pick(data, weights, left, bodies, rng)
		if unit == "":
			break
		var p: Dictionary = data.units[unit]["points"]
		var steps := (int(p["max_men"]) - int(p["min_men"])) / int(p["step_men"])
		var men := int(p["min_men"]) + rng.range_int(steps + 1) * int(p["step_men"])
		while men > bodies or band_cost(data, unit, men) > left:
			men -= int(p["step_men"])
		bands.append({"unit": unit, "count": men, "leader": false})
		left -= band_cost(data, unit, men)
		bodies -= men
	# Change left over buys extra men, then leaders for the big spear bands.
	var grew := true
	while grew:
		grew = false
		for b in bands:
			var p: Dictionary = data.units[b["unit"]]["points"]
			if b["count"] + int(p["step_men"]) <= int(p["max_men"]) and int(p["step_cost"]) <= left and int(p["step_men"]) <= bodies:
				b["count"] += int(p["step_men"])
				left -= int(p["step_cost"])
				bodies -= int(p["step_men"])
				grew = true
	var leader := int(data.units["mahdist_leader"]["points"]["cost"])
	for b in bands:
		if data.units[b["unit"]]["kind"] == "mob" and left >= leader:
			b["leader"] = true
			left -= leader
	left += _find_commander(data, bands, left)
	return {"name": list["name"], "points": limit - left, "bands": bands}


## A big force always has a leader, to command it: if the points ran out, a band
## gives up men to pay for him. Returns the change in points left.
static func _find_commander(data: GameData, bands: Array, left: int) -> int:
	var men := 0
	for b in bands:
		if b["leader"]:
			return 0
		men += b["count"]
	if men < int(data.rule("commander_min_enemies")):
		return 0
	var leader := int(data.units["mahdist_leader"]["points"]["cost"])
	for b in bands:
		var p: Dictionary = data.units[b["unit"]]["points"]
		if data.units[b["unit"]]["kind"] == "mob" and b["count"] - int(p["step_men"]) >= int(p["min_men"]) and left + int(p["step_cost"]) >= leader:
			b["count"] -= int(p["step_men"])
			b["leader"] = true
			return int(p["step_cost"]) - leader
	return 0


static func _pick(data: GameData, weights: Dictionary, left: int, bodies: int, rng: SimRng) -> String:
	var sum := 0
	var can: Array = []
	# Cheap riflemen only while the points still left can be spent on the men still
	# allowed: past that, every band has to be worth more a head.
	var dearest := 0.0
	for unit in weights:
		var p: Dictionary = data.units[unit]["points"]
		dearest = maxf(dearest, float(p["cost"]) / int(p["min_men"]))
	for unit in weights:
		var p: Dictionary = data.units[unit]["points"]
		var each := float(p["cost"]) / int(p["min_men"])
		if each < dearest and left - int(p["cost"]) > dearest * (bodies - int(p["min_men"])):
			continue
		if int(p["cost"]) <= left and int(p["min_men"]) <= bodies:
			can.append(unit)
			sum += int(weights[unit])
	if can.is_empty():
		return ""
	var roll := rng.range_int(sum)
	for unit in can:
		roll -= int(weights[unit])
		if roll < 0:
			return unit
	return can[-1]


# --- placing both sides -------------------------------------------------------------------

static func _house(data: GameData, limit: int, layout: Dictionary) -> Array:
	var out: Array = []
	var lineup: Dictionary = data.skirmish["lineups"].get(str(limit), {"0": 1})
	var roster: Array = data.skirmish["roster"]
	# The default line-up gets the best start cells. The reserve shares what is left:
	# whoever is brought in steps to the nearest free cell.
	var order: Array = []
	for i in roster.size():
		if lineup.has(str(i)):
			order.append(i)
	for i in roster.size():
		if not lineup.has(str(i)):
			order.append(i)
	for i in roster.size():
		var h: Dictionary = roster[i].duplicate()
		var c: Vector2i = layout["homes"][order.find(i) % layout["homes"].size()]
		h["at"] = [c.x, c.y]
		if lineup.has(str(i)):
			h["men"] = int(lineup[str(i)])
		else:
			h["reserve"] = true
		out.append(h)
	return out


## Gives every band an edge, an entry point and the turn it steps out on:
## over half the force at once, most of the rest on the next turn, stragglers after.
static func _place_bands(data: GameData, force: Array, layout: Dictionary, rng: SimRng) -> Array:
	var edges: Array = layout["edges"].keys()
	var used := {}                   # "edge/turn" -> entry points already taken
	var names := {}
	var total := 0
	for b in force:
		total += band_cost(data, b["unit"], b["count"], b["leader"])
	var spent := 0
	var out: Array = []
	for i in force.size():
		var b: Dictionary = force[i]
		var turn := 1 if spent * 100 < total * 55 else (2 if spent * 100 < total * 85 else 3)
		spent += band_cost(data, b["unit"], b["count"], b["leader"])
		var edge: String = layout["main"] if i == 0 or rng.range_int(100) < 45 else edges[rng.range_int(edges.size())]
		var spots: Array = layout["spawns"][edge]
		var slot := "%s/%d" % [edge, turn]
		if not used.has(slot):
			used[slot] = []
		if used[slot].size() >= spots.size():        # that side is full this turn
			turn += 1
			slot = "%s/%d" % [edge, turn]
			used[slot] = used.get(slot, [])
		var free: Array = spots.filter(func(c): return not used[slot].has(c))
		if free.is_empty():
			free = spots
		var at: Vector2i = free[rng.range_int(mini(4, free.size()))]
		used[slot].append(at)
		var label := "%s %s" % [String(COMPASS[edge]).capitalize(), data.units[b["unit"]]["points"]["band_name"]]
		names[label] = int(names.get(label, 0)) + 1
		out.append({"unit": b["unit"], "count": b["count"], "leader": b["leader"], "name": label,
			"at": [at.x, at.y], "enter_turn": turn, "exit": edge, "color": COLOURS[i % COLOURS.size()]})
	# Two of the same from the same side: A, B, C.
	var seen := {}
	for b in out:
		var label: String = b["name"]
		if names[label] > 1:
			b["name"] = "%s %s" % [label, "ABCDEFGHIJKLMNOP"[seen.get(label, 0)]]
			seen[label] = int(seen.get(label, 0)) + 1
	return out


static func _quiet_edge(layout: Dictionary) -> String:
	for e in RegionMap.EDGES:
		if not layout["edges"].has(e):
			return e
	return "n"

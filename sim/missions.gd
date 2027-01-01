## Battles that are not about holding a camp: storming a stronghold, clearing a village,
## bringing people out and so on. Settings: data/missions.json; maps: mission_map.gd; what
## has to be done: goal.gd. Like Skirmish, the result is an ordinary battle entry.
class_name Missions
extends RefCounted


static func find(data: GameData, key: String) -> Dictionary:
	for ms in data.missions["missions"]:
		if ms["key"] == key:
			return ms
	return {}


## options as for Skirmish.make, plus mission. shells: how many the enemy's guns have, if
## not the usual number. map: as there.
static func make(data: GameData, options: Dictionary, map := {}) -> Dictionary:
	var ms := find(data, options["mission"])
	if ms.has("list"):
		return _with_list(data, ms, options, map)
	var seed_value := int(options.get("seed", 1))
	var limit := int(options.get("limit", 180))
	var made: Dictionary = map if not map.is_empty() else RegionMap.build(data, seed_value, "sudan", ms["site"])
	if made.is_empty():
		return {}
	var layout: Dictionary = made["layout"]
	var rng := SimRng.new(SimRng.mix(seed_value) ^ SimRng.mix(0x3155))
	var share := data.enemy_share(float(ms.get("enemy_x", 1.0)) * limit / int(data.missions["base_limit"]) * int(options.get("enemy_pct", 100)) / 100.0)
	var budget := limit * int(ms.get("house_pct", 100)) / 100
	var bands := _raiders(data, ms, layout, share, rng) if ms.has("sneak") else _bands(data, ms["bands"], layout, share, rng)
	var goal: Dictionary = ms["goal"].duplicate()
	goal["zones"] = layout.get("zones", [])
	goal["names"] = layout.get("names", [])
	goal["stores"] = layout.get("stores", [])
	if layout.has("exit"):
		goal["exit"] = layout["exit"]
	var b := {
		"key": Skirmish.KEY, "mission": ms["key"], "name": "%s, map %d" % [ms["name"], seed_value], "map": "generated",
		"options": options.duplicate(), "seed": seed_value, "budget": budget,
		"house": _house(data, ms, budget, limit, layout), "bands": bands, "warband": "The enemy",
		"deploy": {"camp": layout["camp"], "zone": "the blue area"},
		"goal": goal, "win": ms["win"], "lose": ms["lose"], "briefing": ms["text"], "light": ms.get("light", ""), "stages": ms.get("stages", []),
	}
	b["enemy_points"] = Skirmish.battle_cost(data, b)
	if layout.has("also"):
		b["deploy"]["also"] = layout["also"]
	if layout.has("guns"):
		b["guns"] = layout["guns"].duplicate(true)
		for gun in b["guns"]:
			if options.has("shells"):
				gun["rounds"] = int(options["shells"])
	if ms.has("people"):
		b["guests"] = []
		for i in layout["people"].size():
			var c: Vector2i = layout["people"][i]
			b["guests"].append({"unit": ms["people"], "name": "%s %d" % [data.units[ms["people"]]["name"], i + 1], "at": [c.x, c.y], "bound": ms.get("captives", false)})
	if ms.get("light", "") == "night":
		b["night"] = {"sight_m": 9, "fires": layout["fires"].duplicate(true)}
	data.battles[Skirmish.KEY] = b
	return {"grid": made["grid"], "layout": layout, "battle": b}


## About what the enemy is worth, without making the map.
static func points(data: GameData, options: Dictionary) -> int:
	var ms := find(data, options["mission"])
	var full := data.enemy_share(int(options["limit"]) * float(ms.get("enemy_x", 1.0)) * int(options.get("enemy_pct", 100)) / 100.0)
	if ms.has("list"):
		return roundi(full)
	var sum := 0
	if ms.has("sneak"):
		sum = _parties(ms, full / int(data.missions["base_limit"])) * Skirmish.band_cost(data, "mahdist_raider", int(ms["sneak"]["men"]), false)
	for w in ms.get("bands", []):
		sum += Skirmish.band_cost(data, w["unit"], _men(int(w["count"]), full / int(data.missions["base_limit"])), w.get("leader", false))
	return sum


## A points battle on this mission's own map, with something extra on the enemy's side.
static func _with_list(data: GameData, ms: Dictionary, options: Dictionary, map: Dictionary) -> Dictionary:
	var plain := options.duplicate()
	plain.erase("mission")
	plain["site"] = ms["site"]
	plain["enemy_pct"] = roundi(int(options.get("enemy_pct", 100)) * float(ms.get("enemy_x", 1.0)))
	var made := Skirmish.make(data, plain, map)
	if made.is_empty():
		return {}
	var b: Dictionary = made["battle"]
	var layout: Dictionary = made["layout"]
	b["options"] = options.duplicate()
	b["mission"] = ms["key"]
	b["win"] = ms["win"]
	b["lose"] = ms["lose"]
	b["deploy"]["zone"] = "inside the walls"
	b["guns"] = layout["guns"].duplicate(true)
	for x in ms["extra"]:
		var bd: Dictionary = x.duplicate(true)
		var edge: String = layout["main"]
		var at := _gun_spot(made["grid"], data, layout)
		bd.erase("edge")
		bd["exit"] = edge
		bd["at"] = [at.x, at.y]
		bd["color"] = "#30343a"
		_bank(made["grid"], data, at, edge)
		bd["leader"] = false
		bd["orders"]["crew"] = b["guns"].size()
		b["guns"].append({"key": "field_gun", "at": bd["at"], "band": b["bands"].size()})
		if options.has("shells"):
			b["guns"][-1]["rounds"] = int(options["shells"])
		b["bands"].append(bd)
	b["enemy_points"] = Skirmish.battle_cost(data, b)
	return made


## Just out of the scrub on the main side, with a clear view of the fort.
static func _gun_spot(grid: VoxelGrid, data: GameData, layout: Dictionary) -> Vector2i:
	var walk := WalkGrid.build(grid, data)
	var bal := Ballistics.new(grid, data)
	var c: Array = layout["camp"]
	var middle := Vector2i((c[0] + c[2]) / 2, (c[1] + c[3]) / 2)
	var far: int = int(layout["edges"][layout["main"]]) + 3
	var best := Vector2i(-1, -1)
	var most := -1
	for off in range(-20, 21, 2):
		for deep in 3:
			var d: int = far + deep
			var at: Vector2i = {"n": Vector2i(middle.x + off, d), "s": Vector2i(middle.x + off, RegionMap.SIZE - 1 - d),
				"w": Vector2i(d, middle.y + off), "e": Vector2i(RegionMap.SIZE - 1 - d, middle.y + off)}[layout["main"]]
			if not walk.walkable(at):
				continue
			var n := 0
			for gun in layout["guns"]:
				var corner := Vector2i(gun["at"][0], gun["at"][1])
				if bal.clear_line(walk.world_pos(at) + Vector3(0, 1.6, 0), walk.world_pos(corner) + Vector3(0, 1.4, 0)):
					n += 1
			if n * 100 - absi(off) > most:
				most = n * 100 - absi(off)
				best = at
	return best


## A bank of sandbags in front of the enemy's gun and at its sides.
static func _bank(grid: VoxelGrid, data: GameData, at: Vector2i, edge: String) -> void:
	var bag := int(data.material_by_key["sandbag"]["id"])
	var ahead: Vector2i = {"n": Vector2i(0, 1), "s": Vector2i(0, -1), "w": Vector2i(1, 0), "e": Vector2i(-1, 0)}[edge]
	var across := Vector2i(ahead.y, ahead.x).abs()
	for k in range(-2, 3):
		for c in [at + ahead + across * k] + ([at + across * k] if absi(k) == 2 else []):
			for z in 2:
				for x in 2:
					var top := grid.column_top(c.x * 2 + x, c.y * 2 + z)
					for y in 2:
						grid.set_mat(c.x * 2 + x, top + 1 + y, c.y * 2 + z, bag)


static func _men(n: int, share: float) -> int:
	return maxi(1 if n == 1 else 2, roundi(n * share))


static func _bands(data: GameData, wanted: Array, layout: Dictionary, share: float, rng: SimRng) -> Array:
	var out: Array = []
	var taken := {}                                                  # post -> men already standing there
	for i in wanted.size():
		var w: Dictionary = wanted[i]
		var edge: String = layout["main"]
		if w.get("edge", "main") == "side" and layout["edges"].size() > 1:
			edge = layout["edges"].keys()[1]
		var bd := {"unit": w["unit"], "count": _men(int(w["count"]), share), "name": w["name"], "leader": w.get("leader", false), "exit": edge,
			"enter_turn": int(w.get("enter_turn", 0)), "orders": w.get("orders", {}).duplicate(true), "color": Skirmish.COLOURS[i % Skirmish.COLOURS.size()]}
		if w["unit"] == "mahdist_gun_crew":
			bd["count"] = int(w["count"])
		if w.has("post"):
			var cells: Array = layout["posts"][w["post"]]
			var from := int(taken.get(w["post"], 0))
			bd["cells"] = cells.slice(from, from + bd["count"])
			taken[w["post"]] = from + bd["count"]
			var first: Vector2i = bd["cells"][0] if not bd["cells"].is_empty() else cells[0]
			bd["at"] = [first.x, first.y]
		else:
			var spots: Array = layout["spawns"][edge]
			var at: Vector2i = spots[rng.range_int(mini(4, spots.size()))]
			bd["at"] = [at.x, at.y]
		out.append(bd)
	return out


static func _parties(ms: Dictionary, share: float) -> int:
	return maxi(4, roundi(int(ms["sneak"]["parties"]) * share))


## Small parties that slip out of the scrub on every attacked side, a few each turn.
static func _raiders(data: GameData, ms: Dictionary, layout: Dictionary, share: float, rng: SimRng) -> Array:
	var sn: Dictionary = ms["sneak"]
	var out: Array = []
	var edges: Array = layout["edges"].keys()
	var parties := _parties(ms, share)
	for i in parties:
		var edge: String = edges[i % edges.size()]
		var spots: Array = layout["spawns"][edge]
		var at: Vector2i = spots[rng.range_int(spots.size())]
		out.append({"unit": "mahdist_raider", "count": int(sn["men"]), "name": "Raiders %s" % "ABCDEFGHIJKLMNOPQRSTUVWXYZ"[i % 26], "leader": false, "exit": edge,
			"at": [at.x, at.y], "enter_turn": 1 + i * int(sn["last_turn"]) / parties, "orders": {"sneak": true}, "color": Skirmish.COLOURS[i % Skirmish.COLOURS.size()]})
	return out


## The usual roster; who is picked to begin with depends on the mission.
static func _house(data: GameData, ms: Dictionary, budget: int, limit: int, layout: Dictionary) -> Array:
	var wants: Array = ms.get("wants", [])
	if wants.is_empty():
		var usual: Dictionary = data.skirmish["lineups"].get(str(limit), {"0": 1})
		for i in usual:
			wants.append([int(i), int(usual[i])])
		if ms.get("roster_first", "") != "":
			wants = [[data.skirmish["roster"].find_custom(func(h): return h["unit"] == ms["roster_first"]), 1]] + wants
	var out: Array = []
	for i in data.skirmish["roster"].size():
		var h: Dictionary = data.skirmish["roster"][i].duplicate()
		h["reserve"] = true
		out.append(h)
	var left := budget
	var used := 0
	var homes: Array = layout["homes"]
	for w in wants:
		var h: Dictionary = out[w[0]]
		var def: Dictionary = data.units[h["unit"]]
		var men := int(w[1])
		var least: int = def["members"].size()
		var each := int(def.get("extra_man", {}).get("cost", 0))
		while men > least and int(def["cost"]) + (men - least) * each > left:
			men -= 1
		if not h.has("reserve") or int(def["cost"]) + (men - least) * each > left:
			continue
		left -= int(def["cost"]) + (men - least) * each
		h.erase("reserve")
		h["men"] = men
		h["at"] = [homes[used % homes.size()].x, homes[used % homes.size()].y]
		used += 1
	for h in out:
		if not h.has("at"):
			h["at"] = [homes[used % homes.size()].x, homes[used % homes.size()].y]
			used += 1
	return out

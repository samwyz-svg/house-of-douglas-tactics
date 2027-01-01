## A campaign: the company between linked battles. Who is fit, wounded or dead,
## the money, and what the next battle looks like. Settings: data/campaign.json.
## No scene tree. The whole state is one plain dictionary, saved as JSON after
## every change made in camp and after every battle.
##
## Order of calls: start or load_saved; buy, fit, raise_stat, learn, set_job and set_alone in camp; then in the battle scene
## options, set_up (before BattleSim.create), send (as the battle starts) and
## finish (once it is decided). The night raid, where it is on offer: raid_open,
## raid_options, then finish_raid.
class_name Campaign
extends RefCounted

const SAVE := "user://campaign.json"
const LEADER := "hero_marksman"
const MEDIC := "medic"
const ENGINEER := "engineer"
const FIGHTER := "swordsman"      # can be hired, once

var data: GameData
var def: Dictionary
## {seed, battle, wins, money, surgeon, stores, broken, last, raid, people, upgrades}. battle = index of
## the next one. people: [{id, name, trade: man, scout, nco, medic, engineer, fighter or officer, unit,
## battles, xp, dead, back, job, stats, skills, spent, alone, step}]; unit is set for all but
## men and scouts; back = index of the first battle he is fit for; job = the unit he is trained
## to lead or be (a key of growth.trees); start = XP he had to spend from
## the first day; spent = XP already used; alone = he spends the rest
## himself, step = how far along his path he is. last = the report of the battle just fought.
## upgrades = weapon upgrades bought, keys of upgrades.json.
## raid = how the night raid went, see finish_raid; empty until then.
var s: Dictionary
var path := SAVE                  # "" = never written (tests and tools)
var _sent: Dictionary = {}        # unit id -> [people]


static func start(d: GameData, seed_value: int, save_path := SAVE) -> Campaign:
	var c := Campaign.new()
	c._begin(d, d.campaign, seed_value, save_path)
	c.save()
	return c


func _begin(d: GameData, settings: Dictionary, seed_value: int, save_path: String) -> void:
	data = d
	def = settings
	path = save_path
	s = {"seed": seed_value, "battle": 0, "wins": 0, "money": int(def["start"]["money"]),
		"surgeon": false, "stores": 0, "broken": false, "last": {}, "raid": {}, "people": [], "upgrades": []}
	_add(d.units[LEADER]["name"], "officer", LEADER)
	for u in d.units.values():
		if u.get("nco", false):
			_add(u["name"], "nco", u["key"])
	for i in int(def["start"]["men"]):
		_add(_new_name("man"), "man")
	for i in int(def["start"]["scouts"]):
		_add(_new_name("scout"), "scout")
	for key in [MEDIC, ENGINEER]:
		_add_only(key)


## The saved campaign, or null if there is none that can be read.
static func load_saved(d: GameData, save_path := SAVE) -> Campaign:
	var c := Campaign.new()
	return c if c._restore(d, d.campaign, save_path) else null


## Reads the save at this path. False if there is none that can be read.
func _restore(d: GameData, settings: Dictionary, save_path: String) -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var json := JSON.new()
	if json.parse(_renamed(FileAccess.get_file_as_string(save_path))) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return false
	for key in ["seed", "battle", "wins", "money", "surgeon", "stores", "broken", "last", "people"]:
		if not json.data.has(key):
			return false
	data = d
	def = settings
	path = save_path
	s = json.data
	for key in ["seed", "battle", "wins", "money", "stores"]:      # JSON has no whole numbers
		s[key] = int(s[key])
	for key in ["pay", "wages"]:
		if s["last"].has(key):
			s["last"][key] = int(s["last"][key])
	if s["last"].has("bonus"):
		for key in ["pay", "xp"]:
			s["last"]["bonus"][key] = int(s["last"]["bonus"][key])
	s["upgrades"] = s.get("upgrades", []).filter(func(k): return d.upgrades.has(k))
	s["raid"] = s.get("raid", {})                              # saves from before there were raids and XP
	for key in ["pay", "xp", "delay"]:
		if s["raid"].has(key):
			s["raid"][key] = int(s["raid"][key])
	for p in s["people"]:
		p["xp"] = p.get("xp", p["battles"] * int(def["xp_per_battle"]))
		for key in ["id", "battles", "xp", "back"]:
			p[key] = int(p[key])
	for key in [MEDIC, ENGINEER]:                                  # or a medic or an engineer
		if people(key).is_empty():
			_add_only(key)
	_add_growth()
	for p in s["people"]:
		for key in ["spent", "step", "start"]:
			p[key] = int(p[key])
		for key in p["stats"]:
			p["stats"][key] = int(p["stats"][key])
	return true


## Saves from before 30 Dec 2026 have the scouts' sergeant under his old name.
static func _renamed(text: String) -> String:
	return text.replace("nco_ozaawindib", "nco_lavalley").replace("Ozaawindib", "Lavalley")


func save() -> void:
	if path == "":
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("cannot save the campaign: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(s, "\t"))


# --- the company -------------------------------------------------------------------

func over() -> bool:
	return s["broken"] or s["battle"] >= length()


## How many battles there are; without a list, as many as the company lives through.
func length() -> int:
	return def["battles"].size() if def.has("battles") else 1 << 30


## Where the battle screen remembers the line-up for the next battle.
func lineup_key() -> String:
	return "campaign4_%d" % s["battle"]


func ending() -> String:
	return def["broken"] if s["broken"] else def["endings"][s["wins"]]


## What wounds are counted in: here, battles.
func now() -> int:
	return s["battle"]


## When someone wounded today is fit again, by the count of now(): he misses the next battle.
func _healed() -> int:
	return now() + 2


## What is paid out right after a battle.
func _wages_due() -> int:
	return wages()


## "fit", "wounded" or "dead", as things stand before the next battle.
func state(p: Dictionary) -> String:
	return "dead" if p["dead"] else ("wounded" if p["back"] > now() else "fit")


func people(trade: String, wanted_state := "") -> Array:
	return s["people"].filter(func(p): return p["trade"] == trade and (wanted_state == "" or state(p) == wanted_state))


## Paid after every battle to everyone alive.
func wages() -> int:
	var sum := 0
	for p in s["people"]:
		if not p["dead"] and p["trade"] != "officer":
			sum += int(def["wages"][p["trade"]])
	return sum


func _add(name: String, trade: String, unit := "") -> void:
	s["people"].append({"id": s["people"].size(), "name": name, "trade": trade, "unit": unit, "battles": 0, "xp": 0, "dead": false, "back": 0})
	_add_growth()


## The medic or engineer who serves now; a dead one before him no longer stands for the unit.
func _add_only(key: String) -> void:
	for p in people(key):
		p["unit"] = ""
	_add(data.units[key]["name"], key, key)


func _new_name(trade: String) -> String:
	var used: Array = s["people"].map(func(p): return p["name"])
	var free: Array = def["names"][trade].filter(func(n): return not used.has(n))
	if free.is_empty():                                  # a very unlucky company
		return "%s %d" % [def["names"][trade][0], used.size()]
	return free[SimRng.new(SimRng.mix(s["seed"]) ^ SimRng.mix(used.size() + 0x4A3E)).range_int(free.size())]


# --- getting better --------------------------------------------------------------------

## Whoever has no stats yet gets them: a new man, or a save from before every man had
## his own, whose XP is then all his to spend again.
func _add_growth() -> void:
	s.erase("teams")
	for p in s["people"]:
		if not p.has("job"):
			p["job"] = p["unit"] if p["unit"] != "" else _new_job(p["trade"])
			p["alone"] = p["trade"] in ["man", "scout"]
			p["step"] = 0
			p["spent"] = 0
			p["skills"] = []
			p.erase("stats")
	for p in s["people"]:
		if not p.has("stats"):
			p["stats"] = _new_stats(p)
		if not p.has("start"):                    # also in a save from before there was any
			p["start"] = int(data.growth["start_xp"].get(p["trade"], 0))


## New men take the specialties in turn.
func _new_job(trade: String) -> String:
	if trade != "man":
		return data.units.values().filter(func(u): return u.get("pool", "") == trade)[0]["key"] if trade == "scout" else trade
	var turns: Array = data.growth["new_men"]
	return turns[people("man").filter(func(p): return p.has("job")).size() % turns.size()]


## The first to bear a name in the game has the stats that suit him; everyone else rolls
## 3d6 for each stat, several times over, and keeps the best.
func _new_stats(p: Dictionary) -> Dictionary:
	var out := data.base_stats(p["job"])
	if data.units[p["job"]].has("stats") and not data.growth["named_roll"] and people(p["trade"]).filter(func(x): return x["job"] == p["job"])[0] == p:
		return out
	var rng := SimRng.new(SimRng.mix(s["seed"]) ^ SimRng.mix(p["id"] * 7919 + 0xD1CE))
	for stat in out:
		var best := 0
		for i in int(data.growth["dice"][p["trade"]]):
			best = maxi(best, rng.between(1, 6) + rng.between(1, 6) + rng.between(1, 6))
		out[stat] = best
	return out


## The one who serves as this unit, or {}.
func holder(unit_key: String) -> Dictionary:
	for p in s["people"]:
		if p["unit"] == unit_key:
			return p
	return {}


## What he serves as: "Machine gunner", or an NCO's own specialty.
func job_name(p: Dictionary) -> String:
	for sp in data.growth["specialties"]:
		if sp["key"] == p["job"]:
			return sp["name"]
	return data.units[p["job"]].get("specialty", p["trade"].capitalize())


## The specialties he could have.
func jobs(p: Dictionary) -> Array:
	return data.growth["specialties"].filter(func(sp): return pool_of(data.units[sp["key"]]) == p["trade"])


## He keeps the skills of his old specialty, but they only count when he goes back to it.
func set_job(p: Dictionary, job: String) -> bool:
	if not can_train(p) or p["job"] == job or not jobs(p).any(func(sp): return sp["key"] == job):
		return false
	p["job"] = job
	p["step"] = 0
	save()
	return true


## XP not yet spent, with what he started out with.
func free_xp(p: Dictionary) -> int:
	return p["start"] + p["xp"] - p["spent"]


func stat_xp() -> int:
	return int(data.growth["stat_xp"])


func skill_xp() -> int:
	return int(data.growth["skill_xp"])


func can_train(p: Dictionary) -> bool:
	return not over() and not p["dead"]


## Why this stat can't be raised now, or "".
func stat_problem(p: Dictionary, stat: String) -> String:
	if not can_train(p) or not p["stats"].has(stat):
		return "not now"
	if p["stats"][stat] >= int(data.growth["max"]):
		return "as good as it gets"
	return "" if free_xp(p) >= stat_xp() else "not enough XP"


func raise_stat(p: Dictionary, stat: String) -> bool:
	if stat_problem(p, stat) != "":
		return false
	p["stats"][stat] += 1
	p["spent"] += stat_xp()
	save()
	return true


## The rows of skills he can learn from, see growth.json.
func tree(p: Dictionary) -> Array:
	return data.growth["trees"][p["job"]]


## Those of his skills that belong to what he serves as now.
func skills_of(p: Dictionary) -> Array:
	return p["skills"].filter(func(k): return tree(p).any(func(r): return r.has(k)))


## Why this skill can't be learned now, or "".
func skill_problem(p: Dictionary, skill: String) -> String:
	var row := tree(p).find_custom(func(r): return r.has(skill))
	if row < 0 or not can_train(p):
		return "not now"
	if p["skills"].has(skill):
		return "learned"
	if row > 0 and not tree(p)[row - 1].any(func(k): return p["skills"].has(k)):
		return "needs one from the row above"
	return "" if free_xp(p) >= skill_xp() else "not enough XP"


func learn(p: Dictionary, skill: String) -> bool:
	if skill_problem(p, skill) != "":
		return false
	p["skills"].append(skill)
	p["spent"] += skill_xp()
	save()
	return true


## Is there anything his XP would buy?
func can_improve(p: Dictionary) -> bool:
	return p["stats"].keys().any(func(k): return stat_problem(p, k) == "") \
			or tree(p).any(func(r): return r.any(func(k): return skill_problem(p, k) == ""))


## Is he waiting for the player to spend his XP?
func needs_orders(p: Dictionary) -> bool:
	return not p["alone"] and can_improve(p)


## Whether he spends what XP he has left on his own as the company marches.
func set_alone(p: Dictionary, on: bool) -> void:
	p["alone"] = on
	save()


## What he would buy next on his own path: [place on the path, stat or skill], or [].
func _next_step(p: Dictionary) -> Array:
	var path: Array = data.growth["paths"][p["job"]]
	for i in path.size():
		var at: int = (p["step"] + i) % path.size()
		var why := skill_problem(p, path[at]) if data.skills.has(path[at]) else stat_problem(p, path[at])
		if why in ["", "not enough XP"]:
			return [at, path[at]]
	return []


## What he will do with his XP if left to himself: stats and skills, in order.
func plan(p: Dictionary) -> Array:
	var dream := Campaign.new()                 # the same company, on paper
	dream.data = data
	dream.def = def
	dream.path = ""
	dream.s = s
	return dream._follow_path(p.duplicate(true))


func _follow_path(p: Dictionary) -> Array:
	var out: Array = []
	while true:
		var next := _next_step(p)
		if next.is_empty() or not (learn(p, next[1]) if data.skills.has(next[1]) else raise_stat(p, next[1])):
			break
		p["step"] = next[0] + 1
		out.append(next[1])
	return out


## Everyone who trains himself does so, before a battle or a raid.
func train_the_rest() -> void:
	for p in s["people"]:
		if p["alone"]:
			_follow_path(p)
	save()


func _survives(p: Dictionary) -> bool:
	return skills_of(p).any(func(k): return data.skills[k]["effect"].get("survives", false))


# --- spending ------------------------------------------------------------------------

func can_buy(what: String) -> bool:
	if over() or s["money"] < price(what):
		return false
	match what:
		"surgeon":
			return not s["surgeon"]
		"medic", "engineer":
			return people(what).all(func(p): return p["dead"])
		"fighter":
			return holder(FIGHTER).is_empty()
		"stores":
			return s["stores"] < int(def["stores"]["max"])
	return true


func price(what: String) -> int:
	return int(def[what]["cost"] if def.has(what) else def["recruit"][what])


## what: man, scout, medic, engineer, fighter, surgeon or stores. The last two are for the next battle only.
func buy(what: String) -> bool:
	if not can_buy(what):
		return false
	s["money"] -= price(what)
	match what:
		"surgeon":
			s["surgeon"] = true
		"stores":
			s["stores"] += 1
		"medic", "engineer":
			_add_only(what)
		"fighter":
			_add(data.units[FIGHTER]["name"], "fighter", FIGHTER)
		_:
			_add(_new_name(what), what)
	save()
	return true


## Why this weapon upgrade can't be bought now, or "". "fitted" if the company has it.
func upgrade_problem(key: String) -> String:
	var up: Dictionary = data.upgrades[key]
	if s["upgrades"].has(key):
		return "fitted"
	if over():
		return "not now"
	if up.has("needs") and not s["upgrades"].has(up["needs"]):
		return "needs the %s first" % data.upgrades[up["needs"]]["name"]
	var wait: int = int(up.get("after", 0)) - s["battle"]
	if wait > 0:
		return "after the next battle" if wait == 1 else "after %d more battles" % wait
	return "" if s["money"] >= upgrade_cost(key) else "not enough money"


func upgrade_cost(key: String) -> int:
	return int(data.upgrades[key]["cost"])


## Buys a weapon upgrade: every gun of its kind has it from now on.
func fit(key: String) -> bool:
	if upgrade_problem(key) != "":
		return false
	s["money"] -= upgrade_cost(key)
	s["upgrades"].append(key)
	save()
	return true


# --- the next battle -----------------------------------------------------------------

func next_battle() -> Dictionary:
	return {} if over() else def["battles"][s["battle"]]


## Points the House may field in the next battle.
func limit() -> int:
	return int(next_battle()["limit"]) + s["stores"] * int(def["stores"]["points"])


func enemy_points() -> int:
	var b := next_battle()
	if b.has("battle"):
		return Skirmish.battle_cost(data, {"bands": _bands(data.battles[b["battle"]]["bands"], b)})
	return Missions.points(data, options()) if b.has("mission") else roundi(data.enemy_share(int(b["limit"]) * int(b["enemy_pct"]) / 100.0))


## A hand-built battle's bands, at the size this campaign wants them.
func _bands(bands: Array, spec: Dictionary) -> Array:
	var out := bands.duplicate(true)
	for bd in out:
		bd["count"] = roundi(int(bd["count"]) * float(spec.get("men_mult", 1.0)))
	return Skirmish.hand_built(data, out) if spec.has("battle") else out


## For BattleChoice.skirmish: which map to make. Empty for a hand-built battle.
func options() -> Dictionary:
	var b := next_battle()
	if b.has("battle"):
		return {}
	return {"seed": _battle_seed(), "limit": int(b["limit"]), "enemy_pct": int(b["enemy_pct"]), "site": b.get("site", ""), "mission": b.get("mission", "")}


func _battle_seed() -> int:
	return 1 + (SimRng.mix(s["seed"]) ^ SimRng.mix(s["battle"] + 0xCA3)) % 99999


## Fits the battle entry to the company, before the sim is made from it: its
## points, how many men it has, who can't come, and a line-up that is possible.
func set_up(key: String) -> void:
	train_the_rest()
	var b: Dictionary = data.battles[key]
	var spec := next_battle()
	b["name"] = spec["name"]
	b["briefing"] = spec["text"]
	b["seed"] = _battle_seed()
	b["upgrades"] = s["upgrades"].duplicate()
	b["bands"] = _bands(b["bands"], spec)
	if raid_delay() > 0:
		for bd in b["bands"]:
			if int(bd.get("enter_turn", 0)) > 1:
				bd["enter_turn"] = int(bd["enter_turn"]) + raid_delay()
		b["briefing"] += " Nobody saw the raid coming: their reserves are %d turns behind." % raid_delay()
	if _raid_counts() and s["raid"].get("done", false):
		for gun in b.get("guns", []):
			if gun["key"] == "field_gun":
				gun["rounds"] = int(def["raid"]["shells"])
		b["briefing"] += " Their ammunition went up in the raid: %d rounds are left for each gun." % int(def["raid"]["shells"])
	b["budget"] = limit()
	b["pools"] = {"man": people("man", "fit").size(), "scout": people("scout", "fit").size()}
	# Only the company's own: a fighter on the roster of the points battles stays there.
	b["house"] = b["house"].filter(func(h): return data.units[h["unit"]]["kind"] == "team" \
			or s["people"].any(func(p): return p["unit"] == h["unit"]))
	for key_of in [FIGHTER, ENGINEER]:
		if not holder(key_of).is_empty() and not b["house"].any(func(h): return h["unit"] == key_of):
			b["house"].append({"unit": key_of, "at": b["house"][0]["at"].duplicate()})      # he finds room next to the first
	for h in b["house"]:
		h["reserve"] = true
		h.erase("men")
		h.erase("out")
		h.erase("stats")
		h.erase("skills")
		var one := holder(h["unit"])
		if not one.is_empty():
			h["stats"] = one["stats"].duplicate()
			h["skills"] = skills_of(one)
		for p in s["people"]:
			if p["unit"] == h["unit"] and state(p) != "fit":
				h["out"] = state(p)
	_default_lineup(b)


## An officer, the engineer where there is a wall to blow in, then NCOs each with a team of his own kind and a machine gun, all
## at their standard size; then more rifle teams, then more men, for as long as there
## are points and men.
func _default_lineup(b: Dictionary) -> void:
	var wants: Array = [LEADER, ENGINEER] if next_battle().get("mission", "") == "stronghold" else [LEADER]
	for p in people("nco", "fit"):
		wants.append_array([p["unit"], data.units[p["unit"]]["leads"]["units"][0], "fire_team"])
	var kitty := {"points": int(b["budget"]), "pools": b["pools"].duplicate(), "room": 0}   # room: teams the NCOs so far can still take
	var in_line: Array = []
	for key in wants:
		_line_up(b, key, kitty, in_line)
	_fill_up(in_line, kitty, "standard_men")
	for i in 2:
		_line_up(b, "rifle_team", kitty, in_line)
		_fill_up(in_line, kitty, "standard_men")
	_fill_up(in_line, kitty, "max_men")


## Brings one more unit of this kind, at its smallest, if there is one and the kitty allows.
func _line_up(b: Dictionary, key: String, kitty: Dictionary, in_line: Array) -> void:
	var u: Dictionary = data.units[key]
	var pools: Dictionary = kitty["pools"]
	var i: int = b["house"].find_custom(func(h): return h["unit"] == key and h["reserve"] and not h.has("out"))
	var need := pool_need(u, u["members"].size())
	if i < 0 or int(u["cost"]) > kitty["points"] or pools[pool_of(u)] < need or (u["kind"] == "team" and kitty["room"] == 0):
		return
	if u.get("nco", false):
		# Only with a team of his own kind; except the first, who leads what there is.
		var own: Dictionary = data.units[u["leads"]["units"][0]]
		if kitty["room"] > 0 and (kitty["points"] - int(u["cost"]) < int(own["cost"]) or pools[pool_of(own)] < pool_need(own, own["members"].size())):
			return
		kitty["room"] += int(data.rule("squad_max_teams"))
	elif u["kind"] == "team":
		kitty["room"] -= 1
	b["house"][i]["reserve"] = false
	b["house"][i]["men"] = u["members"].size()
	kitty["points"] -= int(u["cost"])
	pools[pool_of(u)] -= need
	in_line.append(b["house"][i])


## Adds men to the teams in turn, up to "standard_men" or "max_men".
func _fill_up(in_line: Array, kitty: Dictionary, size: String) -> void:
	var grew := true
	while grew:
		grew = false
		for h in in_line:
			var u: Dictionary = data.units[h["unit"]]
			if u["kind"] != "team" or not u.has("extra_man"):
				continue
			var most := int(u["extra_man"][size] if size == "max_men" else u.get(size, 0))
			if h["men"] < most and int(u["extra_man"]["cost"]) <= kitty["points"] and kitty["pools"][pool_of(u)] > 0:
				h["men"] += 1
				kitty["points"] -= int(u["extra_man"]["cost"])
				kitty["pools"][pool_of(u)] -= 1
				grew = true


## Which pool a unit's men come from.
static func pool_of(unit_def: Dictionary) -> String:
	return unit_def.get("pool", "man")


## Men a unit takes from its pool. A named leader is not one of them.
static func pool_need(unit_def: Dictionary, men: int) -> int:
	return men if unit_def["kind"] == "team" else men - 1


## Says who goes with which unit, while the line-up is being chosen and again as the
## battle starts. Each team is led by the most experienced man of its specialty; the
## places behind him go to riflemen first, old hands before new ones. Returns unit id -> names.
func send(sim: BattleSim) -> Dictionary:
	_sent.clear()
	var ready := {"man": people("man", "fit"), "scout": people("scout", "fit")}
	for t in ready:
		ready[t].sort_custom(func(a, b): return a["id"] < b["id"] if a["xp"] == b["xp"] else a["xp"] > b["xp"])
	var names := {}
	var going := sim.living(BattleSim.HOUSE).filter(func(u): return sim.roster.has(u.id))      # not those who were there already
	for u in going:                                      # who leads
		var one: Array = s["people"].filter(func(p): return p["unit"] == u.key)
		_sent[u.id] = [_take(ready[pool_of(data.units[u.key])], [u.key, "rifle_team"])] if u.kind == "team" else one
	for u in going:
		var who: Array = _sent[u.id]
		while who.size() < u.members:
			who.append(_take(ready[pool_of(data.units[u.key])], ["rifle_team"]))
		names[u.id] = who.map(func(p): return p["name"])
		sim.set_crew(u, who.map(func(p): return {"name": p["name"], "stats": p["stats"].duplicate()}), skills_of(who[0]) if u.kind != "team" or who[0]["job"] == u.key else [], nerve_bonus(who))
	return names


## Takes the first man with one of these specialties, tried in order, or else anyone.
func _take(ready: Array, wanted: Array) -> Dictionary:
	for job in wanted:
		var i := ready.find_custom(func(p): return p["job"] == job)
		if i >= 0:
			return ready.pop_at(i)
	return ready.pop_front()


## Extra Nerve for men who have learned their trade together: their average.
func nerve_bonus(who: Array) -> int:
	var sum := 0
	for p in who:
		sum += p["xp"]
	return mini(int(def["nerve_max_bonus"]), roundi(float(sum) / who.size() / int(def["xp_per_nerve"])))


## Books a decided battle, once. Returns the report, also kept as s.last:
## {name, won, pay, wages, bonus: {pay, xp, names}, dead: [names], wounded: [names], again, auto}. again = the
## defeat did not count and the same battle is next. auto = the player left it to his men,
## see auto_battle.gd.
func finish(sim: BattleSim, auto := false) -> Dictionary:
	if sim.outcome == BattleSim.ONGOING or _sent.is_empty():
		return s["last"]
	var won := sim.outcome == BattleSim.WON
	var spec := next_battle()
	var report := {"name": spec["name"], "won": won, "pay": 0, "wages": 0, "bonus": {"pay": 0, "xp": 0, "names": []}, "dead": [], "wounded": [], "again": false, "auto": auto}
	if not won and def["on_defeat"] == "again":
		report["again"] = true
		s["last"] = report
		_sent.clear()
		save()
		return report
	var extra := Bonus.earned(sim) if not auto or def["auto_battle"]["bonuses"] else {"pay_pct": 0, "xp": 0, "names": []}
	var mult := float(def["surgeon"]["death_mult"]) if s["surgeon"] else 1.0
	var rng := SimRng.new(SimRng.mix(sim.seed_value) ^ SimRng.mix(0xDEAD + sim.shot_counter))
	var usual := int(def["man_death_pct_won" if won else "man_death_pct_lost"])
	var own := sim.own_fates()
	var fates := sim.nco_fates(mult) if own.is_empty() else {}
	for id in _sent:
		var who: Array = _sent[id].duplicate()
		var down: Array = []
		if fates.has(id):
			if fates[id] != "fit":
				down.append(who[0])
		else:
			# They fall from the back, as they did in the battle: the lead man is the last.
			for i in who.size() - sim.units[id].standing():
				down.append(who.pop_back())
		for p in _sent[id]:
			p["battles"] += 1
			p["xp"] += int(def["xp_per_battle"]) + extra["xp"]
		if own.has(id):
			_book_fate(_sent[id][0], own[id], report)
			continue
		for i in down.size():
			var p: Dictionary = down[i]
			var fell: Array = sim.units[id].fell
			var part: String = fell[i] if i < fell.size() else "body"
			var dies: bool = fates.get(id, "") == "dead" if p["trade"] == "nco" else rng.range_int(100) < int(sim.death_pct(part, i < sim.units[id].saved, usual) * mult)
			if p["trade"] == "officer" or _survives(p):  # the first is the player's own man
				dies = false
			if dies:
				p["dead"] = true
				report["dead"].append(p["name"])
			else:
				p["back"] = _healed()
				report["wounded"].append(_maim(p, sim.lasting_injury(part, rng)))
		if not sim.real.is_empty():                      # nobody walks off a bullet
			for part in ["leg", "arm"]:
				for i in sim.units[id].hurt_legs if part == "leg" else sim.units[id].hurt_arms:
					var p: Dictionary = {} if who.is_empty() else who.pop_back()
					if not p.is_empty() and p["back"] <= now():
						p["back"] = _healed()
						report["wounded"].append(_maim(p, sim.walking_injury(part, rng)))
	report["bonus"] = {"pay": int(spec["pay_won"]) * extra["pay_pct"] / 100, "xp": extra["xp"], "names": extra["names"]}
	report["pay"] = int(spec["pay_won" if won else "pay_lost"]) + report["bonus"]["pay"]
	report["wages"] = _wages_due()
	s["money"] += report["pay"] - report["wages"]
	s["wins"] += 1 if won else 0
	s["battle"] = length() if not won and def["on_defeat"] == "end" else s["battle"] + 1
	s["surgeon"] = false
	s["stores"] = 0
	s["last"] = report
	s["broken"] = s["battle"] < length() and people("nco", "fit").is_empty()
	_sent.clear()
	save()
	return report


# --- a single squad, man by man: the old mine -----------------------------------------------

## Is the next battle one for six single men? See mine_sim.gd.
func in_mine() -> bool:
	return next_battle().get("mission", "") == MineSim.KEY


## What goes up against what, in words, before a battle.
func sides_text() -> String:
	return data.mine["offer"] if in_mine() else "You may field %d points. The enemy has about %d." % [limit(), enemy_points()]


## Who could take this place in the squad: an NCO leads, and anyone else may have the rest.
func mine_choices(place: int) -> Array:
	var out: Array = []
	for trade in ["nco"] if place == 0 else [ENGINEER, MEDIC, "fighter", "man", "scout"]:
		var ready := people(trade, "fit")
		ready.sort_custom(func(a, b): return a["id"] < b["id"] if a["xp"] == b["xp"] else a["xp"] > b["xp"])
		out.append_array(ready)
	return out


## The usual squad: an NCO, the engineer, the medic and the most experienced of the rest.
## Smaller if there are not enough fit, and empty without an NCO.
func mine_party() -> Array:
	var ncos := mine_choices(0)
	if ncos.is_empty():
		return []
	var rest := mine_choices(1).filter(func(p): return p["trade"] != "fighter")
	return ncos.slice(0, 1) + rest.slice(0, 2 + int(data.mine["party"]["others"]))


## For MineSim.prepare. party: people, the NCO first; or [] for the usual ones.
func mine_options(party := []) -> Dictionary:
	train_the_rest()
	var units: Dictionary = data.mine["party"]["job_units"]
	var who := (mine_party() if party.is_empty() else party).map(func(p):
		return {"name": p["name"], "unit": p["unit"] if p["unit"] != "" else units.get(p["job"], "pit_rifleman"), "id": p["id"], "stats": p["stats"].duplicate(), "skills": skills_of(p)})
	return {"map": _battle_seed(), "party": who, "upgrades": s["upgrades"].duplicate(), "name": next_battle()["name"], "text": next_battle()["text"]}


## Says who is who, as send does for a battle. party: as mine_options gave it.
func send_down(sim: MineSim, party: Array) -> void:
	_sent.clear()
	for i in party.size():
		_sent[sim.roster[i]] = [s["people"][party[i]["id"]]]


## Whom the mission itself has judged. A lasting injury takes points off a stat for good.
func _book_fate(p: Dictionary, fate: Dictionary, report: Dictionary) -> void:
	match fate["state"]:
		"fit":
			return
		"dead":
			if not _survives(p):
				p["dead"] = true
				report["dead"].append(p["name"])
				return
	p["back"] = _healed()
	report["wounded"].append(_maim(p, fate["injury"]))


## Gives him this injury for good, if it is one. Returns how the report names him.
func _maim(p: Dictionary, hurt: Dictionary) -> String:
	if hurt.is_empty():
		return p["name"]
	p["stats"][hurt["stat"]] = maxi(3, p["stats"][hurt["stat"]] - int(hurt["by"]))
	p["injuries"] = p.get("injuries", []) + [hurt["name"]]
	return "%s (%s for good: %s -%d)" % [p["name"], hurt["name"], data.stat(hurt["stat"])["name"], int(hurt["by"])]


# --- the night raid --------------------------------------------------------------------

## Is the raid on offer now, and are there enough men for it?
func raid_open() -> bool:
	return def.has("raid") and not over() and s["battle"] == int(def["raid"]["before"]) and s["raid"].is_empty() \
			and raid_party(int(data.stealth["party"]["min"])).size() >= int(data.stealth["party"]["min"])


## Who goes: the Scouts' NCO or else another, then the scouts, then the men who
## are stealthiest. Empty without a fit NCO; may be fewer than asked for.
func raid_party(size: int) -> Array:
	var ncos := people("nco", "fit")
	if ncos.is_empty():
		return []
	var scouts: Array = ncos.filter(func(p): return data.units[p["unit"]]["leads"]["units"].has("scout_pair"))
	var out: Array = [ncos[0] if scouts.is_empty() else scouts[0]]
	for trade in ["scout", "man"]:
		var ready := people(trade, "fit")
		ready.sort_custom(func(a, b): return a["id"] < b["id"] if a["stats"]["stealth"] == b["stats"]["stealth"] else a["stats"]["stealth"] > b["stats"]["stealth"])
		out.append_array(ready)
	return out.slice(0, size)


## For StealthSim.prepare.
func raid_options(size: int) -> Dictionary:
	train_the_rest()
	var maps: Array = data.stealth["maps"]
	var party := raid_party(size).map(func(p):
		return {"name": p["name"], "unit": p["unit"] if p["unit"] != "" else "raider", "id": p["id"], "stats": p["stats"].duplicate(), "skills": skills_of(p)})
	return {"map": int(maps[SimRng.new(SimRng.mix(s["seed"]) ^ SimRng.mix(0x2A1D)).range_int(maps.size())]), "party": party, "upgrades": s["upgrades"].duplicate()}


## Turns the enemy's later bands are held up in the next battle.
func raid_delay() -> int:
	return s["raid"].get("delay", 0) if _raid_counts() else 0


func _raid_counts() -> bool:
	return def.has("raid") and s["battle"] == int(def["raid"]["before"])


## Books a raid that is over, once. party: as raid_options gave it. Returns the
## report, also kept as s.raid: {done, quiet, bonuses, xp, pay, delay, dead: [names],
## wounded: [names]}. Men who went down miss the battle the raid was for.
func finish_raid(sim: StealthSim, party: Array) -> Dictionary:
	if sim.outcome == BattleSim.ONGOING or not s["raid"].is_empty():
		return s["raid"]
	var report := sim.results()
	report["pay"] = int(def["raid"]["pay"]) if report["done"] else 0
	report["delay"] = int(def["raid"]["delay_turns"]) if report["quiet"] else 0
	report["dead"] = []
	report["wounded"] = []
	var rng := SimRng.new(SimRng.mix(sim.seed_value) ^ SimRng.mix(0xDEAD + sim.shot_counter))
	var how := "won" if report["done"] else "lost"
	for i in party.size():
		if sim.units[sim.roster[i]].alive:
			continue
		var p: Dictionary = s["people"][party[i]["id"]]
		var pct := int(data.rule("nco_death_pct_" + how)) if p["trade"] == "nco" else int(def["man_death_pct_" + how])
		var part: String = sim.units[sim.roster[i]].felled_by
		if rng.range_int(100) < sim.death_pct(part, false, pct) and not _survives(p):
			p["dead"] = true
			report["dead"].append(p["name"])
		else:
			p["back"] = s["battle"] + 1
			report["wounded"].append(_maim(p, sim.lasting_injury(part, rng)))
	for p in s["people"]:
		if not p["dead"]:
			p["xp"] += report["xp"]
	s["money"] += report["pay"]
	s["raid"] = report
	s["broken"] = people("nco", "fit").is_empty()
	save()
	return report

## A campaign: the company between linked battles. Who is fit, wounded or dead,
## the money, and what the next battle looks like. Settings: data/campaign.json.
## No scene tree. The whole state is one plain dictionary, saved as JSON after
## every change made in camp and after every battle.
##
## Order of calls: start or load_saved; buy, raise_stat and learn in camp; then in the battle scene
## options, set_up (before BattleSim.create), send (as the battle starts) and
## finish (once it is decided). The night raid, where it is on offer: raid_open,
## raid_options, then finish_raid.
class_name Campaign
extends RefCounted

const SAVE := "user://campaign.json"
const LEADER := "hero_marksman"
const MEDIC := "medic"

var data: GameData
var def: Dictionary
## {seed, battle, wins, money, surgeon, stores, broken, last, raid, people, teams}. battle = index of
## the next one. people: [{id, name, trade: man, scout, nco, medic or officer, unit, battles, xp,
## dead, back}]; unit is set for NCOs, the medic and the Officer; back = index of the first
## battle he is fit for. last = the report of the battle just fought, see finish.
## An NCO also has {spent, stats, skills}, as does each entry of teams: [{unit, name, xp, spent,
## stats, skills}], one for each kind of team. spent = XP already used in camp.
## raid = how the night raid went, see finish_raid; empty until then.
var s: Dictionary
var path := SAVE                  # "" = never written (tests and tools)
var _sent: Dictionary = {}        # unit id -> [people]


static func start(d: GameData, seed_value: int, save_path := SAVE) -> Campaign:
	var c := Campaign.new()
	c.data = d
	c.def = d.campaign
	c.path = save_path
	c.s = {"seed": seed_value, "battle": 0, "wins": 0, "money": int(c.def["start"]["money"]),
		"surgeon": false, "stores": 0, "broken": false, "last": {}, "raid": {}, "people": [], "teams": []}
	c._add(d.units[LEADER]["name"], "officer", LEADER)
	for u in d.units.values():
		if u.get("nco", false):
			c._add(u["name"], "nco", u["key"])
	for i in int(c.def["start"]["men"]):
		c._add(c._new_name("man"), "man")
	for i in int(c.def["start"]["scouts"]):
		c._add(c._new_name("scout"), "scout")
	c._add_medic()
	c._add_growth()
	c.save()
	return c


## The saved campaign, or null if there is none that can be read.
static func load_saved(d: GameData, save_path := SAVE) -> Campaign:
	if not FileAccess.file_exists(save_path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	for key in ["seed", "battle", "wins", "money", "surgeon", "stores", "broken", "last", "people"]:
		if not json.data.has(key):
			return null
	var c := Campaign.new()
	c.data = d
	c.def = d.campaign
	c.path = save_path
	c.s = json.data
	for key in ["seed", "battle", "wins", "money", "stores"]:      # JSON has no whole numbers
		c.s[key] = int(c.s[key])
	for key in ["pay", "wages"]:
		if c.s["last"].has(key):
			c.s["last"][key] = int(c.s["last"][key])
	c.s["raid"] = c.s.get("raid", {})                              # saves from before there were raids and XP
	for key in ["pay", "xp", "delay"]:
		if c.s["raid"].has(key):
			c.s["raid"][key] = int(c.s["raid"][key])
	for p in c.s["people"]:
		p["xp"] = p.get("xp", p["battles"] * int(c.def["xp_per_battle"]))
		for key in ["id", "battles", "xp", "back"]:
			p[key] = int(p[key])
	if c.people("medic").is_empty():                               # or a medic
		c._add_medic()
	c._add_growth()
	for t in c.trainees():
		for key in ["xp", "spent"]:
			t[key] = int(t[key])
		for key in t["stats"]:
			t["stats"][key] = int(t["stats"][key])
	return c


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
	return s["broken"] or s["battle"] >= def["battles"].size()


func ending() -> String:
	return def["broken"] if s["broken"] else def["endings"][s["wins"]]


## "fit", "wounded" or "dead", as things stand before the next battle.
func state(p: Dictionary) -> String:
	return "dead" if p["dead"] else ("wounded" if p["back"] > s["battle"] else "fit")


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


## The one who serves now; a dead one before him no longer stands for the unit.
func _add_medic() -> void:
	for p in people("medic"):
		p["unit"] = ""
	_add(data.units[MEDIC]["name"], "medic", MEDIC)


func _new_name(trade: String) -> String:
	var used: Array = s["people"].map(func(p): return p["name"])
	var free: Array = def["names"][trade].filter(func(n): return not used.has(n))
	if free.is_empty():                                  # a very unlucky company
		return "%s %d" % [def["names"][trade][0], used.size()]
	return free[SimRng.new(SimRng.mix(s["seed"]) ^ SimRng.mix(used.size() + 0x4A3E)).range_int(free.size())]


# --- getting better --------------------------------------------------------------------

## Everyone who can be trained: the NCOs, dead ones too, then each kind of team.
func trainees() -> Array:
	return people("nco") + s["teams"]


## Whoever has no ratings yet gets them: a new company, or a save from before there were any.
func _add_growth() -> void:
	if not s.has("teams"):
		s["teams"] = []
	for u in data.units.values():
		if u["kind"] == "team" and data.growth["trees"].has(u["key"]) and trainee(u["key"]).is_empty():
			s["teams"].append({"unit": u["key"], "name": u["name"], "xp": 0})
	for t in trainees():
		if not t.has("stats"):
			t.merge({"spent": 0, "stats": data.base_stats(t["unit"]), "skills": []})


## The trainee who is this unit, or {}.
func trainee(unit_key: String) -> Dictionary:
	for t in trainees():
		if t["unit"] == unit_key:
			return t
	return {}


## XP not yet spent.
func free_xp(t: Dictionary) -> int:
	return t["xp"] - t["spent"]


func stat_xp() -> int:
	return int(data.growth["stat_xp"])


func skill_xp() -> int:
	return int(data.growth["skill_xp"])


func can_train(t: Dictionary) -> bool:
	return not over() and not t.get("dead", false)


## Why this stat can't be raised now, or "".
func stat_problem(t: Dictionary, stat: String) -> String:
	if not can_train(t) or not t["stats"].has(stat):
		return "not now"
	if t["stats"][stat] >= int(data.growth["max"]):
		return "as good as it gets"
	return "" if free_xp(t) >= stat_xp() else "not enough XP"


func raise_stat(t: Dictionary, stat: String) -> bool:
	if stat_problem(t, stat) != "":
		return false
	t["stats"][stat] += 1
	t["spent"] += stat_xp()
	save()
	return true


## The rows of skills a trainee can learn from, see growth.json.
func tree(t: Dictionary) -> Array:
	return data.growth["trees"][t["unit"]]


## Why this skill can't be learned now, or "".
func skill_problem(t: Dictionary, skill: String) -> String:
	var row := tree(t).find_custom(func(r): return r.has(skill))
	if row < 0 or not can_train(t):
		return "not now"
	if t["skills"].has(skill):
		return "learned"
	if row > 0 and not tree(t)[row - 1].any(func(k): return t["skills"].has(k)):
		return "needs one from the row above"
	return "" if free_xp(t) >= skill_xp() else "not enough XP"


func learn(t: Dictionary, skill: String) -> bool:
	if skill_problem(t, skill) != "":
		return false
	t["skills"].append(skill)
	t["spent"] += skill_xp()
	save()
	return true


## Is there anything this trainee's XP would buy?
func can_improve(t: Dictionary) -> bool:
	return t["stats"].keys().any(func(k): return stat_problem(t, k) == "") \
			or tree(t).any(func(r): return r.any(func(k): return skill_problem(t, k) == ""))


func _survives(p: Dictionary) -> bool:
	return p.get("skills", []).any(func(k): return data.skills[k]["effect"].get("survives", false))


# --- spending ------------------------------------------------------------------------

func can_buy(what: String) -> bool:
	if over() or s["money"] < price(what):
		return false
	match what:
		"surgeon":
			return not s["surgeon"]
		"medic":
			return people("medic").all(func(p): return p["dead"])
		"stores":
			return s["stores"] < int(def["stores"]["max"])
	return true


func price(what: String) -> int:
	return int(def[what]["cost"] if def.has(what) else def["recruit"][what])


## what: man, scout, medic, surgeon or stores. The last two are for the next battle only.
func buy(what: String) -> bool:
	if not can_buy(what):
		return false
	s["money"] -= price(what)
	match what:
		"surgeon":
			s["surgeon"] = true
		"stores":
			s["stores"] += 1
		"medic":
			_add_medic()
		_:
			_add(_new_name(what), what)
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
	return roundi(int(b["limit"]) * int(b["enemy_pct"]) / 100.0)


## A hand-built battle's bands, at the size this campaign wants them.
func _bands(bands: Array, spec: Dictionary) -> Array:
	var out := bands.duplicate(true)
	for bd in out:
		bd["count"] = roundi(int(bd["count"]) * float(spec.get("men_mult", 1.0)))
	return out


## For BattleChoice.skirmish: which map to make. Empty for a hand-built battle.
func options() -> Dictionary:
	var b := next_battle()
	if b.has("battle"):
		return {}
	return {"seed": _battle_seed(), "limit": int(b["limit"]), "enemy_pct": int(b["enemy_pct"]), "site": b["site"]}


func _battle_seed() -> int:
	return 1 + (SimRng.mix(s["seed"]) ^ SimRng.mix(s["battle"] + 0xCA3)) % 99999


## Fits the battle entry to the company, before the sim is made from it: its
## points, how many men it has, who can't come, and a line-up that is possible.
func set_up(key: String) -> void:
	var b: Dictionary = data.battles[key]
	var spec := next_battle()
	b["name"] = spec["name"]
	b["briefing"] = spec["text"]
	b["seed"] = _battle_seed()
	b["bands"] = _bands(b["bands"], spec)
	if raid_delay() > 0:
		for bd in b["bands"]:
			if int(bd.get("enter_turn", 0)) > 1:
				bd["enter_turn"] = int(bd["enter_turn"]) + raid_delay()
		b["briefing"] += " Their ammunition is gone and nobody saw it coming: the reserves are %d turns behind." % raid_delay()
	b["budget"] = limit()
	b["pools"] = {"man": people("man", "fit").size(), "scout": people("scout", "fit").size()}
	# Only the company's own: a fighter on the roster of the points battles stays there.
	b["house"] = b["house"].filter(func(h): return data.units[h["unit"]]["kind"] == "team" \
			or s["people"].any(func(p): return p["unit"] == h["unit"]))
	for h in b["house"]:
		h["reserve"] = true
		h.erase("men")
		h.erase("out")
		var t := trainee(h["unit"])
		if not t.is_empty():
			h["stats"] = t["stats"].duplicate()
			h["skills"] = t["skills"].duplicate()
		for p in s["people"]:
			if p["unit"] == h["unit"] and state(p) != "fit":
				h["out"] = state(p)
	_default_lineup(b)


## An officer, then NCOs each with a team of his own kind and a machine gun, then
## more men for as long as there are points and men.
func _default_lineup(b: Dictionary) -> void:
	var left: int = b["budget"]
	var pools: Dictionary = b["pools"].duplicate()
	var room := 0                                        # teams the NCOs so far can still take
	var wants: Array = [LEADER]
	for p in people("nco", "fit"):
		wants.append_array([p["unit"], data.units[p["unit"]]["leads"]["units"][0], "fire_team"])
	var in_line: Array = []
	for key in wants:
		var u: Dictionary = data.units[key]
		var i: int = b["house"].find_custom(func(h): return h["unit"] == key and h["reserve"] and not h.has("out"))
		var need := pool_need(u, u["members"].size())
		if i < 0 or int(u["cost"]) > left or pools[pool_of(u)] < need or (u["kind"] == "team" and room == 0):
			continue
		if u.get("nco", false):
			# Only with a team of his own kind; except the first, who leads what there is.
			var own: Dictionary = data.units[u["leads"]["units"][0]]
			if room > 0 and (left - int(u["cost"]) < int(own["cost"]) or pools[pool_of(own)] < pool_need(own, own["members"].size())):
				continue
			room += int(data.rule("squad_max_teams"))
		elif u["kind"] == "team":
			room -= 1
		b["house"][i]["reserve"] = false
		b["house"][i]["men"] = u["members"].size()
		left -= int(u["cost"])
		pools[pool_of(u)] -= need
		in_line.append(b["house"][i])
	var grew := true
	while grew:
		grew = false
		for h in in_line:
			var u: Dictionary = data.units[h["unit"]]
			if u["kind"] != "team" or not u.has("extra_man") or h["men"] >= int(u["extra_man"]["max_men"]):
				continue
			if int(u["extra_man"]["cost"]) <= left and pools[pool_of(u)] > 0:
				h["men"] += 1
				left -= int(u["extra_man"]["cost"])
				pools[pool_of(u)] -= 1
				grew = true


## Which pool a unit's men come from.
static func pool_of(unit_def: Dictionary) -> String:
	return unit_def.get("pool", "man")


## Men a unit takes from its pool. A named leader is not one of them.
static func pool_need(unit_def: Dictionary, men: int) -> int:
	return men if unit_def["kind"] == "team" else men - 1


## Says who goes with which unit, as the battle starts. Old hands go first and
## stay together; they steady their team. Returns unit id -> names.
func send(sim: BattleSim) -> Dictionary:
	_sent.clear()
	var ready := {"man": people("man", "fit"), "scout": people("scout", "fit")}
	for t in ready:
		ready[t].sort_custom(func(a, b): return a["id"] < b["id"] if a["battles"] == b["battles"] else a["battles"] > b["battles"])
	var names := {}
	for u in sim.living(BattleSim.HOUSE):
		var ud: Dictionary = data.units[u.key]
		var who: Array = s["people"].filter(func(p): return p["unit"] == u.key)
		for i in pool_need(ud, u.members):
			who.append(ready[pool_of(ud)].pop_front())
		_sent[u.id] = who
		names[u.id] = who.map(func(p): return p["name"])
		var bonus := nerve_bonus(who)
		u.nerve_max += bonus
		u.nerve += bonus
	return names


## Extra Nerve for men who have learned their trade together: their average.
func nerve_bonus(who: Array) -> int:
	var sum := 0
	for p in who:
		sum += p["xp"]
	return mini(int(def["nerve_max_bonus"]), roundi(float(sum) / who.size() / int(def["xp_per_nerve"])))


## Books a decided battle, once. Returns the report, also kept as s.last:
## {name, won, pay, wages, dead: [names], wounded: [names], again}. again = the
## defeat did not count and the same battle is next.
func finish(sim: BattleSim) -> Dictionary:
	if sim.outcome == BattleSim.ONGOING or _sent.is_empty():
		return s["last"]
	var won := sim.outcome == BattleSim.WON
	var spec := next_battle()
	var report := {"name": spec["name"], "won": won, "pay": 0, "wages": 0, "dead": [], "wounded": [], "again": false}
	if not won and def["on_defeat"] == "again":
		report["again"] = true
		s["last"] = report
		_sent.clear()
		save()
		return report
	var mult := float(def["surgeon"]["death_mult"]) if s["surgeon"] else 1.0
	var rng := SimRng.new(SimRng.mix(sim.seed_value) ^ SimRng.mix(0xDEAD + sim.shot_counter))
	var pct := int(def["man_death_pct_won" if won else "man_death_pct_lost"] * mult)
	var fates := sim.nco_fates(mult)
	var fought := {}                                     # the kinds of team that were there
	for id in _sent:
		var who: Array = _sent[id].duplicate()
		fought[sim.units[id].key] = true
		var down: Array = []
		if fates.has(id):
			if fates[id] != "fit":
				down.append(who[0])
		else:
			# The gunner or officer is the last of his team to fall.
			for i in who.size() - sim.units[id].standing():
				down.append(who.pop_at(-1 if who.size() == 1 else 1 + rng.range_int(who.size() - 1)))
		for p in _sent[id]:
			p["battles"] += 1
			p["xp"] += int(def["xp_per_battle"])
		for i in down.size():
			var p: Dictionary = down[i]
			var dies: bool = fates.get(id, "") == "dead" if p["trade"] == "nco" else rng.range_int(100) < pct
			if i < sim.units[id].saved:
				dies = false                             # the medic got to him
			if p["trade"] == "officer":
				dies = false                             # the player's own man
			if dies:
				p["dead"] = true
				report["dead"].append(p["name"])
			else:
				p["back"] = s["battle"] + 2
				report["wounded"].append(p["name"])
	for t in s["teams"]:
		if fought.has(t["unit"]):
			t["xp"] += int(def["xp_per_battle"])
	report["pay"] = int(spec["pay_won" if won else "pay_lost"])
	report["wages"] = wages()
	s["money"] += report["pay"] - report["wages"]
	s["wins"] += 1 if won else 0
	s["battle"] = def["battles"].size() if not won and def["on_defeat"] == "end" else s["battle"] + 1
	s["surgeon"] = false
	s["stores"] = 0
	s["last"] = report
	s["broken"] = s["battle"] < def["battles"].size() and people("nco", "fit").is_empty()
	_sent.clear()
	save()
	return report


# --- the night raid --------------------------------------------------------------------

## Is the raid on offer now, and are there enough men for it?
func raid_open() -> bool:
	return def.has("raid") and not over() and s["battle"] == int(def["raid"]["before"]) and s["raid"].is_empty() \
			and raid_party(int(data.stealth["party"]["min"])).size() >= int(data.stealth["party"]["min"])


## Who goes: the Scouts' NCO or else another, then the scouts, then the men who
## have seen most. Empty without a fit NCO; may be fewer than asked for.
func raid_party(size: int) -> Array:
	var ncos := people("nco", "fit")
	if ncos.is_empty():
		return []
	var scouts: Array = ncos.filter(func(p): return data.units[p["unit"]]["leads"]["units"].has("scout_pair"))
	var out: Array = [ncos[0] if scouts.is_empty() else scouts[0]]
	for trade in ["scout", "man"]:
		var ready := people(trade, "fit")
		ready.sort_custom(func(a, b): return a["id"] < b["id"] if a["xp"] == b["xp"] else a["xp"] > b["xp"])
		out.append_array(ready)
	return out.slice(0, size)


## For StealthSim.prepare.
func raid_options(size: int) -> Dictionary:
	var maps: Array = data.stealth["maps"]
	var party := raid_party(size).map(func(p):
		var out := {"name": p["name"], "unit": p["unit"] if p["unit"] != "" else "raider", "id": p["id"]}
		if p.has("stats"):
			out.merge({"stats": p["stats"].duplicate(), "skills": p["skills"].duplicate()})
		return out)
	return {"map": int(maps[SimRng.new(SimRng.mix(s["seed"]) ^ SimRng.mix(0x2A1D)).range_int(maps.size())]), "party": party}


## Turns the enemy's later bands are held up in the next battle.
func raid_delay() -> int:
	return s["raid"].get("delay", 0) if def.has("raid") and s["battle"] == int(def["raid"]["before"]) else 0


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
		if rng.range_int(100) < pct and not _survives(p):
			p["dead"] = true
			report["dead"].append(p["name"])
		else:
			p["back"] = s["battle"] + 1
			report["wounded"].append(p["name"])
	for p in s["people"]:
		if not p["dead"]:
			p["xp"] += report["xp"]
	for t in s["teams"]:
		t["xp"] += report["xp"]
	s["money"] += report["pay"]
	s["raid"] = report
	s["broken"] = people("nco", "fit").is_empty()
	save()
	return report

## The contracts campaign: no fixed list of battles. In camp the player picks a
## contract from one of several employers, bargains over it, hires people off a board,
## or sinks a well for a village. Everything done moves each side's favor. Numbers:
## data/contracts.json; every word: data/contracts_text.json. The company itself, the
## battles and what they cost are those of Campaign.
##
## Order of calls: fresh or load_contracts; in camp accept, back_out, wait, hire and
## dig_well besides those of Campaign; the battle scene as in Campaign.
class_name Contracts
extends Campaign

const CONTRACTS_SAVE := "user://contracts.json"
const FACES := ["house_head_01", "house_head_03", "house_head_04", "house_head_05", "house_head_06", "house_head_09"]
const ONE_OF := ["medic", "engineer", "fighter", "doctor", "armorer"]      # the company has room for one

var text: Dictionary
## Besides what Campaign keeps, s has: renown; favor {side: points}; news [{side, by, why}], the
## latest changes of favor; contract, the one signed for ({} = none yet); offers and board, what
## is to be had in this camp; staff {doctor or armorer: name}; wells; dug, whether one was sunk
## in this camp; why, how it ended.
## An offer: an entry of contracts.json, with terms once it is signed.
## Someone on the board: {trade, job, name, stats, price, local, face}.


static func fresh(d: GameData, seed_value: int, save_path := CONTRACTS_SAVE) -> Contracts:
	var c := Contracts.new()
	c.text = d.contracts_text
	c._begin(d, _settings(d), seed_value, save_path)
	c.s.merge({"renown": 0, "favor": {}, "news": [], "contract": {}, "offers": [], "board": [], "staff": {}, "wells": 0, "dug": false, "why": ""})
	for side in c.def["sides"]:
		c.s["favor"][side] = 0
	c._new_camp()
	c.save()
	return c


## The saved campaign, or null if there is none that can be read.
static func load_contracts(d: GameData, save_path := CONTRACTS_SAVE) -> Contracts:
	var c := Contracts.new()
	c.text = d.contracts_text
	if not c._restore(d, _settings(d), save_path) or not c.s.has_all(["renown", "favor", "news", "contract", "offers", "board", "staff", "wells", "dug", "why"]):
		return null
	c.s = _whole(c.s)
	return c


## campaign.json with this campaign's own numbers in place of its battles.
static func _settings(d: GameData) -> Dictionary:
	var out := d.campaign.duplicate(true)
	for key in ["battles", "raid", "endings", "broken"]:
		out.erase(key)
	out.merge(d.contracts, true)
	out["name"] = d.contracts_text["name"]
	return out


## JSON has no whole numbers, and this campaign has no others.
static func _whole(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v)
		TYPE_ARRAY:
			return v.map(_whole)
		TYPE_DICTIONARY:
			for key in v:
				v[key] = _whole(v[key])
	return v


func _rng(salt: int) -> SimRng:
	return SimRng.new(SimRng.mix(s["seed"]) ^ SimRng.mix(now() * 7919 + salt))


func ending() -> String:
	return text["endings"][s["why"]]


func lineup_key() -> String:
	return "contracts_%d_%d" % [s["seed"], s["battle"]]


## Someone the player sent to work elsewhere is "away".
func state(p: Dictionary) -> String:
	var st := super(p)
	return "away" if st == "wounded" and p.get("away", false) else st


# --- standing ----------------------------------------------------------------------------

## The rung of the ladder, from 0.
func status() -> int:
	return def["ladder"].filter(func(need): return s["renown"] >= int(need)).size() - 1


## Moves a side's favor and notes why. A side without a favor bar keeps no count.
func _please(side: String, by: int, why: String) -> void:
	if by == 0 or not s["favor"].has(side):
		return
	var most := int(def["favor_max"])
	var now: int = clampi(s["favor"][side] + by, -most, most)
	if now != s["favor"][side]:
		s["news"].append({"side": side, "by": now - s["favor"][side], "why": why})
	s["favor"][side] = now


# --- contracts ---------------------------------------------------------------------------

## What is new in camp after every battle, and after sitting one out.
func _new_camp() -> void:
	s["contract"] = {}
	s["dug"] = false
	_new_offers()
	_new_board()


func _new_offers() -> void:
	var before: Array = s["offers"].map(func(o): return o["key"])
	s["offers"] = []
	var rng := _rng(0x0FFE)
	for side in ["british", "villages", "merchant"]:
		if s["favor"].get(side, 0) > int(def["shun_at"]):
			s["offers"].append(_pick(side, before, rng))


## Something this employer might ask for: work that suits the company's name, and not
## what was on the table last time.
func _pick(side: String, before: Array, rng: SimRng) -> Dictionary:
	var could: Array = def["offers"].filter(func(o): return o["employer"] == side and int(o["status"]) <= status())
	var best: Array = could.filter(func(o): return int(o["status"]) >= status() - 1 and not before.has(o["key"]))
	if best.is_empty():
		best = could
	return _whole(best[rng.range_int(best.size())].duplicate(true))


## What signing on these terms would mean: {pay_won, pay_lost, favor: {side: by}}.
func deal(offer: Dictionary, terms: String) -> Dictionary:
	var t: Dictionary = def["terms"][terms]
	var pct := 100 + int(t["pay_pct"]) + int(def["pay_pct_per_favor"]) * int(s["favor"].get(offer["employer"], 0))
	var out := {"favor": offer["favor"].duplicate()}
	for key in ["pay_won", "pay_lost"]:
		out[key] = roundi(offer[key] * pct / 1000.0) * 10
	if s["favor"].has(offer["employer"]):
		out["favor"][offer["employer"]] = maxi(0, offer["favor"].get(offer["employer"], 0) + int(t["favor"]))
	return out


## The merchant has no favor to give, so there is nothing to earn by asking less.
func terms_for(offer: Dictionary) -> Array:
	return def["terms"].keys().filter(func(k): return k != "goodwill" or s["favor"].has(offer["employer"]))


func accept(i: int, terms: String) -> bool:
	if over() or not s["contract"].is_empty() or i < 0 or i >= s["offers"].size() or not terms_for(s["offers"][i]).has(terms):
		return false
	var c: Dictionary = s["offers"][i].duplicate(true)
	c.merge(deal(c, terms), true)
	c["terms"] = terms
	s["contract"] = c
	save()
	return true


## Gives a signed contract back. The employer does not forget it, and offers it to someone else.
func back_out() -> void:
	var c: Dictionary = s["contract"]
	if c.is_empty():
		return
	s["news"] = []
	_please(c["employer"], int(def["back_out_favor"]), text["reasons"]["backed_out"] % offer_name(c))
	s["offers"] = s["offers"].filter(func(o): return o["key"] != c["key"])
	s["contract"] = {}
	save()


func offer_name(offer: Dictionary) -> String:
	return text["offers"][offer["key"]]["name"]


## Can the company march? Somebody has to lead it.
func can_march() -> bool:
	return not over() and not s["contract"].is_empty() and not people("nco", "fit").is_empty()


## The signed contract as an entry like those of campaign.json, or {}.
func next_battle() -> Dictionary:
	return {} if over() or s["contract"].is_empty() else _spec(s["contract"])


func _spec(offer: Dictionary) -> Dictionary:
	var out: Dictionary = offer.duplicate(true)
	out["name"] = offer_name(offer)
	out["text"] = text["offers"][offer["key"]]["text"]
	if s["favor"][def["hunted"]["side"]] <= int(def["hunted"]["at"]):
		out["enemy_pct"] += int(def["hunted"]["enemy_pct"])
	return out


## Points the player may field under this contract. Wells mean less water to haul.
func limit_for(offer: Dictionary) -> int:
	return int(offer["limit"]) + s["stores"] * int(def["stores"]["points"]) + s["wells"] * int(def["well"]["points"])


func limit() -> int:
	return limit_for(s["contract"])


## As sides_text, for a contract that may not be signed yet.
func sides_for(offer: Dictionary) -> String:
	if offer.get("mission", "") == MineSim.KEY:
		return data.mine["offer"]
	return "You may field %d points. The enemy has about %d." % [limit_for(offer), enemy_for(offer)]


## About what the enemy is worth under this contract, signed or not.
func enemy_for(offer: Dictionary) -> int:
	var spec := _spec(offer)
	if spec.get("mission", "") == MineSim.KEY:
		return 0                                  # single men have no price, see sides_for
	return Missions.points(data, spec) if spec.has("mission") else roundi(data.enemy_share(spec["limit"] * spec["enemy_pct"] / 100.0))


func set_up(key: String) -> void:
	super(key)
	for h in data.battles[key]["house"]:
		if h["unit"] in [MEDIC, ENGINEER]:
			h["name"] = holder(h["unit"])["name"]


## As in Campaign, and then: who was pleased and who was not, and what comes next.
## The report also has lines: [[what, pounds]], everything that changed the pay besides the contract and its bonuses.
func finish(sim: BattleSim, auto := false) -> Dictionary:
	if sim.outcome == BattleSim.ONGOING or _sent.is_empty():
		return s["last"]
	var c: Dictionary = s["contract"]
	for p in s["people"]:
		if p["back"] <= now() + 1:            # whoever was away for this one is back
			p.erase("away")
	s["surgeon"] = s["surgeon"] or s["staff"].has("doctor")
	var report := super(sim, auto)
	s["news"] = []
	report["lines"] = []
	var why: Dictionary = text["reasons"]
	var title := offer_name(c)
	for side in c["favor"]:
		var by: int = c["favor"][side]
		if by < 0:
			_please(side, by, why["against"] % title)
		elif report["won"]:
			_please(side, by, why["won"] % title)
	if report["won"]:
		s["renown"] += roundi(c["limit"] / float(def["renown_per"]))
	else:
		_please(c["employer"], int(def["lost_favor"]), why["lost"] % title)
	var harm: Dictionary = def["harm"]
	var killed := sim.units.filter(func(u): return harm["units"].has(u.key) and not u.alive).size()
	if killed > 0:
		_please(harm["side"], killed * int(harm["favor"]), why["harm"] % killed)
		report["lines"].append([why["harm"] % killed, killed * int(harm["pay"])])
	for line in report["lines"]:
		report["pay"] += line[1]
		s["money"] += line[1]
	_new_camp()
	_check()
	save()
	return report


## Sits this one out: the wounded heal and there is new work, but everybody eats.
func wait() -> void:
	if over() or not s["contract"].is_empty():
		return
	for p in s["people"]:
		p.erase("away")
	s["money"] -= wait_cost()
	s["battle"] += 1
	s["last"] = {}
	s["news"] = []
	_new_camp()
	_check()
	save()


func wait_cost() -> int:
	return wages() * int(def["wait_wages_pct"]) / 100


## A battle lost, or no leader fit today, does not end it. Debt does, or nobody left to lead.
func _check() -> void:
	if s["money"] < -int(def["debt_limit"]):
		s["why"] = "debt"
	elif people("nco").all(func(p): return p["dead"]):
		s["why"] = "leaders"
	s["broken"] = s["why"] != ""


# --- the well --------------------------------------------------------------------------------

## Why no well can be sunk now, or "".
func well_problem() -> String:
	var w: Dictionary = def["well"]
	if over() or s["dug"]:
		return "one at a time"
	if s["wells"] >= int(w["most"]):
		return "the villages have all they need"
	if s["favor"]["villages"] <= int(def["shun_at"]):
		return "the villages don't want you near them"
	if people(ENGINEER, "fit").is_empty():
		return "needs your engineer"
	return "" if s["money"] >= int(w["cost"]) else "not enough money"


func dig_well() -> bool:
	if well_problem() != "":
		return false
	var w: Dictionary = def["well"]
	s["money"] -= int(w["cost"])
	s["wells"] += 1
	s["dug"] = true
	s["renown"] += int(w["renown"])
	var p: Dictionary = people(ENGINEER, "fit")[0]
	p["back"] = s["battle"] + 1
	p["away"] = true
	_please("villages", int(w["favor"]), text["reasons"]["well"])
	save()
	return true


# --- people for hire ---------------------------------------------------------------------------

func wages() -> int:
	var sum := super()
	for job in s.get("staff", {}):
		sum += int(def[job]["wage"])
	return sum


## What he will cost after every battle.
func wage_of(trade: String) -> int:
	return int(def[trade]["wage"] if def.has(trade) else def["wages"][trade])


func _has(trade: String) -> bool:
	if trade == "fighter":                                    # there is only one Big Tam
		return not people(trade).is_empty()
	return s["staff"].has(trade) if def.has(trade) else people(trade).any(func(p): return not p["dead"])


## Some of those not hired stay for another camp, the rest have gone, and others turn up.
func _new_board() -> void:
	var b: Dictionary = def["board"]
	var rng := _rng(0xB0A2)
	var stay: Array = s["board"].filter(func(c): return not (ONE_OF.has(c["trade"]) and _has(c["trade"])) and rng.range_int(100) < int(b["stay_pct"]))
	s["board"] = stay
	for trade in ONE_OF:
		if _has(trade) or s["board"].any(func(c): return c["trade"] == trade):
			continue
		# A medic or an engineer can always be found; the others when they happen to be about.
		var chance := int(def[trade]["chance_pct"]) if def.has(trade) else (50 if trade == "fighter" else 100)
		if rng.range_int(100) < chance:
			s["board"].append(_candidate(trade, rng))
	while s["board"].size() < int(b["size"]) + status():
		s["board"].append(_candidate("man" if rng.range_int(100) < int(b["man_share_pct"]) else "scout", rng))


func _candidate(trade: String, rng: SimRng) -> Dictionary:
	var b: Dictionary = def["board"]
	var local: bool = trade in ["man", "scout"] and s["favor"]["villages"] >= int(b["local_from"]) and rng.range_int(100) < int(b["local_pct"])
	var out := {"trade": trade, "job": trade, "name": "", "stats": {}, "local": local, "face": "" if local else _free_face(rng)}
	if def.has(trade):                                        # stays in camp, so he needs no stats
		out["price"] = int(def[trade]["cost"])
		out["name"] = _free_name(text["names"][trade], rng)
		return out
	out["price"] = int(def["recruit"][trade])
	match trade:
		"man":
			var turns: Array = data.growth["new_men"]
			out["job"] = turns[rng.range_int(turns.size())]
		"scout":
			out["job"] = "scout_pair"
		"fighter":
			out["job"] = FIGHTER
			out["face"] = "house_big_man"
	var sum := 0
	for stat in data.base_stats(out["job"]):
		var best := 0
		for i in int(data.growth["dice"][trade]):
			best = maxi(best, rng.between(1, 6) + rng.between(1, 6) + rng.between(1, 6))
		out["stats"][stat] = best
		sum += best - int(data.growth["average"])
	out["price"] = maxi(10, out["price"] + (sum - out["stats"].size()) * int(b["price_per_point"]))
	if trade == "fighter":
		out["name"] = data.units[FIGHTER]["name"]
	elif local:
		out["name"] = _free_name(text["names"]["local"], rng)
	else:
		out["name"] = _free_name(text["names"].get(trade, def["names"].get(trade, [])), rng)
	return out


## Not one that is on the board already, as long as there are others.
func _free_face(rng: SimRng) -> String:
	var free := FACES.filter(func(f): return not s["board"].any(func(c): return c["face"] == f))
	return FACES[rng.range_int(FACES.size())] if free.is_empty() else free[rng.range_int(free.size())]


func _free_name(names: Array, rng: SimRng) -> String:
	var used: Array = s["people"].map(func(p): return p["name"]) + s["board"].map(func(c): return c["name"])
	var free := names.filter(func(n): return not used.has(n))
	return "%s %d" % [names[0], used.size()] if free.is_empty() else free[rng.range_int(free.size())]


## Why this one can't be hired now, or "".
func hire_problem(i: int) -> String:
	if over() or i < 0 or i >= s["board"].size():
		return "not now"
	return "" if s["money"] >= s["board"][i]["price"] else "not enough money"


func hire(i: int) -> bool:
	if hire_problem(i) != "":
		return false
	var c: Dictionary = s["board"].pop_at(i)
	s["money"] -= c["price"]
	if def.has(c["trade"]):
		s["staff"][c["trade"]] = c["name"]
	else:
		if c["trade"] in [MEDIC, ENGINEER]:
			_add_only(c["trade"])
		else:
			_add(c["name"], c["trade"], FIGHTER if c["trade"] == "fighter" else "")
		var p: Dictionary = s["people"][-1]
		p["name"] = c["name"]
		p["job"] = c["job"]
		p["stats"] = c["stats"].duplicate()
	save()
	return true


## With a doctor in camp nobody needs to send for a surgeon.
func can_buy(what: String) -> bool:
	return super(what) and not (what == "surgeon" and s["staff"].has("doctor"))


## The armorer does the work himself.
func upgrade_cost(key: String) -> int:
	return roundi(super(key) * (100 - int(def["armorer"]["discount_pct"])) / 100.0) if s["staff"].has("armorer") else super(key)

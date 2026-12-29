## One battle: units, turns, movement, fire, volleys, morale and the enemy turn.
## Simulation code: integers only, seeded random numbers, no scene tree.
## The presentation layer reads this state and calls the public functions;
## every result is written to `events` so it can be played back.
class_name Battle
extends RefCounted

const HOUSE := "house"
const ENEMY := "enemy"
const STEADY := "steady"
const SHAKEN := "shaken"
const BROKEN := "broken"
const FLED := "fled"
const DM_PER_M := 10           # walk costs are in decimetres
const VOX_PER_M := 2           # 0.5 m voxels
const EYE := 3                 # eye height in voxels above the floor (1.5 m)
const CHEST := 2               # aim point in voxels above the floor (1 m)

var data: GameData
var grid: VoxelGrid
var walk: WalkGrid
var seed_value: int
var shot_no := 0
var turn := 1
var side := HOUSE
var units: Array = []          # Array of Unit
var events: Array = []         # [{type, ...}] since the last take_events()
var outcome := ""              # "", "win" or "loss"
var _retreat_field: PackedInt32Array


class Unit:
	var id: int
	var key: String
	var name: String
	var side: String
	var kind: String           # hero, team, mob
	var cell: Vector2i
	var members: Array = []    # [{role, weapon, armour, hp}]
	var start_count := 0
	var leader_alive := true   # mobs: leader or standard bearer
	var nerve := 0
	var nerve_max := 0
	var suppression := 0
	var ap := 0
	var move_dm := 0           # full-turn Move in decimetres
	var pinned := false
	var state := "steady"      # mobs: steady, shaken, broken, fled
	var morale_extra_pm := 0   # mobs: extra loss from leader, cascades
	var loaded := true         # mobs: rifles ready this turn
	var mob_weapon := ""

	func alive() -> Array:
		return members.filter(func(m): return m["hp"] > 0)

	func alive_count() -> int:
		var n := 0
		for m in members:
			if m["hp"] > 0:
				n += 1
		return n

	func active() -> bool:
		return alive_count() > 0 and state != "fled"


# --- setup -------------------------------------------------------------------

static func create(game_data: GameData, voxels: VoxelGrid, match_seed: int) -> Battle:
	var b := Battle.new()
	b.data = game_data
	b.grid = voxels
	b.walk = WalkGrid.from_voxels(voxels, game_data.materials)
	b.seed_value = match_seed
	return b


## The first fight: the House's 5 units inside the zariba, three mobs to the north.
static func village_edge(game_data: GameData, match_seed: int) -> Battle:
	var b := Battle.create(game_data, VillageEdgeMap.build(game_data), match_seed)
	var house_spots := {
		"hero_marksman": Vector2i(48, 81), "hero_rifleman": Vector2i(36, 82),
		"fire_team": Vector2i(60, 82), "spats_team": Vector2i(44, 85), "scout_pair": Vector2i(53, 85)}
	for key in ["hero_marksman", "hero_rifleman", "fire_team", "spats_team", "scout_pair"]:
		b.add_house_unit(key, house_spots[key])
	var mob_size: int = int(game_data.rule("max_mob_size"))
	b.add_mob("mahdist_spear_mob", "Spear mob A", Vector2i(24, 12), mob_size)
	b.add_mob("mahdist_spear_mob", "Spear mob B", Vector2i(72, 10), mob_size)
	b.add_mob("mahdist_rifle_mob", "Rifle mob", Vector2i(48, 20), mob_size)
	b.start_side_turn(HOUSE)
	return b


func add_house_unit(key: String, at: Vector2i) -> Unit:
	var def: Dictionary = data.units[key]
	var u := Unit.new()
	u.id = units.size()
	u.key = key
	u.name = def["name"]
	u.side = HOUSE
	u.kind = def["kind"]
	u.nerve_max = int(def["nerve"])
	u.nerve = u.nerve_max
	for m in def["members"]:
		u.members.append({"role": m["role"], "weapon": m["weapon"], "armour": m.get("armour"), "hp": int(data.rule("member_hp")),
			"build": m.get("build", "average")})
	u.start_count = u.members.size()
	u.move_dm = move_for_team(u.members)
	u.cell = walk.nearest_walkable(at, occupied_cells())
	units.append(u)
	return u


func add_mob(key: String, label: String, at: Vector2i, size: int) -> Unit:
	var def: Dictionary = data.units[key]
	var u := Unit.new()
	u.id = units.size()
	u.key = key
	u.name = label
	u.side = ENEMY
	u.kind = "mob"
	u.nerve_max = int(def["nerve"])
	u.nerve = u.nerve_max
	var weapons: Array = def["weapons"]
	u.mob_weapon = weapons[0]
	# Member 0 is the leader (standard bearer): sword, mail and helmet.
	var ld: Dictionary = data.units["mahdist_leader"]
	u.members.append({"role": "leader", "weapon": ld["weapons"][0], "armour": ld.get("armour"), "hp": int(data.rule("member_hp")), "build": "broad"})
	var builds := ["slim", "average", "average", "broad"]
	var brng := SimRng.new(seed_value * 31 + u.id * 997 + 5)
	for i in size - 1:
		u.members.append({"role": "warrior", "weapon": weapons[0], "armour": null, "hp": int(data.rule("member_hp")),
			"build": builds[brng.range_int(builds.size())]})
	u.start_count = size
	u.move_dm = move_for_team(u.members)
	u.cell = walk.nearest_walkable(at, occupied_cells())
	units.append(u)
	return u


## Move per full turn, from the heaviest-loaded member (rules: move_bands).
func move_for_team(members: Array) -> int:
	var slowest := 1 << 30
	for m in members:
		var kg := float(data.rule("base_kit_kg"))
		var wd: Dictionary = data.weapons.get(m["weapon"], {})
		kg += float(wd["weight_kg"]) if wd.get("weight_kg") != null else 5.0
		if m.get("armour") != null:
			kg += float(data.armour[m["armour"]].get("weight_kg", 0.0))
		var move_m := 4
		for band in data.rule("move_bands"):
			if kg <= float(band["max_kg"]):
				move_m = int(band["move_m"])
				break
		slowest = mini(slowest, move_m * DM_PER_M)
	return slowest


# --- queries -----------------------------------------------------------------

func house_units() -> Array:
	return units.filter(func(u): return u.side == HOUSE and u.active())


func mobs() -> Array:
	return units.filter(func(u): return u.side == ENEMY and u.active())


func unit_at(c: Vector2i) -> Unit:
	for u in units:
		if u.active() and u.cell == c:
			return u
	return null


func occupied_cells(except: Unit = null) -> Dictionary:
	var out := {}
	for u in units:
		if u != except and u.active():
			out[u.cell] = true
	return out


## Straight-line distance in whole metres (integer square root, rounded).
func distance_m(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	return maxi(1, isqrt_round(d.x * d.x + d.y * d.y))


static func isqrt_round(n: int) -> int:
	if n <= 0:
		return 0
	var x := n
	var y := (x + 1) / 2
	while y < x:
		x = y
		y = (x + n / x) / 2
	# x = floor(sqrt(n)); round up if n is nearer (x+1)^2
	return x + 1 if n - x * x > x else x


## Length of one movement leg (a quarter of Move) in decimetres.
func leg_dm(u: Unit) -> int:
	return u.move_dm / 4


## Cells a unit can reach with its remaining AP: {cell: [cost, prev]}.
func reachable(u: Unit) -> Dictionary:
	var legs := 1 if u.pinned else u.ap
	return walk.reach(u.cell, leg_dm(u) * legs, occupied_cells(u))


func ap_for_cost(u: Unit, cost_dm: int) -> int:
	if cost_dm <= 0:
		return 0
	return (cost_dm + leg_dm(u) - 1) / leg_dm(u)


# --- player actions ----------------------------------------------------------

func move_unit(u: Unit, to: Vector2i) -> bool:
	if side != u.side or not u.active() or u.ap <= 0:
		return false
	var r := reachable(u)
	if not r.has(to) or to == u.cell:
		return false
	var cost: int = r[to][0]
	var path := walk.path_from(r, to)
	u.ap -= ap_for_cost(u, cost)
	if u.pinned:
		u.ap = 0
	var from := u.cell
	u.cell = to
	events.append({"type": "move", "unit": u.id, "from": from, "path": path})
	return true


## AP the unit's next fire action costs: 2 if it fires a machine-gun burst.
func fire_cost(u: Unit) -> int:
	var cost := 1
	for m in u.alive():
		var wd: Dictionary = data.weapons[m["weapon"]]
		if wd.has("ap_per_burst"):
			cost = maxi(cost, int(wd["ap_per_burst"]))
		elif wd.has("ap_per_shot"):
			cost = maxi(cost, int(wd["ap_per_shot"]))
	return cost


## Every member of a House unit fires once at the target (the LMG fires a burst).
func fire(u: Unit, target: Unit) -> bool:
	if side != u.side or not u.active() or not target.active() or u.pinned:
		return false
	var cost := fire_cost(u)
	if u.ap < cost:
		return false
	u.ap -= cost
	var shots := 0
	var hits := 0
	for m in u.alive():
		var wd: Dictionary = data.weapons[m["weapon"]]
		var rounds := 1
		if wd.has("rounds_per_burst"):
			rounds = int(wd["rounds_per_burst"])
		var dmg := int(wd.get("energy", 0))
		if m["weapon"] == "dsl_cx":
			dmg = int(data.rule("arrow_damage"))
		if m["weapon"] == "spats_25a":
			var can: Dictionary = data.ammo["spats25_canister"]
			if distance_m(u.cell, target.cell) <= 30:
				rounds = int(data.rule("canister_pellet_rolls"))
				dmg = int(can["energy_total"])
		for _r in rounds:
			shots += 1
			hits += _shot(u, target, wd, dmg)
	events.append({"type": "fire", "unit": u.id, "target": target.id, "shots": shots, "hits": hits})
	_after_damage(target)
	return true


func end_turn() -> void:
	if outcome != "":
		return
	if side == HOUSE:
		_rest_recovery()
		start_side_turn(ENEMY)
		enemy_turn()
		_check_outcome()
		if outcome == "":
			turn += 1
			start_side_turn(HOUSE)
	else:
		start_side_turn(HOUSE)


func start_side_turn(s: String) -> void:
	side = s
	for u in units:
		if u.side != s or not u.active():
			continue
		u.suppression /= 2
		u.pinned = false
		u.ap = int(data.rule("ap_per_turn"))
		if u.side == HOUSE:
			if u.suppression > u.nerve:
				u.pinned = true
				u.ap = 1
			elif u.suppression * 2 > u.nerve:
				u.ap -= 1
	events.append({"type": "turn", "side": s, "turn": turn})


func take_events() -> Array:
	var out := events
	events = []
	return out


# --- fire resolution ---------------------------------------------------------

## One round: trace the line of fire, roll to hit, apply damage and suppression.
## Returns 1 on a hit.
func _shot(shooter: Unit, target: Unit, wd: Dictionary, energy: int) -> int:
	if target.alive_count() == 0:
		return 0
	var tr := trace(shooter.cell, target.cell, energy)
	var left: int = tr["energy"]
	var rng := SimRng.for_shot(seed_value, shot_no)
	shot_no += 1
	if left <= 0:
		target.suppression += int(data.rule("suppression_per_miss"))
		return 0
	var dist := distance_m(shooter.cell, target.cell)
	var spread := maxf(0.1, float(wd.get("spread", 1.0)))
	var pm := int(float(data.rule("hit_scale_pm_m")) / (float(dist) * spread))
	pm = mini(pm, int(data.rule("hit_cap_pm")))
	if tr["cover"]:
		pm = pm * int(data.rule("cover_hit_pm")) / 1000
	if shooter.suppression * 2 > shooter.nerve and shooter.side == HOUSE:
		pm = pm * 3 / 4
	if rng.range_int(1000) >= pm:
		target.suppression += int(data.rule("suppression_per_miss"))
		return 0
	target.suppression += int(data.rule("suppression_per_hit"))
	var alive := target.alive()
	var victim: Dictionary = alive[rng.range_int(alive.size())]
	var resist := 0
	if victim.get("armour") != null:
		resist = int(data.armour[victim["armour"]].get("resistance", 0))
	victim["hp"] = maxi(0, victim["hp"] - maxi(1, left - resist))
	if victim["hp"] == 0 and target.side == HOUSE:
		target.nerve = maxi(0, target.nerve - int(data.rule("nerve_loss_per_casualty")))
	return 1


## Walks the line of fire through the voxels (integer fixed point, 1/1000 of a
## voxel) from the shooter's eye to the target's chest. Every solid voxel
## entered costs its material's resistance. Returns the energy left and whether
## the round passed through cover in the last 3 m.
func trace(from: Vector2i, to: Vector2i, energy: int) -> Dictionary:
	var a := Vector3i(from.x * 2000 + 1000, (walk.height(from) + EYE) * 1000 + 500, from.y * 2000 + 1000)
	var b := Vector3i(to.x * 2000 + 1000, (walk.height(to) + CHEST) * 1000 + 500, to.y * 2000 + 1000)
	var d := b - a
	var n := maxi(maxi(absi(d.x), absi(d.y)), absi(d.z)) / 250 + 1
	var last := Vector3i(-1, -1, -1)
	var e := energy
	var cover := false
	var cover_from := n - 6 * 4          # last 3 m (6 voxels at 4 steps per voxel)
	var own := 4 * 2                     # skip the shooter's own cell (1 m)
	for i in range(own, n - 4):
		var p := a + d * i / n
		var v := Vector3i(p.x / 1000, p.y / 1000, p.z / 1000)
		if v == last:
			continue
		last = v
		var mt := grid.get_mat(v.x, v.y, v.z)
		if mt == VoxelGrid.AIR:
			continue
		var md: Dictionary = data.materials[mt]
		if not md["solid"]:
			continue
		e -= int(md["resistance"])
		if i >= cover_from:
			cover = true
		if e <= 0:
			return {"energy": 0, "cover": true}
	return {"energy": e, "cover": cover}


func _after_damage(target: Unit) -> void:
	if target.side == ENEMY:
		if target.leader_alive and target.members[0]["hp"] == 0:
			kill_leader(target)
		_update_morale(target)
	if target.alive_count() == 0:
		events.append({"type": "destroyed", "unit": target.id})
	_check_outcome()


# --- morale ------------------------------------------------------------------

## Band morale as "effective loss" per mille: casualties plus extra penalties.
func band_loss_pm(u: Unit) -> int:
	var lost := u.start_count - u.alive_count()
	var pm := lost * 1000 / maxi(1, u.start_count) + u.morale_extra_pm
	if u.suppression > u.alive_count() * 2:
		pm += int(data.rule("morale_suppressed_pm"))
	return pm


func _update_morale(u: Unit) -> void:
	if u.side != ENEMY or u.state == BROKEN or u.state == FLED or u.alive_count() == 0:
		return
	var loss := band_loss_pm(u)
	var shaken_pm := int(float(data.rule("mob_shaken_loss_fraction")) * 1000)
	var broken_pm := int(float(data.rule("mob_broken_loss_fraction")) * 1000)
	var before := u.state
	if loss >= broken_pm:
		u.state = BROKEN
	elif loss >= shaken_pm:
		u.state = SHAKEN
	else:
		u.state = STEADY
	if u.state != before:
		events.append({"type": "morale", "unit": u.id, "state": u.state})
	if u.state == BROKEN and before != BROKEN:
		_cascade(u)


## A band breaking shakes the bands near it.
func _cascade(broken: Unit) -> void:
	var radius := int(data.rule("morale_cascade_radius_m"))
	for o in mobs():
		if o == broken or o.state == BROKEN:
			continue
		if distance_m(o.cell, broken.cell) <= radius:
			o.morale_extra_pm += int(data.rule("morale_nearby_broken_pm"))
			events.append({"type": "cascade", "unit": o.id, "from": broken.id})
			_update_morale(o)


## Kills the band's leader: a large, permanent morale hit.
func kill_leader(u: Unit) -> void:
	if not u.leader_alive:
		return
	u.leader_alive = false
	u.morale_extra_pm += int(data.rule("morale_leader_lost_pm"))
	events.append({"type": "leader_down", "unit": u.id})
	_update_morale(u)


func _rest_recovery() -> void:
	for u in house_units():
		if u.ap >= 2 and not _enemy_in_sight(u):
			u.nerve = mini(u.nerve_max, u.nerve + int(data.rule("nerve_rest_recovery")))


func _enemy_in_sight(u: Unit) -> bool:
	for m in mobs():
		if trace(u.cell, m.cell, 1000)["energy"] > 0:
			return true
	return false


# --- enemy turn --------------------------------------------------------------

## Every band acts once, in a fixed order, from shared flow fields.
func enemy_turn() -> void:
	var goals: Array = []
	for h in house_units():
		for d in WalkGrid.DIRS:
			goals.append(h.cell + d)
	var advance_field := walk.flow_field(goals)
	for m in mobs():
		_update_morale(m)
	for m in mobs():
		if outcome != "":
			return
		match m.state:
			BROKEN:
				_retreat(m)
			SHAKEN:
				# Goes to ground; riflemen still fire.
				if m.mob_weapon != "spear":
					_try_volley(m)
				events.append({"type": "hold", "unit": m.id})
			_:
				if m.mob_weapon == "spear":
					_spear_mob(m, advance_field)
				else:
					if not _try_volley(m):
						_advance(m, advance_field, m.move_dm)
	_check_outcome()


func _spear_mob(m: Unit, field: PackedInt32Array) -> void:
	var target := _nearest_house(m)
	if target == null:
		return
	var charge := m.move_dm * int(data.rule("charge_move_mult"))
	var r := walk.reach(m.cell, charge, occupied_cells(m))
	var best := Vector2i(-1, -1)
	var best_cost := 1 << 30
	for d in WalkGrid.DIRS:
		var c: Vector2i = target.cell + d
		if r.has(c) and r[c][0] < best_cost:
			best_cost = r[c][0]
			best = c
	if best.x >= 0:
		var from := m.cell
		m.cell = best
		events.append({"type": "charge", "unit": m.id, "target": target.id, "from": from, "path": walk.path_from(r, best)})
		_melee(m, target)
	else:
		_advance(m, field, m.move_dm)


func _melee(m: Unit, target: Unit) -> void:
	var wd: Dictionary = data.weapons[m.mob_weapon]
	var hits := 0
	for member in m.alive():
		var rng := SimRng.for_shot(seed_value, shot_no)
		shot_no += 1
		if rng.range_int(1000) >= int(data.rule("melee_hit_pm")):
			continue
		var alive := target.alive()
		if alive.is_empty():
			break
		var victim: Dictionary = alive[rng.range_int(alive.size())]
		var resist := 0
		if victim.get("armour") != null:
			resist = int(data.armour[victim["armour"]].get("resistance", 0))
		victim["hp"] = maxi(0, victim["hp"] - maxi(1, int(wd.get("melee_damage", 30)) - resist))
		hits += 1
		if victim["hp"] == 0:
			target.nerve = maxi(0, target.nerve - int(data.rule("nerve_loss_per_casualty")))
	target.nerve = maxi(0, target.nerve - int(data.rule("nerve_loss_charged")))
	events.append({"type": "melee", "unit": m.id, "target": target.id, "hits": hits})
	if target.alive_count() == 0:
		events.append({"type": "destroyed", "unit": target.id})


## A volley: every member with a loaded rifle fires at the most exposed target.
func _try_volley(m: Unit) -> bool:
	if not m.loaded:
		m.loaded = true          # reloaded by the next turn
		return false
	var wd: Dictionary = data.weapons[m.mob_weapon]
	var best: Unit = null
	var best_score := -1
	for h in house_units():
		var dist := distance_m(m.cell, h.cell)
		if dist > int(wd.get("effective_range_m", 300)):
			continue
		var tr := trace(m.cell, h.cell, int(wd["energy"]))
		if tr["energy"] <= 0:
			continue
		var score := 10000 / dist * (1 if tr["cover"] else 3)
		if score > best_score:
			best_score = score
			best = h
	if best == null:
		return false
	var shots := 0
	var hits := 0
	for _member in m.alive():
		shots += 1
		hits += _shot(m, best, wd, int(wd["energy"]))
	if int(data.rule("mob_volley_every_turns")) > 1:
		m.loaded = false
	events.append({"type": "volley", "unit": m.id, "target": best.id, "shots": shots, "hits": hits})
	return true


## Moves a band down a shared flow field, as far as its move allows.
func _advance(m: Unit, field: PackedInt32Array, budget: int) -> void:
	var blocked := occupied_cells(m)
	var c := m.cell
	var spent := 0
	var path: Array = []
	while true:
		var best := c
		var best_d: int = field[walk.idx(c)]
		var best_cost := 0
		for d in WalkGrid.DIRS:
			var n: Vector2i = c + d
			if blocked.has(n) or not walk.in_bounds(n):
				continue
			var sc := walk.step_cost(c, n)
			if sc < 0 or spent + sc > budget:
				continue
			if field[walk.idx(n)] < best_d:
				best_d = field[walk.idx(n)]
				best = n
				best_cost = sc
		if best == c:
			break
		spent += best_cost
		c = best
		path.append(c)
	if c != m.cell:
		var from := m.cell
		m.cell = c
		events.append({"type": "move", "unit": m.id, "from": from, "path": path})


func _retreat(m: Unit) -> void:
	if _retreat_field.is_empty():
		var edge: Array = []
		for x in walk.w:
			edge.append(Vector2i(x, 0))
		_retreat_field = walk.flow_field(edge)
	_advance(m, _retreat_field, m.move_dm)
	if m.cell.y <= 1:
		m.state = FLED
		events.append({"type": "fled", "unit": m.id})


func _nearest_house(m: Unit) -> Unit:
	var best: Unit = null
	var bd := 1 << 30
	for h in house_units():
		var d := distance_m(m.cell, h.cell)
		if d < bd:
			bd = d
			best = h
	return best


func _check_outcome() -> void:
	if outcome != "":
		return
	if house_units().is_empty():
		outcome = "loss"
		events.append({"type": "outcome", "result": "loss"})
		return
	var fighting := mobs().filter(func(m): return m.state != BROKEN)
	if fighting.is_empty():
		outcome = "win"
		events.append({"type": "outcome", "result": "win"})


## Hash of the whole battle state, for the same-seed same-result test.
func state_hash() -> int:
	var s := "%d|%s|%d|" % [turn, side, shot_no]
	for u in units:
		s += "%d:%d,%d:%d:%d:%d:%s;" % [u.id, u.cell.x, u.cell.y, u.alive_count(), u.suppression, u.nerve, u.state]
	return s.hash()


# --- free-aim fire (hits decided by the scene's ShapeCast3D sweep) ----------
# The sim pays the AP, says what each member fires, cuts the sweep where walls
# stop the round, and applies the hits the sweep reports.

## Starts an aimed fire action: checks and spends the AP. Returns false if the
## unit cannot fire.
func begin_aimed_fire(u: Unit) -> bool:
	if side != u.side or not u.active() or u.pinned:
		return false
	var cost := fire_cost(u)
	if u.ap < cost:
		return false
	u.ap -= cost
	return true


## What each living member fires this action at a target `dist_m` away:
## [{member, weapon, rounds, energy, radius_m, spread_m}]. spread_m is the
## radius of the spread circle at that distance.
func shots_for(u: Unit, dist_m: int) -> Array:
	var out: Array = []
	var per100 := float(data.rule("spread_m_per_100m"))
	for i in u.members.size():
		var m: Dictionary = u.members[i]
		if m["hp"] <= 0:
			continue
		var wd: Dictionary = data.weapons[m["weapon"]]
		if not wd.has("energy") and m["weapon"] != "spats_25a":
			continue
		var rounds := int(wd.get("rounds_per_burst", 1))
		var energy := int(wd.get("energy", 0))
		var radius := float(data.rule("bullet_radius_m"))
		if m["weapon"] == "dsl_cx":
			energy = int(data.rule("arrow_damage"))
		if m["weapon"] == "spats_25a":
			var can: Dictionary = data.ammo["spats25_canister"]
			energy = int(can["energy_total"])
			rounds = int(data.rule("canister_pellet_rolls")) if dist_m <= 30 else 1
			radius = float(data.rule("pellet_radius_m"))
		var spread := maxf(0.1, float(wd.get("spread", 1.0)))
		if u.suppression * 2 > u.nerve and u.side == HOUSE:
			spread *= 1.5
		out.append({"member": i, "weapon": m["weapon"], "rounds": rounds, "energy": energy,
			"radius_m": radius, "spread_m": spread * per100 * dist_m / 100.0})
	return out


## The line of fire between two world points (metres) through the voxels:
## energy left at the end, the fraction of the line the round gets through
## (per mille) and whether it passed cover in the last 3 m.
func trace_world(from_m: Vector3, to_m: Vector3, energy: int) -> Dictionary:
	var a := Vector3i(roundi(from_m.x * 2000.0), roundi(from_m.y * 2000.0), roundi(from_m.z * 2000.0))
	var b := Vector3i(roundi(to_m.x * 2000.0), roundi(to_m.y * 2000.0), roundi(to_m.z * 2000.0))
	var d := b - a
	var n := maxi(maxi(absi(d.x), absi(d.y)), absi(d.z)) / 250 + 1
	var last := Vector3i(-1, -1, -1)
	var e := energy
	var cover := false
	var cover_from := n - 6 * 4
	for i in range(4, n + 1):
		var p := a + d * i / n
		var v := Vector3i(p.x / 1000, p.y / 1000, p.z / 1000)
		if v == last:
			continue
		last = v
		var mt := grid.get_mat(v.x, v.y, v.z)
		if mt == VoxelGrid.AIR:
			continue
		var md: Dictionary = data.materials[mt]
		if not md["solid"]:
			continue
		e -= int(md["resistance"])
		if i >= cover_from:
			cover = true
		if e <= 0:
			return {"energy": 0, "reach_pm": i * 1000 / n, "cover": true}
	return {"energy": e, "reach_pm": 1000, "cover": cover}


## Applies one body hit reported by the sweep. `energy` is what the round still
## carries when it meets this body; `zone` is head, torso or legs.
func apply_body_hit(target: Unit, member_index: int, energy: int, zone: String) -> int:
	if member_index < 0 or member_index >= target.members.size():
		return 0
	var victim: Dictionary = target.members[member_index]
	if victim["hp"] <= 0:
		return 0
	var zones: Dictionary = data.rule("zone_damage_pm")
	var dmg := energy * int(zones.get(zone, 1000)) / 1000
	if victim.get("armour") != null:
		var ad: Dictionary = data.armour[victim["armour"]]
		var covered: Array = ad.get("zones", [])
		var zone_names := {"torso": ["torso"], "head": ["head"], "legs": ["left_leg", "right_leg", "legs"]}
		for z in zone_names.get(zone, []):
			if covered.has(z):
				dmg -= int(ad.get("resistance", 0))
				break
	dmg = maxi(1, dmg)
	victim["hp"] = maxi(0, victim["hp"] - dmg)
	target.suppression += int(data.rule("suppression_per_hit"))
	if victim["hp"] == 0 and target.side == HOUSE:
		target.nerve = maxi(0, target.nerve - int(data.rule("nerve_loss_per_casualty")))
	return dmg


func add_suppression(target: Unit, points: int) -> void:
	target.suppression += points


## Closes an aimed fire action: logs it and updates morale on every unit hit.
func end_aimed_fire(u: Unit, targets: Array, shots: int, hits: int) -> void:
	var primary: int = targets[0].id if not targets.is_empty() else -1
	events.append({"type": "fire", "unit": u.id, "target": primary, "shots": shots, "hits": hits})
	for t in targets:
		_after_damage(t)

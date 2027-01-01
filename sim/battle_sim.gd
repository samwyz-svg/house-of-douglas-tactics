## One battle: the units, whose turn it is, and every action's result.
## Simulation code: no scene tree. Every action returns a list of events
## (plain dictionaries) that the battle scene plays back as visuals.
##
## Event types:
##   {t: "move", id, path: [Vector2i]}
##   {t: "shot", id, target, round, from: Vector3, to: Vector3}
##                                                       one per bullet or pellet; pellets of one
##                                                       trigger pull share a round number
##   {t: "hit", id, by, dmg, hp, part}                   a figure takes a wound; part: a key of body_parts in
##                                                       rules.json, or "" (a blast, pepper)
##   {t: "block", id}                                    his shield stopped a round
##   {t: "death", id}
##   {t: "melee", id, target, dmg, miss, back}          back: a blow in answer to one that missed
##   {t: "reload", id}
##   {t: "ability", id, key, target}                     target is -1 when there is none
##   {t: "stance", id, stance}                           now STAND, KNEEL or PRONE
##   {t: "heal", id, by, hp, gain}                       the medic patched him up
##   {t: "saved", id, by}                                a man who is down will live
##   {t: "react", id}                                    the shots that follow are overwatch fire
##   {t: "pepper", ids}                                  these men are choking on pepper
##   {t: "state", id, level}                             now STEADY, SUPPRESSED or PINNED
##   {t: "broken", band}                                 a mob breaks and runs
##   {t: "rally", id, band, men}                         the commander turns a running band round
##   {t: "regroup", band, men}                           a broken band turns round by itself
##   {t: "mood", band, mood}                             its leader is dead: it wavers or goes wild
##   {t: "sham", id, at}                                 a man left for dead gets up at cell at
##   {t: "fled", id}                                     a runner left the map
##   {t: "enter", id}                                    a later wave steps onto the map
##   {t: "bench", id}                                   deployment: a unit is left behind
##   {t: "place", id, cell: Vector2i}                    deployment: a unit is set down
##   {t: "blast", id, at: Vector3, radius}               a stick, a grenade or a shell goes off
##   {t: "cut", id}                                      thorn cut away
##   {t: "alarm"}                                        a sleeping camp has heard something
##   {t: "wake", band}                                   and this band is on its feet
##   {t: "gun", n}                                       fixed gun n came into view or was wrecked
##   {t: "reveal", id, cell}                             a raider in the dark has been seen
##   {t: "store", n}                                     store n is on fire
##   {t: "freed", id}                                    a captive has been cut loose
##   {t: "seen", n}                                      scouting: place n has been looked over
##   {t: "taken", n}                                     zone n is the House's
##   {t: "out", id}                                      someone has got away off the map
##   {t: "walls"}                                        voxels were destroyed
##   {t: "momentum", now}                                 the squad's bar moved
##   {t: "log", text}
##   {t: "group"}                                        playback pause between steps
class_name BattleSim
extends RefCounted

const HOUSE := 0
const ENEMY := 1
const NEUTRAL := 2         # animals: block, can be hit, panic
const PANIC_RADIUS_M := 10.0
const ONGOING := 0
const WON := 1
const LOST := 2
const HIT_SAMPLES := 100
const BURST_SAMPLES := 50      # a long burst is slow to trace, and its many rounds even out sooner
enum { STEADY, SUPPRESSED, PINNED }
enum { STAND, KNEEL, PRONE }
const STANCES := ["stand", "kneel", "prone"]    # their keys in rules.json
const PULLED_SPREAD := 12.0
const MELEE_SALT := 0x5B1E
const SHAM_SALT := 0x3D7A
const MOOD_SALT := 0x71C3
const REGROUP_SALT := 0x2E95
const COMRADE_SALT := 0x2F3D    # keeps the friendly fire roll apart from the shot rolls


class Unit:
	var id: int
	var side: int
	var key: String
	var name: String
	var kind: String
	var band := -1
	var cell: Vector2i
	var hp: int
	var hp_max: int
	var ap := 0
	var move_m := 16.0
	var members := 1            # men in the team at full strength
	var hp_per_man := 0          # 0 for units that are a single body
	var support_fire := false   # riflemen add a round each to the first shot of the turn
	var supported := false
	var weapons: Array = []     # {key, w, ammo, mag, mag_max}
	var wi := 0
	var melee: Dictionary = {}
	var stats: Dictionary = {}  # 1 to 20 by stat, see growth.json: a team's average; none for the enemy
	var men: Array = []         # campaign: who serves in it, {name, stats}, the lead man first
	var base_nerve := 12        # before Grit and experience
	var veteran := 0            # Nerve from the men's experience
	var skills: Array = []      # learned in the campaign (keys)
	var perks: Dictionary = {}  # what those skills do, all in one
	var armour: Dictionary = {}  # part of the body -> what the armour there takes off a wound
	var shield: Dictionary = {}  # an entry of data/armour, or empty
	var slung: Dictionary = {}   # the shield a scout can take on his arm, or empty
	var axes := 0                # hand axes not thrown yet
	var unseen := false          # a scout nobody has noticed: his next attack is an ambush
	var facing := Vector2.ZERO   # the way he last moved, fired or struck; zero = toward whoever shoots
	var hurt_arms := 0           # men on their feet with an arm wound
	var hurt_legs := 0           # and with a leg wound; for a rider, his horse
	var shots_this_turn := 0
	var alive := true
	var fled := false
	var waiting := false        # not on the map yet (a later wave, or a House unit left behind)
	var stance := STAND         # what the player chose; see also crouched
	var crouched := false       # down on a knee, by choice, behind cover or pinned
	var cover: Array = []       # Vector2 (x, z) in metres from him to each piece of cover beside him
	var in_cover := false       # Take Cover: lasts until he moves or the cover is shot away
	var aimed := false          # Aim: the next shot is steadier
	var abilities: Array = []
	var innate: Array = []      # those of its unit entry, before anything learned
	var heroic := ""             # ability key, paid for with the squad's momentum
	var used: Dictionary = {}   # ability key -> true, this turn
	var nerve := 12
	var nerve_max := 12
	var steadiness := 1.0       # raises the suppression needed to stop him (riders)
	var suppression := 0
	var ap_lost := 0            # to suppression this turn; Rally gives it back
	var peppered := 0           # the turn he last caught pepper
	var watch_ap := 0           # AP held for overwatch
	var free_move_ap := 0       # from Slip Away; spent on moves before real AP
	var guarded := false        # Hold the Line
	var nco := false            # leads a squad
	var squad := -1             # a team's NCO (unit id), or -1
	var dressings := 0          # what a medic has left for Patch Up and Save a Life
	var bleeds := false         # an open wound, in a battle with real wounds
	var fell: Array[String] = []   # the part each of his men was hit in who went down, in order
	var felled_by := ""         # the part that was hit when he went down
	var saved := 0              # men of his who went down and were bandaged: they will not die
	var held_back := false      # suppressed at the start of this turn: will not charge
	var grounded := false       # an enemy lying flat because he is pinned
	var asleep := false         # an enemy who has not heard the alarm yet
	var hidden := false         # an enemy in the dark whom nobody has seen
	var sticks := 0             # an engineer's dynamite
	var grenades := 0
	var bound := false          # a captive: he can do nothing until someone of the House reaches him
	var shamming := false       # an enemy who fell but is not dead: he gets up when passed
	var radius := 0.3
	var height := 1.8           # right now, see _update_crouch
	var stand_height := 1.8     # on his feet; a big man is easier to hit and sees further

	func weapon() -> Dictionary:
		return weapons[wi] if not weapons.is_empty() else {}

	## With a shield on the arm there is a hand for a pistol or an axe, no more.
	func hands_full(i: int) -> bool:
		return not slung.is_empty() and not shield.is_empty() and not has_sidearm(i)

	## Men still on their feet.
	func standing() -> int:
		return ceili(float(hp) / hp_per_man) if hp_per_man > 0 else (1 if hp > 0 else 0)

	## Men firing weapon i. The first weapon is the last to be left without a man.
	func shooters(i: int) -> int:
		if has_sidearm(i) or weapons[i].has("gun"):
			return 1
		var up := standing() - (int(weapons[0]["men"]) if i > 0 else 0)
		return clampi(up, 1, int(weapons[i]["men"]))

	## How low he really is. A standing man ducks behind cover, or when pinned; an
	## enemy on foot who is pinned goes flat.
	func posture() -> int:
		if grounded:
			return PRONE
		return maxi(stance, KNEEL if crouched else STAND)

	## Is weapon i a pistol? Only the first man of a unit carries one.
	func has_sidearm(i: int) -> bool:
		return weapons[i]["w"].get("sidearm", false)

	## Which man fires weapon i first (0 is the leader).
	func first_shooter(i: int) -> int:
		return 0 if i == 0 or has_sidearm(i) or weapons[i].has("gun") else int(weapons[0]["men"])

	## Men who are down and whom nobody has seen to.
	func men_down() -> int:
		return members - standing() - saved

	## The share (0 to 1) of the men still up who have this wound.
	func share(hurt: int) -> float:
		return clampf(float(hurt) / maxi(1, standing()), 0.0, 1.0)

	func active() -> bool:
		return alive and not fled and not waiting

	## Can he be counted on in a fight? Not the people the House has come to fetch.
	func fights() -> bool:
		return kind != "civilian"


class Band:
	var id: int
	var key: String
	var name: String
	var kind: String
	var color: String
	var members: Array = []
	var start_count := 0
	var broken := false
	var broke_turn := 0
	var rallied := false        # by the commander, once a battle
	var regrouped := false      # by itself, once a battle
	var leader_lost := false    # its leader's death has had its effect
	var mood := ""              # what that did to it: "waver", "fury" or ""
	var mood_until := 0         # the last turn it lasts
	var leader := -1            # unit id, or -1 if the band never had one
	var enter_turn := 0
	var spawn := Vector2i.ZERO
	var exit := "n"             # map edge a broken band runs for: n, e, s or w
	var plan: Dictionary = {}   # {kind, target} for the coming enemy turn, see enemy_ai.gd
	var orders: Dictionary = {} # in a mission: how it holds its ground, see enemy_ai.gd
	var asleep := false         # until the alarm reaches it

	func holds() -> bool:
		return orders.get("hold", false)


## A gun that stays where it stands. Whoever is on its cell can fire it.
class FixedGun:
	var id: int
	var key: String
	var cell: Vector2i
	var entry: Dictionary       # as in Unit.weapons; the rounds stay with the gun
	var band := -1              # the band that brings it, until then it is not there
	var here := true
	var wrecked := false


var data: GameData
var grid: VoxelGrid
var walk: WalkGrid
var bal: Ballistics
var units: Array = []
var bands: Array = []
var commander := -1         # the enemy leader who can rally broken bands (unit id), or -1
var rallies := 0            # made so far
var open_battle := true     # not the night raid: the fallen may be shamming, and a last handful gives up
var guns: Array = []        # FixedGun
var stages: Array = []      # the last turn of each speed bonus, see bonus.gd; empty = none
var goal: Goal = null       # what the mission asks for; null = break every band
var alarm_turn := -1        # when a sleeping camp was woken, or -1
var night: Dictionary = {}  # {sight_m, fires: [[cell, radius]]}; empty by day
var side_to_move := HOUSE
var turn := 1
var seed_value := 1
var shot_counter := 0
var outcome := ONGOING
var herd_panicked := false
var herd_exit := "n"
var momentum := 0
var ap_per_turn := 4
var house_wound_pct := 100              # above 100 the House is hurt worse, in auto battles
var upgrades: Array = []                # campaign: what the House's guns have been fitted with, see upgrades.json
var hard: Dictionary = {}            # the difficulty: an entry of data/difficulty.json
var real: Dictionary = {}            # data/realism.json if bullets and wounds are to be real here, else empty
var _spread_mult := 3.0
## Deployment: before the first turn the player may place House units inside
## the deployment zone. Only battles with a "deploy" block have this phase.
var deploying := false
var deploy_camp := Rect2i()             # cells, inclusive on both ends
var deploy_also := Rect2i()             # a second place to start from, in some missions
var deploy_ring_m := 6.0
var deploy_outside_may_enter := false
var deploy_home: Dictionary = {}        # unit id -> start cell
var _deploy_open := PackedInt32Array()  # walking distance from the start cells: keeps men off roofs
var roster: Array[int] = []             # ids of the House units the player may bring
var budget := 0                         # points to spend on them; 0 = no limit
var pools: Dictionary = {}              # campaign: pool -> men fit to fight; empty = no limit
var cannot_come: Dictionary = {}        # campaign: unit id -> "wounded" or "dead"


static func create(d: GameData, battle_key: String, map: VoxelGrid) -> BattleSim:
	var s := BattleSim.new()
	s._setup(d, battle_key, map)
	return s


func _setup(d: GameData, battle_key: String, map: VoxelGrid) -> void:
	data = d
	grid = map
	walk = WalkGrid.build(grid, data)
	bal = Ballistics.new(grid, data)
	ap_per_turn = int(data.rule("ap_per_turn"))
	_spread_mult = float(data.rule("combat_spread_mult"))
	var b: Dictionary = data.battles[battle_key]
	stages = b.get("stages", [])
	seed_value = int(b.get("seed", 1))
	upgrades = b.get("upgrades", [])
	for gd in b.get("guns", []):
		var gun := FixedGun.new()
		gun.id = guns.size()
		gun.key = gd["key"]
		gun.cell = Vector2i(int(gd["at"][0]), int(gd["at"][1]))
		gun.entry = _weapon_entry(gun.key, "")
		gun.entry["gun"] = gun.id
		if data.weapons[gun.key].has("carried"):
			gun.entry["left"] = int(gd.get("rounds", data.weapons[gun.key]["carried"]))
		gun.band = int(gd.get("band", -1))
		gun.here = gun.band < 0
		guns.append(gun)
	night = b.get("night", {})
	hard = data.level()
	real = data.realism if hard.get("realistic", false) else {}
	for h in b["house"]:
		var u := _make_house_unit(data.units[h["unit"]])
		_grow(u, h.get("stats", data.base_stats(h["unit"])), h.get("skills", []))
		if h.has("men"):
			_fit_out(u, int(h["men"]))
		u.name = h.get("name", u.name)
		u.waiting = h.get("reserve", false)
		u.cell = Vector2i(int(h["at"][0]), int(h["at"][1]))
		if not u.waiting or not walk.walkable(u.cell):     # a reserve finds room when it is brought in
			u.cell = _free_cell_near(u.cell)
		units.append(u)
		roster.append(u.id)
		if h.has("out"):
			cannot_come[u.id] = h["out"]
		deploy_home[u.id] = u.cell
	for h in b.get("guests", []):               # already there, whoever else comes
		var u := _make_house_unit(data.units[h["unit"]])
		u.name = h.get("name", u.name)
		u.bound = h.get("bound", false)
		u.cell = _free_cell_near(Vector2i(int(h["at"][0]), int(h["at"][1])))
		units.append(u)
	budget = int(b.get("budget", 0))
	pools = b.get("pools", {})
	for bd in b["bands"]:
		var band := Band.new()
		band.id = bands.size()
		band.key = bd["unit"]
		band.name = bd["name"]
		band.color = bd.get("color", "#ffffff")
		var def: Dictionary = data.units[band.key]
		band.kind = def["kind"]
		var centre := Vector2i(int(bd["at"][0]), int(bd["at"][1]))
		band.spawn = centre
		band.enter_turn = int(bd.get("enter_turn", 0))
		band.exit = bd.get("exit", "n")
		band.orders = bd.get("orders", {})
		band.asleep = band.orders.get("asleep", false)
		var posts: Array = bd.get("cells", [])
		var count := int(bd.get("count", def.get("members", 1)))
		for i in count:
			var key: String = band.key
			if i == 0 and bd.get("leader", false):
				key = "mahdist_leader"
			var u := _make_enemy_unit(data.units[key], band, i)
			if band.enter_turn > 0:
				u.waiting = true
				u.cell = Vector2i(-1, -1)
			else:
				u.cell = _free_cell_near(posts[i] if i < posts.size() else centre)
			u.asleep = band.asleep
			u.hidden = not night.is_empty()
			units.append(u)
			band.members.append(u.id)
			if key == "mahdist_leader":
				band.leader = u.id
		band.start_count = band.members.size()
		bands.append(band)
	_pick_commander()
	if b.has("herd"):
		var hd: Dictionary = b["herd"]
		herd_exit = hd.get("exit", "n")
		var def: Dictionary = data.units["horse"]
		for i in int(hd["count"]):
			var u := Unit.new()
			u.id = units.size()
			u.side = NEUTRAL
			u.key = "horse"
			u.name = "Horse %d" % (i + 1)
			u.kind = "horse"
			u.hp_max = int(def["hp_per_body"])
			u.hp = u.hp_max
			u.move_m = float(def["move_m"])
			u.radius = 0.5
			u.height = 1.7
			u.cell = _free_cell_near(Vector2i(int(hd["at"][0]), int(hd["at"][1])))
			units.append(u)
	var fielded := {}
	for u in living(HOUSE):
		fielded[u.id] = u.members
	_set_squads(squads_for(fielded))
	for u in units:
		_update_crouch(u)
	if b.has("goal"):
		goal = Goal.new(self, b["goal"])
	if b.has("deploy"):
		var dp: Dictionary = b["deploy"]
		var r: Array = dp["camp"]
		deploy_camp = Rect2i(int(r[0]), int(r[1]), int(r[2]) - int(r[0]) + 1, int(r[3]) - int(r[1]) + 1)
		if dp.has("also"):
			var r2: Array = dp["also"]
			deploy_also = Rect2i(int(r2[0]), int(r2[1]), int(r2[2]) - int(r2[0]) + 1, int(r2[3]) - int(r2[1]) + 1)
		deploy_ring_m = float(dp.get("ring_m", 6.0))
		deploy_outside_may_enter = bool(dp.get("outside_may_enter", false))
		_deploy_open = walk.search(deploy_home.values(), WalkGrid.INF - 1, {})["dist"]
		deploying = true
		var teams := living(HOUSE).filter(func(x): return x.squad >= 0 and deploys_in_camp(x))
		for u in teams:
			u.waiting = true
		for u in teams:
			u.waiting = false
			_post_near_nco(u)
	_start_turn(HOUSE)
	if not deploying:
		plan_enemy()


# --- unit setup ----------------------------------------------------------------

func _make_house_unit(def: Dictionary) -> Unit:
	var u := Unit.new()
	u.id = units.size()
	u.side = HOUSE
	u.key = def["key"]
	u.name = def["name"]
	u.kind = def["kind"]
	u.innate = def.get("abilities", ["overwatch"])
	u.abilities = u.innate.duplicate()
	u.heroic = def.get("heroic", "")
	u.base_nerve = int(def.get("nerve", 12))
	u.support_fire = def.get("support_fire", false)
	u.nco = def.get("nco", false)
	u.dressings = int(def.get("dressings", 0))
	u.sticks = int(def.get("sticks", 0))
	u.grenades = int(def.get("grenades", 0))
	_fit_out(u, def["members"].size())
	return u


## Gives a House unit its stats and what it has learned.
func _grow(u: Unit, stats: Dictionary, skills: Array) -> void:
	u.stats = stats
	_learn(u, skills)
	_apply_stats(u)


## Says who serves in a House unit, the lead man first ({name, stats}): the team gets
## their average, he alone leads, and the skills are his. Only before the battle.
func set_crew(u: Unit, men: Array, skills: Array, veteran := 0) -> void:
	u.men = men
	u.veteran = veteran
	u.stats = men[0]["stats"].duplicate()
	for stat in u.stats:
		if stat != "leadership":
			u.stats[stat] = men.reduce(func(sum, m): return sum + m["stats"][stat], 0.0) / men.size()
	_learn(u, skills)
	_fit_out(u, u.members)
	_update_crouch(u)


func _learn(u: Unit, skills: Array) -> void:
	u.skills = skills
	u.perks = {}
	u.abilities = u.innate.duplicate()
	for k in skills:
		var effect: Dictionary = data.skills[k]["effect"]
		u.perks.merge(effect)
		if effect.has("grants"):
			_grant(u, effect["grants"])
	for k in upgrades:
		var up: Dictionary = data.upgrades[k]
		if up.has("grants") and up["weapons"].has(data.units[u.key]["members"][0].get("weapon", "")):
			_grant(u, up["grants"])
	u.steadiness = float(u.perks.get("steadiness", 1.0))


## A weapon as the House has it, with its upgrades. The enemy's have none.
func gear(key: String) -> Dictionary:
	return data.weapon_with(key, upgrades)


func _grant(u: Unit, ability: String) -> void:
	if not u.abilities.has(ability):
		u.abilities.append(ability)


## Points of a stat above (or below) the average, times what each is worth. man: that
## man's own rather than the team's.
func stat_bonus(u: Unit, stat: String, man := -1) -> float:
	return stat_points(u, stat, man) * float(data.stat(stat)["per_point"])


func stat_points(u: Unit, stat: String, man := -1) -> float:
	var average := float(data.growth["average"])
	var stats: Dictionary = u.men[man]["stats"] if man >= 0 and man < u.men.size() else u.stats
	return float(stats.get(stat, average)) - average


## On top of a unit just fitted out.
func _apply_stats(u: Unit) -> void:
	u.hp_per_man += int(stat_bonus(u, "toughness"))
	u.hp_max = u.hp_per_man * u.members
	u.hp = u.hp_max
	u.move_m += stat_bonus(u, "stamina")
	u.nerve_max = u.base_nerve + u.veteran + roundi(stat_bonus(u, "grit"))
	u.nerve = u.nerve_max


## Gives a House unit this many men (within its limits), fresh and fully loaded.
func _fit_out(u: Unit, men: int) -> void:
	var def: Dictionary = data.units[u.key]
	var team: Array = def["members"].duplicate()
	men = clampi(men, team.size(), max_men(u))
	while team.size() < men:
		team.append(def["extra_man"]["member"])
	u.members = men
	u.hp_per_man = int(def.get("hp_per_body", data.rule("house_hp_per_body")))
	u.stand_height = float(def.get("height_m", 1.8))
	u.hp_max = u.hp_per_man * men
	u.hp = u.hp_max
	u.weapons.clear()
	u.armour = {}
	u.wi = 0
	u.axes = 0
	u.shield = {}
	_update_radius(u)
	var slowest := 999.0
	var seen := {}                  # weapon key -> its entry
	for m in team:
		var kg := float(data.rule("base_kit_kg"))
		if not m.has("weapon"):
			slowest = minf(slowest, _move_for_load(kg))
			continue
		var wd := gear(m["weapon"])
		kg += _kg(wd.get("weight_kg"))
		if m.has("melee"):
			u.melee = data.weapons[m["melee"]]
			kg += _kg(u.melee.get("weight_kg"))
		if m.has("axe"):
			u.melee = data.weapons[m["axe"]]
			u.axes += 1
			kg += _kg(u.melee.get("weight_kg"))
		if m.has("shield"):
			u.slung = data.armour[m["shield"]]
			kg += _kg(u.slung.get("weight_kg"))
		if m.has("armour"):
			kg += _kg(data.armour[m["armour"]].get("weight_kg"))
			_put_on(u, m["armour"])
		if m.has("sidearm"):
			kg += _kg(gear(m["sidearm"]).get("weight_kg"))
		slowest = minf(slowest, _move_for_load(kg))
		if not seen.has(m["weapon"]):
			var ammo_key: String = ""
			if m.has("ammo"):
				ammo_key = m["ammo"][0]
			elif wd.has("ammo"):
				ammo_key = wd["ammo"][0]
			seen[m["weapon"]] = _weapon_entry(m["weapon"], ammo_key)
			u.weapons.append(seen[m["weapon"]])
		else:
			seen[m["weapon"]]["men"] += 1
	if team[0].has("sidearm"):                   # last, so weapons[1] is still what the riflemen fire
		u.weapons.append(_weapon_entry(team[0]["sidearm"], ""))
	u.move_m = slowest
	_apply_stats(u)


## Armour protects only the parts it covers. A team counts the best it has.
func _put_on(u: Unit, key: String) -> void:
	for zone in data.armour[key]["zones"]:
		u.armour[zone] = maxi(u.armour.get(zone, 0), int(data.armour[key]["resistance"]))


func min_men(u: Unit) -> int:
	return data.units[u.key]["members"].size()


## How many men it has unless the player says otherwise.
func standard_men(u: Unit) -> int:
	return int(data.units[u.key].get("standard_men", min_men(u)))


func max_men(u: Unit) -> int:
	return int(data.units[u.key].get("extra_man", {}).get("max_men", min_men(u)))


func _update_radius(u: Unit) -> void:
	u.radius = 0.3 + float(data.rule("team_radius_per_man_m")) * maxi(0, u.standing() - 1)


func _make_enemy_unit(def: Dictionary, band: Band, i: int) -> Unit:
	var u := Unit.new()
	u.id = units.size()
	u.side = ENEMY
	u.key = def["key"]
	u.name = "%s %d" % [band.name, i + 1]
	u.kind = def["kind"]
	u.band = band.id
	u.hp_max = int(def.get("hp_per_body", 60)) * int(hard["hp_pct"]) / 100
	if not real.is_empty():
		u.hp_max = mini(u.hp_max, int(real["wounds"]["max_hp"]))
	u.hp = u.hp_max
	u.move_m = float(def.get("gallop_m", def.get("move_m", 16)))
	u.nerve_max = int(def.get("nerve", 12))
	u.nerve = u.nerve_max
	u.steadiness = float(def.get("suppression_threshold_mult", 1.0))
	if def.get("armour") != null:
		_put_on(u, def["armour"])
	if def.has("shield") and i * int(def["shield_pct"]) % 100 < int(def["shield_pct"]):      # spread evenly through the band
		u.shield = data.armour[def["shield"]]
	for wk in def["weapons"]:
		var wd: Dictionary = data.weapons[wk]
		if wd.get("melee", false):
			if u.melee.is_empty() or float(wd["reach_m"]) > float(u.melee["reach_m"]):
				u.melee = wd
		elif wk != "throwing_spear":
			u.weapons.append(_weapon_entry(wk, ""))
	if u.kind == "riders":
		u.radius = 0.6
		u.height = 2.5
	return u


func _weapon_entry(key: String, ammo_key: String) -> Dictionary:
	var wd := gear(key)
	var mag := int(wd.get("magazine", 1)) + int(wd.get("chamber", 0))
	return {"key": key, "w": wd, "ammo": data.ammo.get(ammo_key, {}), "mag": mag, "mag_max": mag, "men": 1}   # mag: rounds left per man


func _kg(v) -> float:
	return 4.0 if v == null else float(v)


func _move_for_load(kg: float) -> float:
	for band in data.rule("move_bands"):
		if kg <= float(band["max_kg"]):
			return float(band["move_m"])
	return 4.0


# --- queries --------------------------------------------------------------------

func unit(id: int) -> Unit:
	return units[id]


func unit_at(c: Vector2i) -> Unit:
	for u in units:
		if u.active() and u.cell == c:
			return u
	return null


func living(side: int) -> Array:
	return units.filter(func(u): return u.side == side and u.active())


func feet(u: Unit) -> Vector3:
	return walk.world_pos(u.cell)


## Where shooters aim: the chest, or head and shoulders above cover.
func aim_point(u: Unit) -> Vector3:
	if u.posture() != STAND:
		return feet(u) + Vector3(0, u.height - (0.1 if u.posture() == PRONE else 0.2), 0)
	return feet(u) + Vector3(0, u.height * 0.65, 0)


func eye(u: Unit) -> Vector3:
	return feet(u) + Vector3(0, u.height - 0.15, 0)


func distance_m(a: Unit, b: Unit) -> float:
	return Vector2(a.cell - b.cell).length()


func leg_cost(u: Unit) -> int:
	return maxi(1, int(move_now(u) * 10.0 / 4.0))


## Metres in a full turn of moving, in his stance and with the wounds he has. A team
## helps its lame along, so each of them slows it by his share.
func move_now(u: Unit) -> float:
	return u.move_m * float(stance_rule(u.stance)["move_pct"]) / 100.0 * (1.0 - u.share(u.hurt_legs) * (1.0 - float(data.rule("leg_wound_move_pct")) / 100.0))


## What a stance does: see "stances" in rules.json.
func stance_rule(stance: int) -> Dictionary:
	return data.rule("stances")[STANCES[stance]]


func can_see(a: Unit, b: Unit) -> bool:
	return not b.hidden and bal.clear_line(eye(a), aim_point(b))


## Cells the unit can reach with its AP left: {dist, prev} plus "legs" per cell.
func reachable(u: Unit) -> Dictionary:
	return walk.search([u.cell], move_budget(u) * leg_cost(u), _occupied_except(u))


## The way a unit takes to a cell of its reachable(), its own cell first.
func route(result: Dictionary, c: Vector2i) -> Array:
	return walk.path_to(result, c)


## AP the unit can spend on moving: its own plus any free movement.
func move_budget(u: Unit) -> int:
	if u.bound:
		return 0
	return u.ap + u.free_move_ap


func move_ap(u: Unit, result: Dictionary, c: Vector2i) -> int:
	var d: int = result["dist"][walk.idx(c)]
	if d >= WalkGrid.INF or d == 0:
		return -1
	return ceili(float(d) / leg_cost(u))


func shot_ap(u: Unit) -> int:
	var w: Dictionary = u.weapon()["w"]
	if w.has("ap_per_burst"):
		return int(w["ap_per_burst"])
	if u.shooters(u.wi) > 1:
		return int(data.rule("volley_ap"))
	return int(w.get("ap_per_shot", 1)) + int(w.get("pump_ap", 0))


func reload_ap(u: Unit) -> int:
	var w: Dictionary = u.weapon()["w"]
	var r: Dictionary = w.get("reload", {})
	var ap := int(r.get("ap", 2))
	if r.has("swap_magazine_ap"):
		ap = int(r["swap_magazine_ap"])
	elif r.has("swap_box_ap"):
		ap = int(r["swap_box_ap"])
	elif r.has("shells_per_ap"):
		var rate := int(r["shells_per_ap"])
		if u.standing() > 1:
			rate = int(r.get("with_loader_shells_per_ap", rate))
		ap = mini(ap_per_turn, ceili(float(u.weapon()["mag_max"] - u.weapon()["mag"]) / rate))
	elif r.has("rounds_per_ap"):
		ap = ceili(float(u.weapon()["mag_max"]) / int(r["rounds_per_ap"]))
	return maxi(1, ap + int(_specialty(u).get("reload_ap", 0)) + int(u.perks.get("reload_ap", 0)))


# --- squads -----------------------------------------------------------------------

## The NCO whose bonuses the unit has right now: its own, on his feet and close by.
func led_by(u: Unit) -> Unit:
	if u.squad < 0:
		return null
	var nco: Unit = units[u.squad]
	return nco if nco.active() and distance_m(u, nco) <= squad_range(nco) else null


## How far an NCO's bonuses reach.
func squad_range(nco: Unit) -> float:
	return float(data.rule("squad_range_m")) + stat_bonus(nco, "leadership")


## Nerve a team near this NCO regains each turn.
func squad_nerve(nco: Unit) -> int:
	return int(data.rule("squad_nerve_per_turn")) + int(nco.perks.get("squad_nerve", 0))


## The teams under an NCO that are still in the fight.
func squad_of(nco: Unit) -> Array:
	return living(HOUSE).filter(func(x): return x.squad == nco.id)


## What the NCO adds to his own kind of team (see house_ncos.json); empty for
## other teams and for anyone too far from him.
func _specialty(u: Unit) -> Dictionary:
	var nco := led_by(u)
	if nco == null:
		return {}
	var leads: Dictionary = data.units[nco.key]["leads"]
	return leads if leads["units"].has(u.key) or nco.perks.get("leads_all", false) else {}


## Which NCO leads each team of a line-up (team id -> NCO id, or -1 if nobody has
## room). wanted: the player's own choices, kept wherever they are possible. The
## other teams go to an NCO of their kind, then to whoever has fewest teams.
func squads_for(picks: Dictionary, wanted := {}) -> Dictionary:
	var room := {}
	for id in picks:
		if units[id].nco:
			room[id] = int(data.rule("squad_max_teams"))
	var out := {}
	var left: Array = []
	for id in picks:
		if units[id].kind != "team":
			continue
		var w: int = wanted.get(id, -1)
		if room.get(w, 0) > 0:
			out[id] = w
			room[w] -= 1
		else:
			left.append(id)
	for own_kind in [true, false]:
		for id in left:
			if out.get(id, -1) >= 0:
				continue
			out[id] = -1
			for n in room:
				if own_kind and not data.units[units[n].key]["leads"]["units"].has(units[id].key):
					continue
				if room[n] > 0 and (out[id] < 0 or room[n] > room[out[id]]):
					out[id] = n
			if out[id] >= 0:
				room[out[id]] -= 1
	return out


func _set_squads(squads: Dictionary) -> void:
	for id in roster:
		units[id].squad = squads.get(id, -1)


## An NCO moved or fell, so men pinned or not by his presence may change posture.
func _squad_changed(nco: Unit) -> void:
	for x in squad_of(nco):
		_update_crouch(x)


## How each NCO who fought comes out of a finished battle (unit id -> "fit",
## "wounded" or "dead"). One who went down is usually only wounded, and always if
## the medic got to him. The same
## battle always gives the same answer. death_mult: a surgeon lowers it.
func nco_fates(death_mult := 1.0) -> Dictionary:
	var out := {}
	if outcome == ONGOING:
		return out
	for id in roster:
		var u: Unit = units[id]
		if not u.nco or u.waiting:
			continue
		var pct := int(death_pct(u.felled_by, u.saved > 0, int(data.rule("nco_death_pct_won" if outcome == WON else "nco_death_pct_lost"))) * death_mult)
		if u.alive or pct == 0 or u.perks.get("survives", false):
			out[id] = "fit" if u.alive else "wounded"
			continue
		var rng := SimRng.new(SimRng.mix(seed_value) ^ SimRng.mix(0x4C0 + shot_counter * 31 + id))
		out[id] = "dead" if rng.range_int(100) < pct else "wounded"
	return out


## The chance that a man who went down is dead, by what hit him, if the medic got to him
## or not, and the usual chance for one he did not. What the difficulty says, goes.
func death_pct(part: String, seen_to: bool, usual: int) -> int:
	if real.is_empty():
		return int(hard["checked_death_pct"]) if seen_to else mini(95, usual * int(hard["death_pct"]) / 100)
	var p: Dictionary = real["wounds"]["parts"][part if part != "" else "body"]
	return int(p["dies_pct"]) if seen_to else mini(95, int(p["dead_at_once_pct"]) + 2 * int(p["dies_pct"]) + (0 if outcome == WON else 20))


## What stays with a man who went down and lived: an injury of difficulty.json, or {}.
func lasting_injury(part: String, rng: SimRng) -> Dictionary:
	var all: Array = data.difficulties["injuries"]
	if real.is_empty():
		var pct := int(hard["checked_injury_pct"])
		return all[rng.range_int(all.size())] if pct > 0 and rng.range_int(100) < pct else {}
	var p: Dictionary = real["wounds"]["parts"][part if part != "" else "body"]
	return _injury(p["injury"]) if rng.range_int(100) < int(p["injury_pct"]) else {}


## The same for one who came home on his own feet with a wounded arm or leg.
func walking_injury(part: String, rng: SimRng) -> Dictionary:
	return {} if real.is_empty() or rng.range_int(100) >= int(real["wounds"]["walking_injury_pct"]) else _injury(real["wounds"]["parts"][part]["injury"])


func _injury(name: String) -> Dictionary:
	for i in data.difficulties["injuries"]:
		if i["name"] == name:
			return i
	return {}


## A mission that settles for itself what becomes of each man says so here: unit id ->
## {state, injury}, see MineSim. Empty: the campaign decides.
func own_fates() -> Dictionary:
	return {}


# --- deployment -------------------------------------------------------------------

## Points for a unit with this many men.
func unit_cost(u: Unit, men: int) -> int:
	var def: Dictionary = data.units[u.key]
	return int(def.get("cost", 0)) + (men - min_men(u)) * int(def.get("extra_man", {}).get("cost", 0))


## picks: unit id -> men.
func lineup_cost(picks: Dictionary) -> int:
	var sum := 0
	for id in picks:
		sum += unit_cost(units[id], picks[id])
	return sum


## Fit men each pool still has once a line-up is manned; empty with no limit.
func men_left(picks: Dictionary) -> Dictionary:
	var out := pools.duplicate()
	if not out.is_empty():
		for id in picks:
			var def: Dictionary = data.units[units[id].key]
			out[Campaign.pool_of(def)] -= Campaign.pool_need(def, picks[id])
	return out


## Why this line-up won't do, or "". squads: team id -> NCO id, where chosen.
func lineup_problem(picks: Dictionary, squads := {}) -> String:
	if not deploying:
		return "the battle has started"
	if picks.is_empty():
		return "pick at least one unit"
	for id in picks:
		if not roster.has(id) or picks[id] < min_men(units[id]) or picks[id] > max_men(units[id]):
			return "not on the roster"
		if cannot_come.has(id):
			return "%s is %s" % [units[id].name, cannot_come[id]]
	var spare := men_left(picks)
	for pool in spare:
		if spare[pool] < 0:
			return "only %d %s fit to fight" % [pools[pool], {"man": "men are", "scout": "scouts are"}[pool]]
	if budget > 0 and lineup_cost(picks) > budget:
		return "over budget"
	if squads_for(picks, squads).values().has(-1):
		return "every team needs an NCO, who can lead %d" % int(data.rule("squad_max_teams"))
	return ""


## Picks which roster units take part and with how many men (id -> men), and who
## leads each team (team id -> NCO id; see squads_for for the rest). The others
## stay behind. Units already picked keep their place. Returns the events, empty
## if refused or if nobody came, went or changed size.
func set_lineup(picks: Dictionary, squads := {}) -> Array:
	if lineup_problem(picks, squads) != "":
		return []
	_set_squads(squads_for(picks, squads))
	var ev: Array = []
	for id in roster:
		if units[id].active() and not picks.has(id):
			units[id].waiting = true
			ev.append({"t": "bench", "id": id})
	var ncos_first := roster.filter(func(id): return units[id].nco) + roster.filter(func(id): return not units[id].nco)
	for id in ncos_first:
		var u: Unit = units[id]
		if not picks.has(id) or (u.active() and u.members == picks[id]):
			continue
		_fit_out(u, picks[id])
		if u.waiting:
			u.cell = deploy_home[id]
			u.waiting = false
			_post_near_nco(u)
		_update_crouch(u)
		ev.append({"t": "place", "id": id, "cell": u.cell})
	return ev


## Puts a unit on a free starting post: a team on the one nearest its NCO if that
## is within his reach, anyone else on the one nearest his own. Failing that, on
## a cell near there, clear of the others if possible.
func _post_near_nco(u: Unit) -> void:
	var near: Vector2i = deploy_home[u.id]
	var posts: Array = [near]
	var reach := 999.0
	if deploys_in_camp(u):
		posts = deploy_home.values()
		if u.squad >= 0 and deploys_in_camp(units[u.squad]):
			near = units[u.squad].cell
			reach = squad_range(units[u.squad])
	var others := living(HOUSE).filter(func(x): return x != u)
	for spot in [[posts, 1.0, reach], [deploy_cells(u), 3.0, reach], [deploy_cells(u), 1.0, 999.0]]:
		var best := Vector2i(-1, -1)
		var best_d: float = spot[2] + 0.01
		for c in spot[0]:
			var d := Vector2(c - near).length()
			if d >= best_d or not deploy_allowed(u, c) or others.any(func(x): return Vector2(c - x.cell).length() < spot[1]):
				continue
			var there := unit_at(c)
			if there != null and there.side != HOUSE:
				continue                      # a horse
			best = c
			best_d = d
		if best.x >= 0:
			u.cell = best
			_update_crouch(u)
			return


## True if the unit started inside the camp (and so deploys anywhere in it).
func deploys_in_camp(u: Unit) -> bool:
	return _in_a_camp(deploy_home.get(u.id, u.cell))


func _in_a_camp(c: Vector2i) -> bool:
	return deploy_camp.has_point(c) or deploy_also.has_point(c)


## May this House unit be placed on cell c during deployment? Ignores who
## stands there now; see deploy_place for stacking.
func deploy_allowed(u: Unit, c: Vector2i) -> bool:
	if not deploying or u.side != HOUSE or not roster.has(u.id) or not u.active() or not walk.walkable(c) or _deploy_open[walk.idx(c)] >= WalkGrid.INF:
		return false
	var in_camp := _in_a_camp(c)
	if deploys_in_camp(u):
		return in_camp
	if in_camp and deploy_outside_may_enter:
		return true
	var home: Vector2i = deploy_home.get(u.id, u.cell)
	return not in_camp and Vector2(c - home).length() <= deploy_ring_m


## Every cell the unit may be deployed to (occupied or not).
func deploy_cells(u: Unit) -> Array:
	var out: Array = []
	if not deploying:
		return out
	var home: Vector2i = deploy_home.get(u.id, u.cell)
	var area := deploy_camp if deploy_also.size == Vector2i.ZERO else deploy_camp.merge(deploy_also)
	var ring := int(ceil(deploy_ring_m))
	if not deploys_in_camp(u):
		var around := Rect2i(home - Vector2i(ring, ring), Vector2i(ring * 2 + 1, ring * 2 + 1))
		area = around.merge(deploy_camp) if deploy_outside_may_enter else around
	for z in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := Vector2i(x, z)
			if deploy_allowed(u, c):
				out.append(c)
	return out


## Puts a House unit on cell c. A cell held by another House unit swaps the
## two if each is allowed on the other's cell; any other unit blocks it.
## Returns the events (empty if refused). Costs no AP.
func deploy_place(u: Unit, c: Vector2i) -> Array:
	if not deploy_allowed(u, c) or c == u.cell:
		return []
	var other := unit_at(c)
	if other != null:
		if other.side != HOUSE or not deploy_allowed(other, u.cell):
			return []
		other.cell = u.cell
		u.cell = c
		_update_crouch(u)
		_update_crouch(other)
		return [{"t": "place", "id": u.id, "cell": c}, {"t": "place", "id": other.id, "cell": other.cell}]
	u.cell = c
	_update_crouch(u)
	return [{"t": "place", "id": u.id, "cell": c}]


## Ends deployment. From here the normal rules apply.
func start_battle() -> Array:
	if not deploying:
		return []
	deploying = false
	_start_turn(HOUSE)
	plan_enemy()
	return [{"t": "log", "text": "Deployment done. The battle begins."}]


# --- player actions ---------------------------------------------------------------

func move_to(u: Unit, c: Vector2i) -> Array:
	if not _can_act(u):
		return []
	var r := reachable(u)
	var cost := move_ap(u, r, c)
	if cost < 0 or cost > move_budget(u):
		return []
	var path := route(r, c)
	var free := mini(cost, u.free_move_ap)
	u.free_move_ap -= free
	u.ap -= cost - free
	u.in_cover = false
	u.aimed = false
	var ev: Array = []
	var from := 0
	for i in range(1, path.size()):
		u.cell = path[i]
		var x := _shammer_near(u.cell)
		if x == null:
			continue
		_update_crouch(u)
		ev.append({"t": "move", "id": u.id, "path": path.slice(from, i + 1)})
		ev.append({"t": "group"})
		ev.append_array(_spring_up(x, u))
		from = i
		if not u.active() or outcome != ONGOING:
			return ev
	u.cell = c
	turn_to(u, path[-2])
	_update_crouch(u)
	if u.nco:
		_squad_changed(u)
	if from < path.size() - 1 or ev.is_empty():
		ev.append({"t": "move", "id": u.id, "path": path.slice(from)})
	ev.append_array(_after_step(u))
	return ev


## He has come from this cell, and faces the way he went.
func turn_to(u: Unit, from: Vector2i) -> void:
	if from != u.cell:
		u.facing = Vector2(u.cell - from).normalized()


## What a House unit's new place brings: someone in the dark is seen, a place is looked
## over or taken, or he has got away.
func _after_step(u: Unit) -> Array:
	var ev := look_round()
	if goal != null:
		ev.append_array(goal.after_house(u))
		_check_outcome()
	return ev


## Why a unit can't change to this stance now, or "".
func stance_problem(u: Unit, stance: int) -> String:
	if u.side != HOUSE or not u.active() or not (deploying or _can_act(u)):
		return "not now"
	if u.stance == stance:
		return "already %s" % stance_rule(stance)["name"].to_lower()
	if u.ap < stance_ap():
		return "not enough AP"
	return ""


## AP to change stance. Free while deploying.
func stance_ap() -> int:
	return 0 if deploying else int(data.rule("stance_ap"))


## Stand up, kneel or lie down. He keeps the stance until he changes it, and moves in it.
func set_stance(u: Unit, stance: int) -> Array:
	if stance_problem(u, stance) != "":
		return []
	u.ap -= stance_ap()
	u.stance = stance
	u.aimed = false
	_update_crouch(u)
	return [{"t": "stance", "id": u.id, "stance": stance}]


func reload(u: Unit) -> Array:
	if not _can_act(u) or u.weapons.is_empty():
		return []
	var e: Dictionary = u.weapon()
	var cost := reload_ap(u)
	if e["mag"] >= e["mag_max"] or cost > u.ap or out_of_rounds(e):
		return []
	u.ap -= cost
	u.aimed = false
	load_weapon(e)
	return [{"t": "reload", "id": u.id}, {"t": "log", "text": "%s reloads (%d AP)." % [u.name, cost]}]


## A field gun has only the shells that came with it.
func out_of_rounds(e: Dictionary) -> bool:
	return e.has("left") and e["left"] <= 0


func load_weapon(e: Dictionary) -> void:
	e["mag"] = e["mag_max"]
	if e.has("left"):
		e["left"] -= 1


func switch_weapon(u: Unit) -> void:
	if u.weapons.size() > 1:
		u.wi = (u.wi + 1) % u.weapons.size()
		u.aimed = false


## Why the weapon in hand can't be fired at this target now, or "".
func shot_problem(u: Unit, target: Unit) -> String:
	if target.hidden:
		return "nobody can see him"
	if u.hands_full(u.wi):
		return "sling the shield first"
	if u.weapon()["mag"] <= 0:
		return "no shells left" if out_of_rounds(u.weapon()) else "reload first"
	if shot_ap(u) > u.ap:
		return "not enough AP"
	if u.posture() == PRONE and not can_see(u, target):
		return "too low to see over what is in the way"
	return ""


## Fires the unit's current weapon at a target figure.
func shoot(u: Unit, target: Unit) -> Array:
	if not _can_act(u) or u.weapons.is_empty() or not target.active():
		return []
	if shot_problem(u, target) != "":
		return []
	u.ap -= shot_ap(u)
	return _fire(u, target, [target], 1)


## Fires the weapon in hand, whoever's turn it is; the caller has paid the AP.
## aims: the men a burst is spread across (just the target for a normal shot).
## points: suppression each round puts on enemies it passes close to.
## each: rounds from every rifle (more than one only for Burst).
func _fire(u: Unit, target: Unit, aims: Array, points: int, each := 1) -> Array:
	turn_to_foe(u, target)
	var lead := u.wi
	var name_fired: String = u.weapon()["w"]["name"]
	var events: Array = []
	var shots := _shots_for(u, each)
	var volley: bool = shots.size() > 1 and not u.weapon()["w"].has("rounds_per_burst")
	if volley and aims.size() == 1:
		aims = _band_near(u, target, float(data.rule("volley_shift_m")))
	if volley:
		u.weapon()["mag"] -= mini(each, u.weapon()["mag"])
	if u.support_fire and u.wi == 0 and u.weapons.size() > 1 and not u.has_sidearm(1) and not u.supported and u.weapons[1]["mag"] > 0:
		u.supported = true
		u.weapons[1]["mag"] -= 1
		for i in mini(u.standing() - int(u.weapons[0]["men"]), int(u.weapons[1]["men"])):
			shots.append({"wi": 1, "man": int(u.weapons[0]["men"]) + i, "r": 0})
	var destroyed: Array = []
	var hits_on_target := 0
	var ends: Array = []
	var horse_hit := false
	if not u.weapon()["w"].get("silent", false):
		events.append_array(raise_alarm())
	var caught := _comrades_caught(u, target, SimRng.for_shot(seed_value ^ COMRADE_SALT, shot_counter))
	for i in shots.size():
		u.wi = shots[i]["wi"]
		var r: int = shots[i]["r"]
		var e: Dictionary = u.weapon()
		if u.wi == lead and not volley:
			e["mag"] -= 1
		var rng := SimRng.for_shot(seed_value, shot_counter)
		shot_counter += 1
		var aimed: Unit = target
		if volley or u.wi != lead:
			for x in aims:              # each man takes the nearest still standing
				if x.active():
					aimed = x
					break
		elif aims[r % aims.size()].active():
			aimed = aims[r % aims.size()]
		for res in _fire_round(u, aimed, r, rng, true, caught, shots[i]["man"]):
			var path: Array = res.get("path", [res["from"], res["end"]])
			events.append({"t": "shot", "id": u.id, "target": target.id, "round": shot_counter, "man": shots[i]["man"], "weapon": e["key"], "from": res["from"], "to": path[1], "path": path})
			ends.append(res["end"])
			destroyed.append_array(res["voxels"])
			for h in res["hits"]:
				var victim: Unit = units[h[0]]
				if h[2] == "shield":
					events.append({"t": "block", "id": victim.id})
					continue
				if victim.side == NEUTRAL:
					horse_hit = true
				elif victim.side == u.side:
					if not caught.erase(victim.id):
						continue        # one wound at most, however many rounds or pellets
					events.append({"t": "log", "text": "%s is hit by %s's fire!" % [victim.name, u.name]})
				if res.get("skipped", []).has(victim.id):
					events.append({"t": "log", "text": "The round skipped off and hit %s." % victim.name})
				if victim == target:
					hits_on_target += 1
				events.append_array(_wound(victim, _bullet_wound(e, h, victim), u, h[2]))
			if not e["w"].get("silent", false):
				for n in path.size() - 1:
					events.append_array(_suppress_along(u.side, path[n], path[n + 1], points if n == 0 else points / 2))
			if e["w"].has("blast"):
				events.append_array(_explode(res["end"], e["w"]["blast"], u))
	u.wi = lead
	u.shots_this_turn += 1
	u.aimed = false
	if not destroyed.is_empty():
		walk.update_voxels(destroyed)
		for x in units:
			_update_crouch(x)
		events.append({"t": "walls"})
	events.append_array(_after_attack(u, target, hits_on_target > 0))
	var label := "hits" if hits_on_target != 1 else "hit"
	events.append({"t": "log", "text": "%s fires the %s at %s: %d %s." % [u.name, name_fired, target.name, hits_on_target, label]})
	events.append_array(_check_morale())
	events.append_array(_panic_from_shot(u, ends, horse_hit))
	_check_outcome()
	return events


func turn_to_foe(u: Unit, foe: Unit) -> void:
	if foe.cell != u.cell:
		u.facing = Vector2(foe.cell - u.cell).normalized()


## The rounds one trigger pull of the weapon in hand sends: a burst from one
## gun, or one round (or each) from every man who carries this rifle.
func _shots_for(u: Unit, each := 1) -> Array:
	var out: Array = []
	var w: Dictionary = u.weapon()["w"]
	var first := u.first_shooter(u.wi)
	if w.has("rounds_per_burst"):
		for r in mini(int(w["rounds_per_burst"]), maxi(u.weapon()["mag"], 1)):
			out.append({"wi": u.wi, "man": first, "r": r})
	else:
		for r in clampi(each, 1, maxi(u.weapon()["mag"], 1)):
			for i in u.shooters(u.wi):
				out.append({"wi": u.wi, "man": first + i, "r": r})
	return out


## The herd bolts when a horse is hit, a shot is fired within PANIC_RADIUS_M
## of one, or a bullet lands within 3 m of one.
func _panic_from_shot(shooter: Unit, ends: Array, horse_hit: bool) -> Array:
	if herd_panicked:
		return []
	var scare := horse_hit
	for hz in units:
		if scare:
			break
		if hz.side != NEUTRAL or not hz.active():
			continue
		if distance_m(shooter, hz) <= PANIC_RADIUS_M:
			scare = true
		for e in ends:
			if feet(hz).distance_to(e) <= 3.0:
				scare = true
	return _panic() if scare else []


func _panic() -> Array:
	herd_panicked = true
	return [{"t": "log", "text": "The horses panic and stampede!"}]


func _panic_from_enemies() -> Array:
	if herd_panicked:
		return []
	for hz in units:
		if hz.side != NEUTRAL or not hz.active():
			continue
		for e in living(ENEMY):
			if distance_m(e, hz) <= PANIC_RADIUS_M:
				return _panic()
	return []


## Chance (0..1) that the next action hits the target at least once, the chance that it
## kills, and the expected number of hits. Uses the same trace as a real shot, damaging nothing.
func hit_estimate(u: Unit, target: Unit, aimed := u.aimed) -> Dictionary:
	var was := u.aimed
	u.aimed = aimed                 # to show what Aim would do before it is paid for
	var out := _estimate(u, target)
	u.aimed = was
	return out


func _estimate(u: Unit, target: Unit) -> Dictionary:
	if u.weapons.is_empty():
		return {"chance": 0.0, "kill": 0.0, "expected": 0.0, "rounds": 0}
	var burst: bool = u.weapon()["w"].has("rounds_per_burst")
	var shots := _shots_for(u)
	var rounds := shots.size()
	var samples := HIT_SAMPLES if rounds < 10 else BURST_SAMPLES
	var any := 0
	var kills := 0
	var total := 0
	var aim := _aim_at(u, target)
	for s in samples:
		var hit_this := false
		var hp := target.hp
		var caught := _comrades_caught(u, target, SimRng.new(COMRADE_SALT + s * 131 + u.id * 1009 + target.id * 17))
		for r in rounds:
			var rng := SimRng.new(0x51A7 + s * 131 + r * 7 + u.id * 1009 + target.id * 17)
			for res in _fire_round(u, target, r if burst else 0, rng, false, caught, shots[r]["man"], aim):
				for h in res["hits"]:
					if h[0] == target.id and h[2] != "shield":
						total += 1
						hp -= _bullet_wound(u.weapon(), h, target)
						hit_this = true
		if hit_this:
			any += 1
		if hp <= 0:
			kills += 1
	return {"chance": float(any) / samples, "kill": float(kills) / samples, "expected": float(total) / samples, "rounds": rounds}


func end_turn() -> Array:
	if deploying or outcome != ONGOING or side_to_move != HOUSE:
		return []
	var events: Array = [{"t": "log", "text": "-- Enemy turn %d --" % turn}]
	_rest()
	events.append_array(_bleed(HOUSE))
	_start_turn(ENEMY)
	events.append_array(wake_bands())
	events.append_array(_bring_in_waves())
	events.append_array(EnemyAI.new(self).run())
	events.append_array(_bleed(ENEMY))
	events.append_array(_panic_from_enemies())
	if herd_panicked and not living(NEUTRAL).is_empty():
		events.append_array(EnemyAI.new(self).stampede())
		events.append({"t": "group"})
	events.append_array(_check_morale())
	if goal != null:
		events.append_array(goal.after_enemy())
	_check_outcome()
	if outcome == ONGOING:
		turn += 1
		_start_turn(HOUSE)
		plan_enemy()
		events.append({"t": "log", "text": "-- Your turn %d --" % turn})
	return events


## Fixes what every band will do on the coming enemy turn.
func plan_enemy() -> void:
	EnemyAI.new(self).make_plans()


## What a band is going to do as things stand now: its plan, less whatever the
## player has already done about it. kind: charge, shoot, advance, enter, pinned,
## flee, or "" if there is nothing left to say. target: a House unit id or -1.
func intent(b: Band) -> Dictionary:
	if b.broken:
		if b == rally_target():
			return {"kind": "reform", "target": -1}
		if will_regroup(b):
			return {"kind": "regroup", "target": -1}
		var running := b.members.any(func(id): return units[id].active() and id != commander)
		return {"kind": "flee" if running else "", "target": -1}
	if b.plan.is_empty() or band_alive(b) == 0:
		return {"kind": "", "target": -1}
	if b.plan["kind"] in ["enter", "waver", "asleep", "bolt", "sneak"]:
		return b.plan
	var steady := 0
	var up := 0
	for id in b.members:
		var level := suppression_level(units[id])
		if units[id].active() and level != PINNED:
			up += 1
			steady += 1 if will_charge(units[id], level != STEADY) else 0
	if up == 0:
		return {"kind": "pinned", "target": -1}
	if b.plan["kind"] == "charge" and steady == 0:
		return {"kind": "advance", "target": b.plan["target"]}
	return b.plan


## Suppression keeps a man from charging, unless his band has gone wild. Nobody
## charges with a face full of pepper.
func will_charge(u: Unit, suppressed: bool) -> bool:
	return u.peppered != turn and (not suppressed or mood(bands[u.band]) == "fury")


# --- how bands lose heart, and find it again ---------------------------------------------

## What its leader's death is doing to a band this turn: "waver", "fury" or "".
func mood(b: Band) -> String:
	return b.mood if turn <= b.mood_until else ""


## A dead leader stops his band for a turn or drives it wild; either way it fights on.
## It shows at once: on the player's turn the band's plan changes there and then.
func _leader_falls(b: Band) -> Array:
	b.leader_lost = true
	var wild := SimRng.for_shot(seed_value ^ MOOD_SALT, b.id).range_int(100) < int(data.rule("leader_dead_fury_pct"))
	b.mood = "fury" if wild else "waver"
	b.mood_until = turn + int(data.rule("fury_turns" if wild else "waver_turns")) - (1 if side_to_move == HOUSE else 0)
	if side_to_move == HOUSE:
		EnemyAI.new(self).plan_band(b)
	return [{"t": "mood", "band": b.id, "mood": b.mood},
		{"t": "log", "text": ("%s has lost its leader and charges to avenge him!" if wild else "%s has lost its leader and wavers.") % b.name}]


## Will this broken band turn round by itself on the enemy turn as things stand now?
## It runs for a turn first, like one the commander rallies, so the player sees it coming.
func will_regroup(b: Band) -> bool:
	return b.broken and not b.regrouped and not b.rallied and b.broke_turn == turn - 1 \
			and b.members.filter(func(id): return units[id].alive and id != commander).size() >= int(data.rule("regroup_min_men")) \
			and SimRng.for_shot(seed_value ^ REGROUP_SALT, b.id).range_int(100) < regroup_pct(b)


## How a kind of band holds: {name, break_pct, regroup_pct}.
func resolve(b: Band) -> Dictionary:
	return data.units[b.key]["resolve"]


## Its chance to turn round once broken. Killing the commander takes the heart out of the rest.
func regroup_pct(b: Band) -> int:
	var pct := int(resolve(b)["regroup_pct"])
	return pct if commander < 0 or units[commander].alive else pct * int(data.rule("regroup_no_commander_pct")) / 100


## The band breaks when no more than this many of its men are left. However few they
## were, the last man does not stand alone.
func breaks_at(b: Band) -> int:
	var lost := float(data.rule("reformed_loss_fraction")) if b.rallied or b.regrouped else int(resolve(b)["break_pct"]) / 100.0
	if b.orders.get("stand", false):
		return 0
	return maxi(mini(1, b.start_count - 1), floori(b.start_count * (1.0 - lost) + 0.0001))


## Every band due to turns round, and spends the turn forming up.
func regroup_bands() -> Array:
	var ev: Array = []
	for b in bands.filter(will_regroup):
		b.regrouped = true
		ev.append_array(_reform(b))
		ev.append({"t": "regroup", "band": b.id, "men": b.start_count})
		ev.append({"t": "log", "text": "%s turns round: %d men come on again." % [b.name, b.start_count]})
		ev.append({"t": "group"})
	return ev


## A broken band is a band again, with the men it has left. Those who had left the map
## step back on where they left it.
func _reform(b: Band) -> Array:
	var ev: Array = []
	for id in b.members:
		var u: Unit = units[id]
		if id != commander:
			u.ap = 0
		if u.alive and u.fled:
			u.cell = _free_cell_near(u.cell)
			u.fled = false
			_update_crouch(u)
			ev.append({"t": "enter", "id": id})
	b.broken = false
	b.plan = {}
	b.start_count = band_alive(b)
	return ev


# --- the enemy commander ------------------------------------------------------------------

## In a big battle one leader commands: of those who come on first, the one with the
## most men.
func _pick_commander() -> void:
	var men := 0
	var best: Band = null
	for b in bands:
		men += b.start_count
		if b.leader >= 0 and b.orders.is_empty() and (best == null or b.enter_turn < best.enter_turn
				or (b.enter_turn == best.enter_turn and b.start_count > best.start_count)):
			best = b
	if best != null and men >= int(data.rule("commander_min_enemies")):
		commander = best.leader


## The men of a broken band he can get hold of: runners close enough to hear him, and
## those who got away off the map, who have stopped in the scrub.
func rally_men(b: Band) -> Array:
	return b.members.map(func(id): return units[id]).filter(func(u):
		return u.alive and not u.waiting and (u.fled or distance_m(units[commander], u) <= float(data.rule("rally_range_m"))))


## Is there anyone to bring back, now or once they have run for a turn?
func rally_wanted() -> bool:
	return rallies < int(data.rule("rally_max")) and bands.any(func(b):
		return b.broken and not b.rallied and not will_regroup(b) and b.members.filter(func(id): return units[id].alive).size() >= int(data.rule("rally_min_men")))


func in_view(u: Unit) -> bool:
	return living(HOUSE).any(func(h): return can_see(h, u))


## The band the commander will turn round on the enemy turn as things stand now, or
## null. A band always runs for a turn first, so the player sees this coming and can
## kill or pin him, or shoot down the runners. He has to see the fight to command it,
## so he can always be shot at.
func rally_target() -> Band:
	if commander < 0 or not units[commander].active() or rallies >= int(data.rule("rally_max")) or not in_view(units[commander]):
		return null
	# On his own turn a pinned man has lost his AP, and the suppression has faded.
	var pinned: bool = units[commander].ap <= 0 if side_to_move == ENEMY else suppression_level(units[commander]) == PINNED
	if pinned:
		return null
	var best: Band = null
	var most := int(data.rule("rally_min_men")) - 1
	for b in bands:
		if not b.broken or b.rallied or b.broke_turn >= turn or will_regroup(b):
			continue
		var n := rally_men(b).size()
		if n > most:
			most = n
			best = b
	return best


## The commander spends his turn on it, and the band spends its own forming up.
## Runners out of earshot see the others turn and come back with them.
func rally_band() -> Array:
	var b := rally_target()
	if b == null:
		return []
	var ev := _reform(b)
	b.rallied = true
	rallies += 1
	units[commander].ap = 0
	ev.append({"t": "rally", "id": commander, "band": b.id, "men": b.start_count})
	ev.append({"t": "log", "text": "The enemy commander rallies %s: %d men turn back to fight." % [b.name, b.start_count]})
	ev.append({"t": "group"})
	return ev


# --- internals used by the enemy AI ----------------------------------------------------

## Bands due this turn step onto the map at their spawn point.
func _bring_in_waves() -> Array:
	var ev: Array = []
	for b in bands:
		if b.enter_turn <= 0 or b.enter_turn != turn:
			continue
		for id in b.members:
			var u: Unit = units[id]
			if u.waiting and u.alive:
				u.cell = _free_cell_near(b.spawn)
				u.waiting = false
				_update_crouch(u)
				ev.append({"t": "enter", "id": u.id})
		for gun in guns:
			if gun.band == b.id:
				gun.here = true
				var gunner: Unit = units[b.members[0]]
				gunner.cell = gun.cell if unit_at(gun.cell) == null else gunner.cell
				_update_crouch(gunner)
		if not b.orders.get("sneak", false):                 # nobody notices those
			ev.append({"t": "log", "text": "%s %s!" % [b.name, _entry_words()]})
		if commander >= 0 and b.members.has(commander):
			ev.append({"t": "log", "text": "The enemy commander is with them. While he lives, more broken bands come back."})
	return ev


func _entry_words() -> String:
	return "comes out of the scrub"


func _start_turn(side: int) -> void:
	side_to_move = side
	for u in units:
		if u.side == side:
			_start_unit_turn(u)


## Suppression costs AP on the unit's own turn, then fades by half.
func _start_unit_turn(u: Unit) -> void:
	u.ap = ap_per_turn
	u.ap_lost = 0
	u.shots_this_turn = 0
	u.supported = false
	u.used.clear()
	u.watch_ap = 0
	u.guarded = false
	u.unseen = is_scout(u) and not _noticed(u)
	u.free_move_ap = int(u.perks.get("free_move_ap", 0))
	var nco := led_by(u)
	if nco != null:
		u.nerve = mini(u.nerve_max, u.nerve + squad_nerve(nco))
		u.free_move_ap += int(_specialty(u).get("free_move_ap", 0))
	var level := suppression_level(u)
	u.held_back = level != STEADY
	if level != STEADY:
		# A pinned enemy stays down; the House's men can still do something.
		u.ap_lost = 1 if level == SUPPRESSED else (2 if u.side == HOUSE else ap_per_turn)
		u.ap -= u.ap_lost
		# He has had his turn on the ground: next turn he is up and comes on again.
		u.suppression = 0 if u.side == ENEMY and level == PINNED else u.suppression / 2
		_update_crouch(u)


## One of the Ottawa Scouts, who ambush, and strike and withdraw.
func is_scout(u: Unit) -> bool:
	return open_battle and u.side == HOUSE and data.units[u.key].get("scout", false)


## Does an enemy who is up and about have a clear view of him from near enough?
func _noticed(u: Unit) -> bool:
	var reach := float(data.rule("ambush_sight_m")) * (1.0 if u.posture() == STAND else 0.5)
	return living(ENEMY).any(func(e): return not e.asleep and distance_m(e, u) <= reach and bal.clear_line(eye(e), aim_point(u)))


## What sets the scouts apart: an attack nobody saw coming shakes the men around the one
## it hits, and after their first attack on their own turn they can fall back a little for free.
func _after_attack(u: Unit, target: Unit, hit: bool) -> Array:
	var ev: Array = []
	if not is_scout(u):
		return ev
	if u.unseen and hit and target.band >= 0:
		ev.append({"t": "log", "text": "%s strikes from ambush. The men around him are shaken." % u.name})
		for x in living(target.side):
			if x.band == target.band and distance_m(x, target) <= float(data.rule("ambush_shock_m")):
				ev.append_array(add_suppression(x, ceili(x.nerve_max * x.steadiness * float(data.rule("ambush_shock_pct")) / 100.0)))
	u.unseen = false
	if side_to_move == u.side and not u.used.has("withdraw"):
		u.used["withdraw"] = true
		u.free_move_ap += int(data.rule("withdraw_ap"))
	return ev


## A unit that held its fire with no enemy in sight gets some Nerve back.
func _rest() -> void:
	for u in living(HOUSE):
		if u.ap < 2 or u.nerve >= u.nerve_max:
			continue
		if not living(ENEMY).any(func(e): return can_see(u, e)):
			u.nerve = mini(u.nerve_max, u.nerve + int(data.rule("nerve_rest_recovery")))


func _can_act(u: Unit) -> bool:
	return not deploying and outcome == ONGOING and u.active() and u.side == side_to_move and not u.bound


func _occupied_except(u: Unit) -> Dictionary:
	var out := {}
	for x in units:
		if x != u and x.active():
			out[walk.idx(x.cell)] = true
	return out


## Where this shooter aims at him: the chest of a man who is down low, if it shows
## over the cover, or else the head and shoulders.
func _aim_at(u: Unit, target: Unit) -> Vector3:
	var chest := feet(target) + Vector3(0, target.height * 0.75, 0)
	return chest if target.posture() != STAND and bal.clear_line(eye(u), chest) else aim_point(target)


## One bullet (or one load of pellets). Returns trace results.
## caught: the comrades this fire can hit (see _comrades_caught); the rest are missed.
## man: which of the unit fires. aim: from _aim_at, to save working it out for every round.
func _fire_round(u: Unit, target: Unit, round_index: int, rng: SimRng, apply: bool, caught := {}, man := 0, aim := Vector3.INF) -> Array:
	var e: Dictionary = u.weapon()
	var w: Dictionary = e["w"]
	var origin := eye(u)
	if aim == Vector3.INF:
		aim = _aim_at(u, target)
	var to := aim - origin
	var dist := to.length()
	var dir := to / dist
	dir = scatter(u, dir, round_index, rng, man)
	var ammo: Dictionary = e["ammo"]
	var pellets := int(ammo.get("projectiles", w.get("projectiles", 1)))
	var energy := int(ammo.get("energy", w.get("energy", 50)))
	if pellets > 1:
		energy = int(ammo.get("energy_per_pellet", 6))
	energy = energy * int(w.get("energy_pct", 100)) / 100      # a shorter barrel
	var max_m := minf(float(ammo.get("effective_range_m", w.get("effective_range_m", 150))) * 2.0, 160.0)
	var bodies := _bodies(u, caught, rng)
	var out: Array = []
	for p in pellets:
		var d := dir
		if pellets > 1:
			d = _jitter(dir, float(ammo.get("pattern_m_at_10m", 0.6)) * 0.5 / 10.0, rng)
		var bore := int(ammo.get("bore_pct", 100))
		var res := bal.trace(origin, d, energy, max_m, bodies, apply, bore) if real.is_empty() else bal.trace_real(origin, d, energy, max_m, bodies, apply, rng, real["bullets"],
			float(ammo.get("half_energy_m", w.get("half_energy_m", real["bullets"]["half_energy_m"]))), bore)
		res["from"] = origin
		out.append(res)
	return out


## The line a round really takes when a man of u aims along dir with its current weapon.
func scatter(u: Unit, dir: Vector3, round_index: int, rng: SimRng, man := 0) -> Vector3:
	var w: Dictionary = u.weapon()["w"]
	var spread := float(w.get("spread", 1.5)) * float(w.get("combat_spread_mult", _spread_mult))
	var follow: Array = w.get("follow_up_spread", [])
	var low := stance_rule(u.posture())
	var recoil := float(low["recoil_pct"]) / 100.0
	if covered_toward(u, Vector2(dir.x, dir.z)):     # the steadier of the two counts, never both
		recoil = minf(recoil, float(data.abilities["take_cover"]["recoil_pct"]) / 100.0)
	recoil *= float(u.perks.get("recoil_mult", 1.0)) * float(w.get("recoil_growth", 1.0))
	if not follow.is_empty():
		spread *= 1.0 + (float(follow[mini(u.shots_this_turn, follow.size() - 1)]) - 1.0) * recoil
	if w.has("rounds_per_burst"):
		spread *= 1.0 + 0.08 * recoil * round_index      # recoil climbs during a burst
	else:
		spread *= 1.0 + float(data.abilities["burst"]["climb"]) * recoil * round_index
	spread *= float(_specialty(u).get("spread_mult", 1.0)) * (1.0 - stat_bonus(u, "ranged_accuracy", man) / 100.0)
	spread *= 1.0 + u.share(u.hurt_arms) * (float(data.rule("arm_wound_spread_pct")) / 100.0 - 1.0)
	if u.side == ENEMY:
		spread *= int(hard["spread_pct"]) / 100.0
	if u.unseen:
		spread *= float(data.rule("ambush_spread_pct")) / 100.0
	if side_to_move != u.side:
		spread *= float(data.rule("overwatch_spread_mult")) * (1.0 - stat_bonus(u, "awareness") / 100.0)
	var steady := float(low["spread_pct"])
	if u.aimed:                                      # again the steadier of the two
		steady = minf(steady, float(u.perks.get("aim_spread_pct", data.abilities["aim"]["spread_pct"])))
	spread *= steady / 100.0
	# Now and then a trained man pulls a shot wide under stress (less so when down).
	var pulled := int(w.get("pulled_shot_pct", 0)) * (2 if u.posture() == STAND else 1)
	if pulled > 0 and rng.range_int(200) < pulled:
		spread *= PULLED_SPREAD
	# Half of all shots land inside the inner ring: 0.15 m per point of spread at 100 m.
	var r50 := spread * 0.0015
	return _jitter(dir, r50 * sqrt(2.0), rng)


func _jitter(dir: Vector3, radius: float, rng: SimRng) -> Vector3:
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(dir).normalized()
	var a := float(rng.range_int(3600)) / 3600.0 * TAU
	var r := radius * sqrt(float(rng.range_int(10000)) / 10000.0)
	return (dir + side * cos(a) * r + up * sin(a) * r).normalized()


## Men hold their fire or duck for each other, so rounds normally pass a comrade
## by. Each time a weapon fires, every comrade more than friendly_safe_m away has
## friendly_fire_pct chance of being caught out, and only then can it hit him.
## A pistol round or birdshot stops in the first man, so nobody behind the target is at risk.
func _comrades_caught(u: Unit, target: Unit, rng: SimRng) -> Dictionary:
	var out := {}
	var reach := distance_m(u, target) if stops_in_first(u) else INF
	var pct := int(data.rule("friendly_fire_pct") if real.is_empty() else real["bullets"]["friendly_fire_pct"])
	for x in living(u.side):
		if x != u and rng.range_int(100) < pct and not _beside(u, x) and distance_m(u, x) < reach and not _over(u, x):
			out[x.id] = true
	return out


## Does what he fires now stop in the first man it hits?
func stops_in_first(u: Unit) -> bool:
	return u.has_sidearm(u.wi) or u.weapon()["ammo"].get("stops_in_first", false)


func _beside(u: Unit, x: Unit) -> bool:
	return distance_m(u, x) <= float(data.rule("friendly_safe_m"))


## Anyone who isn't lying down himself fires safely over a man who is.
func _over(u: Unit, x: Unit) -> bool:
	return x.posture() == PRONE and u.posture() != PRONE


## Everyone a round from the shooter could hit. Those who took cover on his side
## are down behind it for some of the rounds, which then pass over them. A man who
## knows how to move under fire shows less of himself, but that is no help against pellets.
func _bodies(shooter: Unit, caught: Dictionary, rng: SimRng) -> Array:
	var out: Array = []
	var pellets := int(shooter.weapon()["ammo"].get("projectiles", shooter.weapon()["w"].get("projectiles", 1))) > 1
	for x in units:
		if x != shooter and x.active() and (x.side != shooter.side or caught.has(x.id)):
			if covered_from(x, shooter) and rng.range_int(100) < int(data.abilities["take_cover"]["dodge_pct"]):
				continue
			out.append([x.id, feet(x), x.radius * (1.0 if pellets else 1.0 - stat_bonus(x, "ranged_defense") / 100.0), x.height, _outline(x), x.facing, x.shield])
	return out


func _outline(x: Unit) -> String:
	if x.side == NEUTRAL:
		return "beast"
	return "rider" if x.kind == "riders" else STANCES[x.posture()]


## What a hit (see Ballistics.trace) from this weapon takes off him, armour allowed for.
func _bullet_wound(e: Dictionary, hit: Array, victim: Unit) -> int:
	var w: Dictionary = e["w"]
	var ammo: Dictionary = e["ammo"]
	var dmg: int
	if int(ammo.get("projectiles", 1)) > 1:
		if ammo.has("wound_per_pellet"):          # too light for the usual least wound
			return part_wound(victim, int(ammo["wound_per_pellet"] * hit[3]), hit[2], 1)
		dmg = int(data.rule("wound_per_pellet") * hit[3])
	elif not real.is_empty():
		dmg = int((float(real["wounds"]["base"]) + minf(hit[1], 150) * float(data.rule("wound_energy_factor"))) * hit[3])
	else:
		dmg = int(minf(hit[1], 150) * float(data.rule("wound_energy_factor"))) + int(w.get("wound_bonus", 0) * hit[3])
	return part_wound(victim, dmg, hit[2], int(data.rule("min_wound")))


## A wound of this much to one part of him: more to the head, less to a limb, and less
## whatever he wears there. Never under least. limb_pct: for a blade that cuts deep.
func part_wound(victim: Unit, dmg: int, part: String, least: int, limb_pct := 0) -> int:
	var pct := limb_pct if limb_pct > 0 and part in ["arm", "leg"] else int(_part_rules()[part]["wound_pct"])
	return maxi(least, dmg * pct / 100 - int(victim.armour.get(part, 0)))


func _part_rules() -> Dictionary:
	return data.rule("body_parts") if real.is_empty() else real["wounds"]["parts"]


## Real wounds go on bleeding. Whoever has a moment to himself ties his off.
func _bleed(side: int) -> Array:
	var ev: Array = []
	if real.is_empty():
		return ev
	for u in living(side):
		if not u.bleeds or not u.active():
			continue
		var foes := living(ENEMY if side == HOUSE else HOUSE)
		if (side == ENEMY or u.ap >= 2) and not foes.any(func(e): return can_see(u, e)):
			u.bleeds = false
			if side == HOUSE:
				ev.append({"t": "log", "text": "%s ties off his wound." % u.name})
			continue
		ev.append_array(_wound(u, int(real["wounds"]["bleed_hp"]) * maxi(1, u.hurt_arms + u.hurt_legs), u).filter(func(e): return e["t"] != "hit"))
		if side == HOUSE and u.alive:
			ev.append({"t": "log", "text": "%s is losing blood." % u.name})
	return ev


## Took cover, and the cover is on the side another unit would shoot from.
func covered_from(u: Unit, by: Unit) -> bool:
	return u.in_cover and covered_toward(u, Vector2(by.cell - u.cell))


## Took cover, and the cover is on this side (x, z) of him.
func covered_toward(u: Unit, dir: Vector2) -> bool:
	if not u.in_cover:
		return false
	var arc := deg_to_rad(float(data.abilities["take_cover"]["arc_deg"]))
	return u.cover.any(func(c): return absf(dir.angle_to(c)) <= arc)


## Every enemy of the shooter that a round passes close to takes suppression.
func _suppress_along(by_side: int, from: Vector3, to: Vector3, points: int) -> Array:
	var ev: Array = []
	var r := float(data.rule("suppression_radius_m"))
	for x in units:
		if x.side == by_side or x.side == NEUTRAL or not x.active():
			continue
		var c := feet(x) + Vector3(0, x.height * 0.5, 0)
		if Geometry3D.get_closest_point_to_segment(c, from, to).distance_to(c) <= r:
			ev.append_array(add_suppression(x, points))
	return ev


func add_suppression(u: Unit, points: int) -> Array:
	if u.guarded or (u.band >= 0 and bands[u.band].broken and u.id != commander):
		return []
	var before := suppression_level(u)
	u.suppression += points
	var now := suppression_level(u)
	if now == before:
		return []
	if now == PINNED:
		u.aimed = false
	_update_crouch(u)
	return [{"t": "state", "id": u.id, "level": now}]


## Half his Nerve in suppression slows a man; all of it pins him.
func suppression_level(u: Unit) -> int:
	var full := u.nerve_max * u.steadiness
	if led_by(u) != null:
		full *= float(data.rule("squad_steadiness"))
	if u.suppression >= full:
		return PINNED
	return SUPPRESSED if u.suppression >= full * 0.5 else STEADY


# --- explosions and fixed guns ------------------------------------------------------------

## Goes off at a point. blast: {radius_m, wound, breach, breach_m}: the wound in the
## inner half of the radius, less further out, and the harm done to each block within
## breach_m. Spares nobody. A wall in between or lying flat keeps most of it off.
func _explode(at: Vector3, blast: Dictionary, by: Unit) -> Array:
	var reach := float(blast["radius_m"])
	var ev: Array = [{"t": "blast", "id": by.id, "target": -1, "at": at, "radius": reach}]
	var struck: Array = []
	for x in units:
		if not x.active():
			continue
		var d := (feet(x) + Vector3(0, minf(1.0, x.height * 0.5), 0)).distance_to(at)
		if d > reach + x.radius:
			continue
		var share := 1.0 if d <= reach * 0.5 else lerpf(1.0, 0.4, (d - reach * 0.5) / (reach * 0.5))
		if d > 1.2 and not bal.clear_line(at + Vector3(0, 0.3, 0), aim_point(x)):
			share *= 0.25
		elif x.posture() == PRONE and d > 1.2:
			share *= 0.6
		struck.append([x, share * (1.0 + 0.5 * (x.standing() - 1))])       # a team is several men close together
	var gone: Array = []
	var wide := float(blast["breach_m"])
	var c := Vector3i((at * 2.0).floor())
	var span := ceili(wide * 2.0)
	for y in range(c.y - span, c.y + span + 1):
		for z in range(c.z - span, c.z + span + 1):
			for x in range(c.x - span, c.x + span + 1):
				var off := (Vector3(x, y, z) + Vector3.ONE * 0.5) * 0.5 - at
				if off.length() <= wide and grid.damage(x, y, z, int(float(blast["breach"]) * (1.0 - 0.4 * off.length() / wide))):
					gone.append(Vector3i(x, y, z))
	for s in struck:
		ev.append_array(_wound(s[0], maxi(1, int(float(blast["wound"]) * s[1]) - int(s[0].armour.get("body", 0))), by))
		if s[0].active():
			ev.append_array(add_suppression(s[0], ceili(s[0].nerve_max * 0.6)))
	for gun in guns:
		if gun.here and not gun.wrecked and int(blast["breach"]) >= 200 and walk.world_pos(gun.cell).distance_to(at) <= wide + 0.5:
			gun.wrecked = true
			ev.append({"t": "gun", "n": gun.id})
			ev.append({"t": "log", "text": "The %s is wrecked." % String(data.weapons[gun.key]["name"]).to_lower()})
	if not gone.is_empty():
		walk.update_voxels(gone)
		ev.append({"t": "walls"})
	if goal != null and int(blast["breach"]) >= 40:                   # dynamite does for stores as well as fire
		ev.append_array(goal.blown(at, wide))
	for x in units:
		_update_crouch(x)
	return ev


## Throws or lays something that explodes on a cell. Walls are no hindrance: it goes over.
func throw_problem(u: Unit, key: String, c: Vector2i) -> String:
	if not walk.in_bounds(c):
		return "pick a spot on the ground"
	if Vector2(c - u.cell).length() > float(data.abilities[key]["range_m"]):
		return "too far (%d m at most)" % int(data.abilities[key]["range_m"])
	return ""


func throw_at(u: Unit, key: String, c: Vector2i) -> Array:
	var a: Dictionary = data.abilities[key]
	if not a.has("blast") or ability_problem(u, key) != "" or throw_problem(u, key, c) != "":
		return []
	u.used[key] = true
	u.ap -= ability_ap(u, key)
	u.nerve -= ability_nerve(u, key)
	u.sticks -= int(a.get("sticks", 0))
	u.grenades -= int(a.get("grenades", 0))
	u.aimed = false
	if a.get("heroic", false):
		momentum = 0
	shot_counter += 1
	var ev: Array = [{"t": "ability", "id": u.id, "key": key, "target": -1}]
	ev.append_array(raise_alarm())
	ev.append_array(_explode(_blast_point(c), a["blast"], u))
	ev.append({"t": "log", "text": "%s: %s." % [u.name, a["name"]]})
	ev.append_array(_check_morale())
	ev.append_array(_panic_from_shot(u, [_blast_point(c)], false))
	_check_outcome()
	return ev


## Half a metre over the ground there, or over the lowest ground beside a wall.
func _blast_point(c: Vector2i) -> Vector3:
	var low := 999
	for d in [Vector2i.ZERO] + WalkGrid.DIRS:
		if walk.walkable(c + d):
			low = mini(low, walk.floor_y[walk.idx(c + d)])
			if d == Vector2i.ZERO:
				break
	return Vector3(c.x + 0.5, (0.0 if low == 999 else low * 0.5) + 0.5, c.y + 0.5)


## The people a blast there would catch, for the player to see before he throws.
func in_blast(key: String, c: Vector2i) -> Array:
	var at := _blast_point(c)
	var reach := float(data.abilities[key]["blast"]["radius_m"])
	return units.filter(func(x): return x.active() and not x.hidden and (feet(x) + Vector3(0, minf(1.0, x.height * 0.5), 0)).distance_to(at) <= reach + x.radius)


## Thorn voxels near enough to hack at.
func thorn_beside(u: Unit) -> Array:
	var out: Array = []
	var thorn := int(data.material_by_key["thorn"]["id"])
	var reach := float(data.abilities["cut_thorn"]["range_m"])
	var c := feet(u)
	for z in range(u.cell.y * 2 - 4, u.cell.y * 2 + 6):
		for x in range(u.cell.x * 2 - 4, u.cell.x * 2 + 6):
			if Vector2((x + 0.5) * 0.5 - c.x, (z + 0.5) * 0.5 - c.z).length() > reach:
				continue
			for y in range(walk.floor_y[walk.idx(u.cell)] - 2, walk.floor_y[walk.idx(u.cell)] + 5):
				if grid.get_mat(x, y, z) == thorn:
					out.append(Vector3i(x, y, z))
	return out


## The gun standing on a cell, or null.
func gun_at(c: Vector2i) -> FixedGun:
	for gun in guns:
		if gun.here and not gun.wrecked and gun.cell == c:
			return gun
	return null


## Whoever steps up to a gun has it in hand; whoever leaves it leaves it there.
func _take_gun(u: Unit) -> void:
	if guns.is_empty() or u.side == NEUTRAL or not u.fights():
		return
	var gun := gun_at(u.cell) if u.active() and u.kind != "riders" else null
	var has: int = u.weapons.find_custom(func(e): return e.has("gun"))
	if has >= 0 and (gun == null or u.weapons[has]["gun"] != gun.id):
		u.weapons.remove_at(has)
		u.wi = 0
		has = -1
	if gun != null and has < 0:
		u.weapons.append(gun.entry)
		u.wi = u.weapons.size() - 1
		u.aimed = false


# --- sleeping camps and dark nights -----------------------------------------------------------

## Somebody has fired, or been seen. Bands that were asleep get up a few at a time.
func raise_alarm() -> Array:
	if alarm_turn >= 0 or not bands.any(func(b): return b.asleep or b.orders.has("alarm")):
		return []
	alarm_turn = turn
	return [{"t": "alarm"}, {"t": "log", "text": "The alarm is up!"}]


## On the enemy's turn: whoever is due wakes, and those with other orders for an alarm follow them.
func wake_bands() -> Array:
	var ev: Array = []
	for b in bands:
		if b.asleep and (alarm_turn >= 0 and turn >= alarm_turn + int(b.orders.get("wake_after", 0))
				or b.members.any(func(id): return units[id].hp < units[id].hp_max)):
			b.asleep = false
			for id in b.members:
				units[id].asleep = false
				_update_crouch(units[id])
			ev.append({"t": "wake", "band": b.id})
			ev.append({"t": "log", "text": "%s is awake." % b.name})
			ev.append_array(raise_alarm())
		if not b.asleep and alarm_turn >= 0 and turn >= alarm_turn + int(b.orders.get("wake_after", 0)) and b.orders.has("alarm"):
			var then: String = b.orders["alarm"]
			b.orders = b.orders.duplicate()
			b.orders.erase("alarm")
			b.orders["hold"] = false
			b.orders["bolt"] = then == "bolt"
	return ev


## Raiders in the dark who can be seen now: close to one of the House, or in the light
## of a fire that one of them can see.
func look_round() -> Array:
	var ev: Array = []
	if night.is_empty():
		return ev
	for x in units:
		if x.side == ENEMY and x.hidden and x.active() and _shows_at(x):
			x.hidden = false
			ev.append({"t": "reveal", "id": x.id, "cell": x.cell})
	return ev


func _shows_at(x: Unit) -> bool:
	var lit: bool = night["fires"].any(func(f): return Vector2(f[0] - x.cell).length() <= f[1])
	return living(HOUSE).any(func(h): return (lit or distance_m(h, x) <= float(night["sight_m"]) + stat_points(h, "awareness") * 0.25) and bal.clear_line(eye(h), aim_point(x)))


# --- abilities ------------------------------------------------------------------------

## Why a unit can't use an ability right now, or "" if it can.
func ability_problem(u: Unit, key: String) -> String:
	var a: Dictionary = data.abilities[key]
	if a.get("passive", false):
		return "always on"
	if not _can_act(u) or not (u.abilities.has(key) or u.heroic == key or (a.get("everyone", false) and u.side == HOUSE)):
		return "not now"
	if u.used.has(key) and not a.get("repeat", false):
		return "already used this turn"
	if a.has("weapon") and u.weapon().get("key", "") != a["weapon"]:
		return "needs the %s in hand" % gear(a["weapon"])["name"]
	if key == "aim" and u.aimed:
		return "already aiming"
	if u.weapons.is_empty() and key in ["overwatch", "aim"]:
		return "not armed"
	if key in ["overwatch", "aim"] and u.hands_full(u.wi):
		return "sling the shield first"
	if a.has("weapon_thrown") and u.axes <= 0:
		return "no axes left"
	if key == "shield" and u.slung.is_empty():
		return "no shield"
	if (a.has("weapon") or key in ["overwatch", "aim"]) and u.weapon()["mag"] <= 0:
		return "reload first"
	if u.ap < maxi(ability_ap(u, key), watch_ap(u) if key == "overwatch" else 0):
		return "not enough AP"
	if u.nerve < ability_nerve(u, key):
		return "not enough Nerve"
	if u.sticks < int(a.get("sticks", 0)):
		return "not enough dynamite"
	if u.grenades < int(a.get("grenades", 0)):
		return "no grenades left"
	if key == "set_fire" and (goal == null or goal.store_beside(u) < 0):
		return "no enemy stores beside them"
	if key == "cut_thorn" and thorn_beside(u).is_empty():
		return "no thorn beside them"
	if a.has("dressings") and u.dressings < int(a["dressings"]):
		return "no dressings left"
	if key == "take_cover" and u.in_cover:
		return "already in cover"
	if key == "take_cover" and u.cover.is_empty():
		return "no cover next to them"
	if a.get("heroic", false) and momentum < momentum_max():
		return "needs full momentum"
	if key == "clear_a_space" and u.stance == PRONE:
		return "stand up or kneel first"
	if key == "clear_a_space" and foes_in_reach(u).is_empty():
		return "nobody within reach"
	return ""


## What an ability costs this unit, in AP and in Nerve.
func ability_ap(u: Unit, key: String) -> int:
	if data.abilities[key].get("as_shot", false):
		return shot_ap(u)
	return maxi(0, int(data.abilities[key]["ap"]) - int(data.units[u.key].get("cheaper", {}).get(key, {}).get("ap", 0)) - int(u.perks.get("cheaper", {}).get(key, {}).get("ap", 0)))


func ability_nerve(u: Unit, key: String) -> int:
	return maxi(0, int(data.abilities[key]["nerve"]) - int(u.perks.get("cheaper", {}).get(key, {}).get("nerve", 0)))


## How far an ability reaches. A leader's orders carry further with his Leadership.
func ability_range(u: Unit, key: String) -> float:
	var a: Dictionary = data.abilities[key]
	return float(a["range_m"]) + (stat_bonus(u, "leadership") if a["target"] != "enemy" else 0.0)


## AP one shot on overwatch uses with the weapon in hand.
func watch_ap(u: Unit) -> int:
	return maxi(1, shot_ap(u) + int(u.perks.get("overwatch_ap", 0)))


## Why this target won't do, or "".
func ability_target_problem(u: Unit, key: String, target: Unit) -> String:
	var a: Dictionary = data.abilities[key]
	if a["target"] == "none":
		return ""
	if target == null or (not target.active() and not (a.get("downed", false) and is_down(target))) or (target == u and not a.get("self", false)):
		return "pick a target"
	if target.side != (HOUSE if a["target"] == "ally" else ENEMY):
		return "pick one of your own" if a["target"] == "ally" else "pick an enemy"
	if distance_m(u, target) > ability_range(u, key):
		return "too far (%d m at most)" % int(ability_range(u, key))
	if a.get("squad", false) and target.squad != u.id:
		return "pick a team of his own squad"
	if key == "patch_up" and not needs_care(target):
		return "nobody on his feet is hurt"
	if key == "save_life" and target.men_down() <= 0:
		return "nobody there needs saving"
	if key == "ammunition_up" and target.weapons.all(func(e): return e["mag"] >= e["mag_max"]):
		return "already loaded"
	if a["target"] == "enemy" and target.hidden:
		return "nobody can see him"
	if a["target"] == "enemy" and not a.get("unseen", false) and not can_see(u, target):
		return "no clear sight"
	return ""


func use_ability(u: Unit, key: String, target: Unit = null) -> Array:
	if ability_problem(u, key) != "" or ability_target_problem(u, key, target) != "":
		return []
	var a: Dictionary = data.abilities[key]
	u.used[key] = true
	u.nerve -= ability_nerve(u, key)
	if a.get("heroic", false):
		momentum = 0
	var ev: Array = [{"t": "ability", "id": u.id, "key": key, "target": target.id if target != null else -1}]
	if key == "overwatch":
		u.watch_ap = u.ap
		u.ap = 0
		return ev
	u.ap -= ability_ap(u, key)
	u.dressings -= int(a.get("dressings", 0))
	match key:
		"patch_up":
			ev.append_array(_patch(u, target, int(a["heals"])))
		"save_life":
			ev.append_array(_save_man(u, target))
			for x in _friends_near(target, float(a["cheers_m"])):
				x.nerve = mini(x.nerve_max, x.nerve + int(a["gives_nerve"]))
		"no_man_left":
			for x in units:
				if x.side != u.side or x.waiting or distance_m(u, x) > float(a["range_m"]):
					continue
				if needs_care(x):
					ev.append_array(_patch(u, x, x.hp_max))
				while x.men_down() > 0:
					ev.append_array(_save_man(u, x))
		"fire_control":
			target.ap += int(a["gives_ap"])
		"rally":
			for x in _friends_near(u, ability_range(u, key)):
				if x == u:
					continue
				x.nerve = mini(x.nerve_max, x.nerve + int(a["gives_nerve"]))
				x.suppression = 0
				x.ap += x.ap_lost
				x.ap_lost = 0
				_update_crouch(x)
		"hold_line":
			for x in _friends_near(u, ability_range(u, key)):
				x.guarded = true
		"aim":
			u.aimed = true
		"throw_axe":
			ev.append_array(_throw_axe(u, target, a["weapon_thrown"]))
		"shield":
			u.shield = u.slung if u.shield.is_empty() else {}
			u.aimed = false
			var near := living(ENEMY).filter(func(x): return can_see(u, x))
			near.sort_custom(func(x, y): return distance_m(u, x) < distance_m(u, y))
			if not near.is_empty():
				turn_to_foe(u, near[0])
			ev.append({"t": "shield", "id": u.id})
		"cut_thorn":
			var cut := thorn_beside(u)
			for v in cut:
				grid.set_mat(v.x, v.y, v.z, VoxelGrid.AIR)
			walk.update_voxels(cut)
			ev.append({"t": "cut", "id": u.id})
			ev.append({"t": "walls"})
		"set_fire":
			ev.append_array(goal.burn(goal.store_beside(u)))
			ev.append_array(raise_alarm())
			_check_outcome()
		"take_cover":
			u.in_cover = true
		"slip_away", "headlong":
			u.free_move_ap += int(a["free_move_ap"])
		"on_me":
			for x in squad_of(u):
				if distance_m(u, x) <= ability_range(u, key):
					x.free_move_ap += int(a["free_move_ap"])
		"ammunition_up":
			for e in target.weapons:
				e["mag"] = e["mag_max"]
			ev.append({"t": "reload", "id": target.id})
		"suppress":
			ev.append_array(_fire(u, target, _band_near(u, target, float(a["sweep_m"])), int(a["points"])))
		"rapid_volley":
			for k in 2:
				if target.active() and u.weapon()["mag"] > 0:
					ev.append_array(_fire(u, target, [target], 1))
		"burst":
			ev.append_array(_fire(u, target, [target], 1, int(a["rounds"])))
		"stopping_blast":
			var front := _in_front(u, target, float(a["range_m"]), float(a["half_angle_deg"]))
			ev.append_array(_fire(u, target, [target], 1))
			_pin_all(front, ev)
		"birdshot", "penetrator":
			var gun: Dictionary = u.weapon()
			var usual: Dictionary = gun["ammo"]
			gun["ammo"] = data.ammo[a["ammo"]]
			ev.append_array(_fire(u, target, [target], 1))
			gun["ammo"] = usual
		"pepper_balls":
			ev.append_array(_pepper(u, target, a))
		"follow_me":
			for x in _friends_near(u, ability_range(u, key)):
				x.suppression = 0
				x.ap += x.ap_lost + int(a["gives_ap"])
				x.ap_lost = 0
				_update_crouch(x)
		"not_one_step":
			for x in _friends_near(u, ability_range(u, key)):
				x.guarded = true
				x.nerve = x.nerve_max
				x.suppression = 0
				_update_crouch(x)
			u.ap = ap_per_turn
		"mad_minute", "vanish":
			for e in u.weapons:
				e["mag"] = e["mag_max"]
			u.used.clear()
			u.used[key] = true
			u.ap = ap_per_turn
			u.ap_lost = 0
			u.free_move_ap += int(a.get("free_move_ap", 0))
		"clear_a_space":
			var ring := foes_in_reach(u)
			var had := u.ap                      # the blows are free
			for x in ring:
				ev.append_array(melee_attack(u, x))
			u.ap = had
			ev.append_array(_after_blows(u, ring))
			if outcome == ONGOING:
				_pin_all(ring, ev)
		"wall_of_fire":
			var swept := _band_near(u, target, float(a["sweep_m"]))
			for k in int(a["bursts"]):
				swept = swept.filter(func(x): return x.active())
				if not swept.is_empty() and u.weapon()["mag"] > 0:
					ev.append_array(_fire(u, swept[0], swept, 1))
			_pin_all(swept, ev)
		"grand_slam":
			var ahead := _in_front(u, target, float(a["range_m"]), float(a["half_angle_deg"]))
			for k in int(a["bursts"]):
				ahead = ahead.filter(func(x): return x.active())
				if not ahead.is_empty() and u.weapon()["mag"] > 0:
					ev.append_array(_fire(u, ahead[k % ahead.size()], [ahead[k % ahead.size()]], 1))
			_pin_all(ahead, ev)
	return ev


## An axe flies like any other round. The last one thrown leaves only rifle butts.
func _throw_axe(u: Unit, target: Unit, key: String) -> Array:
	var in_hand := u.wi
	u.weapons.append(_weapon_entry(key, ""))
	u.wi = u.weapons.size() - 1
	var ev := _fire(u, target, [target], 1)
	u.weapons.pop_back()
	u.wi = in_hand
	u.axes -= 1
	if u.axes <= 0:
		u.melee = {}
	return ev


## A House unit with nobody left standing. Its men lie where they fell.
func is_down(u: Unit) -> bool:
	return u.side == HOUSE and not u.alive and not u.waiting


## Is anyone on his feet hurt?
func needs_care(u: Unit) -> bool:
	return u.active() and (_mendable(u) > 0 or u.hurt_arms + u.hurt_legs > 0)


## HP the men still on their feet have lost. Dressings do not raise the fallen.
func _mendable(u: Unit) -> int:
	return u.standing() * u.hp_per_man - u.hp if u.active() else 0


func _patch(by: Unit, x: Unit, most: int) -> Array:
	var gain := mini(most, _mendable(x))
	x.hp += gain
	if x.hp_max == x.hp_per_man or most >= x.hp_max:      # a man by himself, or everyone
		x.hurt_arms = 0
		x.hurt_legs = 0
		x.bleeds = false
	else:                                               # one man's wounds bound up
		x.hurt_arms = maxi(0, x.hurt_arms - 1)
		x.hurt_legs = maxi(0, x.hurt_legs - 1)
	return [{"t": "heal", "id": x.id, "by": by.id, "hp": x.hp, "gain": gain},
		{"t": "log", "text": "%s patches up %s: +%d HP." % [by.name, "himself" if x == by else x.name, gain]}]


func _save_man(by: Unit, x: Unit) -> Array:
	x.saved += 1
	return [{"t": "saved", "id": x.id, "by": by.id},
		{"t": "log", "text": "%s saves %s. He is out of the fight, but he will live." % [by.name, x.name if x.members == 1 else "a man of the " + x.name]}]


## Everyone in front of the gun who can be seen chokes: next to no harm, but he will
## not charge, and until the enemy turn is over he counts toward his band breaking.
func _pepper(u: Unit, target: Unit, a: Dictionary) -> Array:
	var caught := _in_front(u, target, float(a["range_m"]), float(a["half_angle_deg"]))
	u.weapon()["mag"] -= 1
	u.shots_this_turn += 1
	u.aimed = false
	shot_counter += 1
	var ev: Array = [{"t": "shot", "id": u.id, "target": target.id, "round": shot_counter, "man": u.first_shooter(u.wi), "weapon": u.weapon()["key"], "from": eye(u), "to": aim_point(target)}]
	for x in caught:
		x.peppered = turn
		ev.append_array(_wound(x, int(a["wound"]), u))
		if x.active():
			ev.append_array(add_suppression(x, ceili(x.nerve_max * x.steadiness * float(a["suppression_pct"]) / 100.0)))
	ev.append({"t": "pepper", "ids": caught.map(func(x): return x.id)})
	ev.append({"t": "log", "text": "%s fires pepper: %d %s choking." % [u.name, caught.size(), "man is" if caught.size() == 1 else "men are"]})
	ev.append_array(_check_morale())
	ev.append_array(_panic_from_shot(u, [], false))
	_check_outcome()
	return ev


func _pin_all(men: Array, ev: Array) -> void:
	for x in men:
		if x.active():
			ev.append_array(add_suppression(x, ceili(x.nerve_max * x.steadiness)))


func momentum_max() -> int:
	return int(data.rule("momentum_max"))


## Killing and breaking the enemy builds the squad's momentum. A full bar waits
## to be spent; nothing is banked past it.
func _gain_momentum(points: int) -> Array:
	var before := momentum
	momentum = mini(momentum_max(), momentum + points)
	return [{"t": "momentum", "now": momentum}] if momentum != before else []


func _friends_near(u: Unit, range_m: float) -> Array:
	return living(u.side).filter(func(x): return distance_m(u, x) <= range_m)


## The target's band mates the shooter can see near him, the target first.
func _band_near(u: Unit, target: Unit, range_m: float) -> Array:
	var out: Array = [target]
	for x in living(target.side):
		if x != target and x.band == target.band and distance_m(x, target) <= range_m and can_see(u, x):
			out.append(x)
	return out


func _in_front(u: Unit, target: Unit, range_m: float, half_deg: float) -> Array:
	var aim := Vector2(target.cell - u.cell)
	return living(target.side).filter(func(x):
		return distance_m(u, x) <= range_m and absf(aim.angle_to(Vector2(x.cell - u.cell))) <= deg_to_rad(half_deg) and can_see(u, x))


## The first friend in the line of fire, or null if it is clear.
func friend_in_line(u: Unit, target: Unit) -> Unit:
	var all := friends_in_line(u, target)
	return null if all.is_empty() else all[0]


## Friends of the shooter who stand in or just beside the line of fire, up to
## a few metres past the target. Men right beside the
## shooter are never in the way, nor are men lying down or kneeling below the line,
## nor is anyone behind the target of a pistol.
func friends_in_line(u: Unit, target: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	var from := Vector2(feet(u).x, feet(u).z)
	var dir := Vector2(feet(target).x, feet(target).z) - from
	var reach := dir.length() + (0.0 if stops_in_first(u) else 6.0)
	dir = dir.normalized()
	for x in living(u.side):
		if x == u or _beside(u, x) or _over(u, x):
			continue
		var d := Vector2(feet(x).x, feet(x).z) - from
		var along := d.dot(dir)
		if along > 0.0 and along < reach and absf(d.cross(dir)) < x.radius + 0.3 + along * 0.06:
			var line_y := lerpf(eye(u).y, aim_point(target).y, along / distance_m(u, target))
			if x.posture() == KNEEL and line_y - along * 0.02 > feet(x).y + x.height + 0.15:   # his hat, and stray rounds
				continue
			out.append(x)
	return out


## Reaction fire at an enemy who has just stepped to where he now stands.
## At most one House unit fires at each man: a free Point Blank shot first,
## then whoever on overwatch has the most AP left. Nobody fires past a comrade.
## A man whose gun is empty or blocked draws his pistol if the enemy is close.
func react_to(foe: Unit) -> Array:
	var best: Unit = null
	var with := -1
	var free := false
	for u in living(HOUSE):
		if u.weapons.is_empty():
			continue
		var d := distance_m(u, foe)
		var close: bool = d <= float(data.abilities["point_blank"]["range_m"]) and u.abilities.has("point_blank") \
				and not u.used.has("point_blank") and u.nerve >= int(data.abilities["point_blank"]["nerve"])
		var watching: bool = u.watch_ap > 0 and d <= float(data.abilities["overwatch"]["range_m"]) \
				and (best == null or u.watch_ap > best.watch_ap)
		if not (close or watching):
			continue
		var wi := _reaction_weapon(u, foe, 99 if close else u.watch_ap)
		if wi < 0:
			continue
		best = u
		with = wi
		if close:
			free = true
			break
	if best == null:
		return []
	var in_hand := best.wi
	best.wi = with
	if free:
		best.used["point_blank"] = true
		best.nerve -= int(data.abilities["point_blank"]["nerve"])
	else:
		best.watch_ap -= watch_ap(best)
	var ev: Array = [{"t": "react", "id": best.id}]
	ev.append_array(_fire(best, foe, [foe], 1))
	best.wi = in_hand
	return ev


## The weapon a unit can fire at this enemy right now with this much AP: the one in
## hand if possible, else the leader's gun or pistol. -1 if none will do.
func _reaction_weapon(u: Unit, foe: Unit, ap: int) -> int:
	var in_hand := u.wi
	var found := -1
	for i in [in_hand] + range(u.weapons.size()).filter(func(k): return k != in_hand and (k == 0 or u.has_sidearm(k))):
		u.wi = i
		if u.weapon()["mag"] <= 0 or watch_ap(u) > ap or u.hands_full(i):
			continue
		if i != in_hand and u.has_sidearm(i) and distance_m(u, foe) > float(u.weapon()["w"]["effective_range_m"]):
			continue
		# The line of fire is the slow part, and this runs for every step of every man.
		if friend_in_line(u, foe) == null and can_see(u, foe):
			found = i
			break
	u.wi = in_hand
	return found


## part: where he is hit, a key of body_parts in rules.json, or "" for all over. An arm
## wound spoils his aim and his blows, a leg wound slows him (a rider's horse likewise).
func _wound(victim: Unit, dmg: int, by: Unit, part := "") -> Array:
	if not victim.active():
		return []
	if victim.side == HOUSE:
		dmg = dmg * house_wound_pct / 100
	var up := victim.standing()
	victim.hp = maxi(0, victim.hp - dmg)
	var fell := up - victim.standing()
	if fell > 0:                             # the man who fell is the one who was hurt already
		victim.hurt_arms = maxi(0, victim.hurt_arms - fell)
		victim.hurt_legs = maxi(0, victim.hurt_legs - fell)
		victim.axes = mini(victim.axes, victim.standing())
	elif part == "arm":
		victim.hurt_arms = mini(up, victim.hurt_arms + 1)
	elif part in ["leg", "horse"]:
		victim.hurt_legs = mini(up, victim.hurt_legs + 1)
	if fell == 0 and part in ["arm", "leg", "horse", "body", "head"]:
		victim.bleeds = not real.is_empty()
	if part != "" or by != victim:           # by himself: he is losing blood from the last one
		victim.felled_by = part if part != "" else "body"
	for i in fell:
		victim.fell.append(victim.felled_by)
	victim.aimed = false
	if victim.side == HOUSE:
		_update_radius(victim)
		victim.nerve = maxi(0, victim.nerve - int(data.rule("nerve_loss_per_wound")))
	var ev: Array = [{"t": "hit", "id": victim.id, "by": by.id, "dmg": dmg, "hp": victim.hp, "part": part}]
	if victim.hp == 0:
		victim.alive = false
		victim.shamming = _shams(victim, by)
		ev.append({"t": "death", "id": victim.id})
		if victim.side == HOUSE:
			ev.append({"t": "log", "text": "%s is down!" % victim.name})
			if victim.nco and not squad_of(victim).is_empty():
				for x in squad_of(victim):
					x.nerve = maxi(0, x.nerve - int(data.rule("nco_down_nerve_loss")))
				_squad_changed(victim)
				ev.append({"t": "log", "text": "His squad is shaken: each team loses %d Nerve and his bonuses." % int(data.rule("nco_down_nerve_loss"))})
		elif victim.id == commander:
			ev.append({"t": "log", "text": "The enemy commander is dead. Fewer of the bands that scatter will come back."})
		if victim.side == ENEMY and by.side == HOUSE:
			ev.append_array(_gain_momentum(int(data.rule("momentum_per_big_kill" if victim.kind in ["leader", "riders"] else "momentum_per_kill"))))
	return ev


## His lasting wounds in a few words: "leg hurt", or "2 arms hurt" in a team.
func wound_words(u: Unit) -> PackedStringArray:
	var out: PackedStringArray = []
	for w in [[u.hurt_arms, "arm"], [u.hurt_legs, "horse" if u.kind == "riders" else "leg"]]:
		if w[0] > 0:
			out.append("%s hurt" % w[1] if u.members == 1 else "%d %s%s hurt" % [w[0], w[1], "" if w[0] == 1 else "s"])
	if u.bleeds:
		out.append("bleeding")
	return out


## Did he only pretend? Each man on foot can do it once.
func _shams(u: Unit, by: Unit) -> bool:
	return open_battle and u.side == ENEMY and by.side == HOUSE and u.kind not in ["riders", "leader"] and u.id != commander and not u.shamming \
			and SimRng.for_shot(seed_value ^ SHAM_SALT, u.id).range_int(100) < int(data.rule("sham_pct"))


## The man on the ground who gets up as someone passes this cell, or null.
func _shammer_near(c: Vector2i) -> Unit:
	for x in units:
		if x.shamming and not x.alive and walk.world_pos(x.cell).distance_to(walk.world_pos(c)) <= float(data.rule("sham_reach_m")) \
				and not units.any(func(o): return o != x and o.active() and o.cell == x.cell):
			return x
	return null


## He gets up and strikes once, then fights on with his band. It is his only chance:
## felled again, he stays down.
func _spring_up(x: Unit, foe: Unit) -> Array:
	x.alive = true
	x.hp = ceili(x.hp_max * float(data.rule("sham_hp_pct")) / 100.0)
	x.suppression = 0
	x.hurt_arms = 0
	x.hurt_legs = 0
	x.ap = 0
	_update_crouch(x)
	var ev: Array = [{"t": "sham", "id": x.id, "at": x.cell},
		{"t": "log", "text": "One of the fallen was only wounded! He gets up and goes for %s." % foe.name}, {"t": "group"}]
	ev.append_array(melee_attack(x, foe))
	x.ap = 0
	ev.append_array(_check_morale())
	ev.append({"t": "group"})
	_check_outcome()
	return ev


## Is this a man for his blade rather than his gun? Lying down he has only the gun.
func uses_blade(u: Unit, target: Unit) -> bool:
	return not u.melee.is_empty() and u.stance != PRONE and in_reach(u, target)


## Why a House unit can't strike this enemy hand to hand, or "" if it can.
func strike_problem(u: Unit, target: Unit) -> String:
	if u.melee.is_empty():
		return "no blade"
	if not _can_act(u) or not target.active() or target.side != ENEMY:
		return "not now"
	if not in_reach(u, target):
		return "out of reach"
	if u.stance == PRONE:
		return "stand up or kneel first"
	if u.ap < int(u.melee.get("melee_ap", 1)):
		return "not enough AP"
	return ""


## A House unit's blow on its own turn, with all that follows from it.
func strike(u: Unit, target: Unit) -> Array:
	if strike_problem(u, target) != "":
		return []
	var before := target.hp
	var ev := melee_attack(u, target)
	ev.append_array(_after_attack(u, target, target.hp < before))
	ev.append_array(_after_blows(u, [target]))
	return ev


func _after_blows(u: Unit, struck: Array) -> Array:
	var down := struck.filter(func(x): return not x.alive).size()
	var hurt: bool = struck.any(func(x): return x.hp < x.hp_max)
	var ev: Array = [{"t": "log", "text": "%s strikes %s with the %s: %s." % [u.name, struck[0].name if struck.size() == 1 else "%d men" % struck.size(),
		u.melee["name"], "%d down" % down if down > 0 else ("wounded" if hurt else "parried")]}]
	ev.append_array(_check_morale())
	_check_outcome()
	return ev


## Chance in a hundred that a blow lands.
func melee_chance(u: Unit, target: Unit) -> int:
	if target.asleep:
		return 100
	return clampi(roundi(int(data.rule("melee_hit_pct")) + stat_bonus(u, "melee_accuracy") - stat_bonus(target, "melee_defense")
			- u.share(u.hurt_arms) * float(data.rule("arm_wound_melee_pct")) - (float(target.shield["melee_pct"]) if not target.shield.is_empty() and target.posture() != PRONE else 0.0)), int(data.rule("melee_hit_min_pct")), 100)


## What one blow to this part takes off this man. Without a blade it is a rifle butt.
func melee_damage(u: Unit, target: Unit, part := "body") -> int:
	var dmg := part_wound(target, int(u.melee.get("melee_damage", data.rule("butt_damage"))), part, int(data.rule("min_wound")), int(u.melee.get("limb_wound_pct", 0)))
	dmg = ceili(dmg * float(_specialty(target).get("melee_mult", 1.0)) \
			* float(target.perks.get("melee_mult", 1.0)) * float(target.melee.get("parry_mult", 1.0) if target.posture() != PRONE else 1.0) * float(stance_rule(target.posture())["melee_pct"]) / 100.0)
	return ceili(dmg / 2.0) if target.guarded else dmg


func melee_attack(u: Unit, target: Unit) -> Array:
	var w := u.melee
	if w.is_empty() or not target.active():
		return []
	u.ap -= int(w.get("melee_ap", 1))
	var ev := _blow(u, target)
	if target.side == ENEMY and target.alive:
		target.asleep = false
	if ev[0]["miss"] and target.side == HOUSE and target.posture() != PRONE and suppression_level(target) != PINNED:
		ev.append_array(_blow(target, u, true))
	return ev


func _blow(u: Unit, target: Unit, back := false) -> Array:
	var rng := SimRng.for_shot(seed_value ^ MELEE_SALT, shot_counter)
	var miss := rng.range_int(100) >= melee_chance(u, target)
	var part := _blow_lands(target, rng)
	turn_to_foe(u, target)
	turn_to_foe(target, u)
	shot_counter += 1
	var dmg := 0 if miss else melee_damage(u, target, part)
	var ev: Array = [{"t": "melee", "id": u.id, "target": target.id, "dmg": dmg, "miss": miss, "back": back}]
	if not miss:
		ev.append_array(_wound(target, dmg, u, part))
	return ev


## Which part of him a blow finds.
func _blow_lands(target: Unit, rng: SimRng) -> String:
	if target.asleep:
		return "body"
	var roll := rng.range_int(100)
	var parts: Dictionary = data.rule("body_parts")
	for part in parts:
		roll -= int(parts[part].get("blow_pct", 0))
		if roll < 0:
			return "horse" if part == "leg" and target.kind == "riders" else part
	return "body"


func in_reach(u: Unit, target: Unit) -> bool:
	if u.melee.is_empty():
		return distance_m(u, target) <= 1.5
	return distance_m(u, target) <= float(u.melee["reach_m"]) + 0.5


## Enemies a unit's blade can reach from where it stands, nearest first.
func foes_in_reach(u: Unit) -> Array:
	var out := living(ENEMY).filter(func(x): return in_reach(u, x))
	out.sort_custom(func(a, b): return distance_m(u, a) < distance_m(u, b))
	return out


func _check_morale() -> Array:
	var ev: Array = []
	var last := _last_handful()
	for b in bands:
		if b.broken:
			continue
		var alive := band_alive(b)
		var willing := alive - _choking(b) * float(data.abilities["pepper_balls"]["break_weight"]) - _crippled(b) * float(data.rule("limb_wound_break_weight"))
		if alive > 0 and (last and not b.orders.get("stand", false) or willing <= breaks_at(b)):
			b.broken = true
			b.broke_turn = turn
			for id in b.members.filter(func(x): return x != commander):
				units[id].suppression = 0
				_update_crouch(units[id])
			for h in living(HOUSE):
				h.nerve = mini(h.nerve_max, h.nerve + int(data.rule("nerve_gain_on_band_break")))
			ev.append({"t": "broken", "band": b.id})
			ev.append_array(_gain_momentum(int(data.rule("momentum_per_band_break"))))
			ev.append({"t": "log", "text": "%s breaks and runs!" % b.name})
		elif alive > 0 and b.leader >= 0 and not b.leader_lost and not units[b.leader].alive:
			ev.append_array(_leader_falls(b))
	return ev


## Is there only a handful still fighting, with no more to come? They see that it is
## lost, which saves the player hunting for the last two riflemen in the scrub.
func _last_handful() -> bool:
	if not open_battle or units.any(func(u): return u.side == ENEMY and u.waiting):
		return false
	var all := 0
	var up := 0
	for b in bands:
		all += b.members.size()
		up += 0 if b.broken else band_alive(b)
	return up <= floori(all * float(data.rule("last_handful_pct")) / 100.0)


## Men of a band with a face full of pepper this turn.
func _choking(b: Band) -> int:
	return b.members.filter(func(id): return units[id].active() and units[id].peppered == turn).size()


## Men of a band with an arm or leg wound. Once it has come back from running it takes
## them as they are.
func _crippled(b: Band) -> int:
	if b.regrouped or b.rallied:
		return 0
	return b.members.filter(func(id): return units[id].active() and units[id].peppered != turn and units[id].hurt_arms + units[id].hurt_legs > 0).size()


## Members still in the fight, including any not yet on the map.
func band_alive(b: Band) -> int:
	var n := 0
	for id in b.members:
		if units[id].alive and not units[id].fled:
			n += 1
	return n


func _check_outcome() -> void:
	if outcome != ONGOING:
		return
	if goal != null:
		outcome = goal.judge()
		return
	if living(HOUSE).is_empty():
		outcome = LOST
		return
	for b in bands:
		if not b.broken and band_alive(b) > 0:
			return
	outcome = WON


func _update_crouch(u: Unit) -> void:
	u.height = u.height if u.kind == "riders" else u.stand_height
	u.crouched = false
	u.grounded = false
	_take_gun(u)
	u.cover = cover_at(u.cell) if u.kind != "riders" else []
	if u.cover.is_empty():
		u.in_cover = false                       # it was shot away
	if u.kind == "riders" or not walk.walkable(u.cell):
		return
	u.crouched = u.stance == KNEEL or not u.cover.is_empty() or suppression_level(u) == PINNED
	u.grounded = u.asleep or (u.side == ENEMY and suppression_level(u) == PINNED)
	if u.posture() != STAND:
		u.height = u.stand_height * float(stance_rule(u.posture())["height_pct"]) / 100.0


## Cover beside a cell: anything bullet-stopping up to 1 m above its floor in the
## ring of voxels round it. Vector2 (x, z) in metres from the cell's centre to each.
func cover_at(c: Vector2i) -> Array:
	var out: Array = []
	if not walk.walkable(c):
		return out
	var fy: int = walk.floor_y[walk.idx(c)]
	for dz in range(-1, 3):
		for dx in range(-1, 3):
			for y in [fy, fy + 1]:
				var m := grid.get_mat(c.x * 2 + dx, y, c.y * 2 + dz)
				if m != VoxelGrid.AIR and bal.resistance[m] >= Ballistics.SIGHT_BLOCK_RESISTANCE:
					out.append(Vector2(dx - 0.5, dz - 0.5) * 0.5)
					break
	return out


func _free_cell_near(c: Vector2i) -> Vector2i:
	var taken := {}
	for u in units:
		if u.active():
			taken[u.cell] = true
	for r in 12:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var p := c + Vector2i(dx, dz)
				if walk.walkable(p) and not taken.has(p):
					return p
	return c

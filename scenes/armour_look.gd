## Which armour each House unit is seen in. Looks only: what stops a bullet is the
## "armour" of its men in data/units. The choice is kept on this computer, so a
## team looks the same in the next battle.
class_name ArmourLook
extends RefCounted

const FILE := "user://armour_look.cfg"
const NONE := "none"
const ORDER := [NONE, "light", "medium", "heavy"]
const NAMES := {NONE: "Coat", "light": "Light", "medium": "Medium", "heavy": "Heavy"}
const ABOUT := {NONE: "the linen coat, no armour", "light": "layered linen", "medium": "riveted brigandine vest", "heavy": "coat of plates"}
## Until the player says otherwise. Scouts go without, to move quietly.
const STANDARD := {"team": "light", "nco": "medium", "fire_team": "heavy", "spats_team": "medium", "pit_shotgun": "medium", "scout": NONE, "officer": NONE}

static var file := FILE             # the tests use their own
static var _kept: ConfigFile = null


## Can this unit change? Soldiers only, and Big Tam is too big for the torsos.
static func fits(sim: BattleSim, u: BattleSim.Unit) -> bool:
	return u.side == BattleSim.HOUSE and u.kind in ["hero", "team"] and not sim.data.units[u.key].has("model")


static func of(sim: BattleSim, u: BattleSim.Unit) -> String:
	if not fits(sim, u):
		return NONE
	var look: String = _open().get_value("looks", _name(sim, u), _standard(sim, u))
	return look if look in ORDER else _standard(sim, u)


static func next(sim: BattleSim, u: BattleSim.Unit) -> String:
	var look: String = ORDER[(ORDER.find(of(sim, u)) + 1) % ORDER.size()]
	_open().set_value("looks", _name(sim, u), look)
	_open().save(file)
	return look


static func forget() -> void:
	_kept = null


static func _standard(sim: BattleSim, u: BattleSim.Unit) -> String:
	var def: Dictionary = sim.data.units[u.key]
	if def["members"].any(func(m): return m.has("shield")):
		return STANDARD["scout"]
	if u.key == "hero_marksman":
		return STANDARD["officer"]
	return STANDARD.get(u.key, STANDARD["nco"] if u.nco else STANDARD["team"])


## "rifle_team 2": the second rifle team, whatever its id in this battle.
static func _name(sim: BattleSim, u: BattleSim.Unit) -> String:
	var n := 1
	for other in sim.units:
		if other.id < u.id and other.side == u.side and other.key == u.key:
			n += 1
	return "%s %d" % [u.key, n]


static func _open() -> ConfigFile:
	if _kept == null:
		_kept = ConfigFile.new()
		_kept.load(file)
	return _kept

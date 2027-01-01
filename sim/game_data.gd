## Loads every stat file under res://data into plain dictionaries.
## Part of the simulation: no scene tree access, no physics.
class_name GameData
extends RefCounted

const DATA_DIR := "res://data"

## The level the player picked in the settings; every GameData loaded from then on has it. "" = the default.
static var chosen := ""

var rules: Dictionary = {}
var materials: Array = []          # index = material id
var material_by_key: Dictionary = {}
var weapons: Dictionary = {}       # key -> dict
var ammo: Dictionary = {}
var difficulties: Dictionary = {}   # difficulty.json
var difficulty := ""                # the key of the level in force, see level()
var realism: Dictionary = {}        # real bullets and wounds, for the Brutal difficulties
var armour: Dictionary = {}
var units: Dictionary = {}
var abilities: Dictionary = {}
var sounds: Dictionary = {}
var speech: Dictionary = {}      # what soldiers answer when asked about a shot
var battles: Dictionary = {}     # key -> battle setup
var kit: Dictionary = {}         # building pieces: size, walls (see KitPlaces)
var kit_places: Dictionary = {}  # places made from them
var skirmish: Dictionary = {}    # points battles on generated maps
var missions: Dictionary = {}    # other kinds of battle on generated maps, see missions.gd
var campaign: Dictionary = {}    # the linked battles, see campaign.gd
var contracts: Dictionary = {}   # the contracts campaign: numbers, see contracts.gd
var contracts_text: Dictionary = {}   # and every word of it
var campaign_map: Dictionary = {}    # travel between places, see journey.gd
var stealth: Dictionary = {}     # the night raid, see stealth_sim.gd
var mine: Dictionary = {}        # the one-squad contract in an old mine, see mine_sim.gd
var growth: Dictionary = {}      # stats and skills of the company
var stats: Dictionary = {}       # key -> one entry of growth.stats
var skills: Dictionary = {}      # key -> one entry of growth.skills
var upgrades: Dictionary = {}    # key -> one weapon upgrade, in the order of upgrades.json
var guns: Array = []             # the headings they are sold under: {key, name}
var errors: PackedStringArray = []


static func load_all() -> GameData:
	var d := GameData.new()
	d._load()
	return d


func ok() -> bool:
	return errors.is_empty()


func rule(key: String):
	return rules.get(key, {}).get("value")


## The stats a unit starts out with (stat -> int): its own, else the average.
## Leadership only for those who have it.
func base_stats(unit_key: String) -> Dictionary:
	var own: Dictionary = units[unit_key].get("stats", {})
	var out := {}
	for st in growth["stats"]:
		if own.has(st["key"]) or not st.get("leader", false):
			out[st["key"]] = int(own.get(st["key"], growth["average"]))
	return out


## A weapon as it is with these upgrades (keys of upgrades.json) fitted.
func weapon_with(key: String, fitted: Array) -> Dictionary:
	var w: Dictionary = weapons[key]
	for k in fitted:
		if upgrades.has(k) and upgrades[k]["weapons"].has(key):
			w = w.merged(upgrades[k]["set"], true)
	return w


## The difficulty in force: an entry of difficulty.json. Everything that depends on it asks here.
func level() -> Dictionary:
	for l in difficulties["levels"]:
		if l["key"] == difficulty:
			return l
	difficulty = difficulties["default"]
	return level()


## So much of the enemy, as the difficulty would have it.
func enemy_share(amount: float) -> float:
	return amount * int(level()["enemy_pct"]) / 100.0


## The entry of growth.json for one stat.
func stat(key: String) -> Dictionary:
	return stats[key]


func _load() -> void:
	rules = _read_json(DATA_DIR + "/rules.json")
	var mats: Dictionary = _read_json(DATA_DIR + "/materials.json")
	for m in mats.get("materials", []):
		var id := int(m["id"])
		while materials.size() <= id:
			materials.append(null)
		materials[id] = m
		material_by_key[m["key"]] = m
	weapons = _read_dir(DATA_DIR + "/weapons")
	ammo = _read_dir(DATA_DIR + "/ammo")
	armour = _read_dir(DATA_DIR + "/armour")
	battles = _read_dir(DATA_DIR + "/battles")
	for a in _read_json(DATA_DIR + "/abilities.json").get("abilities", []):
		abilities[a["key"]] = a
	sounds = _read_json(DATA_DIR + "/sounds.json")
	speech = _read_json(DATA_DIR + "/speech.json")
	skirmish = _read_json(DATA_DIR + "/skirmish.json")
	kit = _read_json(DATA_DIR + "/kit.json")
	kit_places = _read_json(DATA_DIR + "/kit_places.json")
	for key in kit_places["places"]:                  # those that turn up by themselves among a region's own places
		var place: Dictionary = kit_places["places"][key]
		for region in place.get("regions", []):
			skirmish["regions"][region]["sites"].append({"key": key, "name": place["name"], "text": place["text"]})
	missions = _read_json(DATA_DIR + "/missions.json")
	campaign = _read_json(DATA_DIR + "/campaign.json")
	contracts = _read_json(DATA_DIR + "/contracts.json")
	contracts_text = _read_json(DATA_DIR + "/contracts_text.json")
	campaign_map = _read_json(DATA_DIR + "/campaign_map.json")
	stealth = _read_json(DATA_DIR + "/stealth.json")
	mine = _read_json(DATA_DIR + "/mine.json")
	difficulties = _read_json(DATA_DIR + "/difficulty.json")
	difficulty = chosen if chosen != "" else difficulties.get("default", "")
	realism = _read_json(DATA_DIR + "/realism.json")
	growth = _read_json(DATA_DIR + "/growth.json")
	for k in growth.get("skills", []):
		skills[k["key"]] = k
	for st in growth.get("stats", []):
		stats[st["key"]] = st
	var arms := _read_json(DATA_DIR + "/upgrades.json")
	guns = arms.get("guns", [])
	for up in arms.get("upgrades", []):
		upgrades[up["key"]] = up
	for f in _list_json(DATA_DIR + "/units"):
		var u: Dictionary = _read_json(f)
		for entry in u.get("units", []):
			units[entry["key"]] = entry


func _read_dir(dir: String) -> Dictionary:
	var out := {}
	for f in _list_json(dir):
		var d: Dictionary = _read_json(f)
		if d.has("key"):
			out[d["key"]] = d
		else:
			errors.append("%s: missing 'key'" % f)
	return out


func _list_json(dir: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var names := DirAccess.get_files_at(dir)
	names.sort()
	for n in names:
		if n.ends_with(".json"):
			out.append(dir + "/" + n)
	if names.is_empty():
		errors.append("%s: no files found" % dir)
	return out


func _read_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		errors.append("%s: missing or empty" % path)
		return {}
	var json := JSON.new()
	if json.parse(text) != OK:
		errors.append("%s: line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	if typeof(json.data) != TYPE_DICTIONARY:
		errors.append("%s: top level must be an object" % path)
		return {}
	return json.data

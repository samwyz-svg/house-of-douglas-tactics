## Checks the stat files: everything loads, the Lee-Enfield baseline holds,
## and every value is in a sane range.
extends TestBase

var data: GameData


func _get_data() -> GameData:
	if data == null:
		data = GameData.load_all()
	return data


func test_all_files_load() -> void:
	var d := _get_data()
	check(d.ok(), "data errors: %s" % ", ".join(d.errors))
	check(d.weapons.size() >= 10, "expected at least 10 weapons, got %d" % d.weapons.size())
	check(d.materials.size() >= 10, "expected at least 10 materials")
	check(d.units.size() >= 10, "expected house and mahdist units")


func test_lee_enfield_is_the_baseline() -> void:
	var le: Dictionary = _get_data().weapons.get("lee_enfield", {})
	check_eq(int(le.get("energy", -1)), 100, "Lee-Enfield energy")
	check_eq(float(le.get("spread", -1)), 1.0, "Lee-Enfield spread")
	check_eq(float(le.get("recoil", -1)), 1.0, "Lee-Enfield recoil")
	check_eq(int(le.get("ap_per_shot", -1)), 2, "Lee-Enfield AP per shot")


func test_energy_matches_ftlb_scale() -> void:
	# Game energy = ft-lb / 19.1 (within 3 points for rounding of sources).
	var scale: float = _get_data().rule("energy_scale_ftlb_per_point")
	check_eq(scale, 19.1, "energy scale")
	for w in _get_data().weapons.values():
		if w.has("energy") and w.has("energy_ftlb"):
			var expected := float(w["energy_ftlb"]) / scale
			check(absf(float(w["energy"]) - expected) <= 3.0,
				"%s energy %s but %s ft-lb gives %.1f" % [w["key"], w["energy"], w["energy_ftlb"], expected])


func test_canon_values_unchanged() -> void:
	var d := _get_data()
	check_eq(int(d.weapons["express_mk1"]["magazine"]), 11, "Express Mk1 magazine (canon 11+1)")
	check_eq(int(d.weapons["express_mk1"]["chamber"]), 1, "Express Mk1 chamber")
	check_eq(int(d.weapons["express_mk1"]["reload"]["clip_rounds"]), 6, "Express clip (canon 6)")
	check_eq(int(d.ammo["express_type_a"]["energy_ftlb"]), 4000, "Type A (canon 4,000 ft-lb)")
	check_eq(int(d.ammo["express_type_b"]["energy_ftlb"]), 4387, "Type B (canon 4,387 ft-lb)")
	check_eq(int(d.weapons["express_lmg"]["magazine"]), 100, "LMG box (canon 100)")


func test_every_weapon_has_sources() -> void:
	for w in _get_data().weapons.values():
		check(w.has("sources") and not w["sources"].is_empty(), "%s has no sources" % w.get("key"))


func test_values_in_range() -> void:
	for w in _get_data().weapons.values():
		var k: String = w["key"]
		if w.has("energy"):
			check(w["energy"] >= 0 and w["energy"] <= 1000, "%s energy out of range" % k)
		for f in ["ap_per_shot", "ap_per_burst", "melee_ap"]:
			if w.has(f):
				check(w[f] >= 1 and w[f] <= 4, "%s %s must be 1-4 AP" % [k, f])
		if w.has("spread"):
			check(w["spread"] > 0 and w["spread"] <= 10, "%s spread out of range" % k)
	for m in _get_data().materials:
		check(m != null, "material ids must have no gaps")
		if m != null:
			check(m["resistance"] >= 0, "%s resistance" % m["key"])
			check(Color.html_is_valid(m["color"]), "%s colour" % m["key"])


func test_unit_weapons_exist() -> void:
	var d := _get_data()
	for u in d.units.values():
		for w in u.get("weapons", []):
			check(d.weapons.has(w), "%s uses unknown weapon %s" % [u["key"], w])
		for mem in u.get("members", []):
			if typeof(mem) == TYPE_DICTIONARY:
				check(d.weapons.has(mem["weapon"]) if mem.has("weapon") else u["kind"] == "civilian", "%s uses unknown weapon %s" % [u["key"], mem.get("weapon", "none")])
				if mem.get("armour") != null:
					check(d.armour.has(mem["armour"]), "%s uses unknown armour" % u["key"])
		if u.get("armour") != null:
			check(d.armour.has(u["armour"]), "%s uses unknown armour %s" % [u["key"], u["armour"]])
	for w in d.weapons.values():
		for a in w.get("ammo", []):
			check(d.ammo.has(a), "%s uses unknown ammo %s" % [w["key"], a])

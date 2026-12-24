## The figures' fighting clips: every body has every clip the code asks for,
## and a man goes back to standing after a blow or a hit, and stays down when dead.
extends "res://tests/base_test.gd"

const BODIES := ["house_rifleman", "house_officer", "house_big_man", "enemy_spear", "enemy_rifle", "enemy_rider"]


func _figure(kind: String, weapon: String, mounted := false) -> UnitFigure:
	var f := UnitFigure.new()
	runner.root.add_child(f)
	f.setup(kind, mounted)
	f.hold(weapon)
	return f


func test_every_body_has_every_fighting_clip() -> void:
	await runner.process_frame
	var timed := {}
	for d in [UnitFigure.THRUST, UnitFigure.SLASHES, UnitFigure.DIE_BACK, UnitFigure.DIE_FORWARD, UnitFigure.DIE_BLOWN]:
		timed.merge(d)
	for body in BODIES:
		var f := _figure(body, "")
		for c in ["fight/Aim", "fight/Kneel"] + UnitFigure.HITS:
			check(f.anim.has_animation(c), "%s has %s" % [body, c])
		for c in timed:
			check(f.anim.has_animation(c), "%s has %s" % [body, c])
			if f.anim.has_animation(c):
				check(timed[c] < f.anim.get_animation(c).length, "%s lands before %s ends" % [body, c])
				check(f.anim.get_animation(c).get_track_count() > 20, "%s %s moves the whole body" % [body, c])
		f.free()


func test_a_man_recovers_from_blows_but_not_from_death() -> void:
	await runner.process_frame
	var f := _figure("enemy_spear", "spear")
	check(f.strike(Vector3(0, 0, 1)) > 0.0, "a stab takes time to land")
	check(f.anim.current_animation == "fight/Thrust", "stabs")
	f.anim.advance(2.0)
	check(f.anim.current_animation == "Idle", "stands again after the stab")
	f.flinch(Vector3(0, 0, -1))
	check(f.anim.current_animation in UnitFigure.HITS, "reels from the hit")
	f.set_moving(3.0)
	check(f.anim.current_animation == "Run", "a move cuts the hit short")
	f.set_moving(0.0)
	check(f.fall(Vector3(0, 0, -1)) > 0.0, "falls")
	var way := f.anim.current_animation
	f.set_moving(3.0)
	f.flinch(Vector3(0, 0, 1))
	check(f.anim.current_animation == way, "the dead stay down")
	f.free()


func test_a_kneeling_man_dies_without_standing_up() -> void:
	await runner.process_frame
	for i in 10:
		var f := _figure("house_rifleman", "express_mk1")
		f.set_crouch(true)
		check(f.anim.current_animation == "fight/Kneel", "kneels")
		f.fall(Vector3(0, 0, -1 if i % 2 == 0 else 1), i % 3 == 0)
		check(UnitFigure.LOW_START.has(f.anim.current_animation), "starts the fall low")
		f.free()

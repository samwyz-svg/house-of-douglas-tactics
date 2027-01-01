## The figures' fighting clips: every body has every clip the code asks for,
## and a man goes back to standing after a blow or a hit, and stays down when dead.
extends "res://tests/base_test.gd"

const BODIES := ["house_rifleman", "house_officer", "house_big_man", "house_linen", "enemy_spear", "enemy_rifle", "enemy_rider"]


func _figure(kind: String, weapon: String, mounted := false) -> UnitFigure:
	var f := UnitFigure.new()
	runner.root.add_child(f)
	f.setup("house_rifleman" if kind == UnitFigure.LINEN else kind, mounted, "", "light" if kind == UnitFigure.LINEN else "")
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


func test_a_team_lies_down_spread_out_and_gets_up_again() -> void:
	await runner.process_frame
	var f := _figure("house_rifleman", "express_mk1")
	f.add_mate("house_rifleman", "express_mk1")
	f.set_stance(BattleSim.PRONE)
	await runner.create_timer(UnitFigure.LIE_DOWN_S + 0.4).timeout
	check(f.mates[0].position.is_equal_approx(UnitFigure.PRONE_SPOTS[0]), "side by side")
	var head := func() -> float:
		var sk: Skeleton3D = f.skel
		return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))).origin.y
	check(f._low._prone == 1.0 and f.mates[0]._low._prone == 1.0, "both are down")
	f.set_stance(BattleSim.STAND)
	await runner.create_timer(UnitFigure.LIE_DOWN_S + 0.4).timeout
	check(f._low._prone == 0.0 and head.call() > 1.3, "and up again")
	check(f.mates[0].position.is_equal_approx(UnitFigure.MATE_SPOTS[0]), "closed up")
	f.set_stance(BattleSim.PRONE)
	f.fall(Vector3(0, 0, -1))
	check(f.anim.current_animation == "" or not f.anim.is_playing(), "a prone man dies where he lies")
	f.free()


func test_armoured_torsos_hang_on_the_linen_body() -> void:
	await runner.process_frame
	for torso in UnitFigure.TORSOS:
		var f := UnitFigure.new()
		runner.root.add_child(f)
		f.setup("house_rifleman", false, "house_head_02", torso)
		var worn := f.skel.get_children().filter(func(c): return c is MeshInstance3D and str(c.name).begins_with("house_torso_" + torso))
		check(worn.size() == 1, "%s is worn once" % torso)
		if worn.size() == 1:
			check(worn[0].get_node(worn[0].skeleton) == f.skel, "%s moves with his bones" % torso)
			for i in worn[0].skin.get_bind_count():
				check(f.skel.find_bone(worn[0].skin.get_bind_name(i)) >= 0, "%s bone %d is his" % [torso, i])
			check(f._meshes.has(worn[0]), "%s flashes when he is hit" % torso)
		f.free()
	var tam := UnitFigure.new()
	runner.root.add_child(tam)
	tam.setup("house_big_man", false, "", "heavy")
	check(tam.model.scene_file_path.ends_with("house_big_man.glb"), "Big Tam keeps his own body")
	tam.free()


func test_armour_choice_is_kept() -> void:
	ArmourLook.file = "user://test_armour_look.cfg"
	DirAccess.remove_absolute(ArmourLook.file)
	ArmourLook.forget()
	var data := GameData.load_all()
	var s := BattleSim.create(data, "tofrek", MapLibrary.for_battle("tofrek", data))
	var teams := s.units.filter(func(u): return u.key == "rifle_team")
	check(ArmourLook.of(s, teams[0]) == "light", "a rifle team starts in light")
	check(ArmourLook.next(s, teams[0]) == "medium", "then medium")
	ArmourLook.forget()                     # as if the game had been closed
	check(ArmourLook.of(s, teams[0]) == "medium", "remembered")
	check(ArmourLook.of(s, teams[1]) == "light", "the other team is not changed")
	ArmourLook.next(s, teams[0])
	check(ArmourLook.next(s, teams[0]) == "none", "after heavy, back to the coat")
	for u in s.units:
		if u.side == BattleSim.ENEMY or u.key == "swordsman":
			check(ArmourLook.of(s, u) == "none", "%s has no House armour" % u.key)
	DirAccess.remove_absolute(ArmourLook.file)
	ArmourLook.file = ArmourLook.FILE
	ArmourLook.forget()

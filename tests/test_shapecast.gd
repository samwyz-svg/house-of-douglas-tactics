## Free-aim sweeps with ShapeCast3D: rounds stop at bodies in order, pass on
## through a crowd while energy remains, and spread stays inside its circle.
extends TestBase


func _body(root: Node3D, pos: Vector3, uid: int, member: int) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = ShotCaster.BODY_LAYER
	sb.set_meta("unit_id", uid)
	sb.set_meta("member", member)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.22
	cap.height = 1.74
	cs.shape = cap
	sb.add_child(cs)
	root.add_child(sb)
	sb.global_position = pos
	return sb


func _scene() -> Array:
	var root := Node3D.new()
	runner.root.add_child(root)
	var caster := ShotCaster.new()
	root.add_child(caster)
	return [root, caster]


func test_sweep_passes_through_a_file_of_men() -> void:
	var sc := _scene()
	var root: Node3D = sc[0]
	var caster: ShotCaster = sc[1]
	# Three men in a file along +z, 1 m apart, chest at y = 0.85.
	var a := _body(root, Vector3(0, 0.85, 10), 1, 0)
	var b := _body(root, Vector3(0, 0.85, 11), 1, 1)
	var c := _body(root, Vector3(0, 0.85, 12), 1, 2)
	await runner.physics_frame
	await runner.physics_frame
	var hits := caster.sweep(Vector3(0, 1.0, 0), Vector3(0, 1.0, 10), 30.0, 0.04, 209, 60)
	check_eq(hits.size(), 3, "a 209-energy round goes through three men (209, 149, 89)")
	if hits.size() == 3:
		check(hits[0]["body"] == a and hits[1]["body"] == b and hits[2]["body"] == c, "hits come nearest first")
		check_eq(int(hits[1]["energy"]), 149, "energy left after one body")
	var weak := caster.sweep(Vector3(0, 1.0, 0), Vector3(0, 1.0, 10), 30.0, 0.04, 82, 60)
	check_eq(weak.size(), 2, "an 82-energy Remington round stops in the second man")
	var short := caster.sweep(Vector3(0, 1.0, 0), Vector3(0, 1.0, 10), 10.5, 0.04, 209, 60)
	check_eq(short.size(), 1, "a sweep cut short by a wall reaches only the first man")
	root.queue_free()


func test_sweep_misses_and_excludes() -> void:
	var sc := _scene()
	var root: Node3D = sc[0]
	var caster: ShotCaster = sc[1]
	var own := _body(root, Vector3(0, 0.85, 0.6), 0, 0)
	var foe := _body(root, Vector3(0, 0.85, 8), 1, 0)
	await runner.physics_frame
	await runner.physics_frame
	var wide := caster.sweep(Vector3(0, 1.0, 0), Vector3(3, 1.0, 8), 30.0, 0.04, 200, 60, [own])
	check_eq(wide.size(), 0, "a round aimed 3 m wide misses")
	var through_own := caster.sweep(Vector3(0, 1.0, 0), Vector3(0, 1.0, 8), 30.0, 0.04, 200, 60, [own])
	check_eq(through_own.size(), 1, "the shooter's own body is excluded")
	if through_own.size() == 1:
		check(through_own[0]["body"] == foe, "and the enemy is hit")
	root.queue_free()


func test_zones_and_spread() -> void:
	var sc := _scene()
	var root: Node3D = sc[0]
	var b := _body(root, Vector3(0, 0.85, 5), 1, 0)
	await runner.physics_frame
	check_eq(ShotCaster.zone_for(b, Vector3(0, 1.6, 5)), "head", "top of the capsule is the head")
	check_eq(ShotCaster.zone_for(b, Vector3(0, 1.0, 5)), "torso", "middle is the torso")
	check_eq(ShotCaster.zone_for(b, Vector3(0, 0.4, 5)), "legs", "bottom is the legs")
	var o := Vector3.ZERO
	var aim := Vector3(0, 0, 50)
	var inside := 0
	var inner := 0
	for i in 400:
		var p := ShotCaster.spread_point(o, aim, 1.0, SimRng.new(i + 1))
		var r := p.distance_to(aim)
		if r <= 1.0001:
			inside += 1
		if r <= 0.7:
			inner += 1
	check_eq(inside, 400, "every round lands inside the spread circle")
	check(inner > 150 and inner < 250, "about half inside the inner ring (%d of 400)" % inner)
	root.queue_free()


func test_body_hit_damage_by_zone_and_armour() -> void:
	var data := GameData.load_all()
	var bt := Battle.village_edge(data, 5)
	var mob: Battle.Unit = bt.mobs()[0]
	var hero: Battle.Unit = bt.house_units()[0]
	var leg := bt.apply_body_hit(mob, 3, 100, "legs")
	check_eq(leg, 60, "legs take 60% (no armour)")
	var head := bt.apply_body_hit(mob, 4, 50, "head")
	check_eq(head, 80, "head takes 160%")
	var torso_armoured := bt.apply_body_hit(hero, 0, 82, "torso")
	check_eq(torso_armoured, 72, "a buff coat takes 10 off a torso hit")
	var leg_unarmoured := bt.apply_body_hit(hero, 0, 50, "legs")
	check_eq(leg_unarmoured, 30, "the buff coat does not cover the legs")

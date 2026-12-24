## Checks the House's swappable heads in a real battle: prints who wears which
## head, then takes close-ups (standing, kneeling, hit, a man down, all down).
## seed 0 is Tofrek, any other seed a 240-point random battle. Needs a display.
##   godot --path . --script res://tools/face_shots.gd -- out_dir seed [seed ...]
extends SceneTree

var inst
var dir: String


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	root.size = Vector2i(1280, 800)
	for a in args.slice(1):
		if int(a) != 0:
			BattleChoice.skirmish = {"seed": int(a), "limit": 240, "enemy_pct": 150}
		inst = load("res://scenes/battle.tscn").instantiate()
		root.add_child(inst)
		for i in 8:
			await process_frame
		_print_faces("start")
		await _teams(a)
		await _mounted(a)
		inst.free()
		BattleChoice.skirmish = {}
	quit()


func _house() -> Array:
	return inst.sim.units.filter(func(u): return u.side == BattleSim.HOUSE and not u.waiting and u.alive)


func _print_faces(what: String) -> void:
	print("-- ", what)
	var worn := {}
	for u in _house():
		var row: Array = inst._faces[u.id]
		print("  %s x%d: %s" % [u.key, u.members, ", ".join(row)])
		for h in row:
			worn[h] = worn.get(h, 0) + 1
	print("  men per head: ", worn)


func _teams(a: String) -> void:
	# Change one team's size and back: everyone else must keep his face.
	var before: Dictionary = inst._faces.duplicate(true)
	var picks := {}
	for u in _house():
		picks[u.id] = u.members
	for u in _house():
		if u.members < 3 or not u.key.ends_with("team"):
			continue
		var fewer := picks.duplicate()
		fewer[u.id] = u.members - 1
		inst._apply_lineup(fewer)
		inst._apply_lineup(picks)
		_print_faces("after a man left %s and came back" % u.key)
		for id in picks:
			var kept: int = before[id].size() - (1 if id == u.id else 0)
			assert(before[id].slice(0, kept) == inst._faces[id].slice(0, kept))
		break
	for c in inst.get_children():
		if c is CanvasLayer:
			c.visible = false
	inst.set_process(false)
	for l in inst._labels.values():
		l.visible = false
	var n := 0
	for u in _house():
		var fig: UnitFigure = inst._figures[u.id]
		for i in u.members:
			await _close(fig.man(i), "%s_%d_%s_%d" % [a, n, u.key, i], 1.3)
		n += 1
	var team: BattleSim.Unit = null
	for u in _house():
		if u.members > 1 and u.key != "hero_marksman" and (team == null or u.members > team.members):
			team = u
	if team == null:
		return
	var f: UnitFigure = inst._figures[team.id]
	f.set_crouch(true)
	await _close(f, a + "_team_kneeling", 2.6)
	f.set_crouch(false)
	f.flash()
	await process_frame
	await process_frame
	await _close(f, a + "_team_hit", 2.6, false)
	f.set_men(team.members - 1, -f.global_basis.z)
	await create_timer(0.8).timeout
	await _close(f, a + "_man_down", 2.6)
	f.fall(-f.global_basis.z)
	await create_timer(0.8).timeout
	await _close(f, a + "_leader_down", 2.6)


## No House man rides in these battles yet; this puts one in the saddle to look at.
func _mounted(a: String) -> void:
	var f := UnitFigure.new()
	inst.add_child(f)
	f.global_position = inst.sim.feet(_house()[0]) + Vector3(0, 40, 0)
	f.setup("house_rifleman", true, UnitFigure.HOUSE_HEADS[2])
	f.hold("express_mk1")
	await _close(f, a + "_mounted", 2.6)


## Close-up of a figure from his front, or straight down once he has fallen.
func _close(fig: UnitFigure, name: String, dist: float, wait := true) -> void:
	var cam: Camera3D = inst.cam
	cam.set_process(false)
	cam.near = 0.05
	var head := fig.skel.find_bone("Head")
	var at: Vector3 = fig.skel.global_transform * fig.skel.get_bone_global_pose(head).origin
	if absf(fig.rotation.x) > 0.5:
		cam.global_position = at + Vector3(0.3, dist * 0.8, 0.3)
	else:
		cam.global_position = at + fig.global_basis.z * dist + fig.global_basis.x * dist * 0.35 + Vector3(0, 0.25, 0)
	cam.look_at(at)
	if wait:
		for i in 12:
			await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])

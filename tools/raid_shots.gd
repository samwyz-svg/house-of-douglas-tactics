## Screenshots of the night raid through the real screen: the start, inside the camp,
## a guard who has spotted someone, and the alarm. Needs a display.
##   godot --path . --script res://tools/raid_shots.gd -- out_dir map
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	await process_frame
	var party: Array = [{"unit": "nco_ozaawindib", "name": "Sgt Ozaawindib"}]
	for n in ["Morin", "Gagnon", "Hale"]:
		party.append({"unit": "raider", "name": n})
	BattleChoice.raid = {"map": int(args[1]), "party": party}
	change_scene_to_file("res://scenes/raid.tscn")
	await _wait(10)
	var b := current_scene
	var s: StealthSim = b.raid
	b._next_kit(s.living(BattleSim.HOUSE)[0])
	b._next_kit(s.living(BattleSim.HOUSE)[1])
	await _shot(args[0] + "/0_kits.png")
	b._begin()
	await _shot(args[0] + "/1_start.png")
	# A man with a body beside a box, before and after.
	var m: BattleSim.Unit = s.living(BattleSim.HOUSE)[3]
	var was := m.cell
	for c in s._cells_round(s.layout["boxes"][3][0], 1.5):
		if s.walk.walkable(c):
			m.cell = c
	var dead: BattleSim.Unit = s.units[s.guards.keys()[2]]
	dead.hp = 0
	dead.alive = false
	s.bodies[dead.id] = {"cell": m.cell, "hidden": false, "by": m.id}
	b._figures[m.id].position = s.feet(m)
	b._figures[dead.id].fall()
	b.carry(m.id, dead.id)
	b._select(m)
	b._refresh()
	b.cam.target = s.feet(m)
	b.cam.distance = 16.0
	await create_timer(2.0).timeout
	await _shot(args[0] + "/1b_box.png")
	b._use_ability("body", null)
	await _idle(b)
	await _shot(args[0] + "/1c_boxed.png")
	m.cell = was
	b._figures[m.id].position = s.feet(m)
	b.cam.target = Vector3(48, 2, 48)
	b.cam.distance = 80.0
	b.cam.pitch_deg = 62.0
	await _shot(args[0] + "/2_camp.png")
	# One of them has got in as far as the store.
	var u: BattleSim.Unit = s.living(BattleSim.HOUSE)[1]
	var best := Vector2i(-1, -1)
	for c in s._cells_round(s.layout["store"][1], 9):
		if s.walk.walkable(c) and not s.watched().has(s.walk.idx(c)) and (best.x < 0 or (c - s.layout["store"][1]).length_squared() < (best - s.layout["store"][1]).length_squared()):
			best = c
	u.cell = best
	b._figures[u.id].position = s.feet(u)
	b._select(u)
	b.cam.target = s.feet(u)
	b.cam.distance = 24.0
	b.cam.pitch_deg = 48.0
	await _shot(args[0] + "/3_store.png")
	if s.by_store(u.cell):
		b._use_ability("set_charge", null)
		await _idle(b)
	var g: int = s.guards.keys().filter(func(id): return s.units[id].active())[-1]
	var ev: Array = []
	s._spot(g, u, ev)
	b._play(ev)
	await _idle(b)
	await _shot(args[0] + "/4_spotted.png")
	b._on_button("end")
	await _idle(b)
	for i in 2:
		b._on_button("end")
		await _idle(b)
	await _shot(args[0] + "/5_alarm.png")
	b._to_muster()
	await _wait(5)
	await _shot(args[0] + "/6_muster.png")
	# The offer in the campaign camp, and what the camp says after a clean raid.
	var c := Campaign.start(GameData.load_all(), 3, "")
	c.s["battle"] = 2
	BattleChoice.campaign = c
	change_scene_to_file("res://scenes/camp.tscn")
	await _shot(args[0] + "/7_offer.png")
	current_scene._go_raiding()
	await _wait(10)
	b = current_scene
	s = b.raid
	b._begin()
	s.charge_set = true
	for id in s.roster:
		s.units[id].ap = 4
	s._check_outcome()
	b._show_end()
	await create_timer(4.0).timeout
	await _shot(args[0] + "/8_clean.png")
	b._to_muster()
	await _shot(args[0] + "/9_after.png")
	quit()


func _idle(b: Node) -> void:
	await _wait(2)
	while b._busy:
		await process_frame


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(path: String) -> void:
	await _wait(8)
	root.get_texture().get_image().save_png(path)

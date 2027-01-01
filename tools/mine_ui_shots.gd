## Screenshots of everything round the old mine: the setup screen, a prop under the pointer
## and the roof it brings down, a wall blown in, a man bleeding, the end, and the contract on the map.
## Needs a display.
##   godot --path . --fixed-fps 30 --script res://tools/mine_ui_shots.gd -- out_dir
extends SceneTree

const Bot := preload("res://sim/mine_bot.gd")

var _dir := ""


func _init() -> void:
	_dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	await process_frame
	BattleChoice.mine = {}
	change_scene_to_file("res://scenes/muster.tscn")
	await _shot("a_muster")
	current_scene._mine()
	await _wait(4)
	await _shot("b_setup")
	current_scene._practice["map"] = 3
	SettingsMenu.take_up(current_scene.data)
	current_scene._go()
	await _wait(10)
	var b := current_scene
	var s: MineSim = b.mine
	b.director._close_used_turn = 999
	# Everyone well into the first room with a gang in it, by the door.
	var room: Dictionary = s.layout["rooms"][1]
	var door: Dictionary = s.layout["doors"].filter(func(d): return d["rooms"].has(1))[0]
	var near: Array = s._scan_round(door["cells"][0], 6).filter(func(c): return s.layout["room_of"][s.walk.idx(c)] != 1)
	for i in s.roster.size():
		_put(b, s.units[s.roster[i]], near[i * 2])
	var lead: BattleSim.Unit = s.units[s.roster[3]]
	b._select(lead)
	await b._play(s.look_round() + s._open_door(door["cells"][0]))
	_put(b, lead, door["cells"][0])
	await b._play(s.look_round() + [{"t": "group"}])
	b._refresh()
	_look(b, room["rect"], 17.0)
	await _shot("c_room")
	# The prop with most of them under it.
	var best := -1
	for n in s.standing_props.size():
		if s.seen(Vector2i(s.layout["props"][n]) / 2) and s.prop_problem(lead, n) == "" and (best < 0 or s.held_by(n).size() > s.held_by(best).size()):
			best = n
	print("prop ", best, " holds ", s.held_by(best).size() if best >= 0 else -1)
	if best >= 0:
		var foes := s.living(BattleSim.ENEMY).filter(func(x): return not x.hidden)
		var under: Array = s.held_by(best).filter(s.walk.walkable)
		for i in mini(foes.size(), 2):
			if not under.is_empty():
				_put(b, foes[i], under[i * (under.size() - 1)])
		b._refresh()
		await _wait(3)
		var p: Vector2i = s.layout["props"][best]
		var at := Vector3(p.x * 0.5 + 0.25, 2.4, p.y * 0.5 + 0.25)
		root.warp_mouse(b.cam.unproject_position(at))
		await _wait(3)
		await _shot("d_prop")
		lead.ap = 4
		b._play(s.shoot_prop(lead, best))
		await create_timer(0.9).timeout
		await _shot("e_falling")
		await _idle(b)
		await create_timer(2.5).timeout
		_look(b, room["rect"], 15.0)
		await _shot("f_fallen")
	# Somebody is down, with a comrade beside him.
	var hurt: BattleSim.Unit = s.units[s.roster[5]]
	var ev: Array = s._wound(hurt, 999, lead)
	await b._play(ev)
	var by: BattleSim.Unit = s.units[s.roster[2]]
	_put(b, by, s._scan_round(hurt.cell, 1)[0])
	by.ap = 4
	b._select(by)
	b._refresh()
	b.cam.target = s.feet(hurt)
	b.cam.distance = 12.0
	await create_timer(1.5).timeout
	await _shot("g_bleeding")
	b._choose_ability("check_on")
	await _idle(b)
	s.outcome = BattleSim.WON
	b._show_end()
	await _shot("h_end")
	# The contract, signed and at the place, on the campaign map.
	var c := WorldCampaign.start_world(GameData.load_all(), 5, "")
	var o: Dictionary = Contracts._whole(c.def["offers"].filter(func(x): return x["key"] == "merchant_mine")[0].duplicate(true))
	o["at"] = c.journey.here()
	o["until"] = 9
	c.s["offers"] = [o]
	c.accept(0, "fair")
	BattleChoice.campaign = c
	change_scene_to_file("res://scenes/mine_setup.tscn")
	await _wait(6)
	current_scene._swap(4, 1)
	GameData.chosen = "hard"
	current_scene._changed()
	await _shot("i_contract_setup")
	current_scene._go()
	await _wait(10)
	b = current_scene
	b.mine.outcome = BattleSim.WON
	var x: BattleSim.Unit = b.mine.units[b.mine.roster[4]]
	x.alive = false
	x.hp = 0
	b._show_end()
	await _shot("j_contract_end")
	quit()


func _put(b: Node, u: BattleSim.Unit, c: Vector2i) -> void:
	u.cell = c
	b.sim._update_crouch(u)
	b._figures[u.id].position = b.sim.feet(u)


func _look(b: Node, r: Rect2i, far: float) -> void:
	b.cam.target = Vector3(r.get_center().x, 1, r.get_center().y)
	b.cam.distance = far
	b.cam.pitch_deg = 55.0


func _idle(b: Node) -> void:
	await _wait(2)
	while b._busy:
		await process_frame


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(name: String) -> void:
	await _wait(5)
	root.get_texture().get_image().save_png("%s/%s.png" % [_dir, name])

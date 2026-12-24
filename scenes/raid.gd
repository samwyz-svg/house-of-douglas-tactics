## The night raid: the battle scene with a night sky, camp fires, what the guards
## see drawn on the ground, and a few controls of its own. The rules are in
## sim/stealth_sim.gd. Once the alarm is raised it plays like any battle.
##
## Controls besides the battle's: R runs instead of sneaking, 1 to 4 the raid's own
## actions, L leaves without setting the charge (from the scrub only).
extends "res://scenes/battle.gd"

const SAFE := Color(0.30, 0.85, 0.45, 0.30)
const NEXT_TURN := Color(0.95, 0.75, 0.25, 0.34)      # nobody looks there now, but a guard will
const CAUGHT := Color(0.95, 0.25, 0.2, 0.40)
const SEES := Color(1.0, 0.22, 0.12, 0.30)
const NOTICES := Color(1.0, 0.62, 0.2, 0.15)

var raid: StealthSim
var _now: Dictionary = {}           # what the guards see: cell index -> level
var _next: Dictionary = {}          # and will see on their turn
var _path_risk: Dictionary = {}     # cell index -> the worst level on the way there
var _watch_mm: MultiMeshInstance3D
var _round_line: MeshInstance3D     # where the guard under the pointer walks next
var _fires: Array[OmniLight3D] = []
var _carried: Dictionary = {}       # body's unit id -> carrier's
var _goals: Label
var _box_labels: Array[Label3D] = []
var _kit_panel: PanelContainer      # who carries what, before the raid starts
var _kit_buttons: Dictionary = {}   # unit id -> Button


func _load_map() -> void:
	if BattleChoice.raid.is_empty():
		BattleChoice.raid = practice(data, 4)
	var made := StealthSim.prepare(data, BattleChoice.raid)
	battle_key = StealthSim.KEY
	grid = made["grid"]
	layout = made["layout"]


## A raid outside any campaign: the Scouts' NCO, two scouts and riflemen.
static func practice(d: GameData, men: int) -> Dictionary:
	var names: Dictionary = d.campaign["names"]
	var party: Array = [{"unit": "nco_ozaawindib", "name": d.units["nco_ozaawindib"]["name"]}]
	for i in men - 1:
		party.append({"unit": "raider", "name": names["scout"].pick_random() if i == 0 else names["man"].pick_random()})
	return {"map": int(d.stealth["maps"].pick_random()), "party": party}


func _make_sim() -> BattleSim:
	raid = StealthSim.open(data, grid, layout)
	return raid


func _make_director() -> BattleDirector:
	var d := RaidDirector.new()
	d.raid = raid
	return d


# --- the night -------------------------------------------------------------------------

func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("0b1424")
	sm.sky_horizon_color = Color("26344d")
	sm.ground_horizon_color = Color("1c2638")
	sm.ground_bottom_color = Color("0b0f18")
	sm.sun_angle_max = 4.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("6f8fc8")
	e.ambient_light_energy = 0.27
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color("1b2740")
	e.fog_density = 0.004
	e.fog_sky_affect = 0.3
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.95
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_hdr_threshold = 1.1
	env.environment = e
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48, -35, 0)
	moon.light_color = Color("a9c2f0")
	moon.light_energy = 0.36
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 120.0
	moon.shadow_normal_bias = 2.0
	moon.shadow_opacity = 0.8
	add_child(moon)


func _build_markers() -> void:
	super()
	cam.target = sim.feet(sim.living(BattleSim.HOUSE)[0]) + Vector3(0, 0, -7)
	cam.yaw_deg = 0.0
	cam.pitch_deg = 52.0
	cam.distance = 34.0
	_watch_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE
	tile.material = (_reach_mm.multimesh.mesh as PlaneMesh).material
	mm.mesh = tile
	_watch_mm.multimesh = mm
	add_child(_watch_mm)
	_round_line = MeshInstance3D.new()
	_round_line.mesh = ImmediateMesh.new()
	_round_line.material_override = _flat_mat(Color("ffb060"), true)
	add_child(_round_line)
	for b in layout["boxes"]:
		_box((sim.walk.world_pos(b[0]) + sim.walk.world_pos(b[1])) * 0.5)
	for f in layout["fires"]:
		_fire(sim.walk.world_pos(f[0]), float(f[1]))


## A long chest with a lid, over the block that stands for it on the map.
func _box(at: Vector3) -> void:
	at.y = 2.0
	var wood := _flat_mat(Color("8a6238"))
	var iron := _flat_mat(Color("2b2a2a"))
	var parts := [[Vector3(2.04, 0.86, 1.04), Vector3(0, 0.43, 0), wood], [Vector3(2.14, 0.17, 1.14), Vector3(0, 0.945, 0), _flat_mat(Color("a57a48"))]]
	for x in [-0.7, 0.7]:
		parts.append([Vector3(0.09, 1.05, 1.18), Vector3(x, 0.53, 0), iron])
	for y in [0.3, 0.58]:                                    # gaps between the planks
		parts.append([Vector3(2.05, 0.02, 1.05), Vector3(0, y, 0), iron])
	for p in parts:
		var part := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[0]
		bm.material = p[2]
		part.mesh = bm
		part.position = at + p[1]
		add_child(part)
	var l := Label3D.new()
	l.text = "Empty box"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0011
	l.font_size = 26
	l.outline_size = 8
	l.modulate = Color("a9e08a")
	l.position = at + Vector3(0, 1.6, 0)
	l.visible = false
	add_child(l)
	_box_labels.append(l)


func _fire(at: Vector3, reach: float) -> void:
	var wood := _flat_mat(Color("2a1a10"))
	for k in 5:
		var logs := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.08
		cm.height = 0.9
		cm.material = wood
		logs.mesh = cm
		logs.position = at + Vector3(0, 0.15, 0)
		logs.rotation = Vector3(1.25, k * TAU / 5.0, 0)
		add_child(logs)
	var flames := CPUParticles3D.new()
	flames.amount = 26
	flames.lifetime = 0.7
	flames.preprocess = 1.0
	flames.mesh = BattleFx.soft_quad(0.6, true)
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.2
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.gravity = Vector3(0, 1.5, 0)
	flames.initial_velocity_min = 0.5
	flames.initial_velocity_max = 1.1
	flames.scale_amount_min = 0.5
	flames.scale_amount_max = 1.2
	flames.color_ramp = BattleFx.fade_ramp(Color(1.0, 0.5, 0.15, 0.7))
	flames.position = at + Vector3(0, 0.2, 0)
	add_child(flames)
	var light := OmniLight3D.new()
	light.light_color = Color("ff9a48")
	light.light_energy = 2.6
	light.omni_range = reach + 3.0
	light.omni_attenuation = 1.2
	light.position = at + Vector3(0, 1.3, 0)
	add_child(light)
	_fires.append(light)


func _process(delta: float) -> void:
	super(delta)
	var t := Time.get_ticks_msec() / 1000.0
	for i in _fires.size():
		_fires[i].light_energy = 2.5 + 0.35 * sin(t * 9.0 + i * 2.1) + 0.2 * sin(t * 23.0 + i)
	for body in _carried:
		var man: Node3D = _figures[_carried[body]]
		_figures[body].position = man.position - man.global_basis.z * 0.9


# --- what the playback asks for ----------------------------------------------------------

func show_guard(id: int, state: int) -> void:
	_states[id].text = ["", "?", "!"][state]
	_states[id].font_size = 60
	_states[id].modulate = Color("ff5a40") if state == StealthSim.ALERT else Color("ffd24a")


func show_state(u: BattleSim.Unit, level: int) -> void:
	if raid.alarm or u.side == BattleSim.HOUSE:
		super(u, level)
	elif u.active():
		show_guard(u.id, raid.guards[u.id]["state"] if raid.guards.has(u.id) else StealthSim.CALM)


func carry(who: int, body: int) -> void:
	_carried[body] = who


func lay(body: int, at: Vector3, box: int) -> void:
	_carried.erase(body)
	_figures[body].position = at
	_figures[body].visible = box < 0


func show_charge() -> void:
	var at := Vector3(layout["store"][0].x + 1.0, 3.15, layout["store"][0].y + 1.0)
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.45, 0.25, 0.3)
	bm.material = _flat_mat(Color("7a2f22"))
	box.mesh = bm
	box.position = at
	add_child(box)
	fx.floating_text(at + Vector3(0, 1.0, 0), "Charge set", Color("a9e08a"))


## A ring as wide as the noise carries.
func show_noise(at: Vector3, radius: float) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.outer_radius = 1.0
	tm.inner_radius = 0.93
	tm.rings = 48
	tm.ring_segments = 4
	var mat := _flat_mat(Color(0.8, 0.9, 1.0, 0.7), true)
	mat.no_depth_test = true
	tm.material = mat
	ring.mesh = tm
	ring.position = at + Vector3(0, 0.15, 0)
	ring.scale = Vector3(0.1, 1, 0.1)
	add_child(ring)
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(radius, 1, radius), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.8)
	tw.tween_callback(ring.queue_free)


func on_alarm() -> void:
	for id in raid.guards:
		_states[id].text = ""
	_buttons["run"].visible = false
	_momentum.get_parent().visible = true


# --- the screen ------------------------------------------------------------------------------

func _build_ui() -> void:
	super()
	_momentum.get_parent().visible = false
	_goals = Label.new()
	_goals.add_theme_font_size_override("font_size", 16)
	_status.get_parent().add_child(_goals)
	_bar.offset_left = -660
	_bar.offset_right = 660
	for spec in [["run", "", 1], ["leave", "Leave [L]", 6]]:
		var b := Button.new()
		b.text = spec[1]
		b.custom_minimum_size = Vector2(150, 44)
		b.add_theme_font_size_override("font_size", 16)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_button.bind(spec[0]))
		_bar.add_child(b)
		_bar.move_child(b, spec[2])
		_buttons[spec[0]] = b


func _welcome() -> void:
	_log_line("[b]%s.[/b] %s" % [data.stealth["name"], data.stealth["text"]])
	_log_line("[color=#ff7a66]Red ground:[/color] a guard sees you there. [color=#ffb060]Orange:[/color] he notices something and comes to look. Of the squares you can move to, green ones are safe and yellow ones will be looked at on the guards' turn. Point at a guard to see where he goes next.")
	_select(sim.living(BattleSim.HOUSE)[0])
	_offer_kits()


## Before the first move: a crossbow or a silenced rifle for each man.
func _offer_kits() -> void:
	_kit_panel = _panel()
	_kit_panel.set_anchors_preset(Control.PRESET_CENTER)
	_kit_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_kit_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_end_panel.get_parent().add_child(_kit_panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	_kit_panel.add_child(rows)
	_kit_text(rows, "Who carries what?", 26)
	var n: Dictionary = data.stealth["noise"]
	_kit_text(rows, "Crossbow: all but silent, 6 bolts and no more. An ordinary rifle on his back for a fight.", 17)
	_kit_text(rows, "Silenced rifle: hits harder and can be reloaded, but guards within %d m of him, or %d m of where\nthe bullet strikes, come to look. %d men at most." % [n["rifle_shot"], n["rifle_strike"], raid.kits()[1]["max"]], 17)
	for u in sim.living(BattleSim.HOUSE):
		var row := HBoxContainer.new()
		rows.add_child(row)
		_kit_text(row, u.name, 20).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_kit_buttons[u.id] = _kit_button(row, "", _next_kit.bind(u))
	_kit_button(rows, "Begin [Enter]", _begin)
	_show_kits()


func _kit_text(parent: Control, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)
	return l


func _kit_button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 44)
	b.add_theme_font_size_override("font_size", 18)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _next_kit(u: BattleSim.Unit) -> void:
	if raid.set_kit(u, (raid.kit_of(u) + 1) % raid.kits().size()):
		sound.flat("ui_click")
		_figures[u.id].hold(u.weapon()["key"])
	_show_kits()
	_refresh()


func _show_kits() -> void:
	var full: bool = sim.living(BattleSim.HOUSE).filter(func(x): return raid.kit_of(x) == 1).size() >= int(raid.kits()[1]["max"])
	for id in _kit_buttons:
		var which := raid.kit_of(sim.units[id])
		_kit_buttons[id].text = raid.kits()[which]["name"]
		_kit_buttons[id].disabled = which == 0 and full


func _begin() -> void:
	sound.flat("ui_click")
	_kit_panel.visible = false


func _choosing() -> bool:
	return _kit_panel != null and _kit_panel.visible


func _refresh() -> void:
	if raid.alarm:
		_now = {}
		_next = {}
	else:
		_now = raid.watched()
		_next = raid.watched_next()
		for id in raid.guards:
			if sim.units[id].active():
				var d: Vector2i = WalkGrid.DIRS[raid.guards[id]["dir"]]
				_figures[id].face_dir(Vector3(d.x, 0, d.y))
	_path_risk.clear()
	super()
	var loaded := not raid.alarm and _selected != null and raid.carried_by(_selected) >= 0
	for i in _box_labels.size():
		_box_labels[i].visible = loaded and raid.boxes[i] < 0
	var mm := _watch_mm.multimesh
	var cells := _now.keys()
	mm.instance_count = cells.size()
	for k in cells.size():
		mm.set_instance_transform(k, Transform3D(Basis(), sim.walk.world_pos(sim.walk.cell_of(cells[k])) + Vector3(0, 0.025, 0)))
		mm.set_instance_color(k, SEES if _now[cells[k]] == StealthSim.SEEN else NOTICES)


func _play(events: Array) -> void:
	_watch_mm.visible = false
	(_round_line.mesh as ImmediateMesh).clear_surfaces()
	await super(events)
	_watch_mm.visible = true


## Worst look any guard gets at him on the way to a cell, ending there.
func _risk_to(i: int) -> int:
	if _path_risk.has(i):
		return _path_risk[i]
	var r: Dictionary = _reach["safe"] if _reach["safe"]["dist"][i] < WalkGrid.INF else _reach["plain"]
	var before: int = r["prev"][i]
	var out: int = 0 if before == WalkGrid.NONE else maxi(_now.get(i, 0), _risk_to(before))
	_path_risk[i] = out
	return out


func _reach_colour(c: Vector2i) -> Color:
	if raid.alarm:
		return super(c)
	var i := sim.walk.idx(c)
	if _risk_to(i) > 0:
		return CAUGHT
	return NEXT_TURN if _next.has(i) else SAFE


func _move_text(c: Vector2i, cost: int) -> String:
	var text := super(c, cost)
	if raid.alarm:
		return text
	var risk := raid.risk(_selected, sim.route(_reach, c))
	if risk["by"] >= 0:
		text += "\n%s will spot him on the way" % sim.units[risk["by"]].name
	elif not risk["noticed"].is_empty():
		text += "\n%s will notice something and come to look" % sim.units[risk["noticed"][0]].name
	if not risk["heard"].is_empty():
		text += "\nRunning: heard by %d guard%s" % [risk["heard"].size(), "" if risk["heard"].size() == 1 else "s"]
	var later: int = _next.get(sim.walk.idx(c), 0)
	if later > 0:
		text += "\nA guard %s him here on their turn" % ("will spot" if later == StealthSim.SEEN else "may notice")
	elif risk["by"] < 0 and risk["noticed"].is_empty() and risk["heard"].is_empty():
		text += "\nSafe: nobody looks here before your next turn"
	if raid.in_scrub(c):
		text += "\nIn the scrub: hidden unless a guard walks into him"
	return text


func _enemy_text(u: BattleSim.Unit) -> String:
	if raid.alarm or not raid.guards.has(u.id):
		return super(u)
	var gd: Dictionary = raid.guards[u.id]
	var text := u.name
	match gd["state"]:
		StealthSim.CALM:
			text += "\nOn his round; the line shows his next turn" if gd["look"].is_empty() else "\nStands guard, looking about him"
		StealthSim.SUSPICIOUS:
			text += "\nHeard or noticed something: goes to look on his turn"
		StealthSim.ALERT:
			text += "\nRaises the alarm on his next turn unless you silence him"
	_draw_round(u)
	if _selected == null:
		return text
	if sim.distance_m(_selected, u) <= float(data.abilities["takedown"]["range_m"]):
		text += "\nWithin reach: Takedown [1], 2 AP"
	if raid.carried_by(_selected) >= 0:
		return text + "\n%s has his hands full" % _short(_selected)
	text += "\n" + _in_his_words(_selected, _night_shot(_selected, u))
	if raid.is_quiet(_selected) and _selected.weapon()["mag"] > 0 and sim.can_see(_selected, u):
		var others := raid.hear_shot(_selected, u).size()
		text += "\nNo other guard would hear it" if others == 0 else "\n%d other guard%s would hear it and come to look" % [others, "" if others == 1 else "s"]
	return text


## The crossbow's text, for whichever quiet weapon he has.
func _in_his_words(u: BattleSim.Unit, text: String) -> String:
	return text if u.weapon()["w"].get("silent", false) else text.replace("Crossbow", "Silenced rifle").replace(" quietly", "").replace("bolts", "rounds")


func _night_shot(u: BattleSim.Unit, target: BattleSim.Unit) -> String:
	var e: Dictionary = u.weapon()
	if not raid.is_quiet(u):
		return "Rifle in hand: firing it raises the alarm at once"
	var bolts: bool = e["w"].get("silent", false)
	if e["mag"] <= 0:
		return "Crossbow empty: one cassette each" if bolts else "Rifle empty: reload [F]"
	if not sim.can_see(u, target):
		return "No clear shot"
	var key := "night/%d/%d/%d/%s" % [u.id, target.id, e["mag"], u.aimed]
	if key != _estimate_key:
		_estimate_key = key
		_estimate_text = "Crossbow, %d m: %d%% to kill quietly%s   (%d AP, %d bolts left)" % [roundi(sim.distance_m(u, target)), roundi(raid.kill_chance(u, target) * 100.0), ", aimed" if u.aimed else "", sim.shot_ap(u), e["mag"]]
		var friend := sim.friend_in_line(u, target)
		if friend != null:
			_estimate_text += _friend_warning(friend)
	return _estimate_text


func _draw_round(u: BattleSim.Unit) -> void:
	var im: ImmediateMesh = _round_line.mesh
	im.clear_surfaces()
	var steps := raid.steps_of(u.id)
	if steps.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	im.surface_add_vertex(sim.feet(u) + Vector3(0, 0.2, 0))
	for s in steps:
		im.surface_add_vertex(sim.walk.world_pos(s[0]) + Vector3(0, 0.2, 0))
	if steps[-1][1] >= 0:                                 # and which way he ends up looking
		var d: Vector2i = WalkGrid.DIRS[steps[-1][1]]
		var tip := sim.walk.world_pos(steps[-1][0]) + Vector3(d.x, 0.2, d.y).normalized() * 1.6 + Vector3(0, 0.2, 0)
		im.surface_add_vertex(tip)
	im.surface_end()


func _update_hover() -> void:
	if not _busy:
		(_round_line.mesh as ImmediateMesh).clear_surfaces()
	super()
	if _choosing():
		_tip.text = ""
		_hover_cell.visible = false
		return
	if not _busy and _aiming == "" and not raid.alarm:
		var box := raid.box_at(_cell_under_pointer())
		if box >= 0:
			_tip.text = "A long box, empty. A body fits in it: carry one here and press [3]" if raid.boxes[box] < 0 else "There is a body in this box. Nobody will look"
			_tip.position = get_viewport().get_mouse_position() + Vector2(18, 14)
	if _busy or _aiming == "" or data.abilities[_aiming]["target"] != "cell":
		return
	var c := _cell_under_pointer()
	if c.x < 0:
		return
	_hover_cell.visible = sim.walk.walkable(c)
	if _hover_cell.visible:
		_hover_cell.position = sim.walk.world_pos(c) + Vector3(0, 0.05, 0)
	var why := raid.pebble_problem(_selected, c)
	_tip.text = why.capitalize() if why != "" else "Click to throw it here: guards within %d m come to look" % int(data.stealth["noise"]["pebble"])
	_tip.position = get_viewport().get_mouse_position() + Vector2(18, 14)


func _cell_under_pointer() -> Vector2i:
	var pick := _pick()
	return pick["unit"].cell if pick.has("unit") else pick.get("cell", Vector2i(-1, -1))


func _click() -> void:
	if _choosing() or _busy or sim.outcome != BattleSim.ONGOING:
		return
	if _aiming != "" and data.abilities[_aiming]["target"] == "cell":
		var c := _cell_under_pointer()
		var why := raid.pebble_problem(_selected, c) if c.x >= 0 else "pick a spot on the ground"
		if why != "":
			_refuse("%s: %s." % [data.abilities[_aiming]["name"], why])
			return
		_aiming = ""
		_play(raid.throw_pebble(_selected, c))
		return
	if not raid.alarm and _aiming == "":
		var pick := _pick()
		if pick.has("unit") and pick["unit"].side == BattleSim.ENEMY and _selected != null and raid.carried_by(_selected) >= 0:
			_refuse("His hands are full: put the body down first.")
			return
	super()


func _unhandled_input(event: InputEvent) -> void:
	if _choosing():
		if event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_begin()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_R, KEY_L]:
		_on_button("run" if event.keycode == KEY_R else "leave")
		return
	super(event)


func _on_button(which: String) -> void:
	if _choosing() and which not in ["camera", "sound"]:
		return
	if which not in ["run", "leave", "end", "reload"] or _busy or sim.outcome != BattleSim.ONGOING:
		super(which)
		return
	match which:
		"run":
			if raid.alarm or _selected == null:
				return
			if raid.carried_by(_selected) >= 0:
				_refuse("Nobody runs with a body on his back.")
				return
			raid.set_running(_selected, not raid.running[_selected.id])
			sim._update_crouch(_selected)
			sound.flat("ui_click")
			_refresh()
		"leave":
			if raid.call_off():
				_show_end()
			else:
				_refuse("Everyone has to be back in the scrub at the southern edge first.")
		"end":
			if raid.alarm:
				super(which)
				return
			sound.flat("ui_click")
			_play(sim.end_turn())
		"reload":
			if _selected != null and _selected.weapon()["w"].get("silent", false):
				_refuse("One cassette of bolts each: there is no more.")
			else:
				super(which)


func _condition(u: BattleSim.Unit) -> String:
	if raid.alarm:
		return super(u)
	var out := ""
	if raid.carried_by(u) >= 0:
		out += "\ncarrying a body"
	elif raid.running.get(u.id, false):
		out += "\nrunning"
	return out


func _squad_line() -> String:
	return ""


func _show_squad_ring() -> void:
	_squad_ring.visible = false


func _update_status() -> void:
	super()
	var lines := _status.text.split("\n")
	lines[0] = "%s  |  Turn %d  |  %s" % [data.stealth["name"], sim.turn, "ALARM" if raid.alarm else "The camp is quiet"]
	lines.remove_at(lines.size() - 1)
	_status.text = "\n".join(lines)
	var goals: PackedStringArray = []
	goals.append("%s  %s" % ["✓" if raid.charge_set else "•", "Set the charge at the ammunition store"])
	goals.append("•  Get everyone back to the scrub in the south")
	goals.append("%s  No alarm (main objective)" % ("✗" if raid.alarm else "•"))
	for b in data.stealth["bonuses"]:
		if b["on"]:
			goals.append("%s  Bonus: %s" % ["✗" if raid.alarm or not raid.bonus_kept(b["key"]) else "•", b["name"]])
	_goals.text = "\n".join(goals)
	_buttons["reload"].visible = raid.alarm or _selected != null and not _selected.weapon()["w"].get("silent", false)     # one cassette of bolts each
	_buttons["run"].text = "Sneak [R]" if _selected != null and raid.running.get(_selected.id, false) else "Run [R]"


func _show_end() -> void:
	var r := raid.results()
	if r["done"]:
		await _blow_up()
	sound.flat("victory" if r["quiet"] else "defeat")
	_end_panel.visible = true
	var text := ""
	if r["quiet"]:
		text = "In and out\nThe store goes up, and nobody knows who did it."
	elif r["done"]:
		text = "The store is blown\nBut the whole camp saw you. The enemy will be ready."
	elif raid.called_off:
		text = "Called off\nThe store still stands. Nobody will be late to the next battle."
	else:
		text = "Lost in the dark\nNobody came back out of the camp."
	if r["quiet"]:
		for b in data.stealth["bonuses"]:
			if b["on"]:
				text += "\n%s %s" % ["✓" if r["bonuses"].has(b["key"]) else "✗", b["name"]]
		text += "\n+%d XP for the whole company" % r["xp"]
	if BattleChoice.campaign != null:
		var report := BattleChoice.campaign.finish_raid(raid, BattleChoice.raid["party"])
		if report["pay"] > 0:
			text += "\nPay: £%d" % report["pay"]
		if report["delay"] > 0:
			text += "\nThe enemy's reserves will be %d turns late." % report["delay"]
		report = report.merged({"again": false})
		text += "\n" + _losses(report)
	elif r["quiet"]:
		text += "\nIn the campaign, the enemy's reserves would now be %d turns late." % int(data.campaign["raid"]["delay_turns"])
	_end_label.add_theme_font_size_override("font_size", 21)
	_end_label.text = text
	_log_line("[b]The raid is over on turn %d.[/b]" % sim.turn)


## The long fuse burns down.
func _blow_up() -> void:
	var at := Vector3(layout["store"][0].x + 1.0, 3.0, layout["store"][0].y + 1.0)
	cam.allow_glide()
	cam.glide_to(at, 1.0)
	await get_tree().create_timer(1.3).timeout
	var light := OmniLight3D.new()
	light.light_color = Color("ffb060")
	light.light_energy = 7.0
	light.omni_range = 34.0
	light.position = at + Vector3(0, 3, 0)
	add_child(light)
	create_tween().tween_property(light, "light_energy", 1.5, 2.2)
	fx._burst(at, 60, 1.4, Color(1.0, 0.6, 0.2, 0.9), 2.0, 6.0, Vector3.UP, 80.0, 3.0, 9.0, Vector3(0, 1, 0), 3.0)
	fx._burst(at, 50, 5.0, Color(0.16, 0.14, 0.13, 0.8), 4.0, 9.0, Vector3.UP, 50.0, 2.0, 6.0, Vector3(0.3, 0.8, 0), 1.5)
	sound.at("spats", at, 6.0)
	sound.at("black_powder", at, 6.0)
	cam.shake(1.5)
	await get_tree().create_timer(1.8).timeout


func _stances_apply() -> bool:
	return raid.alarm

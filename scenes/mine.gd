## The old mine: the battle scene underground. The roof is left out and the rock is drawn as
## if sliced off above a man's head, so the rooms can be seen from over them; what nobody
## has looked at yet is solid black. Light comes from the men's own lanterns, the gang's
## lamps and the way in. The rules are in sim/mine_sim.gd.
##
## Controls besides the battle's: click a pit prop to shoot it out, T checks on a fallen man,
## H takes the strongbox, L goes home without it (from the way in only).
extends "res://scenes/battle.gd"

const CUT := MineMap.FLOOR + 4                     # voxels: 2 m above the floor
const LANTERN := Color("ffc27a")
const WATCHED := Color(1.0, 0.35, 0.15, 0.36)
const GANG_FACES := ["house_head_02", "house_head_04", "house_head_06", "house_head_07", "house_head_08", "house_head_09"]
const FALLS := Color(1.0, 0.45, 0.15, 0.45)

var mine: MineSim
var _shown: VoxelGrid                              # what is drawn
var _known := PackedByteArray()                    # per cell, as far as the playback has got
var _lamps: Array = []                             # [cell, Node3D]
var _goods: Node3D
var _goods_label: Label3D
var _bleed_labels: Dictionary = {}                 # unit id -> Label3D
var _fall_mm: MultiMeshInstance3D                  # where the roof would come down
var _falls: Dictionary = {}                        # prop -> [cells it alone holds], until something changes
var _watched: Dictionary = {}                      # cell -> names of those who would fire
var _goals: Label


func _load_map() -> void:
	if BattleChoice.mine.is_empty():
		BattleChoice.mine = practice(data, 1 + randi() % 9999, "")
	var made := MineSim.prepare(data, BattleChoice.mine)
	battle_key = MineSim.KEY
	grid = made["grid"]
	layout = made["layout"]


## Six men outside any campaign.
static func practice(d: GameData, number: int, level: String) -> Dictionary:
	var rng := SimRng.new(SimRng.mix(number) ^ SimRng.mix(0x6A1D))
	var names: Array = d.campaign["names"]["man"].duplicate()
	var ncos: Array = d.units.values().filter(func(u): return u.get("nco", false))
	var nco: Dictionary = ncos[rng.range_int(ncos.size())]
	var party: Array = [{"unit": nco["key"], "name": nco["name"]}]
	for key in ["engineer", "medic"]:
		party.append({"unit": key, "name": d.units[key]["name"]})
	for key in ["pit_rifleman", "pit_rifleman", "pit_shotgun"]:
		party.append({"unit": key, "name": names.pop_at(rng.range_int(names.size()))})
	return {"map": number, "party": party, "difficulty": level}


func _make_sim() -> BattleSim:
	mine = MineSim.open(data, grid, layout)
	_send_down()
	return mine


func _send_down() -> void:
	if BattleChoice.campaign != null:
		BattleChoice.campaign.data = data
		BattleChoice.campaign.send_down(mine, BattleChoice.mine["party"])


func _make_director() -> BattleDirector:
	var d := MineDirector.new()
	d.mine = mine
	return d


# --- what is drawn ---------------------------------------------------------------------------

func _drawn_grid() -> VoxelGrid:
	_known.resize(MineMap.SIZE * MineMap.SIZE)
	_shown = VoxelGrid.new(grid.sx, grid.sy, grid.sz, grid.chunk, data.materials)
	_shown.fill_box(0, 0, 0, grid.sx - 1, CUT - 1, grid.sz - 1, _rock())
	return _shown


func _rock() -> int:
	return int(data.material_by_key["mine_rock"]["id"])


## Draws these cells as they are now, and a door at their edge.
func light_up(cells: Array) -> void:
	for c in cells:
		_known[c.x + c.y * MineMap.SIZE] = 1
	for c in cells:
		_draw_cell(c)
	for d in layout["doors"]:
		for c in d["cells"]:
			if WalkGrid.DIRS.any(func(s): return _is_known(c + s)):
				_known[c.x + c.y * MineMap.SIZE] = 1
				_draw_cell(c)
	_show_lamps()


func _is_known(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < MineMap.SIZE and c.y < MineMap.SIZE and _known[c.x + c.y * MineMap.SIZE] == 1


func _draw_cell(c: Vector2i) -> void:
	for z in range(c.y * 2, c.y * 2 + 2):
		for x in range(c.x * 2, c.x * 2 + 2):
			for y in CUT:
				var m := grid.get_mat(x, y, z)
				if _shown.get_mat(x, y, z) != m:
					_shown.set_mat(x, y, z, m)


## Brings the picture up to date with the sim: shot-up crates, blown walls, fallen roofs.
func redraw() -> void:
	for ch in grid.take_dirty_chunks():
		if ch.y * grid.chunk >= CUT:
			continue
		for z in range(ch.z * grid.chunk / 2, (ch.z + 1) * grid.chunk / 2):
			for x in range(ch.x * grid.chunk / 2, (ch.x + 1) * grid.chunk / 2):
				if _is_known(Vector2i(x, z)):
					_draw_cell(Vector2i(x, z))


func _dress() -> void:
	dressing.grid = grid


func _build_scatter() -> void:
	pass


func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8a93b0")
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_hdr_threshold = 1.1
	env.environment = e
	add_child(env)


func _ground(_p: Vector2) -> float:
	return MineMap.FLOOR * 0.5


func _lantern(parent: Node3D, at: Vector3, reach: float, energy: float, colour := LANTERN) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.1
	l.position = at
	parent.add_child(l)
	return l


func _build_markers() -> void:
	super()
	world.mesher.cut_y = CUT
	world.mesher.cut_id = _rock()
	world.rebuild_all()
	cam.target = sim.feet(sim.living(BattleSim.HOUSE)[0]) + Vector3(0, 0, -3)
	cam.yaw_deg = 0.0
	cam.pitch_deg = 58.0
	cam.distance = 21.0
	_fall_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE
	tile.material = _flat_mat(FALLS, true)
	mm.mesh = tile
	_fall_mm.multimesh = mm
	add_child(_fall_mm)


func _build_mission() -> void:
	super()
	var way: Rect2i = layout["exit"]
	_outline(way, Color("8fd0ff"))
	_exit_label = _place_label(Vector3(way.get_center().x + 0.5, 3.4, way.end.y - 1.0), "Way out")
	_exit_label.modulate = Color("8fd0ff")
	_lantern(self, Vector3(way.get_center().x + 0.5, 3.0, way.end.y + 0.5), 11.0, 2.6, Color("cfe2ff"))
	for l in layout["lamps"]:
		_lamps.append([l[0], _lamp(sim.walk.world_pos(l[0]), float(l[1]))])
	_goods = UnitFigure._scene("res://art/props/ammo_box.glb").instantiate()
	_goods.scale = Vector3.ONE * 1.5
	add_child(_goods)
	_goods_label = _place_label(Vector3.ZERO, "Strongbox")
	_goods_label.modulate = Color("ffd24a")
	var all: Array = []
	for i in _known.size():
		if mine.explored[i] == 1:
			all.append(Vector2i(i % MineMap.SIZE, i / MineMap.SIZE))
	light_up(all)
	show_goods()


## A lantern on a post.
func _lamp(at: Vector3, reach: float) -> Node3D:
	var post := Node3D.new()
	post.position = at
	add_child(post)
	var wood := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.07
	cm.height = 1.7
	cm.material = _flat_mat(Color("5a4028"))
	wood.mesh = cm
	wood.position.y = 0.85
	post.add_child(wood)
	var glass := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 0.26, 0.18)
	var glow := _flat_mat(Color(3.0, 2.0, 1.0), true)
	bm.material = glow
	glass.mesh = bm
	glass.position.y = 1.8
	post.add_child(glass)
	_fires.append(_lantern(post, Vector3(0, 1.9, 0), reach + 3.5, 2.4, Color("ffb35c")))
	return post


func _show_lamps() -> void:
	for l in _lamps:
		l[1].visible = _is_known(l[0])
	if _goods_label != null:
		show_goods()


func _make_figure(u: BattleSim.Unit) -> void:
	super(u)
	if u.side == BattleSim.HOUSE:
		_lantern(_figures[u.id], Vector3(0.35, 1.7, 0.5), 9.0, 1.25)
		_labels[u.id].font_size = 22
	else:
		_figures[u.id].plain_clothes({"runner_boss": Color("8a5a3a"), "runner_blade": Color("4a5560")}.get(u.key, Color("5a5040")))


## The gang are men for hire: none of ours, and none of anybody's army.
func _model_for(u: BattleSim.Unit) -> String:
	return super(u) if u.side == BattleSim.HOUSE else "house_rifleman"


func _faces_for(u: BattleSim.Unit) -> Array:
	return super(u) if u.side == BattleSim.HOUSE else [GANG_FACES[u.id % GANG_FACES.size()]]


## Six men in a narrow tunnel: no first names, and his HP only once he has lost some.
func _pose(u: BattleSim.Unit) -> void:
	super(u)
	if _labels.has(u.id):
		_set_label(u, u.hp)


func _set_label(u: BattleSim.Unit, hp: int, _dir := Vector3.ZERO) -> void:
	_labels[u.id].text = _short(u) + ("\n%d/%d" % [hp, u.hp_max] if hp < u.hp_max else "") + _condition(u)


func _short(u: BattleSim.Unit) -> String:
	return super(u).trim_prefix("Sgt ").trim_prefix("Sapper ").trim_prefix("Orderly ")


## Where the strongbox is: on the floor, once that has been seen, or on a man's back.
func show_goods() -> void:
	if mine.carrier >= 0:
		_goods.reparent(_figures[mine.carrier], false)
		_goods.position = Vector3(0, 1.25, -0.3)
		_goods.rotation = Vector3(PI / 2.0, 0, 0)
		_goods.visible = true
		_goods_label.visible = false
		return
	_goods.reparent(self, false)
	_goods.rotation = Vector3.ZERO
	var on_crate := not mine.taken
	_goods.position = Vector3(mine.goods_cell.x + 0.5, 1.0 + (0.5 if on_crate else 0.0) + 0.17, mine.goods_cell.y + 0.5)
	_goods.visible = _is_known(mine.goods_cell)
	_goods_label.position = _goods.position + Vector3(0, 1.3, 0)
	_goods_label.visible = _goods.visible


# --- the screen ---------------------------------------------------------------------------------

func _build_ui() -> void:
	super()
	var orders := _panel()
	orders.position = Vector2(16, 196)
	_ui.add_child(orders)
	_ui.move_child(orders, 1)
	_goals = Label.new()
	_goals.add_theme_font_size_override("font_size", 15)
	orders.add_child(_goals)
	_turn_bar.move_child(_bar_button(_turn_bar, "leave", "Go home [L]", Vector2(160, 36), 15), 0)


func _welcome() -> void:
	_log_line("[b]%s.[/b] %s" % [data.battles[battle_key]["name"], data.battles[battle_key]["briefing"]])
	_log_line("Nobody knows what is in a room until he opens it. Open a door, and they run for cover. Blow a way in through the rock beside them, and they are stunned for a turn.")
	_log_line("[color=#ffb060]Pit props[/color] hold up the roof. Point at one to see what would come down, and click to shoot it out.")
	_select(sim.living(BattleSim.HOUSE)[0])


func _refresh() -> void:
	_falls.clear()
	_watched.clear()
	super()
	show_goods()
	for id in mine.roster:
		if not mine.bleeding.has(id) or sim.outcome != BattleSim.ONGOING:
			if _bleed_labels.has(id):
				_bleed_labels[id].visible = false
			continue
		if not _bleed_labels.has(id):
			_bleed_labels[id] = _place_label(Vector3.ZERO, "")
			_bleed_labels[id].modulate = Color("ff6a50")
		var left: int = mine.bleeding[id]
		_bleed_labels[id].text = "%s is bleeding\n%s" % [sim.units[id].name, "Last turn to reach him!" if left == 1 else "%d turns left" % left]
		_bleed_labels[id].position = sim.feet(sim.units[id]) + Vector3(0, 1.1, 0)
		_bleed_labels[id].visible = true


func _play(events: Array) -> void:
	_fall_mm.visible = false
	await super(events)


func show_state(u: BattleSim.Unit, level: int) -> void:
	super(u, level)
	if u.side == BattleSim.ENEMY and level == BattleSim.STEADY and mine.watching.has(u.id) and u.active():
		_states[u.id].text = "watching"
		_states[u.id].modulate = Color("ff9a80")


func _who_watches(c: Vector2i) -> Array:
	if not _watched.has(c):
		_watched[c] = [] if mine.watching.is_empty() else mine.watched_by(c, _selected.stand_height if _selected.stance == BattleSim.STAND else _selected.height)
	return _watched[c]


func _reach_colour(c: Vector2i) -> Color:
	return WATCHED if not _who_watches(c).is_empty() else super(c)


func _move_text(c: Vector2i, cost: int) -> String:
	var by := _who_watches(c)
	return super(c, cost) + ("" if by.is_empty() else "\n%s is watching that ground and will fire" % sim.units[by[0]].name.trim_suffix("s"))


func _turn_text() -> String:
	var gang := sim.living(BattleSim.ENEMY).filter(func(u): return not u.hidden).size()
	return "%s, %s   |   Turn %d   |   %s\nEnemies seen %d" % [data.battles[battle_key]["name"], mine.hard["name"].to_lower(), sim.turn, "Your turn" if sim.side_to_move == BattleSim.HOUSE else "Enemy turn", gang]


func _update_status() -> void:
	super()
	var found := _is_known(mine.goods_cell)
	var lines: PackedStringArray = []
	lines.append(("✓ " if found or mine.taken else "○ ") + "Find the strongbox")
	lines.append(("✓ " if mine.taken else "○ ") + "Take it")
	if mine.taken and mine.carrier < 0:
		lines.append("○ Pick it up again")
	lines.append("○ Get everyone back to the way in")
	_goals.text = "\n".join(lines)
	_buttons["leave"].visible = not mine.taken


func _show_squad_ring() -> void:
	_squad_ring.visible = false


func _squad_line() -> String:
	if _selected.id == mine.carrier:
		return "Carries the strongbox"
	return ""


func _state_words(u: BattleSim.Unit) -> PackedStringArray:
	var out := super(u)
	if u.id == mine.carrier:
		out.insert(0, "has the strongbox")
	return out


## No need to say beside each man that the sergeant is with him.
func _condition(u: BattleSim.Unit) -> String:
	var out := _state_words(u)
	return "" if out.is_empty() else "\n" + "\n".join(out)


# --- what the place allows -------------------------------------------------------------------------

func _choices() -> Array:
	var here := PLACE_KEYS.keys()
	var out := super()
	return out.filter(func(k): return not here.has(k)) + ["check_on", "take_goods"].filter(_place_allows)


func _place_allows(key: String) -> bool:
	match key:
		"check_on":
			return not _bleeding_beside().is_empty()
		"take_goods":
			return mine.beside_goods(_selected)
	return false


func _bleeding_beside() -> Array:
	return mine.bleeding.keys().filter(func(id): return sim.distance_m(_selected, sim.units[id]) <= float(data.abilities["check_on"]["range_m"]))


func _choose_ability(key: String) -> void:
	if key == "check_on" and not _busy and _selected != null and _bleeding_beside().size() == 1 and sim.ability_problem(_selected, key) == "":
		_use_ability(key, sim.units[_bleeding_beside()[0]])       # no need to ask whom
		return
	super(key)


## The prop under the pointer, or -1.
func _prop_under(pick: Dictionary) -> int:
	return mine.prop_at(pick["cell"]) if pick.has("cell") and _aiming == "" and not _asking else -1


func _update_hover() -> void:
	super()
	_fall_mm.visible = false
	if _busy or _selected == null or sim.outcome != BattleSim.ONGOING or sim.side_to_move != BattleSim.HOUSE:
		return
	var n := _prop_under(_pick())
	if n < 0:
		return
	if not _falls.has(n):
		_falls[n] = mine.held_by(n)
	var cells: Array = _falls[n].filter(_is_known)
	_fall_mm.visible = not cells.is_empty()
	_fall_mm.multimesh.instance_count = cells.size()
	for k in cells.size():
		_fall_mm.multimesh.set_instance_transform(k, Transform3D(Basis(), sim.walk.world_pos(cells[k]) + Vector3(0, 0.06, 0)))
	_tip.text = _prop_text(n, cells)
	_place_tip()


func _prop_text(n: int, cells: Array) -> String:
	var text := "Pit prop   (%d AP)" % int(data.mine["collapse"]["ap"])
	if cells.is_empty():
		text += "\nThe roof would hold without it"
	else:
		var under := mine.under(cells)
		var theirs := under.filter(func(u): return u.side == BattleSim.ENEMY).size()
		var ours := under.filter(func(u): return u.side == BattleSim.HOUSE).map(func(u): return _short(u))
		text += "\nBrings the roof down%s" % (" on %d of them" % theirs if theirs > 0 else ", on nobody you can see" if ours.is_empty() else "")
		if not ours.is_empty():
			text += "\nCareful: also on %s" % ", ".join(ours)
	var why := mine.prop_problem(_selected, n)
	return text + "\n" + ("Click to shoot it out" if why == "" else why.left(1).to_upper() + why.substr(1))


func _click() -> void:
	if _busy or sim.outcome != BattleSim.ONGOING or sim.side_to_move != BattleSim.HOUSE:
		return
	var n := _prop_under(_pick())
	if n < 0 or _selected == null:
		super()
		return
	var why := mine.prop_problem(_selected, n)
	if why != "":
		_refuse("Pit prop: %s." % why)
		return
	_play(mine.shoot_prop(_selected, n))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_L:
		_on_button("leave")
		return
	super(event)


func _on_button(which: String) -> void:
	if which != "leave":
		super(which)
		return
	if _busy or sim.outcome != BattleSim.ONGOING or mine.taken:
		return
	if mine.call_off():
		_show_end()
	else:
		_refuse("Everyone has to be back at the way in first.")


func _show_end() -> void:
	var won := sim.outcome == BattleSim.WON
	sound.flat("victory" if won else "defeat")
	_end_panel.visible = true
	_end_label.text = "You have the strongbox" if won else ("You came home without it" if mine.called_off else "Nobody came back out")
	_end_label.add_theme_font_size_override("font_size", 21)
	if BattleChoice.campaign == null:
		_end_label.text += "\n" + _fates_text()
	else:
		var report := BattleChoice.campaign.finish(sim)
		_end_label.text += "\nPay: £%d\n%s" % [report["pay"], _losses(report)]
	_log_line("[b]%s on turn %d.[/b]" % ["Won" if won else "Lost", sim.turn])


func _fates_text() -> String:
	var lines: PackedStringArray = []
	var fates := mine.own_fates()
	for id in fates:
		var n: String = sim.units[id].name
		match fates[id]["state"]:
			"dead":
				lines.append("%s is dead." % n)
			"injured":
				lines.append("%s will live, with %s." % [n, fates[id]["injury"]["name"]])
			"wounded":
				lines.append("%s is wounded." % n)
	return "\n".join(lines) if not lines.is_empty() else "Everyone is unhurt."

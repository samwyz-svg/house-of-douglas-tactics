## The campaign map: the company as a small figure on real ground, marched a day at a time.
## Presentation only; the rules are in sim/journey.gd. First step of the campaign map plan:
## travel, water and food. No contracts, other forces or camps yet.
extends Node3D

const INK := Color("efe6d2")
const DIM := Color("b9ad95")
const GOLD := Color("ffd24a")
const BAD := Color("ff9a80")
const PANEL := Color(0.114, 0.094, 0.07, 0.9)
const FAR := 70.0                 # miles from the camera
const OPTIONS := "user://options.cfg"
const WALK_S := 1.6                # seconds a day's march takes on screen

var data: GameData
var journey: Journey
var ground: WorldGround
var camera: OrbitCamera
var piece: Node3D
var sea: MapSea
var _marks: Node3D                 # route, camps and tonight's reach: redrawn after every order
var _places := {}                  # key -> {node, label}
var _top: HBoxContainer
var _side: VBoxContainer
var _tip: Label
var _end: Button
var _busy := false
var _sure := false
var _hover := Vector2i(-1, -1)


func _ready() -> void:
	data = GameData.load_all()
	journey = Journey.load_saved(data)
	if journey == null:
		journey = Journey.fresh(data, randi_range(1, 99999))
	ground = WorldGround.new()
	ground.build(journey.def["map"], journey.cell_miles())
	add_child(ground)
	_light()
	_marks = Node3D.new()
	add_child(_marks)
	piece = MapPieces.company()
	add_child(piece)
	_set_places()
	camera = OrbitCamera.new()
	camera.bounds = AABB(Vector3.ZERO, Vector3(ground.size.x, 10, ground.size.y))
	camera.fov = 45
	camera.min_distance = 9
	camera.max_distance = 120
	camera.distance = 38
	camera.pitch_deg = 50
	camera.pan_speed = 45
	camera.target = ground.on(_spot(journey.at()))
	add_child(camera)
	_grow()
	_build_ui()
	_refresh()


## The sea, the boats on it and what grows on the land.
func _grow() -> void:
	var cover: Texture2D = load("res://art/map/%s_cover.png" % journey.def["map"])
	sea = MapSea.new()
	add_child(sea)
	sea.build(journey.def["map"], cover, ground, camera)
	sea.set_mirror(_mirror_wanted())
	var growth := MapGrowth.new()
	add_child(growth)
	var spots: Array[Vector2] = []
	for key in journey.def["places"]:
		spots.append(_spot(journey.place_at(key)))
	growth.build(cover.get_image(), ground, spots)
	var turn := 35.0
	for key in journey.def["places"]:
		if journey.def["places"][key]["looks"] in ["port", "landing"]:
			var c := _open_water(journey.place_at(key))
			if c.x < 0:
				continue
			var boat := MapPieces.boat()
			boat.position = Vector3(_spot(c).x, MapSea.LEVEL, _spot(c).y)
			boat.rotation_degrees.y = turn
			add_child(boat)
			turn += 70.0


## The nearest square with nothing but sea round it.
func _open_water(from: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	for dy in range(-16, 17):
		for dx in range(-16, 17):
			var c := from + Vector2i(dx, dy)
			if best.x >= 0 and c.distance_squared_to(from) >= best.distance_squared_to(from):
				continue
			var clear := true
			for n in 25:
				clear = clear and journey.letter(c + Vector2i(n % 5 - 2, n / 5 - 2)) == "s"
			if clear:
				best = c
	return best


func _mirror_wanted() -> bool:
	var f := ConfigFile.new()
	f.load(OPTIONS)
	return f.get_value("campaign_map", "reflections", true)


func _switch_mirror() -> void:
	var on := not _mirror_wanted()
	var f := ConfigFile.new()
	f.load(OPTIONS)
	f.set_value("campaign_map", "reflections", on)
	f.save(OPTIONS)
	sea.set_mirror(on)
	(find_child("Mirror", true, false) as Button).text = "Reflections: %s" % ("on" if on else "off")


func _light() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2b2118")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfd3de")
	e.ambient_light_energy = 0.22
	e.ssao_enabled = true
	e.ssao_radius = 1.2
	e.ssao_intensity = 3.0
	e.ssao_light_affect = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44, -58, 0)
	sun.light_color = Color("ffeed8")
	sun.light_energy = 0.32
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 130.0
	add_child(sun)


## Where the company's figure stands: beside a place rather than on top of it.
func _stand() -> Vector2:
	var here := journey.here()
	return _spot(journey.at()) if here == "" else _spot(journey.place_at(here)) + Vector2(-3.6, 1.9)


## Up on the highest ground under its base, so no hillside pokes through it.
func _set_piece(p: Vector2) -> void:
	var top := ground.height(p.x, p.y)
	for i in 8:
		var edge := p + Vector2.from_angle(i * TAU / 8) * 1.2
		top = maxf(top, ground.height(edge.x, edge.y))
	piece.position = Vector3(p.x, top, p.y)


## The middle of a square, in miles.
func _spot(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * journey.cell_miles()


func _set_places() -> void:
	for key in journey.def["places"]:
		if _places.has(key):
			_places[key]["node"].queue_free()
		var node := MapPieces.place(journey.def["places"][key]["looks"], journey.well_known(key))
		node.position = ground.on(_spot(journey.place_at(key)))
		node.scale = Vector3.ONE * 1.4
		add_child(node)
		for h in node.get_children():
			if h.is_in_group("map_house"):
				var p := node.to_global(h.position)
				h.position.y = (ground.height(p.x, p.z) - node.position.y) / node.scale.y - 0.02
		var big: bool = journey.def["places"][key].get("market", false)
		var label := Label3D.new()
		label.text = journey.name_of(key)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true
		label.no_depth_test = true
		label.pixel_size = 0.0008
		label.font_size = 32 if big else 23
		label.outline_size = 10
		label.modulate = Color("fbf0d4")
		label.outline_modulate = Color("2b1f12")
		label.position = Vector3(0, 2.0 if big else 1.0, 0)
		label.offset = Vector2(0, 14)
		label.layers = MapSea.LAYER
		label.render_priority = 11                # over the sea
		label.outline_render_priority = 10
		node.add_child(label)
		_places[key] = {"node": node, "label": label}


## From high up only the towns keep their names, or they would run into each other.
func _process(_delta: float) -> void:
	for key in _places:
		_places[key]["label"].visible = camera.distance < FAR or journey.def["places"][key]["looks"] != "well"


# --- orders ------------------------------------------------------------------------------------

func _go_to(c: Vector2i) -> void:
	if _busy:
		return
	var key := journey.place_near(c)
	if key != "":
		c = journey.place_at(key)
	if c == journey.at():
		journey.clear_goal()
	elif not journey.set_goal(c):
		_tip.text = "The company can't walk there."
		return
	_refresh()


func _end_day() -> void:
	if _busy:
		return
	_busy = true
	_end.disabled = true
	var known: int = journey.s["tested"].size()
	var walked := journey.end_day()
	if not walked.is_empty():
		await _march(walked)
	if journey.s["tested"].size() != known:
		_set_places()
	_busy = false
	_refresh()


func _march(walked: Array[Vector2i]) -> void:
	var line := PackedVector2Array([Vector2(piece.position.x, piece.position.z)])
	for c in walked:
		line.append(_spot(c))
	line[-1] = _stand()
	line = _smooth(line)
	for man in get_tree().get_nodes_in_group("company_men"):
		man.set_moving(UnitFigure.WALK_SPEED)
	camera.allow_glide()
	camera.glide_to(ground.on(line[-1]), WALK_S)
	var step := func(t: float) -> void:
		var i := mini(int(t), line.size() - 2)
		_set_piece(line[i].lerp(line[i + 1], t - i))
		var d := line[i + 1] - line[i]
		if d != Vector2.ZERO:
			piece.rotation.y = lerp_angle(piece.rotation.y, atan2(d.x, d.y), 0.15)
	var tw := create_tween()
	tw.tween_method(step, 0.0, float(line.size() - 1), WALK_S)
	await tw.finished
	for man in get_tree().get_nodes_in_group("company_men"):
		man.set_moving(0.0)


## Takes the corners off a path of squares.
func _smooth(line: PackedVector2Array) -> PackedVector2Array:
	for pass_n in 3:
		var out := line.duplicate()
		for i in range(1, line.size() - 1):
			out[i] = line[i - 1] * 0.25 + line[i] * 0.5 + line[i + 1] * 0.25
		line = out
	return line


func _buy(days: int) -> void:
	journey.buy(days)
	_refresh()


func _start_again() -> void:
	if _busy:
		return
	if _sure:
		journey = Journey.fresh(data, randi_range(1, 99999))
		_set_places()
		camera.allow_glide()
		camera.glide_to(ground.on(_spot(journey.at())))
	_sure = not _sure
	_refresh()


func _leave() -> void:
	get_tree().change_scene_to_file("res://scenes/muster.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var c := _square(event.position)
		if c.x >= 0:
			_go_to(c)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_end_day()
			KEY_ESCAPE:
				_leave()


func _square(at: Vector2) -> Vector2i:
	var p = ground.hit(camera.project_ray_origin(at), camera.project_ray_normal(at))
	return Vector2i(-1, -1) if p == null else Vector2i(Vector2(p.x, p.z) / journey.cell_miles())


func _point_at(at: Vector2) -> void:
	var c := _square(at)
	if c == _hover or _busy:
		return
	_hover = c
	if c.x < 0:
		_tip.text = ""
		return
	var key := journey.place_near(c)
	_tip.text = "%s. %s" % [journey.name_of(key), _well_text(key)] if key != "" else GROUND_TEXT[journey.letter(c)]


const GROUND_TEXT := {"r": "Caravan road, the quickest way", "t": "Track, a little slower than the road", ".": "Open country, slower than a track", "h": "Broken hills, slow going", "m": "Mountains, very slow going", "s": "Sea"}


func _well_text(key: String) -> String:
	return {"good": "Good water", "sweet": "Good water", "doubtful": "Nobody is sure of the well", "poor": "A poor well: %d days of water" % int(journey.def["doubtful"]["poor_days"]), "dry": "The well is dry", "none": "No water"}[journey.well_known(key)]


# --- the screen -----------------------------------------------------------------------------------

func _refresh() -> void:
	_set_piece(_stand())
	_draw_marks()
	for c in _top.get_children() + _side.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var s := journey.s
	_fact("Day", str(s["day"]))
	_fact("Water", _days(s["water"]), s["water"] <= 1)
	_fact("Supplies", _days(s["supplies"]), s["supplies"] <= 2)
	_fact("Men", str(s["men"]))
	_fact("Cash", "£%d" % s["money"])
	_fact("March", "%d miles a day" % roundi(journey.march()), journey.condition() != "fit")
	_fill_side()
	_end.disabled = false
	_end.text = "End day: rest [Enter]" if journey.route().is_empty() else "End day: march [Enter]"


static func _days(n: int) -> String:
	return "1 day" if n == 1 else "%d days" % n


func _fill_side() -> void:
	var here := journey.here()
	_say(journey.name_of(here) if here != "" else "On the march" if not journey.route().is_empty() else "In open country", 24, GOLD)
	if here != "":
		_say(_well_text(here), 16, DIM)
	for line in journey.s["news"]:
		_say(line, 16, INK)
	if journey.condition() != "fit":
		_say({"worn": "The men are worn out and march slower. A day's rest with water and food helps.", "dying": "The men are close to collapse. They need water, food and rest now."}[journey.condition()], 16, BAD)
	if not journey.route().is_empty():
		var f := journey.forecast()
		var where := journey.place_near(journey.goal())
		_side.add_child(HSeparator.new())
		_say("To %s" % (journey.name_of(where) if where != "" else "the marked spot"), 20, INK)
		_say("%d miles, %s" % [roundi(journey.route_miles()), _days(f["days"])], 16, INK)
		if f["dry_day"] > 0:
			_say("The water you can count on runs out on day %d of the march." % f["dry_day"], 16, BAD)
		if f["hungry_day"] > 0:
			_say("The food runs out on day %d of the march." % f["hungry_day"], 16, BAD)
	else:
		_say("Click the map to choose where to go.", 16, DIM)
	if journey.s["water"] == 0:
		var key := journey.nearest_water()
		if key != "" and journey.goal() != journey.place_at(key):
			_button(_side, "Make for water at %s" % journey.name_of(key), _go_to.bind(journey.place_at(key)), 300)
	if journey.market():
		_side.add_child(HSeparator.new())
		_say("Market: £%d for a day's food" % int(journey.def["supply_price"]), 16, DIM)
		var row := HBoxContainer.new()
		_side.add_child(row)
		_button(row, "Buy 1 day", _buy.bind(1), 146).disabled = journey.can_buy(1) == 0
		var most := journey.can_buy(99)
		_button(row, "Fill up, £%d" % (most * int(journey.def["supply_price"])), _buy.bind(99), 146).disabled = most == 0


func _draw_marks() -> void:
	for c in _marks.get_children():
		_marks.remove_child(c)
		c.queue_free()
	var cm := journey.cell_miles()
	_marks.add_child(ground.patch(journey.reach().keys(), cm, Color(1.0, 0.95, 0.75, 0.2)))
	var route := journey.route()
	if route.is_empty():
		return
	var f := journey.forecast()
	var line := PackedVector2Array([_stand()])
	var tonight := 0
	for c in route:
		line.append(_spot(c))
		if c == f["camps"][0]:
			tonight = line.size() - 1
	line = _smooth(line)
	if tonight > 0:
		_marks.add_child(ground.ribbon(line.slice(0, tonight + 1), 0.34, GOLD, 0.13))
	if tonight < line.size() - 1:
		_marks.add_child(ground.ribbon(line.slice(tonight), 0.26, Color("f4ead0"), 0.12))
	for i in f["camps"].size():
		var dry: bool = f["dry_day"] > 0 and i + 1 >= f["dry_day"]
		var peg := Node3D.new()
		MapPieces._part(peg, MapPieces._disc(0.36, 0.12), Vector3.ZERO, Color("b5402f") if dry else (GOLD if i == 0 else Color("f4ead0")), true)
		peg.position = ground.on(_spot(f["camps"][i]), 0.16)
		_marks.add_child(peg)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var bar := _panel(root)
	bar.position = Vector2(16, 14)
	_top = HBoxContainer.new()
	_top.add_theme_constant_override("separation", 24)
	bar.add_child(_top)
	var menu := HBoxContainer.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(menu)
	_button(menu, "Reflections: %s" % ("on" if _mirror_wanted() else "off"), _switch_mirror, 180).name = "Mirror"
	_button(menu, "Start again", _press_again, 160).name = "Again"
	_button(menu, "Main screen", _leave, 150)
	var side := _panel(root)
	side.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	side.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_side = VBoxContainer.new()
	_side.custom_minimum_size.x = 300
	side.add_child(_side)
	_end = _button(root, "", _end_day, 260)
	_end.custom_minimum_size.y = 58
	_end.add_theme_font_size_override("font_size", 21)
	_end.add_theme_color_override("font_color", GOLD)
	_end.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_end.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_end.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tip = Label.new()
	_tip.add_theme_font_size_override("font_size", 17)
	_tip.add_theme_color_override("font_color", INK)
	_tip.add_theme_color_override("font_outline_color", Color("1d1812"))
	_tip.add_theme_constant_override("outline_size", 6)
	_tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	_tip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(_tip)


## Asks once before it throws the journey away.
func _press_again() -> void:
	_start_again()
	(find_child("Again", true, false) as Button).text = "Really start again?" if _sure else "Start again"


func _panel(parent: Control) -> PanelContainer:
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL
	box.set_content_margin_all(12)
	box.set_corner_radius_all(4)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box)
	parent.add_child(p)
	return p


func _fact(what: String, much: String, bad := false) -> void:
	var row := HBoxContainer.new()
	_top.add_child(row)
	for part in [[what, DIM], [much, BAD if bad else INK]]:
		var l := Label.new()
		l.text = part[0]
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", part[1])
		row.add_child(l)


func _say(text: String, size: int, colour: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = 300
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	_side.add_child(l)


func _button(parent: Control, text: String, action: Callable, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 42)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

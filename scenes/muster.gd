## The first screen: set up a points battle on a generated map, play Tofrek, or
## go to the campaign (camp.gd).
## Presentation only; the battle itself is made by Skirmish.make, and the battle
## scene makes the same one again from the same options.
extends Control

const INK := Color("efe6d2")
const DIM := Color("b9ad95")
const GOLD := Color("ffd24a")
const MAP_PX := 528.0
const MAX_NUMBER := 99999

var data: GameData
var _seed := 1
var _limit := 180
var _pct := 100
var _mission := ""               # a key of data.missions; "" = an ordinary points battle
var _picker: OptionButton
var _made: Dictionary = {}
var _made_for: Array = []        # map number and mission
var _number: LineEdit
var _limit_buttons: Dictionary = {}
var _pct_buttons: Dictionary = {}
var _map: Control
var _texture: ImageTexture
var _site: Label
var _brief: Label
var _enemy_title: Label
var _enemy: VBoxContainer


func _ready() -> void:
	data = GameData.load_all()
	if data.ok():
		print("data ok: %d weapons" % data.weapons.size())
	else:
		printerr("DATA ERRORS: ", data.errors)
	BattleChoice.campaign = null
	var asked := OS.get_cmdline_user_args()
	if "frametest" in asked:                     # see frame_test.gd
		add_child(preload("res://scenes/frame_test.gd").new())
		return
	if "texans" in asked and not BattleChoice.texans:
		BattleChoice.texans = true               # an art test: Tofrek with Texan mercenaries
		_tofrek.call_deferred()
		return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var cfg := ConfigFile.new()
	cfg.load(BattleDirector.SETTINGS)
	_limit = int(cfg.get_value("skirmish", "limit", 180))
	_pct = int(cfg.get_value("skirmish", "enemy_pct", 100))
	_mission = String(cfg.get_value("skirmish", "mission", ""))
	if Missions.find(data, _mission).is_empty():
		_mission = ""
	if not _limit in data.skirmish["limits"].map(func(v): return int(v)):
		_limit = int(data.skirmish["limits"][0])
	_seed = int(BattleChoice.skirmish.get("seed", _roll()))
	_build()
	_remake()


func _roll() -> int:
	return randi_range(1, MAX_NUMBER)


# --- the screen -----------------------------------------------------------------------

func _build() -> void:
	var back := ColorRect.new()
	back.color = Color("1d1812")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 18)
	centre.add_child(page)
	page.add_child(_text("House of Douglas", 40, GOLD))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	page.add_child(cols)

	var left := _column(cols, 360)
	left.add_child(_text("Mission", 18, DIM))
	_picker = OptionButton.new()
	_picker.custom_minimum_size = Vector2(360, 46)
	_picker.add_theme_font_size_override("font_size", 18)
	_picker.focus_mode = Control.FOCUS_NONE
	_picker.add_item("Hold the camp")
	for ms in data.missions["missions"]:
		_picker.add_item(ms["name"])
	_picker.select(data.missions["missions"].find_custom(func(ms): return ms["key"] == _mission) + 1)
	_picker.item_selected.connect(_set_mission)
	left.add_child(_picker)
	left.add_child(_text("Points for each side", 18, DIM))
	var row := _row(left)
	for v in data.skirmish["limits"]:
		_limit_buttons[int(v)] = _button(row, str(int(v)), _set_limit.bind(int(v)), 112)
	left.add_child(_text("The enemy gets", 18, DIM))
	for e in data.skirmish["enemy_share"]:
		_pct_buttons[int(e["pct"])] = _button(left, "", _set_pct.bind(int(e["pct"])), 360)
	left.add_child(_text("Map number (the same number is always the same map)", 14, DIM))
	row = _row(left)
	_number = LineEdit.new()
	_number.custom_minimum_size = Vector2(150, 46)
	_number.max_length = 5
	_number.add_theme_font_size_override("font_size", 20)
	_number.text_submitted.connect(func(_t: String): _read_number())
	_number.focus_exited.connect(_read_number)
	row.add_child(_number)
	_button(row, "New map [R]", _new_map, 198)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	left.add_child(gap)
	var go := _button(left, "To battle [Enter]", _go, 360)
	go.custom_minimum_size.y = 64
	go.add_theme_font_size_override("font_size", 24)
	go.add_theme_color_override("font_color", GOLD)
	_button(left, "Campaign: four linked battles", _campaign, 360).add_theme_color_override("font_color", GOLD)
	_button(left, "Contracts campaign (first draft)", _contracts, 360).add_theme_color_override("font_color", GOLD)
	row = _row(left)
	_button(row, "Tofrek", _tofrek, 92)
	_button(row, "Night raid", _raid, 108)
	_button(row, "Campaign map", _world_map, 136)

	var mid := _column(cols, MAP_PX)
	_site = _text("", 24, INK)
	mid.add_child(_site)
	_map = Control.new()
	_map.custom_minimum_size = Vector2(MAP_PX, MAP_PX)
	_map.draw.connect(_draw_map)
	mid.add_child(_map)
	_brief = _text("", 16, INK)
	_brief.autowrap_mode = TextServer.AUTOWRAP_WORD
	_brief.custom_minimum_size = Vector2(MAP_PX, 70)
	mid.add_child(_brief)

	var right := _column(cols, 400)
	_enemy_title = _text("", 24, INK)
	right.add_child(_enemy_title)
	_enemy = VBoxContainer.new()
	_enemy.add_theme_constant_override("separation", 7)
	right.add_child(_enemy)


func _column(parent: Control, width: float) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = width
	c.add_theme_constant_override("separation", 10)
	parent.add_child(c)
	return c


func _row(parent: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	parent.add_child(r)
	return r


func _text(text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l


func _button(parent: Control, text: String, action: Callable, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 46)
	b.add_theme_font_size_override("font_size", 18)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b


# --- choices ------------------------------------------------------------------------------

func _options() -> Dictionary:
	return {"seed": _seed, "limit": _limit, "enemy_pct": _pct, "mission": _mission}


func _set_mission(i: int) -> void:
	_mission = "" if i == 0 else String(data.missions["missions"][i - 1]["key"])
	_remake()


func _set_limit(v: int) -> void:
	_limit = v
	_remake()


func _set_pct(v: int) -> void:
	_pct = v
	_remake()


func _new_map() -> void:
	_seed = _roll()
	_remake()


func _read_number() -> void:
	var n := clampi(int(_number.text), 1, MAX_NUMBER)
	if n != _seed:
		_seed = n
		_remake()
	_number.text = str(_seed)


func _go() -> void:
	_read_number()
	BattleChoice.skirmish = _options()
	var cfg := ConfigFile.new()
	cfg.load(BattleDirector.SETTINGS)
	cfg.set_value("skirmish", "limit", _limit)
	cfg.set_value("skirmish", "enemy_pct", _pct)
	cfg.set_value("skirmish", "mission", _mission)
	cfg.save(BattleDirector.SETTINGS)
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


func _tofrek() -> void:
	BattleChoice.skirmish = {}
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


func _raid() -> void:
	BattleChoice.raid = {}                                  # a new camp and party every time
	get_tree().change_scene_to_file("res://scenes/raid.tscn")


func _campaign() -> void:
	BattleChoice.contracts = false
	get_tree().change_scene_to_file("res://scenes/camp.tscn")


func _world_map() -> void:
	get_tree().change_scene_to_file("res://scenes/world_map.tscn")


func _contracts() -> void:
	BattleChoice.contracts = true
	get_tree().change_scene_to_file("res://scenes/camp.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				_go()
			KEY_R:
				_new_map()


## Makes the battle for the choices so far and shows it.
func _remake() -> void:
	# Making the map is the slow part: keep it while only the points change.
	_made = Skirmish.make(data, _options(), _made if _mission == "" and _made_for == [_seed, _mission] else {})
	_made_for = [_seed, _mission]
	var b: Dictionary = _made["battle"]
	_number.text = str(_seed)
	for v in _limit_buttons:
		_mark(_limit_buttons[v], v == _limit)
	for e in data.skirmish["enemy_share"]:
		var pct := int(e["pct"])
		_pct_buttons[pct].text = "%s: %d points" % [e["name"], roundi(_limit * pct / 100.0)] if _mission == "" else e["name"]
		_mark(_pct_buttons[pct], pct == _pct)
	_site.text = String(b["name"]).get_slice(",", 0)
	var offer := Bonus.offer(data, b.get("stages", []))
	_brief.text = b["briefing"] + ("\nSpeed bonus: %s." % offer if offer != "" else "")
	_enemy_title.text = "%s, %d points" % [b["warband"], b["enemy_points"]]
	for c in _enemy.get_children():
		_enemy.remove_child(c)
		c.queue_free()
	var men := 0
	for bd in b["bands"]:
		men += int(bd["count"])
		if bd.get("orders", {}).get("sneak", false):          # nobody knows where they come from
			continue
		var row := _row(_enemy)
		var dot := ColorRect.new()
		dot.color = Color(bd["color"])
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dot)
		var what := _text("%d %s%s" % [bd["count"], data.units[bd["unit"]]["points"]["band_name"], ", one a leader" if bd["leader"] else ""], 17, INK)
		what.custom_minimum_size.x = 250
		row.add_child(what)
		var holds := _text(data.units[bd["unit"]]["resolve"]["name"], 15, DIM)
		holds.custom_minimum_size.x = 76
		row.add_child(holds)
		var where := _text("%s, turn %d" % [String(Skirmish.COMPASS[bd["exit"]]), bd["enter_turn"]] if bd["enter_turn"] > 0 else "in place", 15, DIM)
		where.custom_minimum_size.x = 100
		row.add_child(where)
		row.add_child(_text(str(Skirmish.band_cost(data, bd["unit"], bd["count"], bd["leader"])), 17, INK))
	_enemy.add_child(_text("%d men in all%s" % [men, "" if _enemy.get_child_count() > 0 else ", in small parties"], 15, DIM))
	_texture = ImageTexture.create_from_image(_picture(_made["grid"]))
	_map.queue_redraw()


func _draw_place(r: Array, colour: Color) -> void:
	var px := MAP_PX / RegionMap.SIZE
	_map.draw_rect(Rect2(r[0] * px, r[1] * px, (r[2] - r[0] + 1) * px, (r[3] - r[1] + 1) * px), colour, false, 2.0)


func _mark(b: Button, on: bool) -> void:
	b.add_theme_color_override("font_color", GOLD if on else DIM)
	b.modulate = Color.WHITE if on else Color(0.8, 0.8, 0.8)


# --- the map picture -------------------------------------------------------------------------

## The map from above, one pixel a voxel, high ground lighter.
func _picture(grid: VoxelGrid) -> Image:
	var colours: Array[Color] = []
	for mt in data.materials:
		colours.append(Color.html(mt["color"]))
	var img := Image.create_empty(grid.sx, grid.sz, false, Image.FORMAT_RGB8)
	for z in grid.sz:
		for x in grid.sx:
			var top := grid.column_top(x, z)
			var c := Color("2a2118")
			if top >= 0:
				c = colours[grid.get_mat(x, top, z)]
				var lift := clampf((top - RegionMap.GROUND + 1) * 0.045, -0.2, 0.25)
				c = c.lightened(lift) if lift > 0.0 else c.darkened(-lift * 1.6)
			img.set_pixel(x, z, c)
	return img


func _draw_map() -> void:
	if _texture == null:
		return
	var px := MAP_PX / RegionMap.SIZE
	_map.draw_texture_rect(_texture, Rect2(0, 0, MAP_PX, MAP_PX), false)
	var c: Array = _made["layout"]["camp"]
	_draw_place(c, Color("7fb4ff"))
	if _made["layout"].has("also"):
		_draw_place(_made["layout"]["also"], Color("7fb4ff"))
	for z in _made["battle"].get("goal", {}).get("zones", []):
		_draw_place(z, GOLD)
	for at in _made["battle"].get("goal", {}).get("stores", []):
		_draw_place([at[0], at[1], at[0] + 1, at[1] + 1], GOLD)
	for gun in _made["battle"].get("guns", []):
		_map.draw_circle(Vector2(gun["at"][0] + 0.5, gun["at"][1] + 0.5) * px, 5.0, Color.BLACK)
	for who in _made["battle"].get("guests", []):
		_map.draw_circle(Vector2(who["at"][0] + 0.5, who["at"][1] + 0.5) * px, 4.0, Color("7fb4ff"))
	var middle := Vector2((c[0] + c[2] + 1) * 0.5, (c[1] + c[3] + 1) * 0.5) * px
	for bd in _made["battle"]["bands"]:
		if bd.get("orders", {}).get("sneak", false):
			continue
		if bd.has("cells"):                                  # already there: a dot for each man
			for at in bd["cells"]:
				_map.draw_circle((Vector2(at) + Vector2(0.5, 0.5)) * px, 3.0, Color(bd["color"]))
			continue
		var from := Vector2(bd["at"][0] + 0.5, bd["at"][1] + 0.5) * px
		var dir := (middle - from).normalized()
		var tip := from + dir * 52.0
		var side := Vector2(-dir.y, dir.x)
		var colour := Color(bd["color"])
		_map.draw_line(from, tip, Color.BLACK, 6.0, true)
		_map.draw_line(from, tip, colour, 3.0, true)
		_map.draw_colored_polygon([tip + dir * 12.0, tip + side * 7.0, tip - side * 7.0], colour)
	_map.draw_string(get_theme_default_font(), Vector2(MAP_PX - 30, 24), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.BLACK)
	_map.draw_colored_polygon([Vector2(MAP_PX - 23, 30), Vector2(MAP_PX - 30, 44), Vector2(MAP_PX - 16, 44)], Color.BLACK)

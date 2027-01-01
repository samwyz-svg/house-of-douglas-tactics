## Before the old mine: who goes in, and how hard it is to be. For the practice mine and for
## the contract. Fills in BattleChoice.mine. Presentation only.
extends Control

const INK := Color("efe6d2")
const DIM := Color("b9ad95")
const GOLD := Color("ffd24a")
const BAD := Color("ff9a80")
const W := 760.0
const Mine := preload("res://scenes/mine.gd")

var data: GameData
var campaign: Campaign = null
var _party: Array = []             # people of the campaign, the NCO first
var _practice: Dictionary = {}     # or the whole of a practice mine
var _level := ""
var _page: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	data = GameData.load_all()
	campaign = BattleChoice.campaign
	if campaign != null:
		campaign.data = data
		_level = campaign.mine_level()
		_party = campaign.mine_party()
	else:
		var cfg := ConfigFile.new()
		cfg.load(BattleDirector.SETTINGS)
		_level = cfg.get_value("mine", "difficulty", data.mine["default_difficulty"])
		_practice = BattleChoice.mine if not BattleChoice.mine.is_empty() else _new_practice()
	var back := ColorRect.new()
	back.color = Color("1d1812")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_page = VBoxContainer.new()
	_page.custom_minimum_size.x = W
	_page.add_theme_constant_override("separation", 10)
	centre.add_child(_page)
	_draw_page()


func _new_practice() -> Dictionary:
	return Mine.practice(data, 1 + randi() % 9999, _level)


func _draw_page() -> void:
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	var spec := campaign.next_battle() if campaign != null else {"name": data.mine["name"], "text": data.mine["text"]}
	_say(spec["name"], 34, GOLD)
	_say(spec["text"], 18, INK)
	_say("Who goes in", 22, GOLD)
	if campaign != null:
		for i in 1 + 2 + int(data.mine["party"]["others"]):
			_place(i)
	else:
		for p in _practice["party"]:
			_say("%s, %s" % [p["name"], _job(p["unit"])], 18, INK)
		var row := _row()
		_button(row, "Another mine and squad", _again, 260)
	_say("How hard", 22, GOLD)
	var row := _row()
	for level in data.mine["difficulties"]:
		var b := _button(row, level["name"], _set_level.bind(level["key"]), (W - 36) / 4)
		if level["key"] == _level:
			b.add_theme_color_override("font_color", GOLD)
	_say(MineSim.difficulty(data, _level)["text"], 17, DIM).custom_minimum_size.y = 50
	row = _row()
	var go := _button(row, "Go in [Enter]", _go, W * 0.66)
	go.custom_minimum_size.y = 60
	go.add_theme_font_size_override("font_size", 24)
	go.add_theme_color_override("font_color", GOLD)
	go.disabled = campaign != null and _party.is_empty()
	_button(row, "Back [Esc]", _leave, W * 0.34 - 12).custom_minimum_size.y = 60


func _job(unit: String) -> String:
	return "sergeant" if data.units[unit].get("nco", false) else String(data.units[unit]["name"]).to_lower()


## One of the six, and buttons to send someone else in his place.
func _place(i: int) -> void:
	var row := _row()
	var l := _say("Nobody else is fit to go", 18, DIM, row)
	l.custom_minimum_size.x = W - 2 * 62 - 24
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if i < _party.size():
		var p: Dictionary = _party[i]
		l.text = "%s, %s, %d XP" % [p["name"], "sergeant" if p["trade"] == "nco" else campaign.job_name(p).to_lower(), p["xp"]]
		if not p.get("injuries", []).is_empty():
			l.text += " (%s)" % ", ".join(p["injuries"])
		l.add_theme_color_override("font_color", INK)
	for step in [-1, 1]:
		_button(row, "<" if step < 0 else ">", _swap.bind(i, step), 62).disabled = i >= _party.size() or _others(i).is_empty()


## Who could stand in for him: those who are not going yet.
func _others(i: int) -> Array:
	return campaign.mine_choices(i).filter(func(p): return not _party.has(p))


func _swap(i: int, step: int) -> void:
	var all := campaign.mine_choices(i).filter(func(p): return p == _party[i] or not _party.has(p))
	_party[i] = all[posmod(all.find(_party[i]) + step, all.size())]
	_draw_page()


func _again() -> void:
	_practice = _new_practice()
	_draw_page()


func _set_level(key: String) -> void:
	_level = key
	if campaign != null:
		campaign.s["mine_level"] = key
		campaign.save()
	else:
		var cfg := ConfigFile.new()
		cfg.load(BattleDirector.SETTINGS)
		cfg.set_value("mine", "difficulty", key)
		cfg.save(BattleDirector.SETTINGS)
	_draw_page()


func _go() -> void:
	if campaign != null:
		if _party.is_empty():
			return
		BattleChoice.mine = campaign.mine_options(_party)
	else:
		_practice["difficulty"] = _level
		BattleChoice.mine = _practice
	get_tree().change_scene_to_file("res://scenes/mine.tscn")


func _leave() -> void:
	get_tree().change_scene_to_file("res://scenes/muster.tscn" if campaign == null else BattleChoice.campaign_scene())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				_go()
			KEY_ESCAPE:
				_leave()


func _say(text: String, size: int, colour: Color, parent: Control = null) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = W
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	(_page if parent == null else parent).add_child(l)
	return l


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	_page.add_child(r)
	return r


func _button(parent: Control, text: String, action: Callable, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 42)
	b.add_theme_font_size_override("font_size", 18)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b

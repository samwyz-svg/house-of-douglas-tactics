## The settings of the game, over whatever screen opened them: difficulty, sound and the
## battle camera. All of it is kept on this computer. The difficulty is the only one there
## is (data/difficulty.json) and holds from the next battle on, in every kind of game.
class_name SettingsMenu
extends Control

const INK := Color("efe6d2")
const DIM := Color("b9ad95")
const GOLD := Color("ffd24a")
const W := 780.0

signal closed

var data: GameData
var _page: VBoxContainer


## The difficulty the player picked last, for every GameData loaded from now on. The first
## screen calls this, so that tests and tools are not bound by a player's choice.
static func restore() -> void:
	GameData.chosen = String(_file().get_value("game", "difficulty", ""))


## Puts the choice into data that was loaded before it was made.
static func take_up(d: GameData) -> void:
	if GameData.chosen != "":
		d.difficulty = GameData.chosen


## A button "Settings. Difficulty: Hard" that opens the menu over the screen. after: what
## the screen does once it is closed, such as take_up and drawing itself again.
static func add_button(screen: Node, parent: Control, width: float, after: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(width, 42)
	b.add_theme_font_size_override("font_size", 18)
	b.focus_mode = Control.FOCUS_NONE
	label(b, screen.data)
	b.pressed.connect(func(): open(screen, after))
	parent.add_child(b)
	return b


static func label(b: Button, d: GameData) -> void:
	b.text = "Difficulty: %s" % d.level()["name"]


static func open(screen: Node, after: Callable) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	var menu := SettingsMenu.new()
	menu.data = screen.data
	layer.add_child(menu)
	menu.closed.connect(func():
		layer.queue_free()
		after.call())
	screen.add_child(layer)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := ColorRect.new()
	back.color = Color("1d1812")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_page = VBoxContainer.new()
	_page.custom_minimum_size.x = W
	_page.add_theme_constant_override("separation", 12)
	centre.add_child(_page)
	_draw_page()


func _draw_page() -> void:
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	_say("Settings", 36, GOLD)
	_say("Difficulty", 22, INK)
	var levels: Array = data.difficulties["levels"]
	_choices(levels.map(func(l): return l["name"]), levels.find(data.level()), func(i): pick(levels[i]["key"]))
	_say(data.level()["text"], 18, INK).custom_minimum_size.y = 76
	for line in changes(data.level()):
		_say(line, 16, DIM)
	_say("It counts for everything: points battles, missions, campaigns, the night raid and the old mine. You can change it at any time, and it holds from the next battle on.", 16, DIM)
	_gap()
	_say("Sound", 22, INK)
	_choices(BattleSound.VOLUMES.map(func(v): return "%d%%" % v if v > 0 else "Off"), BattleSound.VOLUMES.find(int(_file().get_value("sound", "volume", 100))), func(i): _keep("sound", "volume", BattleSound.VOLUMES[i]))
	_say("Camera in battle", 22, INK)
	_choices(BattleDirector.MODE_NAMES.map(func(n): return n.capitalize()), int(_file().get_value("camera", "mode", 0)), func(i): _keep("camera", "mode", i))
	_gap()
	var done := _button(_page, "Done [Esc]", _close, W)
	done.custom_minimum_size.y = 56
	done.add_theme_color_override("font_color", GOLD)


## What a level does, in numbers the player can use.
static func changes(l: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	var real: bool = l.get("realistic", false)
	out.append("Enemies: %s%s. Their aim: %s." % [
		"the usual number" if int(l["enemy_pct"]) == 100 else "%d%% %s" % [absi(int(l["enemy_pct"]) - 100), "more" if int(l["enemy_pct"]) > 100 else "fewer"],
		"" if real or int(l["hp_pct"]) == 100 else ", with %d%% %s health" % [absi(int(l["hp_pct"]) - 100), "more" if int(l["hp_pct"]) > 100 else "less"],
		"the usual" if int(l["spread_pct"]) == 100 else ("better" if int(l["spread_pct"]) < 100 else "worse")])
	if real:
		out.append("Your fallen: it depends on where they were hit.")
	elif int(l["death_pct"]) == 0:
		out.append("Your fallen: wounded at the worst.")
	else:
		out.append("Your fallen: %s, %s." % ["they may die if nobody reaches them" if int(l["death_pct"]) <= 100 else "they die more often if nobody reaches them",
			"with no lasting injuries" if int(l["checked_injury_pct"]) == 0 else "and about one in three of the rest keeps an injury for good"])
	return out


func pick(key: String) -> void:
	GameData.chosen = key
	data.difficulty = key
	_keep("game", "difficulty", key)


func _keep(section: String, key: String, value: Variant) -> void:
	var cfg := _file()
	cfg.set_value(section, key, value)
	cfg.save(BattleDirector.SETTINGS)
	_draw_page()


static func _file() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(BattleDirector.SETTINGS)
	return cfg


func _close() -> void:
	closed.emit()


## Nothing behind the menu hears a key.
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
			_close()


func _choices(names: Array, now: int, action: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_page.add_child(row)
	for i in names.size():
		var b := _button(row, names[i], action.bind(i), (W - 12.0 * (names.size() - 1)) / names.size())
		b.add_theme_color_override("font_color", GOLD if i == now else DIM)


func _gap() -> void:
	var g := Control.new()
	g.custom_minimum_size.y = 8
	_page.add_child(g)


func _say(text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = W
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	_page.add_child(l)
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

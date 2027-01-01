## "Leave it to your men": asks once, has the battle fought without showing it, and tells
## how it went. Goes on top of the campaign map, the camp or the deployment, and takes the
## player back to his campaign. Presentation only; the rules are in sim/auto_battle.gd.
class_name AutoBattleScreen
extends CanvasLayer

const INK := Color("efe6d2")
const DIM := Color("b9ad95")
const GOLD := Color("ffd24a")
const BAD := Color("ff9a80")
const GOOD := Color("a9c98a")
const W := 620.0

var campaign: Campaign
var fight: AutoBattle
var _thread: Thread
var _box: VBoxContainer
var _turn: Label
var _enter: Callable              # what Enter does on this page, if anything


func _ready() -> void:
	layer = 50
	campaign = BattleChoice.campaign
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.04, 0.03, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1d1812")
	style.set_content_margin_all(24)
	style.set_corner_radius_all(4)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	panel.add_child(_box)
	_ask()


## The keys belong to this screen while it is open.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER] and _enter.is_valid():
			_enter.call()
		elif event.keycode == KEY_ESCAPE and fight == null:
			queue_free()


# --- the three pages ----------------------------------------------------------------------

func _ask() -> void:
	var b := campaign.next_battle()
	var pays: bool = campaign.def["auto_battle"]["bonuses"]
	_say("Auto battle: %s" % b["name"], 28, GOLD)
	_say("Your men fight this one without you. %s" % campaign.sides_text(), 18, INK)
	_say("It counts like any other battle. Men can be wounded or killed for good, your leaders too, and it can be lost. It usually costs more than a battle you lead yourself%s." % ("" if pays else ", and there is no bonus for speed or for losing nobody"), 18, INK)
	_say("The sergeant, the engineer, the medic and your three oldest hands go, on %s." % MineSim.difficulty(campaign.data, campaign.mine_level())["name"].to_lower() if campaign.in_mine() else "The squads you chose for this battle go, or the usual ones if you did not choose.", 16, DIM)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_box.add_child(row)
	_button(row, "Leave it to them [Enter]", _start).add_theme_color_override("font_color", GOLD)
	_button(row, "Not now [Esc]", queue_free)
	_enter = _start


func _start() -> void:
	if fight != null:
		return
	_enter = Callable()
	_clear()
	_say(campaign.next_battle()["name"], 28, GOLD)
	_turn = _say("Your men march out.", 20, INK)
	fight = AutoBattle.new(campaign, BattleChoice.saved_squads(campaign.lineup_key()))
	_thread = Thread.new()
	_thread.start(fight.fight)


func _process(_delta: float) -> void:
	if _thread == null:
		return
	if _thread.is_alive():
		if fight.sim != null:
			_turn.text = "They are fighting. Turn %d." % fight.sim.turn
		return
	_thread.wait_to_finish()
	_thread = null
	_result(fight.book())


func _result(r: Dictionary) -> void:
	_clear()
	_say("%s: %s" % [r["name"], "won" if r["won"] else "lost"], 28, GOLD if r["won"] else BAD)
	var foes := fight.enemy_losses()
	_say("%s %d of %d enemies killed." % ["Over in %s." % ("one turn" if fight.sim.turn == 1 else "%d turns" % fight.sim.turn), foes[0], foes[1]], 18, INK)
	_say("Sent: %s." % ", ".join(fight.went), 16, DIM)
	if r["again"]:
		_say("The day does not count. You can try again.", 18, INK)
	else:
		_say("Pay £%d." % r["pay"], 18, INK)
		if not r["bonus"]["names"].is_empty():
			_say("%s, in that pay." % ", ".join(r["bonus"]["names"]), 16, GOOD)
		for line in r.get("lines", []):
			_say("%s£%d: %s" % ["-" if line[1] < 0 else "", absi(line[1]), line[0]], 16, DIM)
		for what in ["dead", "wounded"]:
			if not r[what].is_empty():
				_say("%s: %s" % [what.capitalize(), ", ".join(r[what])], 18, BAD)
		if r["dead"].is_empty() and r["wounded"].is_empty():
			_say("Everyone came back unhurt.", 18, GOOD)
	_enter = _leave
	_button(_box, "%s [Enter]" % ("Back to the map" if campaign is WorldCampaign else "Back to camp"), _leave).add_theme_color_override("font_color", GOLD)


func _leave() -> void:
	get_tree().change_scene_to_file(BattleChoice.campaign_scene())


## The window was closed in the middle of it: nothing is booked.
func _exit_tree() -> void:
	if _thread != null:
		fight.stop = true
		_thread.wait_to_finish()


# --- pieces --------------------------------------------------------------------------------

func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()


func _say(text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = W
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	_box.add_child(l)
	return l


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 19)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b

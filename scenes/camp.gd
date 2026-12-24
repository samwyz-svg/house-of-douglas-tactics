## The camp between campaign battles: what is next, what the last one cost, who
## is fit, and what the money can buy. Presentation only; the rules are in
## sim/campaign.gd.
extends Control

const INK := Color("efe6d2")
const DIM := Color("b9ad95")
const GOLD := Color("ffd24a")
const BAD := Color("ff9a80")
const STATE_COLOURS := {"fit": Color("a9c98a"), "wounded": Color("e8b36a"), "dead": Color("8d7f6e")}
const LEFT_W := 520.0
const RIGHT_W := 880.0

var data: GameData
var campaign: Campaign
var _page: VBoxContainer
var _raiders := 0                  # how many men the raid takes
var _training := ""                 # the NCO or kind of team (unit key) whose sheet is open
var _sure := false                 # "Start again" has been pressed once


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	data = GameData.load_all()
	campaign = BattleChoice.campaign
	if campaign == null:
		campaign = Campaign.load_saved(data)
	if campaign == null:
		campaign = Campaign.start(data, _roll())
	campaign.data = data
	BattleChoice.campaign = campaign
	var back := ColorRect.new()
	back.color = Color("1d1812")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 16)
	centre.add_child(_page)
	_draw_page()


func _roll() -> int:
	return randi_range(1, 99999)


# --- actions -------------------------------------------------------------------------

func _go() -> void:
	if not campaign.over():
		get_tree().change_scene_to_file("res://scenes/battle.tscn")


func _go_raiding() -> void:
	BattleChoice.raid = campaign.raid_options(_raiders)
	get_tree().change_scene_to_file("res://scenes/raid.tscn")


func _set_raiders(n: int) -> void:
	_raiders = n
	_draw_page()


func _leave() -> void:
	get_tree().change_scene_to_file("res://scenes/muster.tscn")


func _buy(what: String) -> void:
	campaign.buy(what)
	_draw_page()


func _open_sheet(unit_key: String) -> void:
	_training = unit_key
	_draw_page()


func _raise_stat(stat: String) -> void:
	campaign.raise_stat(campaign.trainee(_training), stat)
	_draw_page()


func _learn(skill: String) -> void:
	campaign.learn(campaign.trainee(_training), skill)
	_draw_page()


func _start_again() -> void:
	if not _sure and not campaign.over():
		_sure = true
	else:
		_sure = false
		_training = ""
		campaign = Campaign.start(data, _roll())
		BattleChoice.campaign = campaign
	_draw_page()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_go()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _training != "":
		_open_sheet("")


# --- the page --------------------------------------------------------------------------

func _draw_page() -> void:
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	var top := _row(_page)
	_text(top, campaign.def["name"], 36, GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text(top, "%s in the chest" % _pounds(campaign.s["money"]), 24, BAD if campaign.s["money"] < 0 else INK)
	var cols := _row(_page, 40)
	var left := _column(cols, LEFT_W)
	_road(left)
	_last(left)
	if campaign.over():
		_para(left, campaign.ending(), 20, INK)
	else:
		_next(left)
	var foot := _row(left)
	_button(foot, "Main screen", _leave, 150)
	_button(foot, "New campaign" if campaign.over() or not _sure else "Really start again?", _start_again, 200)
	var right := _column(cols, RIGHT_W)
	if _training != "":
		_sheet(right, campaign.trainee(_training))
		return
	_leaders(right)
	_teams(right)
	_men(right)
	if not campaign.over():
		_stores(right)


## The three battles and how they went.
func _road(parent: Control) -> void:
	var battles: Array = campaign.def["battles"]
	for i in battles.size():
		var now: bool = i == campaign.s["battle"] and not campaign.over()
		_text(parent, "%d.  %s" % [i + 1, battles[i]["name"]], 20, GOLD if now else DIM)


func _last(parent: Control) -> void:
	var r: Dictionary = campaign.s["last"]
	if r.is_empty():
		return
	parent.add_child(HSeparator.new())
	_text(parent, "%s: %s" % [r["name"], "won" if r["won"] else "lost"], 20, INK if r["won"] else BAD)
	if r["again"]:
		_para(parent, "It does not count. The same battle is next.", 16, DIM)
		return
	_para(parent, "Pay %s, wages %s." % [_pounds(r["pay"]), _pounds(r["wages"])], 16, DIM)
	for what in ["dead", "wounded"]:
		if not r[what].is_empty():
			_para(parent, "%s: %s" % [what.capitalize(), ", ".join(r[what])], 16, STATE_COLOURS["wounded"] if what == "wounded" else BAD)
	if r["dead"].is_empty() and r["wounded"].is_empty():
		_para(parent, "Everyone came back unhurt.", 16, DIM)


func _next(parent: Control) -> void:
	var b := campaign.next_battle()
	parent.add_child(HSeparator.new())
	_text(parent, b["name"], 24, INK)
	_para(parent, b["text"], 16, INK)
	_para(parent, "You may field %d points. The enemy has about %d." % [campaign.limit(), campaign.enemy_points()], 16, DIM)
	_para(parent, "Pay: %s for a win, %s for a defeat. Wages afterwards: about %s." % [_pounds(b["pay_won"]), _pounds(b["pay_lost"]), _pounds(campaign.wages())], 16, DIM)
	if campaign.raid_open():
		_offer_raid(parent)
	elif campaign.def.has("raid") and campaign.s["battle"] == int(campaign.def["raid"]["before"]) and not campaign.s["raid"].is_empty():
		_raid_report(parent)
	var go := _button(parent, "To battle [Enter]", _go, LEFT_W)
	go.custom_minimum_size.y = 60
	go.add_theme_font_size_override("font_size", 24)
	go.add_theme_color_override("font_color", GOLD)


## The night raid that can go before this battle.
func _offer_raid(parent: Control) -> void:
	var size: Dictionary = data.stealth["party"]
	if _raiders == 0:
		_raiders = int(size["default"])
	_raiders = mini(_raiders, campaign.raid_party(int(size["max"])).size())
	_text(parent, "First, if you like: %s" % data.stealth["name"].to_lower(), 20, GOLD)
	_para(parent, "Slip into their camp and blow up the ammunition store. Raise no alarm, and their reserves come %d turns late to this battle. Pays %s, and XP for a quiet job. Anyone who goes down misses the battle." % [int(campaign.def["raid"]["delay_turns"]), _pounds(campaign.def["raid"]["pay"])], 16, DIM)
	var row := _row(parent)
	for n in range(int(size["min"]), int(size["max"]) + 1):
		var b := _button(row, "%d men" % n, _set_raiders.bind(n), 90)
		b.disabled = n > campaign.raid_party(n).size()
		if n == _raiders:
			b.add_theme_color_override("font_color", GOLD)
	_button(row, "Go on the raid", _go_raiding, 214)
	_para(parent, "Going: %s" % ", ".join(campaign.raid_party(_raiders).map(func(p): return p["name"])), 16, INK)


func _raid_report(parent: Control) -> void:
	var r: Dictionary = campaign.s["raid"]
	var text := "The raid failed. The store still stands."
	if r["quiet"]:
		text = "The raid was a clean job: +%d XP, and their reserves will be %d turns late." % [r["xp"], r["delay"]]
	elif r["done"]:
		text = "The raid blew up the store, but the alarm was raised. Their reserves will be on time."
	_para(parent, text, 16, GOLD if r["quiet"] else INK)
	for what in ["dead", "wounded"]:
		if not r[what].is_empty():
			_para(parent, "%s: %s" % [what.capitalize(), ", ".join(r[what])], 16, BAD)


func _leaders(parent: Control) -> void:
	_text(parent, "The company", 24, INK)
	var row := _row(parent, 14)
	for p in campaign.people("nco"):
		var st := campaign.state(p)
		var card := _column(row, 160)
		var face := TextureRect.new()
		face.texture = load("res://art/portraits/%s.png" % p["unit"])
		face.custom_minimum_size = Vector2(110, 110)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		face.modulate = {"fit": Color.WHITE, "wounded": Color(0.75, 0.6, 0.5), "dead": Color(0.25, 0.25, 0.25)}[st]
		card.add_child(face)
		_text(card, p["name"], 18, INK if st != "dead" else DIM)
		_text(card, _state_text(p), 14, STATE_COLOURS[st])
		if st != "dead":
			_train_button(card, p, "Train", 150)
	var officer: Dictionary = campaign.people("officer")[0]
	var o := _column(row, 130)
	_text(o, "Officer", 18, INK)
	_text(o, _state_text(officer), 14, STATE_COLOURS[campaign.state(officer)])
	var medic: Dictionary = campaign.people("medic")[-1]
	_text(o, medic["name"], 18, INK if not medic["dead"] else DIM)
	_text(o, _state_text(medic), 14, STATE_COLOURS[campaign.state(medic)])


## Each kind of team learns together, whoever serves in it.
func _teams(parent: Control) -> void:
	var row := _row(parent)
	_text(row, "Teams", 18, INK).custom_minimum_size.x = 60
	for t in campaign.s["teams"]:
		_train_button(row, t, t["name"], 190)


## Opens a sheet. Gold while there is something the XP would buy.
func _train_button(parent: Control, t: Dictionary, label: String, width: float) -> void:
	var b := _button(parent, "%s: %d XP" % [label, campaign.free_xp(t)], _open_sheet.bind(t["unit"]), width)
	b.custom_minimum_size.y = 34
	b.add_theme_font_size_override("font_size", 15)
	if campaign.can_improve(t):
		b.add_theme_color_override("font_color", GOLD)


## Ratings and skills of one NCO or kind of team, and what his XP can buy.
func _sheet(parent: Control, t: Dictionary) -> void:
	var nco: bool = data.units[t["unit"]].get("nco", false)
	var top := _row(parent, 16)
	if nco:
		var face := TextureRect.new()
		face.texture = load("res://art/portraits/%s.png" % t["unit"])
		face.custom_minimum_size = Vector2(110, 110)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		top.add_child(face)
	var who := _column(top, 0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text(who, t["name"] if nco else "Every %s" % t["name"], 28, INK)
	_text(who, "%d XP to spend, %d earned so far" % [campaign.free_xp(t), t["xp"]], 18, GOLD if campaign.can_improve(t) else DIM)
	_text(who, "He earns XP in every battle he fights." if nco else "They earn XP whenever a team of this kind fights. New men learn it from the old hands.", 14, DIM)
	_button(top, "Back [Esc]", _open_sheet.bind(""), 130).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	parent.add_child(HSeparator.new())
	for st in data.growth["stats"]:
		if t["stats"].has(st["key"]):
			_stat_row(parent, t, st)
	parent.add_child(HSeparator.new())
	_text(parent, "Skills", 22, INK)
	var tree := campaign.tree(t)
	for i in tree.size():
		if i > 0:
			_text(parent, "Then, once one of those is learned:", 14, DIM)
		var row := _row(parent)
		for skill in tree[i]:
			_skill_card(row, t, skill)


func _stat_row(parent: Control, t: Dictionary, st: Dictionary) -> void:
	var now: int = t["stats"][st["key"]]
	var row := _row(parent)
	_text(row, st["name"], 19, INK).custom_minimum_size.x = 140
	var pips := _row(row, 4)
	for i in int(data.growth["max"]):
		var pip := ColorRect.new()
		pip.color = GOLD if i < now else Color(1, 1, 1, 0.12)
		pip.custom_minimum_size = Vector2(22, 14)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pips.add_child(pip)
	_text(row, str(now), 19, INK).custom_minimum_size.x = 24
	_text(row, st["text"], 15, DIM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var why := campaign.stat_problem(t, st["key"])
	var b := _button(row, "Best" if why == "as good as it gets" else "+1 for %d XP" % campaign.stat_xp(), _raise_stat.bind(st["key"]), 130)
	b.disabled = why != ""


func _skill_card(parent: Control, t: Dictionary, skill: String) -> void:
	var why := campaign.skill_problem(t, skill)
	var known := why == "learned"
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 0.82, 0.29, 0.14) if known else Color(1, 1, 1, 0.06)
	box.set_content_margin_all(12)
	box.set_corner_radius_all(4)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box)
	parent.add_child(panel)
	var card := _column(panel, RIGHT_W / 2 - 30)
	_text(card, data.skills[skill]["name"], 19, GOLD if known else INK)
	var text := _text(card, data.skills[skill]["text"], 15, INK if known else DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	text.custom_minimum_size = Vector2(RIGHT_W / 2 - 30, 44)
	if known:
		_text(card, "Learned", 16, GOLD).custom_minimum_size.y = 42
	else:
		_button(card, "Learn for %d XP" % campaign.skill_xp(), _learn.bind(skill), 170).disabled = why != ""


func _men(parent: Control) -> void:
	for trade in ["man", "scout"]:
		var fit := campaign.people(trade, "fit").size()
		_text(parent, "%d %s fit to fight" % [fit, "men" if trade == "man" else "scouts"], 18, INK)
		var grid := GridContainer.new()
		grid.columns = 4
		parent.add_child(grid)
		for p in campaign.people(trade):
			var l := _text(grid, "%s, %s" % [p["name"], _state_text(p)], 14, STATE_COLOURS[campaign.state(p)])
			l.custom_minimum_size = Vector2(RIGHT_W / 4 - 4, 0)
			l.clip_text = true


func _stores(parent: Control) -> void:
	parent.add_child(HSeparator.new())
	_text(parent, "Spend", 24, INK)
	var def := campaign.def
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	for item in [
			["man", "Hire a man", "New men are steady enough, but veterans hold their Nerve better."],
			["scout", "Hire a scout", "For the Scout Section."],
			["medic", "Hire a medic", "Bring him to battle: whoever he saves there does not die."],
			["surgeon", "Field surgeon", "Next battle: half as many of those who go down will die."],
			["stores", "Extra stores", "Next battle: %d more points to field. Bought %d of %d." % [int(def["stores"]["points"]), campaign.s["stores"], int(def["stores"]["max"])]]]:
		if item[0] == "medic" and not campaign.people("medic")[-1]["dead"]:
			continue
		var bought: bool = item[0] == "surgeon" and campaign.s["surgeon"]
		var b := _button(grid, "%s, %s" % [item[1], "hired" if bought else _pounds(campaign.price(item[0]))], _buy.bind(item[0]), 240)
		b.disabled = not campaign.can_buy(item[0])
		_text(grid, item[2], 15, DIM)


func _state_text(p: Dictionary) -> String:
	match campaign.state(p):
		"dead":
			return "dead"
		"wounded":
			return "wounded" if campaign.over() else "wounded, misses one"
	return "%d XP" % p["xp"] if p["xp"] > 0 else "new"


static func _pounds(n) -> String:
	return "%s£%d" % ["-" if n < 0 else "", absi(int(n))]


# --- pieces ------------------------------------------------------------------------------

func _column(parent: Control, width: float) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = width
	c.add_theme_constant_override("separation", 8)
	parent.add_child(c)
	return c


func _row(parent: Control, gap := 12) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	parent.add_child(r)
	return r


func _text(parent: Control, text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	parent.add_child(l)
	return l


func _para(parent: Control, text: String, size: int, colour: Color) -> void:
	var l := _text(parent, text, size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = LEFT_W


func _button(parent: Control, text: String, action: Callable, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 42)
	b.add_theme_font_size_override("font_size", 17)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b

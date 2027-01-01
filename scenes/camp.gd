## The camp between campaign battles: what is next, what the last one cost, who
## is fit, and what the money can buy. Presentation only; the rules are in
## sim/campaign.gd. In the contracts campaign the player picks the next battle himself:
## those pages are in contract_board.gd.
extends Control

const INK := Color("efe6d2")
const DIM := Color("b9ad95")
const GOLD := Color("ffd24a")
const BAD := Color("ff9a80")
const STATE_COLOURS := {"fit": Color("a9c98a"), "wounded": Color("e8b36a"), "away": Color("8fb4d9"), "dead": Color("8d7f6e")}
const LEFT_W := 520.0
const RIGHT_W := 880.0

var data: GameData
var campaign: Campaign
var _page: VBoxContainer
var _raiders := 0                  # how many men the raid takes
var _training := -1                # id of the man whose sheet is open
var _armoury := false              # the weapons page is open
var _board := "contracts"         # the contracts campaign: which of its pages is open
var _sure := false                 # "Start again" has been pressed once


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	data = GameData.load_all()
	campaign = BattleChoice.campaign
	if campaign == null:
		campaign = Contracts.load_contracts(data) if BattleChoice.contracts else Campaign.load_saved(data)
	if campaign == null:
		campaign = _new_campaign()
	campaign.data = data
	BattleChoice.campaign = campaign
	if campaign is WorldCampaign:
		_board = "company"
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


func _new_campaign() -> Campaign:
	var roll := randi_range(1, 99999)
	return Contracts.fresh(data, roll) if BattleChoice.contracts else Campaign.start(data, roll)


# --- actions -------------------------------------------------------------------------

func _go() -> void:
	if _can_go():
		get_tree().change_scene_to_file(BattleChoice.battle_scene())


func _auto() -> void:
	if _can_go():
		add_child(AutoBattleScreen.new())


## In the contracts campaign there has to be a contract, and somebody fit to lead.
func _can_go() -> bool:
	return campaign.can_march() if campaign is Contracts else not campaign.over()


func _open_page(page: String) -> void:
	_board = page
	_training = -1
	_armoury = false
	_draw_page()


func _sign_for(offer: int, terms: String) -> void:
	campaign.accept(offer, terms)
	_draw_page()


func _back_out() -> void:
	campaign.back_out()
	_draw_page()


func _wait() -> void:
	campaign.wait()
	_draw_page()


func _dig_well() -> void:
	campaign.dig_well()
	_draw_page()


func _hire(who: int) -> void:
	campaign.hire(who)
	_draw_page()


func _go_raiding() -> void:
	BattleChoice.raid = campaign.raid_options(_raiders)
	get_tree().change_scene_to_file("res://scenes/raid.tscn")


func _set_raiders(n: int) -> void:
	_raiders = n
	_draw_page()


func _leave() -> void:
	get_tree().change_scene_to_file("res://scenes/world_map.tscn" if campaign is WorldCampaign else "res://scenes/muster.tscn")


func _buy(what: String) -> void:
	campaign.buy(what)
	_draw_page()


func _open_sheet(id: int) -> void:
	_training = id
	_draw_page()


func _open_armoury(on: bool) -> void:
	_armoury = on
	_draw_page()


func _fit(upgrade: String) -> void:
	campaign.fit(upgrade)
	_draw_page()


func _raise_stat(stat: String) -> void:
	campaign.raise_stat(campaign.s["people"][_training], stat)
	_draw_page()


func _learn(skill: String) -> void:
	campaign.learn(campaign.s["people"][_training], skill)
	_draw_page()


func _set_job(job: String) -> void:
	campaign.set_job(campaign.s["people"][_training], job)
	_draw_page()


func _set_alone(on: bool) -> void:
	campaign.set_alone(campaign.s["people"][_training], on)
	_draw_page()


func _start_again() -> void:
	if not _sure and not campaign.over():
		_sure = true
	else:
		_sure = false
		_training = -1
		_armoury = false
		_board = "contracts"
		campaign = _new_campaign()
		BattleChoice.campaign = campaign
	_draw_page()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_go()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _training >= 0:
		_open_sheet(-1)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _armoury:
		_open_armoury(false)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and campaign is WorldCampaign:
		_leave()


# --- the page --------------------------------------------------------------------------

func _draw_page() -> void:
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	var top := _row(_page)
	_text(top, campaign.def["name"], 36, GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(top, "Back to the map" if campaign is WorldCampaign else "Main screen", _leave, 180)
	if not campaign is WorldCampaign:
		_button(top, "New campaign" if campaign.over() or not _sure else "Really start again?", _start_again, 200)
	SettingsMenu.add_button(self, top, 200, func():
		SettingsMenu.take_up(data)
		_draw_page())
	_text(top, "%s in the chest" % _pounds(campaign.s["money"]), 24, BAD if campaign.s["money"] < 0 else INK)
	var cols := _row(_page, 40)
	var left := _column(cols, LEFT_W)
	if campaign is Contracts:
		ContractBoard.standing(self, left)
	else:
		_road(left)
	_last(left)
	if campaign.over():
		_para(left, campaign.ending(), 20, INK)
	elif campaign is WorldCampaign:
		_para(left, "Wages of %s are due on day %d. Today is day %d." % [_pounds(campaign.wages()), campaign.pay_day(), campaign.day()], 16, INK)
	elif not campaign.next_battle().is_empty():
		_next(left)
	var right := _column(cols, RIGHT_W)
	if _training >= 0:
		_sheet(right, campaign.s["people"][_training])
		return
	if _armoury:
		Armoury.fill(self, right)
		return
	if campaign is Contracts and not campaign.over():
		ContractBoard.tabs(self, right, _board)
		if _board == "contracts":
			ContractBoard.contracts(self, right)
			return
		if _board == "people":
			ContractBoard.people(self, right)
			return
	_leaders(right)
	_men(right)
	if not campaign.over():
		_stores(right)


## The battles and how they went.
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
	_text(parent, "%s: %s" % [r["name"], ("won" if r["won"] else "lost") + (", auto battle" if r.get("auto", false) else "")], 20, INK if r["won"] else BAD)
	if r["again"]:
		_para(parent, "It does not count. The same battle is next.", 16, DIM)
		return
	_para(parent, "Pay %s." % _pounds(r["pay"]) if campaign is WorldCampaign else "Pay %s, wages %s." % [_pounds(r["pay"]), _pounds(r["wages"])], 16, DIM)
	var bonus: Dictionary = r.get("bonus", {})
	if not bonus.get("names", []).is_empty():
		_para(parent, "%s: %s of that pay, and %d XP for everyone who went." % [", ".join(bonus["names"]), _pounds(bonus["pay"]), bonus["xp"]], 16, STATE_COLOURS["fit"])
	ContractBoard.pay_lines(self, parent)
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
	_para(parent, campaign.sides_text(), 16, DIM)
	_para(parent, "Pay: %s for a win, %s for a defeat. Wages afterwards: about %s." % [_pounds(b["pay_won"]), _pounds(b["pay_lost"]), _pounds(campaign.wages())], 16, DIM)
	if campaign.raid_open():
		_offer_raid(parent)
	elif campaign.def.has("raid") and campaign.s["battle"] == int(campaign.def["raid"]["before"]) and not campaign.s["raid"].is_empty():
		_raid_report(parent)
	var go := _button(parent, "To battle [Enter]", _go, LEFT_W)
	go.custom_minimum_size.y = 60
	go.add_theme_font_size_override("font_size", 24)
	go.add_theme_color_override("font_color", GOLD)
	go.disabled = not _can_go()
	_button(parent, "Auto battle: leave it to your men", _auto, LEFT_W).disabled = go.disabled
	if go.disabled:
		_para(parent, "Nobody is fit to lead a squad. Give the contract back and sit this one out.", 16, BAD)


## The night raid that can go before this battle.
func _offer_raid(parent: Control) -> void:
	var size: Dictionary = data.stealth["party"]
	if _raiders == 0:
		_raiders = int(size["default"])
	_raiders = mini(_raiders, campaign.raid_party(int(size["max"])).size())
	_text(parent, "First, if you like: %s" % data.stealth["name"].to_lower(), 20, GOLD)
	_para(parent, "Blow up their ammunition store, and each of their guns has only %d rounds in this battle. Raise no alarm, and their reserves come %d turns late too. Pays %s, plus XP if quiet. Anyone who goes down misses the battle." % [int(campaign.def["raid"]["shells"]), int(campaign.def["raid"]["delay_turns"]), _pounds(campaign.def["raid"]["pay"])], 16, DIM)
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
		text = "The raid was a clean job: +%d XP. Their guns are short of shells, and their reserves will be %d turns late." % [r["xp"], r["delay"]]
	elif r["done"]:
		text = "The raid blew up the store, so their guns are short of shells. But the alarm was raised, and their reserves will be on time."
	_para(parent, text, 16, GOLD if r["quiet"] else INK)
	for what in ["dead", "wounded"]:
		if not r[what].is_empty():
			_para(parent, "%s: %s" % [what.capitalize(), ", ".join(r[what])], 16, BAD)


func _leaders(parent: Control) -> void:
	_text(parent, "The company", 24, INK)
	var row := _row(parent, 14)
	for p in campaign.people("nco"):
		var st := campaign.state(p)
		var card := _column(row, 150)
		var face := _face(card, p["unit"], 110)
		face.modulate = {"fit": Color.WHITE, "wounded": Color(0.75, 0.6, 0.5), "dead": Color(0.25, 0.25, 0.25)}[st]
		_text(card, p["name"], 18, INK if st != "dead" else DIM)
		_text(card, _state_text(p), 14, STATE_COLOURS[st])
		if st != "dead":
			_train_button(card, p, "Train", 140)
	var others := _column(row, 190)
	for p in campaign.people("officer") + [campaign.people("medic")[-1], campaign.people("engineer")[-1]] + campaign.people("fighter"):
		if campaign.state(p) == "fit":
			_train_button(others, p, p["name"], 190)
		else:
			_text(others, "%s, %s" % [p["name"], _state_text(p)], 15, STATE_COLOURS[campaign.state(p)])
	if campaign is Contracts:
		ContractBoard.staff(self, others)


func _face(parent: Control, unit_key: String, px: int) -> TextureRect:
	var face := TextureRect.new()
	face.texture = UnitCard.portrait(data.units[unit_key], "")
	face.custom_minimum_size = Vector2(px, px)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	parent.add_child(face)
	return face


## Opens a sheet. Gold while he is waiting to be told what to learn.
func _train_button(parent: Control, p: Dictionary, label: String, width: float) -> void:
	var b := _button(parent, "%s: %d XP" % [label, campaign.free_xp(p)], _open_sheet.bind(p["id"]), width)
	b.custom_minimum_size.y = 34
	b.add_theme_font_size_override("font_size", 15)
	if campaign.needs_orders(p):
		b.add_theme_color_override("font_color", GOLD)


## One man: what he serves as, his stats and skills, and what his XP can buy.
func _sheet(parent: Control, p: Dictionary) -> void:
	parent.add_theme_constant_override("separation", 3)
	var top := _row(parent, 16)
	if p["unit"] != "" and UnitCard.portrait(data.units[p["unit"]], "") != null:
		_face(top, p["unit"], 96)
	var who := _column(top, 0)
	who.add_theme_constant_override("separation", 4)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text(who, p["name"], 26, INK)
	var jobs := campaign.jobs(p)
	if jobs.size() > 1:
		var row := _row(who, 6)
		for sp in jobs:
			var b := _button(row, sp["name"], _set_job.bind(sp["key"]), 130)
			b.custom_minimum_size.y = 32
			b.add_theme_font_size_override("font_size", 15)
			b.disabled = not campaign.can_train(p)
			if sp["key"] == p["job"]:
				b.add_theme_color_override("font_color", GOLD)
	else:
		_text(who, campaign.job_name(p), 16, DIM)
	_text(who, "%d XP to spend, %d earned in battle" % [campaign.free_xp(p), p["xp"]], 17, GOLD if campaign.needs_orders(p) else DIM)
	if not p.get("injuries", []).is_empty():
		_text(who, "For good: %s" % ", ".join(p["injuries"]), 15, BAD)
	_button(top, "Back [Esc]", _open_sheet.bind(-1), 120).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var auto := _row(parent)
	var tick := _button(auto, "Trains himself: %s" % ("yes" if p["alone"] else "no"), _set_alone.bind(not p["alone"]), 190)
	tick.custom_minimum_size.y = 32
	tick.add_theme_font_size_override("font_size", 15)
	var plan := _text(auto, _plan_text(p), 14, DIM)
	plan.autowrap_mode = TextServer.AUTOWRAP_WORD
	plan.custom_minimum_size = Vector2(RIGHT_W - 204, 40)
	plan.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text(parent, "What each point above 12, the average, does for him (and each below takes away):", 14, DIM)
	var group := ""
	for st in data.growth["stats"]:
		if p["stats"].has(st["key"]):
			if st["group"] != group:
				group = st["group"]
				_text(parent, group, 14, GOLD)
			_stat_row(parent, p, st)
	var tree := campaign.tree(p)
	for i in tree.size():
		_text(parent, "Skills" if i == 0 else "Then, once one of those is learned", 14, GOLD)
		var row := _row(parent)
		for skill in tree[i]:
			_skill_card(row, p, skill)


func _plan_text(p: Dictionary) -> String:
	if campaign.over():
		return "This campaign is over, so nobody can train. Start a new one to shape your leaders."
	if p["dead"]:
		return "He is dead."
	if campaign.free_xp(p) < campaign.stat_xp():
		return "Not enough XP to buy anything now. He earns %d in every battle he fights." % int(campaign.def["xp_per_battle"])
	if not p["alone"]:
		return "His XP waits for you. Press the buttons on the right to raise a stat, or learn a skill below."
	var plan := campaign.plan(p)
	if plan.is_empty():
		return "He follows the usual path for his specialty. No XP to spend now."
	var count := {}
	for k in plan:
		count[k] = count.get(k, 0) + 1
	return "When you march: " + ", ".join(count.keys().map(func(k):
		return data.skills[k]["name"] if data.skills.has(k) else "%s +%d" % [data.stat(k)["name"], count[k]])) + ". Or spend it yourself."


func _stat_row(parent: Control, p: Dictionary, st: Dictionary) -> void:
	var now: int = p["stats"][st["key"]]
	var row := _row(parent)
	_text(row, st["name"], 16, INK).custom_minimum_size.x = 134
	_text(row, str(now), 17, INK).custom_minimum_size.x = 24
	var bar := ProgressBar.new()
	bar.max_value = int(data.growth["max"])
	bar.value = now
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(120, 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", UnitCard._flat(Color(1, 1, 1, 0.12)))
	bar.add_theme_stylebox_override("fill", UnitCard._flat(GOLD))
	row.add_child(bar)
	var text := _text(row, st["text"], 14, DIM)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.clip_text = true
	text.tooltip_text = st["text"]
	text.mouse_filter = Control.MOUSE_FILTER_PASS
	var why := campaign.stat_problem(p, st["key"])
	var b := _button(row, "Best" if why == "as good as it gets" else "+1, %d XP" % campaign.stat_xp(), _raise_stat.bind(st["key"]), 86)
	b.custom_minimum_size.y = 26
	b.add_theme_font_size_override("font_size", 14)
	b.disabled = why != ""


func _skill_card(parent: Control, p: Dictionary, skill: String) -> void:
	var why := campaign.skill_problem(p, skill)
	var known := why == "learned"
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 0.82, 0.29, 0.14) if known else Color(1, 1, 1, 0.06)
	box.set_content_margin_all(8)
	box.set_corner_radius_all(4)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box)
	parent.add_child(panel)
	var card := _column(panel, RIGHT_W / 2 - 22)
	card.add_theme_constant_override("separation", 2)
	var head := _row(card)
	_text(head, data.skills[skill]["name"], 17, GOLD if known else INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if known:
		_text(head, "Learned", 15, GOLD).custom_minimum_size.y = 28
	else:
		var b := _button(head, "Learn, %d XP" % campaign.skill_xp(), _learn.bind(skill), 110)
		b.custom_minimum_size.y = 28
		b.add_theme_font_size_override("font_size", 14)
		b.disabled = why != ""
	var text := _text(card, data.skills[skill]["text"], 14, INK if known else DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	text.custom_minimum_size = Vector2(RIGHT_W / 2 - 22, 40)


## Everyone else, by specialty. Press a name for his sheet.
func _men(parent: Control) -> void:
	_text(parent, "%d men and %d scouts fit to fight. Press a name to see him." % [campaign.people("man", "fit").size(), campaign.people("scout", "fit").size()], 16, INK)
	var all := campaign.people("man") + campaign.people("scout")
	var order: Array = data.growth["specialties"].map(func(sp): return sp["key"])
	all.sort_custom(func(a, b): return [a["dead"], order.find(a["job"]), -a["xp"], a["id"]] < [b["dead"], order.find(b["job"]), -b["xp"], b["id"]])
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(RIGHT_W, mini(ceili(all.size() / 3.0), 7) * 32)
	parent.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	for p in all:
		var b := _button(grid, "%s, %s, %s" % [p["name"], campaign.job_name(p).to_lower(), _state_text(p)], _open_sheet.bind(p["id"]), RIGHT_W / 3 - 10)
		b.custom_minimum_size.y = 28
		b.add_theme_font_size_override("font_size", 14)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.add_theme_color_override("font_color", GOLD if campaign.needs_orders(p) else STATE_COLOURS[campaign.state(p)])


func _stores(parent: Control) -> void:
	parent.add_child(HSeparator.new())
	var head := _row(parent)
	_text(head, "Spend" if not campaign is WorldCampaign or campaign.in_town() else "Spend (only in a town)", 24, INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var guns := _button(head, "Weapon upgrades: %d of %d" % [campaign.s["upgrades"].size(), data.upgrades.size()], _open_armoury.bind(true), 280)
	if data.upgrades.keys().any(func(k): return campaign.upgrade_problem(k) == ""):
		guns.add_theme_color_override("font_color", GOLD)
	var def := campaign.def
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	for item in [
			["man", "Hire a man", "Every new man rolls his own stats. Veterans hold their Nerve better."],
			["scout", "Hire a scout", "For the Scout Section."],
			["medic", "Hire a medic", "Bring him to battle: whoever he saves there does not die."],
			["engineer", "Hire an engineer", "Dynamite, grenades, and quick at cutting thorn."],
			["fighter", "Hire Big Tam", "Goes in alone with broadsword and pistol."],
			["surgeon", "Field surgeon", "Next battle: half as many of those who go down will die."],
			["stores", "Extra stores", "Next battle: %d more points to field. Bought %d of %d." % [int(def["stores"]["points"]), campaign.s["stores"], int(def["stores"]["max"])]]]:
		if campaign is Contracts and item[0] not in ["surgeon", "stores"]:      # they are on the board
			continue
		if item[0] in ["medic", "engineer"] and not campaign.people(item[0])[-1]["dead"]:
			continue
		if item[0] == "fighter" and not campaign.holder(Campaign.FIGHTER).is_empty():
			continue
		var bought: bool = item[0] == "surgeon" and campaign.s["surgeon"]
		var b := _button(grid, "%s, %s" % [item[1], "hired" if bought else _pounds(campaign.price(item[0]))], _buy.bind(item[0]), 240)
		b.custom_minimum_size.y = 34
		b.disabled = not campaign.can_buy(item[0])
		_text(grid, item[2], 15, DIM)


func _state_text(p: Dictionary) -> String:
	if campaign is WorldCampaign and campaign.state(p) in ["away", "wounded"]:
		var days: int = p["back"] - campaign.day()
		return "%s, %d %s" % [campaign.state(p), days, "day" if days == 1 else "days"]
	match campaign.state(p):
		"dead":
			return "dead"
		"away":
			return "away, misses one"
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

## The camp's pages for the contracts campaign: the company's standing, the contracts on
## offer and the people for hire. Presentation only; the rules are in sim/contracts.gd,
## the words in data/contracts_text.json. Drawn into the camp's columns.
class_name ContractBoard
extends RefCounted

const SIDE_COLOURS := {"villages": Color("a9c98a"), "british": Color("e08a7a"), "egyptians": Color("c9a0d8"), "mahdists": Color("8fb4d9"), "merchant": Color("d9b36a")}
const PAGE_H := 690.0             # taller pages scroll
const PAGE_W := 866.0             # leaves room for the scroll bar
const PAGES := {"contracts": "Contracts", "people": "People for hire", "company": "Your company"}      # on the map the contracts are on the map


# --- the left column ------------------------------------------------------------------------

static func standing(camp: Control, parent: VBoxContainer) -> void:
	var c: Contracts = camp.campaign
	var ladder: Array = c.def["ladder"]
	var rung := c.status()
	camp._text(parent, c.text["ladder"][rung], 24, camp.GOLD)
	if rung + 1 < ladder.size():
		camp._text(parent, "Renown %d. Next at %d: %s" % [c.s["renown"], int(ladder[rung + 1]), c.text["ladder"][rung + 1]], 15, camp.DIM)
	for side in c.def["sides"]:
		_favor_bar(camp, parent, side)
	if c.s["wells"] > 0 and not c is WorldCampaign:
		camp._text(parent, "Wells sunk: %d. You may field %d more points." % [c.s["wells"], c.s["wells"] * int(c.def["well"]["points"])], 15, camp.DIM)
	for n in c.s["news"]:
		camp._para(parent, "%s %+d: %s" % [c.text["sides"][n["side"]], n["by"], n["why"]], 15, camp.STATE_COLOURS["fit"] if n["by"] > 0 else camp.BAD)


## Grows to the right from the middle when they like the company, to the left when they don't.
static func _favor_bar(camp: Control, parent: Control, side: String) -> void:
	var c: Contracts = camp.campaign
	var now: int = c.s["favor"][side]
	var row: HBoxContainer = camp._row(parent)
	camp._text(row, c.text["sides"][side], 18, camp.INK).custom_minimum_size.x = 140
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(300, 16)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.draw.connect(func():
		var half := bar.size.x / 2
		var long := half * now / float(c.def["favor_max"])
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(1, 1, 1, 0.1))
		bar.draw_rect(Rect2(half + minf(long, 0), 0, absf(long), bar.size.y), SIDE_COLOURS[side])
		bar.draw_rect(Rect2(half - 1, -2, 2, bar.size.y + 4), camp.INK))
	row.add_child(bar)
	camp._text(row, "%+d" % now if now != 0 else "0", 18, camp.INK)


## What changed the last contract's pay.
static func pay_lines(camp: Control, parent: Control) -> void:
	for line in camp.campaign.s["last"].get("lines", []):
		camp._para(parent, "%s: %s" % [camp._pounds(line[1]), line[0]], 16, camp.DIM)


# --- the right column -------------------------------------------------------------------------

static func tabs(camp: Control, parent: VBoxContainer, page: String) -> void:
	var row: HBoxContainer = camp._row(parent)
	for key in PAGES:
		if key == "contracts" and camp.campaign is WorldCampaign:
			continue
		var b: Button = camp._button(row, PAGES[key], camp._open_page.bind(key), 200)
		if key == page:
			b.add_theme_color_override("font_color", camp.GOLD)


static func _scroll(camp: Control, column: VBoxContainer) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(camp.RIGHT_W, PAGE_H)
	column.add_child(scroll)
	return camp._column(scroll, PAGE_W)


static func contracts(camp: Control, column: VBoxContainer) -> void:
	var c: Contracts = camp.campaign
	var parent := _scroll(camp, column)
	if c.s["contract"].is_empty():
		for i in c.s["offers"].size():
			_offer(camp, parent, i)
	else:
		camp._text(parent, "You have signed for a contract. It is on the left.", 18, camp.INK)
		camp._button(camp._row(parent), "Give it back (%d favor)" % int(c.def["back_out_favor"]) if c.s["favor"].has(c.s["contract"]["employer"]) else "Give it back", camp._back_out, 240)
	_well(camp, parent)
	if c.s["contract"].is_empty():
		var row: HBoxContainer = camp._row(column)
		camp._button(row, "Sit this one out, %s" % camp._pounds(c.wait_cost()), camp._wait, 240)
		camp._text(row, "The wounded heal and new work comes in. Everyone is on part pay.", 15, camp.DIM)


static func _card(camp: Control, parent: Control) -> VBoxContainer:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.06)
	box.set_content_margin_all(10)
	box.set_corner_radius_all(4)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box)
	parent.add_child(panel)
	var card: VBoxContainer = camp._column(panel, 0)
	card.add_theme_constant_override("separation", 5)
	return card


static func _wide(camp: Control, parent: Control, text: String, size: int, colour: Color) -> void:
	var l: Label = camp._text(parent, text, size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = PAGE_W - 20


static func _offer(camp: Control, parent: Control, i: int) -> void:
	var c: Contracts = camp.campaign
	var o: Dictionary = c.s["offers"][i]
	var card := _card(camp, parent)
	var head: HBoxContainer = camp._row(card)
	camp._text(head, c.offer_name(o), 21, camp.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	camp._text(head, c.text["sides"][o["employer"]], 17, SIDE_COLOURS[o["employer"]])
	_wide(camp, card, c.text["offers"][o["key"]]["text"], 16, camp.INK)
	camp._text(card, "You may field %d points. The enemy has about %d." % [c.limit_for(o), c.enemy_for(o)], 15, camp.DIM)
	var row: HBoxContainer = camp._row(card)
	for terms in c.terms_for(o):
		var d := c.deal(o, terms)
		var way: VBoxContainer = camp._column(row, 273)
		way.add_theme_constant_override("separation", 1)
		camp._button(way, "%s: %s" % [c.text["terms"][terms], camp._pounds(d["pay_won"])], camp._sign_for.bind(i, terms), 273).custom_minimum_size.y = 34
		camp._text(way, "%s if you lose" % camp._pounds(d["pay_lost"]), 14, camp.DIM)
		camp._text(way, _favor_text(c, d["favor"]), 14, camp.DIM)


static func _favor_text(c: Contracts, favor: Dictionary) -> String:
	var out: PackedStringArray = []
	for side in favor:
		if favor[side] != 0:
			out.append("%s %+d" % [c.text["sides"][side].trim_prefix("The "), favor[side]])
	var line := ", ".join(out)
	return line.left(1).to_upper() + line.substr(1)


static func _well(camp: Control, parent: Control) -> void:
	var c: Contracts = camp.campaign
	var w: Dictionary = c.def["well"]
	var card := _card(camp, parent)
	var head: HBoxContainer = camp._row(card)
	camp._text(head, c.text["well"]["name"], 21, camp.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var why := c.well_problem()
	if c.s["dug"]:
		why = "your engineer is at work"
	if why != "":
		camp._text(head, why[0].to_upper() + why.substr(1), 15, camp.DIM)
	var b: Button = camp._button(head, "Send your engineer, %s" % camp._pounds(w["cost"]), camp._dig_well, 260)
	b.custom_minimum_size.y = 34
	b.disabled = why != ""
	_wide(camp, card, c.text["well"]["text"], 16, camp.INK)
	camp._text(card, "Your engineer misses the next battle. Villages %+d, and from now on you may field %d more points." % [int(w["favor"]), int(w["points"])], 15, camp.DIM)


static func people(camp: Control, column: VBoxContainer) -> void:
	var c: Contracts = camp.campaign
	var parent := _scroll(camp, column)
	if not c is WorldCampaign:
		camp._text(parent, "Some of them will have moved on after your next battle. Wages are paid after every battle.", 15, camp.DIM)
	elif c.in_town():
		camp._text(parent, "Others turn up every few days. Wages are paid every %d days." % int(c.work["pay_day"]), 15, camp.DIM)
	else:
		camp._text(parent, "There is nobody to hire out here. Go to a town: Suakin, Sinkat, Tokar or Erkowit.", 17, camp.INK)
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(grid)
	for i in c.s["board"].size():
		_person(camp, grid, i)


static func _person(camp: Control, parent: Control, i: int) -> void:
	var c: Contracts = camp.campaign
	var who: Dictionary = c.s["board"][i]
	var row: HBoxContainer = camp._row(_card(camp, parent))
	if who["face"] != "":
		var face := TextureRect.new()
		face.texture = load("res://art/portraits/%s.png" % who["face"])
		face.custom_minimum_size = Vector2(92, 92)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(face)
	else:                                              # no Sudanese faces yet, and he should not borrow a European one
		var blank := ColorRect.new()
		blank.color = Color(1, 1, 1, 0.06)
		blank.custom_minimum_size = Vector2(92, 92)
		row.add_child(blank)
		var soon: Label = camp._text(blank, "portrait\nto come", 14, camp.DIM)
		soon.set_anchors_preset(Control.PRESET_FULL_RECT)
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		soon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var col: VBoxContainer = camp._column(row, 296)
	col.add_theme_constant_override("separation", 3)
	var head: HBoxContainer = camp._row(col)
	camp._text(head, who["name"], 19, camp.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	camp._text(head, _trade(c, who), 15, camp.GOLD)
	var about: Label = camp._text(col, c.text["people"]["local" if who["local"] else who["trade"]], 14, camp.DIM)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD
	about.custom_minimum_size = Vector2(296, 40)
	if not who["stats"].is_empty():
		var best: Array = who["stats"].keys()
		best.sort_custom(func(a, b): return who["stats"][a] > who["stats"][b])
		var l: Label = camp._text(col, "Best: " + ", ".join(best.slice(0, 2).map(func(k): return "%s %d" % [c.data.stat(k)["name"].to_lower(), who["stats"][k]])), 13, camp.INK)
		l.clip_text = true
		l.custom_minimum_size.x = 296
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.tooltip_text = "\n".join(who["stats"].keys().map(func(k): return "%s %d" % [c.data.stat(k)["name"], who["stats"][k]]))
	var b: Button = camp._button(col, "Hire, %s and %s %s" % [camp._pounds(who["price"]), camp._pounds(c.wage_of(who["trade"])), "every %d days" % int(c.work["pay_day"]) if c is WorldCampaign else "a battle"], camp._hire.bind(i), 296)
	b.custom_minimum_size.y = 32
	b.add_theme_font_size_override("font_size", 15)
	b.disabled = c.hire_problem(i) != ""


static func _trade(c: Contracts, who: Dictionary) -> String:
	for sp in c.data.growth["specialties"]:
		if sp["key"] == who["job"]:
			return sp["name"]
	return {"fighter": "Fighter"}.get(who["trade"], who["trade"].capitalize())


## Those who stay in camp.
static func staff(camp: Control, parent: Control) -> void:
	var c: Contracts = camp.campaign
	for job in c.s["staff"]:
		camp._text(parent, "%s, %s" % [c.s["staff"][job], job], 15, camp.STATE_COLOURS["fit"])

## The camp's weapons page: what the company's guns can be fitted with, by gun.
## Presentation only; the upgrades are in data/upgrades.json, the rules in
## sim/campaign.gd. Drawn into the camp's right-hand column.
class_name Armoury
extends RefCounted

const CARD_W := 428.0


static func fill(camp: Control, parent: VBoxContainer) -> void:
	var data: GameData = camp.data
	var top: HBoxContainer = camp._row(parent, 16)
	var title: VBoxContainer = camp._column(top, 0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_constant_override("separation", 2)
	camp._text(title, "Weapon upgrades", 26, camp.INK)
	camp._text(title, "Paid from the chest. Each one refits every gun of its kind, for the rest of the campaign.", 15, camp.DIM)
	camp._button(top, "Back [Esc]", camp._open_armoury.bind(false), 120).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for gun in data.guns:
		camp._text(parent, gun["name"], 18, camp.GOLD)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 8)
		parent.add_child(grid)
		for key in data.upgrades:
			if data.upgrades[key]["gun"] == gun["key"]:
				_card(camp, grid, key)


static func _card(camp: Control, parent: Control, key: String) -> void:
	var up: Dictionary = camp.data.upgrades[key]
	var why: String = camp.campaign.upgrade_problem(key)
	var fitted := why == "fitted"
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 0.82, 0.29, 0.14) if fitted else Color(1, 1, 1, 0.06)
	box.set_content_margin_all(8)
	box.set_corner_radius_all(4)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box)
	parent.add_child(panel)
	var card: VBoxContainer = camp._column(panel, CARD_W - 16)
	card.add_theme_constant_override("separation", 2)
	var head: HBoxContainer = camp._row(card)
	camp._text(head, up["name"], 17, camp.GOLD if fitted else camp.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if fitted:
		camp._text(head, "Fitted", 15, camp.GOLD).custom_minimum_size.y = 28
	else:
		if why not in ["", "not now"]:
			camp._text(head, why[0].to_upper() + why.substr(1), 13, camp.DIM)
		var b: Button = camp._button(head, "Buy, %s" % camp._pounds(camp.campaign.upgrade_cost(key)), camp._fit.bind(key), 96)
		b.custom_minimum_size.y = 28
		b.add_theme_font_size_override("font_size", 14)
		b.disabled = why != ""
	var text: Label = camp._text(card, up["text"], 14, camp.INK if fitted else camp.DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	text.custom_minimum_size = Vector2(CARD_W - 16, 40)

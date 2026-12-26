## The selected unit at a glance, in the top left of the battle screen: his portrait,
## health, action points, Nerve and weapon. Presentation only.
class_name UnitCard
extends PanelContainer

const INK := Color("efe6d2")
const DIM := Color("b9ad95")
const GOLD := Color("ffd24a")
const HURT := Color("e0664a")
const FIT := Color("8fae5c")
const FACE_PX := 116
const TEXT_W := 268

var _face: TextureRect
var _name: Label
var _states: Label
var _hp: ProgressBar
var _hp_text: Label
var _hp_fill := _flat(FIT)
var _pips: HBoxContainer
var _nerve: Label
var _weapon: Label
var _more: Label
var _squad: Label


func _init() -> void:
	var style := _flat(Color(0.1, 0.08, 0.06, 0.82), 4)
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 6)
	add_child(page)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	page.add_child(row)
	_face = TextureRect.new()
	_face.custom_minimum_size = Vector2(FACE_PX, FACE_PX)
	_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	row.add_child(_face)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(TEXT_W, 0)
	col.add_theme_constant_override("separation", 3)
	row.add_child(col)
	_name = _text(col, 19, INK)
	_states = _text(col, 14, GOLD)
	_hp = ProgressBar.new()
	_hp.show_percentage = false
	_hp.custom_minimum_size = Vector2(0, 18)
	_hp.add_theme_stylebox_override("background", _flat(Color(1, 1, 1, 0.14)))
	_hp.add_theme_stylebox_override("fill", _hp_fill)
	col.add_child(_hp)
	_hp_text = _text(_hp, 13, Color.WHITE)
	_hp_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var points := HBoxContainer.new()
	points.add_theme_constant_override("separation", 14)
	col.add_child(points)
	_pips = HBoxContainer.new()
	_pips.add_theme_constant_override("separation", 4)
	points.add_child(_pips)
	_nerve = _text(points, 14, INK)
	_weapon = _text(col, 14, INK)
	_more = _text(col, 13, DIM)
	_squad = _text(page, 13, DIM)
	_squad.custom_minimum_size = Vector2(FACE_PX + 12 + TEXT_W, 0)
	_squad.autowrap_mode = TextServer.AUTOWRAP_WORD


## head: the face the unit's first man wears. states: "in cover", "aiming" and so on.
func show_unit(sim: BattleSim, u: BattleSim.Unit, head: String, states: PackedStringArray, squad: String) -> void:
	_face.texture = portrait(sim.data.units[u.key], head)
	_name.text = u.name
	_states.text = ", ".join(states)
	_states.visible = _states.text != ""
	_hp.max_value = u.hp_max
	_hp.value = u.hp
	_hp_fill.bg_color = FIT if u.hp > u.hp_max / 2 else HURT
	_hp_text.text = "HP %d/%d" % [u.hp, u.hp_max]
	_show_pips(u.ap, sim.ap_per_turn)
	_nerve.text = "Nerve %d/%d" % [u.nerve, u.nerve_max]
	var arms: PackedStringArray = []
	var more: PackedStringArray = ["Move %d m" % int(u.move_m * float(sim.stance_rule(u.stance)["move_pct"]) / 100.0)]
	if u.free_move_ap > 0:
		more.append("%d AP free to move" % u.free_move_ap)
	if not u.weapons.is_empty():
		var e: Dictionary = u.weapon()
		arms.append("%s   %d/%d" % [e["w"]["name"], e["mag"], e["mag_max"]])
		more.append("%s %d AP" % ["Burst" if e["w"].has("rounds_per_burst") else ("Volley of %d" % u.shooters(u.wi) if u.shooters(u.wi) > 1 else "Shot"), sim.shot_ap(u)])
	if not u.melee.is_empty():
		arms.append(u.melee["name"])
		more.append("Strike %d AP" % int(u.melee.get("melee_ap", 1)))
	if u.dressings > 0 or sim.data.units[u.key].has("dressings"):
		more.append("Dressings %d/%d" % [u.dressings, int(sim.data.units[u.key]["dressings"])])
	if not u.weapons.is_empty() and u.weapon().has("left"):
		more.append("Shells %d" % (u.weapon()["left"] + u.weapon()["mag"]))
	if sim.data.units[u.key].has("sticks"):
		more.append("Dynamite %d   Grenades %d" % [u.sticks, u.grenades])
	_weapon.text = "  +  ".join(arms)
	_weapon.visible = _weapon.text != ""
	_more.text = "   ".join(more)
	_squad.text = squad
	_squad.visible = squad != ""
	reset_size()


## A unit's own portrait if it has one (the NCOs, Big Tam), or else that of the head.
static func portrait(def: Dictionary, head: String) -> Texture2D:
	for file in [def["key"], def.get("model", ""), head]:
		var path := "res://art/portraits/%s.png" % file
		if file != "" and ResourceLoader.exists(path):
			return load(path)
	return null


func _show_pips(ap: int, most: int) -> void:
	for p in _pips.get_children():
		_pips.remove_child(p)
		p.queue_free()
	_text(_pips, 14, INK).text = "AP"
	for i in maxi(ap, most):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(16, 10)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.add_theme_stylebox_override("panel", _flat(GOLD if i < ap else Color(1, 1, 1, 0.16)))
		_pips.add_child(pip)


static func _flat(c: Color, corner := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(corner)
	return s


func _text(parent: Control, size: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l

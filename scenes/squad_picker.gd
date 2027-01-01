## "Who comes with you?": pick NCOs, then the teams under each of them, before a
## points battle. Presentation only: BattleSim says what a line-up costs and
## whether it is allowed. The dimmed backdrop also keeps clicks off the map.
class_name SquadPicker
extends ColorRect

signal done(picks: Dictionary, squads: Dictionary)

const INK := Color("efe6d2")
const DIM := Color("b9ad95")
const GOLD := Color("ffd24a")
const BAD := Color("ff9a80")
const CARD_W := 368.0

var _sim: BattleSim
var _data: GameData
var _sound: BattleSound
var _enemy_points := 0
var _picks: Dictionary = {}       # unit id -> men, for everyone who comes
var _squads: Dictionary = {}      # team id -> NCO id
var _count: Label
var _why: Label
var _officers: VBoxContainer
var _cards: HBoxContainer
var _ok: Button


func setup(sim: BattleSim, sound: BattleSound, enemy_points: int) -> void:
	_sim = sim
	_data = sim.data
	_sound = sound
	_enemy_points = enemy_points
	color = Color(0, 0, 0, 0.55)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color(0.1, 0.08, 0.06, 0.97), 14))
	centre.add_child(panel)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	panel.add_child(page)
	var top := _row(page)
	var title := _text(top, "Who comes with you?", 26, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count = _text(top, "", 20, INK)
	_text(page, "Pick an NCO, then the teams under him. A team near its own NCO (about %d m; more or less with his Leadership) is harder to suppress and regains Nerve." % int(_data.rule("squad_range_m")), 15, DIM)
	_officers = VBoxContainer.new()
	page.add_child(_officers)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 10)
	page.add_child(_cards)
	var foot := _row(page)
	_why = _text(foot, "", 16, BAD)
	_why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ok = _button(foot, "Go to deployment [Enter]", confirm, 300)
	_ok.custom_minimum_size.y = 48
	_ok.add_theme_color_override("font_color", GOLD)


## Shows the line-up as it stands in the sim.
func open() -> void:
	_picks.clear()
	_squads.clear()
	for id in _sim.roster:
		var u: BattleSim.Unit = _sim.units[id]
		if u.active():
			_picks[id] = u.members
			if u.squad >= 0:
				_squads[id] = u.squad
	_refresh()
	visible = true


func confirm() -> void:
	_sound.flat("ui_click")
	if _sim.lineup_problem(_picks, _squads) != "":
		return
	visible = false
	done.emit(_picks.duplicate(), _squads.duplicate())


# --- choices ------------------------------------------------------------------------------

func _toggle(id: int) -> void:
	_sound.flat("ui_click")
	if _picks.has(id):
		_picks.erase(id)
		for team in _teams_of(id):
			_drop(team)
	else:
		_picks[id] = _sim.min_men(_sim.units[id])
	_refresh()


func _change_men(id: int, by: int) -> void:
	_sound.flat("ui_click")
	_picks[id] = clampi(_picks[id] + by, _sim.min_men(_sim.units[id]), _sim.max_men(_sim.units[id]))
	_refresh()


func _add_team(nco: int, key: String) -> void:
	_sound.flat("ui_click")
	var id := _spare(key)
	if id < 0 or _teams_of(nco).size() >= _max_teams():
		return
	if not _picks.has(nco):
		_picks[nco] = 1
	_picks[id] = _starting_men(id)
	_squads[id] = nco
	_refresh()


## A team joins with its standard number of men, or as many of them as there are
## points and fit men for.
func _starting_men(id: int) -> int:
	var u: BattleSim.Unit = _sim.units[id]
	var n := _sim.standard_men(u)
	while n > _sim.min_men(u) and not _affordable(id, n):
		n -= 1
	return n


func _affordable(id: int, men: int) -> bool:
	var picks := _picks.merged({id: men}, true)
	return (_sim.budget <= 0 or _sim.lineup_cost(picks) <= _sim.budget) and _sim.men_left(picks).values().all(func(left): return left >= 0)


func _remove_team(id: int) -> void:
	_sound.flat("ui_click")
	_drop(id)
	_refresh()


func _drop(id: int) -> void:
	_picks.erase(id)
	_squads.erase(id)


func _teams_of(nco: int) -> Array:
	return _squads.keys().filter(func(t): return _squads[t] == nco)


func _max_teams() -> int:
	return int(_data.rule("squad_max_teams"))


## A team of this kind nobody has picked yet, or -1.
func _spare(key: String) -> int:
	for id in _sim.roster:
		if _sim.units[id].key == key and not _picks.has(id):
			return id
	return -1


# --- drawing ------------------------------------------------------------------------------

func _refresh() -> void:
	for box in [_officers, _cards]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var kinds: Array = []             # the teams on this battle's roster, in order
	for id in _sim.roster:
		var u: BattleSim.Unit = _sim.units[id]
		if u.nco:
			continue
		if u.kind == "team":
			if not kinds.has(u.key):
				kinds.append(u.key)
		else:
			_officer_row(u)
	for id in _sim.roster:
		if _sim.units[id].nco:
			_card(_sim.units[id], kinds)
	var men := 0
	for id in _picks:
		men += _picks[id]
	var problem := _sim.lineup_problem(_picks, _squads)
	var spare := _sim.men_left(_picks)
	_count.text = "%d of %d points, %d men%s   |   Enemy: %d points" % [_sim.lineup_cost(_picks), _sim.budget, men,
		"   |   Still in camp: %d men, %d scouts" % [spare["man"], spare["scout"]] if not spare.is_empty() else "", _enemy_points]
	_count.add_theme_color_override("font_color", BAD if problem == "over budget" else INK)
	_why.text = problem.left(1).to_upper() + problem.substr(1)
	_ok.disabled = problem != ""


func _officer_row(u: BattleSim.Unit) -> void:
	var on := _picks.has(u.id)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.08 if on else 0.03), 8))
	_officers.add_child(panel)
	var row := _row(panel)
	_text(row, u.name, 20, INK if on else DIM).custom_minimum_size.x = 110
	var what := _text(row, "%s   %s" % [_data.units[u.key].get("about", "Commands every squad."), _skills(u)], 14, DIM)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on:
		_armour(row, u, 130)
		_men(row, u)
	_text(row, "%d points" % _sim.unit_cost(u, _picks.get(u.id, _sim.min_men(u))), 16, INK if on else DIM)
	_bring(row, u, 130)


func _card(u: BattleSim.Unit, kinds: Array) -> void:
	var def: Dictionary = _data.units[u.key]
	var on := _picks.has(u.id)
	var colour := Color(def["color"])
	var style := _box(Color(1, 1, 1, 0.08 if on else 0.03), 10)
	style.border_width_top = 4
	style.border_color = colour if on else colour.darkened(0.55)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(CARD_W, 0)
	panel.add_theme_stylebox_override("panel", style)
	_cards.add_child(panel)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 7)
	panel.add_child(card)

	var head := _row(card)
	var face := TextureRect.new()
	face.texture = load("res://art/portraits/%s.png" % u.key)
	face.custom_minimum_size = Vector2(112, 112)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.modulate = Color.WHITE if on else Color(0.6, 0.6, 0.6)
	head.add_child(face)
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 2)
	head.add_child(who)
	_text(who, u.name, 21, INK if on else DIM)
	_text(who, def["specialty"], 16, colour)
	_text(who, "%d points" % _sim.unit_cost(u, 1), 16, INK if on else DIM)
	_bring(who, u, 150)
	if on:
		_armour(who, u, 150)
	_para(card, def["about"], DIM, 44)
	_para(card, def["leads"]["text"], INK, 44)
	_para(card, _skills(u), DIM, 44)
	_para(card, _ratings(u), INK, 44)
	card.add_child(HSeparator.new())

	var teams := _teams_of(u.id)
	for i in _max_teams():
		var row := _row(card)
		row.custom_minimum_size.y = 34
		row.add_theme_constant_override("separation", 5)
		if i >= teams.size():
			_text(row, "-", 15, Color(DIM, 0.5))
			continue
		var team: BattleSim.Unit = _sim.units[teams[i]]
		var own: bool = def["leads"]["units"].has(team.key)
		var name := _text(row, _data.units[team.key]["name"], 15, colour if own else INK)
		name.custom_minimum_size.x = 84
		_men(row, team)
		_armour(row, team, 50)
		var cost := _text(row, str(_sim.unit_cost(team, _picks[team.id])), 15, INK)
		cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_button(row, "x", _remove_team.bind(team.id), 28)

	var grid := GridContainer.new()
	grid.columns = 2
	card.add_child(grid)
	for key in kinds:
		var spare := _spare(key)
		var own: bool = def["leads"]["units"].has(key)
		var b := _button(grid, "+ %s  %d" % [_data.units[key]["name"], _price(key)], _add_team.bind(u.id, key), 172)
		b.tooltip_text = _kit(key)
		b.disabled = spare < 0 or teams.size() >= _max_teams() or _sim.cannot_come.has(u.id)
		if own:
			b.add_theme_color_override("font_color", colour)


func _bring(parent: Control, u: BattleSim.Unit, width: float) -> void:
	var out: String = _sim.cannot_come.get(u.id, "")
	var b := _button(parent, out.capitalize() if out != "" else ("Leave behind" if _picks.has(u.id) else "Bring him"), _toggle.bind(u.id), width)
	b.disabled = out != ""


## What he is seen in; each press gives him the next. A narrow button leaves out "Armour".
func _armour(parent: Control, u: BattleSim.Unit, width: float) -> void:
	if not ArmourLook.fits(_sim, u):
		return
	var look := ArmourLook.of(_sim, u)
	var narrow := width < 100
	var b := _button(parent, ("Med" if look == "medium" else ArmourLook.NAMES[look]) if narrow else "Armour: %s" % ArmourLook.NAMES[look], _change_armour.bind(u), width)
	b.tooltip_text = "Armour: %s. Looks only, for now: it does not change how well they are protected.\nPress for the next." % ArmourLook.ABOUT[look]
	if narrow:
		b.add_theme_font_size_override("font_size", 13)


func _change_armour(u: BattleSim.Unit) -> void:
	_sound.flat("ui_click")
	ArmourLook.next(_sim, u)
	_refresh()


## - n men +, for a unit that can grow.
func _men(row: Control, u: BattleSim.Unit) -> void:
	var n: int = _picks[u.id]
	var fixed := _sim.max_men(u) == _sim.min_men(u)
	for by in ([0] if fixed and u.kind == "team" else [-1, 0, 1]):       # a long name needs the room
		if by == 0:
			var l := _text(row, "%d %s" % [n, "man" if n == 1 else "men"], 15, INK)
			l.custom_minimum_size.x = 52
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			continue
		var b := _button(row, "-" if by < 0 else "+", _change_men.bind(u.id, by), 28)
		b.disabled = n <= _sim.min_men(u) if by < 0 else n >= _sim.max_men(u)
		if fixed:
			b.modulate.a = 0.0          # keeps the columns lined up
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE


## His weapon and what he can do besides overwatch.
func _skills(u: BattleSim.Unit) -> String:
	var blade: String = u.melee["name"] + ", " if not u.melee.is_empty() else ""
	return blade + "%s. %s" % [", ".join(u.weapons.map(func(e): return e["w"]["name"])) if u.members == 1 else u.weapons[0]["w"]["name"], _ability_names(u.abilities)]


## What an NCO is best at; growth.json says what each stat does.
func _ratings(u: BattleSim.Unit) -> String:
	var best := u.stats.keys()
	best.sort_custom(func(a, b): return u.stats[a] > u.stats[b])
	return "Best at: " + ", ".join(best.slice(0, 3).map(func(k): return "%s %d" % [_data.stat(k)["name"].to_lower(), u.stats[k]]))


func _ability_names(abilities: Array) -> String:
	var out: PackedStringArray = []
	for a in abilities:
		if a != "overwatch":
			out.append(_data.abilities[a]["name"])
	return ", ".join(out)


## What a team costs with its standard number of men.
func _price(key: String) -> int:
	var id: int = _sim.roster.filter(func(i): return _sim.units[i].key == key)[0]
	return _sim.unit_cost(_sim.units[id], _sim.standard_men(_sim.units[id]))


func _kit(key: String) -> String:
	var guns: PackedStringArray = []
	for m in _data.units[key]["members"]:
		for key_held in ["weapon", "sidearm"]:
			var gun: String = _sim.gear(m[key_held])["name"] if m.has(key_held) else ""
			if gun != "" and not guns.has(gun):
				guns.append(gun)
	var extra: Dictionary = _data.units[key].get("extra_man", {})
	return "%d men: %s\n%s%s" % [int(_data.units[key].get("standard_men", _data.units[key]["members"].size())), ", ".join(guns), _ability_names(_data.units[key]["abilities"]),
		"\n%d to %d men, %d points for each beyond %d" % [_data.units[key]["members"].size(), extra["max_men"], extra["cost"], _data.units[key]["members"].size()] if not extra.is_empty() else ""]


func _box(colour: Color, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colour
	s.set_content_margin_all(margin)
	s.set_corner_radius_all(4)
	return s


func _row(parent: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	parent.add_child(r)
	return r


func _text(parent: Control, text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	parent.add_child(l)
	return l


func _para(parent: Control, text: String, colour: Color, height: float) -> void:
	var l := _text(parent, text, 14, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(CARD_W - 20, height)


func _button(parent: Control, text: String, action: Callable, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 32)
	b.add_theme_font_size_override("font_size", 15)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b

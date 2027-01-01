## The campaign map: the company as a small figure on real ground, marched a day at a time.
## Contracts are flags where the work is: sign, march there, fight, and come back here.
## Presentation only; the rules are in sim/journey.gd (travel) and sim/world_campaign.gd
## (contracts, days, caravans).
extends Node3D

const INK := Color("efe6d2")
const DIM := Color("b9ad95")
const GOLD := Color("ffd24a")
const BAD := Color("ff9a80")
const PANEL := Color(0.114, 0.094, 0.07, 0.9)
const JOBS_W := 340.0
const FAR := 70.0                 # miles from the camera
const OPTIONS := "user://options.cfg"
const WALK_S := 1.6                # seconds a day's march takes on screen

var data: GameData
var campaign: WorldCampaign
var journey: Journey               # the campaign's
var ground: WorldGround
var camera: OrbitCamera
var piece: Node3D
var sea: MapSea
var _marks: Node3D                 # route, camps and tonight's reach: redrawn after every order
var _places := {}                  # key -> {node, label}
var _top: HBoxContainer
var _side: VBoxContainer
var _jobs: VBoxContainer
var _open := ""                    # the employer whose offer is unfolded, "" = none
var _flags: Node3D
var _caravans: Array[Node3D] = []
var _tip: Label
var _end: Button
var _busy := false
var _sure := false
var _hover := Vector2i(-1, -1)


func _ready() -> void:
	data = GameData.load_all()
	campaign = BattleChoice.campaign as WorldCampaign
	if campaign == null:
		campaign = WorldCampaign.load_world(data)
	if campaign == null:
		campaign = WorldCampaign.start_world(data, randi_range(1, 99999))
	campaign.data = data                   # a battle changes its own copy
	BattleChoice.campaign = campaign
	journey = campaign.journey
	ground = WorldGround.new()
	ground.build(journey.def["map"], journey.cell_miles())
	add_child(ground)
	_light()
	_marks = Node3D.new()
	add_child(_marks)
	_flags = Node3D.new()
	add_child(_flags)
	piece = MapPieces.company()
	add_child(piece)
	for i in campaign.s["caravans"].size():
		var c := MapPieces.caravan()
		_caravans.append(c)
		add_child(c)
	_set_places()
	camera = OrbitCamera.new()
	camera.bounds = AABB(Vector3.ZERO, Vector3(ground.size.x, 10, ground.size.y))
	camera.fov = 45
	camera.min_distance = 9
	camera.max_distance = 120
	camera.distance = 38
	camera.pitch_deg = 50
	camera.pan_speed = 45
	camera.target = ground.on(_spot(journey.at()))
	add_child(camera)
	_grow()
	_build_ui()
	_refresh()


## The sea, the boats on it and what grows on the land.
func _grow() -> void:
	var cover: Texture2D = load("res://art/map/%s_cover.png" % journey.def["map"])
	sea = MapSea.new()
	add_child(sea)
	sea.build(journey.def["map"], cover, ground, camera)
	sea.set_mirror(_mirror_wanted())
	var growth := MapGrowth.new()
	add_child(growth)
	var spots: Array[Vector2] = []
	for key in journey.def["places"]:
		spots.append(_spot(journey.place_at(key)))
	growth.build(cover.get_image(), ground, spots)
	var turn := 35.0
	for key in journey.def["places"]:
		if journey.def["places"][key]["looks"] in ["port", "landing"]:
			var c := _open_water(journey.place_at(key))
			if c.x < 0:
				continue
			var boat := MapPieces.boat()
			boat.position = Vector3(_spot(c).x, MapSea.LEVEL, _spot(c).y)
			boat.rotation_degrees.y = turn
			add_child(boat)
			turn += 70.0


## The nearest square with nothing but sea round it.
func _open_water(from: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	for dy in range(-16, 17):
		for dx in range(-16, 17):
			var c := from + Vector2i(dx, dy)
			if best.x >= 0 and c.distance_squared_to(from) >= best.distance_squared_to(from):
				continue
			var clear := true
			for n in 25:
				clear = clear and journey.letter(c + Vector2i(n % 5 - 2, n / 5 - 2)) == "s"
			if clear:
				best = c
	return best


func _mirror_wanted() -> bool:
	var f := ConfigFile.new()
	f.load(OPTIONS)
	return f.get_value("campaign_map", "reflections", true)


func _switch_mirror() -> void:
	var on := not _mirror_wanted()
	var f := ConfigFile.new()
	f.load(OPTIONS)
	f.set_value("campaign_map", "reflections", on)
	f.save(OPTIONS)
	sea.set_mirror(on)
	(find_child("Mirror", true, false) as Button).text = "Reflections: %s" % ("on" if on else "off")


func _light() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2b2118")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfd3de")
	e.ambient_light_energy = 0.22
	e.ssao_enabled = true
	e.ssao_radius = 1.2
	e.ssao_intensity = 3.0
	e.ssao_light_affect = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44, -58, 0)
	sun.light_color = Color("ffeed8")
	sun.light_energy = 0.32
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 130.0
	add_child(sun)


## Where the company's figure stands: beside a place rather than on top of it.
func _stand() -> Vector2:
	var here := journey.here()
	return _spot(journey.at()) if here == "" else _spot(journey.place_at(here)) + Vector2(-3.6, 1.9)


## Up on the highest ground under its base, so no hillside pokes through it.
func _set_piece(p: Vector2) -> void:
	var top := ground.height(p.x, p.y)
	for i in 8:
		var edge := p + Vector2.from_angle(i * TAU / 8) * 1.2
		top = maxf(top, ground.height(edge.x, edge.y))
	piece.position = Vector3(p.x, top, p.y)


## The middle of a square, in miles.
func _spot(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * journey.cell_miles()


## Beside the road, so that the company's own figure does not stand in it.
func _caravan_spot(i: int) -> Vector2:
	var c := _spot(campaign.caravan_at(i))
	var ahead := _caravan_heading(i)
	return c + Vector2(-ahead.y, ahead.x) * (2.6 if c.distance_to(Vector2(piece.position.x, piece.position.z)) < 2.8 else 0.9)


## The way it is going, over the next few squares.
func _caravan_heading(i: int) -> Vector2:
	var way := journey.path_between(campaign.caravan_at(i), journey.place_at(campaign.s["caravans"][i]["to"]))
	return Vector2.RIGHT if way.is_empty() else Vector2(way[mini(5, way.size() - 1)] - campaign.caravan_at(i)).normalized()


func _set_caravans() -> void:
	for i in _caravans.size():
		_lay_caravan(i, _caravan_spot(i), _caravan_heading(i))


func _lay_caravan(i: int, p: Vector2, ahead: Vector2) -> void:
	_caravans[i].position = ground.on(p)
	_caravans[i].rotation.y = atan2(ahead.x, ahead.y)
	for camel: Node3D in _caravans[i].get_children():       # each on the ground under it
		var at := Vector2(camel.position.x, camel.position.z).rotated(-_caravans[i].rotation.y) + p
		camel.position.y = ground.height(at.x, at.y) - _caravans[i].position.y


## A flag for every offer, and a ringed one for the contract that is signed.
func _set_flags() -> void:
	for f in _flags.get_children():
		_flags.remove_child(f)
		f.queue_free()
	for o in campaign.s["offers"] + [campaign.s["contract"]]:
		if o.is_empty():
			continue
		var f := MapPieces.flag(ContractBoard.SIDE_COLOURS[o["employer"]], o.has("terms"))
		f.position = ground.on(_spot(journey.place_at(o["at"])) + Vector2(2.1, -1.3))
		_flags.add_child(f)


func _set_places() -> void:
	for key in journey.def["places"]:
		if _places.has(key):
			_places[key]["node"].queue_free()
		var node := MapPieces.place(journey.def["places"][key]["looks"], journey.well_known(key))
		node.position = ground.on(_spot(journey.place_at(key)))
		node.scale = Vector3.ONE * 1.4
		add_child(node)
		for h in node.get_children():
			if h.is_in_group("map_house"):
				var p := node.to_global(h.position)
				h.position.y = (ground.height(p.x, p.z) - node.position.y) / node.scale.y - 0.02
		var big: bool = journey.def["places"][key].get("market", false)
		var label := Label3D.new()
		label.text = journey.name_of(key)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true
		label.no_depth_test = true
		label.pixel_size = 0.0008
		label.font_size = 32 if big else 23
		label.outline_size = 10
		label.modulate = Color("fbf0d4")
		label.outline_modulate = Color("2b1f12")
		label.position = Vector3(0, 2.0 if big else 1.0, 0)
		label.offset = Vector2(0, 14)
		label.layers = MapSea.LAYER
		label.render_priority = 11                # over the sea
		label.outline_render_priority = 10
		node.add_child(label)
		_places[key] = {"node": node, "label": label}


## From high up only the towns keep their names, or they would run into each other.
func _process(_delta: float) -> void:
	for key in _places:
		_places[key]["label"].visible = camera.distance < FAR or journey.def["places"][key]["looks"] != "well"


# --- orders ------------------------------------------------------------------------------------

func _go_to(c: Vector2i) -> void:
	if _busy:
		return
	var key := journey.place_near(c)
	if key != "":
		c = journey.place_at(key)
		for o in campaign.s["offers"]:
			if o["at"] == key:
				_open = o["employer"]
	if c == journey.at():
		journey.clear_goal()
	elif not journey.set_goal(c):
		_tip.text = "The company can't walk there."
		return
	_refresh()


func _end_day() -> void:
	if _busy or campaign.over():
		return
	_busy = true
	_end.disabled = true
	var known: int = journey.s["tested"].size()
	var from: Array = range(_caravans.size()).map(func(i): return Vector2(_caravans[i].position.x, _caravans[i].position.z))
	var walked := campaign.end_day()
	for i in _caravans.size():
		var to := _spot(campaign.caravan_at(i))
		if from[i].distance_to(to) > 3.0:
			var ahead: Vector2 = (to - from[i]).normalized()
			create_tween().tween_method(func(t: float): _lay_caravan(i, from[i].lerp(to, t), ahead), 0.0, 1.0, WALK_S * 0.95)
	if not walked.is_empty():
		await _march(walked)
	else:
		await get_tree().create_timer(WALK_S * 0.5).timeout
	if journey.s["tested"].size() != known:
		_set_places()
	_busy = false
	_refresh()


func _march(walked: Array[Vector2i]) -> void:
	var line := PackedVector2Array([Vector2(piece.position.x, piece.position.z)])
	for c in walked:
		line.append(_spot(c))
	line[-1] = _stand()
	line = _smooth(line)
	for man in get_tree().get_nodes_in_group("company_men"):
		man.set_moving(UnitFigure.WALK_SPEED)
	camera.allow_glide()
	camera.glide_to(ground.on(line[-1]), WALK_S)
	var step := func(t: float) -> void:
		var i := mini(int(t), line.size() - 2)
		_set_piece(line[i].lerp(line[i + 1], t - i))
		var d := line[i + 1] - line[i]
		if d != Vector2.ZERO:
			piece.rotation.y = lerp_angle(piece.rotation.y, atan2(d.x, d.y), 0.15)
	var tw := create_tween()
	tw.tween_method(step, 0.0, float(line.size() - 1), WALK_S)
	await tw.finished
	for man in get_tree().get_nodes_in_group("company_men"):
		man.set_moving(0.0)


## Takes the corners off a path of squares.
func _smooth(line: PackedVector2Array) -> PackedVector2Array:
	for pass_n in 3:
		var out := line.duplicate()
		for i in range(1, line.size() - 1):
			out[i] = line[i - 1] * 0.25 + line[i] * 0.5 + line[i + 1] * 0.25
		line = out
	return line


func _buy(days: int) -> void:
	journey.buy(days)
	_refresh()


func _start_again() -> void:
	if _busy:
		return
	if _sure:
		campaign = WorldCampaign.start_world(data, randi_range(1, 99999))
		BattleChoice.campaign = campaign
		journey = campaign.journey
		_open = ""
		_set_places()
		camera.allow_glide()
		camera.glide_to(ground.on(_spot(journey.at())))
	_sure = not _sure
	_refresh()


func _sign(i: int, terms: String) -> void:
	if _busy or not campaign.accept(i, terms):
		return
	_open = ""
	if campaign.at_work():
		_refresh()
	else:
		_go_to(journey.place_at(campaign.s["contract"]["at"]))


func _unfold(side: String) -> void:
	if _busy:
		return
	_open = "" if _open == side else side
	for o in campaign.s["offers"]:
		if o["employer"] == _open:
			camera.allow_glide()
			camera.glide_to(ground.on(_spot(journey.place_at(o["at"]))))
	_refresh()


func _back_out() -> void:
	if not _busy:
		campaign.back_out()
		_refresh()


func _fight() -> void:
	if not _busy and campaign.can_march():
		get_tree().change_scene_to_file(BattleChoice.battle_scene())


func _auto() -> void:
	if not _busy and campaign.can_march():
		add_child(AutoBattleScreen.new())


func _company() -> void:
	if not _busy:
		get_tree().change_scene_to_file("res://scenes/camp.tscn")


func _dig() -> void:
	campaign.dig_well()
	_refresh()


func _trade(days: int) -> void:
	campaign.trade(days)
	_refresh()


func _ask() -> void:
	campaign.ask_news()
	_set_places()
	_refresh()


func _leave() -> void:
	get_tree().change_scene_to_file("res://scenes/muster.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var c := _square(event.position)
		if c.x >= 0:
			_go_to(c)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_end_day()
			KEY_ESCAPE:
				_leave()


func _square(at: Vector2) -> Vector2i:
	var p = ground.hit(camera.project_ray_origin(at), camera.project_ray_normal(at))
	return Vector2i(-1, -1) if p == null else Vector2i(Vector2(p.x, p.z) / journey.cell_miles())


func _point_at(at: Vector2) -> void:
	var c := _square(at)
	if c == _hover or _busy:
		return
	_hover = c
	if c.x < 0:
		_tip.text = ""
		return
	for i in _caravans.size():
		if _spot(c).distance_to(Vector2(_caravans[i].position.x, _caravans[i].position.z)) < 1.8:
			var cv: Dictionary = campaign.s["caravans"][i]
			_tip.text = "A caravan, %s to %s. Go near it to trade." % [journey.name_of(cv["from"]), journey.name_of(cv["to"])]
			return
	var key := journey.place_near(c)
	_tip.text = "%s. %s" % [journey.name_of(key), _well_text(key)] if key != "" else GROUND_TEXT[journey.letter(c)]


const GROUND_TEXT := {"r": "Caravan road, the quickest way", "t": "Track, a little slower than the road", ".": "Open country, slower than a track", "h": "Broken hills, slow going", "m": "Mountains, very slow going", "s": "Sea"}


func _well_text(key: String) -> String:
	return {"good": "Good water", "sweet": "Good water", "doubtful": "Nobody is sure of the well", "poor": "A poor well: %d days of water" % int(journey.def["doubtful"]["poor_days"]), "dry": "The well is dry", "none": "No water"}[journey.well_known(key)]


# --- the screen -----------------------------------------------------------------------------------

func _refresh() -> void:
	_set_piece(_stand())
	_set_caravans()
	_set_flags()
	_draw_marks()
	for c in _top.get_children() + _side.get_children() + _jobs.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var s := journey.s
	_fact("Day", str(s["day"]))
	_fact("Water", _days(s["water"]), s["water"] <= 1)
	_fact("Supplies", _days(s["supplies"]), s["supplies"] <= 2)
	_fact("Fit", "%d of %d" % [campaign.fit_count(), campaign.headcount()])
	_fact("Cash", _pounds(campaign.s["money"]), campaign.s["money"] < campaign.wages())
	_fact("Wages", "£%d on day %d" % [campaign.wages(), campaign.pay_day()])
	if journey.condition() != "fit":
		_fact("March", "%d miles" % roundi(journey.march()), true)
	_fill_side()
	_fill_jobs()
	_end.disabled = campaign.over()
	_end.text = "End day: rest [Enter]" if journey.route().is_empty() else "End day: march [Enter]"


static func _pounds(n: int) -> String:
	return "%s£%d" % ["-" if n < 0 else "", absi(n)]


## The right-hand panel: the last battle, the contract that is signed, and what is on offer.
func _fill_jobs() -> void:
	var c := campaign
	if c.over():
		_say(c.ending(), 18, INK, _jobs)
		return
	if c.s["last_day"] == c.day() and not c.s["last"].is_empty():
		_report(c.s["last"])
	for n in c.s["news"]:
		_say("%s %+d: %s" % [c.text["sides"][n["side"]], n["by"], n["why"]], 15, Color("a9c98a") if n["by"] > 0 else BAD, _jobs)
	var signed: Dictionary = c.s["contract"]
	if not signed.is_empty():
		_say("Signed: %s" % c.offer_name(signed), 21, GOLD, _jobs)
		_say("%s, at %s. Be there by day %d." % [c.text["sides"][signed["employer"]], journey.name_of(signed["at"]), signed["until"]], 16, INK, _jobs)
		_say(c.text["offers"][signed["key"]]["text"], 15, DIM, _jobs)
		_say("%s Pays %s, or %s if you lose." % [c.sides_text(), _pounds(signed["pay_won"]), _pounds(signed["pay_lost"])], 15, DIM, _jobs)
		if c.at_work():
			var b := _button(_jobs, "To battle", _fight, JOBS_W)
			b.custom_minimum_size.y = 54
			b.add_theme_font_size_override("font_size", 22)
			b.add_theme_color_override("font_color", GOLD)
			b.disabled = not c.can_march()
			_button(_jobs, "Auto battle: leave it to your men", _auto, JOBS_W).disabled = b.disabled
			if b.disabled:
				_say("Nobody is fit to lead a squad.", 15, BAD, _jobs)
		elif journey.goal() != journey.place_at(signed["at"]):
			_button(_jobs, "March to %s" % journey.name_of(signed["at"]), _go_to.bind(journey.place_at(signed["at"])), JOBS_W)
		_button(_jobs, "Give it back%s" % (" (%d favor)" % int(c.def["back_out_favor"]) if c.s["favor"].has(signed["employer"]) else ""), _back_out, JOBS_W)
		_jobs.add_child(HSeparator.new())
	_say("Work on offer" if signed.is_empty() else "Other work on offer", 20, INK, _jobs)
	if c.s["offers"].is_empty():
		_say("Nothing today. Something new turns up every few days.", 15, DIM, _jobs)
	for i in c.s["offers"].size():
		_offer(i)


func _offer(i: int) -> void:
	var c := campaign
	var o: Dictionary = c.s["offers"][i]
	var days := journey.days_to(o["at"])
	var b := _button(_jobs, "%s\n%s, %s. Open until day %d" % [c.offer_name(o), journey.name_of(o["at"]), "here" if days == 0 else "about " + _days(days), o["until"]], _unfold.bind(o["employer"]), JOBS_W)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", ContractBoard.SIDE_COLOURS[o["employer"]])
	if _open != o["employer"]:
		return
	_say("For: %s. %s" % [c.text["sides"][o["employer"]], c.text["offers"][o["key"]]["text"]], 15, INK, _jobs)
	_say(c.sides_for(o), 15, DIM, _jobs)
	if not c.s["contract"].is_empty():
		_say("One contract at a time.", 15, DIM, _jobs)
		return
	for terms in c.terms_for(o):
		var d := c.deal(o, terms)
		_button(_jobs, "%s: %s" % [c.text["terms"][terms], _pounds(d["pay_won"])], _sign.bind(i, terms), JOBS_W)
		_say("%s if you lose. %s" % [_pounds(d["pay_lost"]), ContractBoard._favor_text(c, d["favor"])], 13, DIM, _jobs)


func _report(r: Dictionary) -> void:
	_say("%s: %s" % [r["name"], ("won" if r["won"] else "lost") + (", auto battle" if r.get("auto", false) else "")], 21, GOLD if r["won"] else BAD, _jobs)
	_say("Pay %s." % _pounds(r["pay"]), 16, INK, _jobs)
	for line in r["lines"]:
		_say("%s: %s" % [_pounds(line[1]), line[0]], 15, DIM, _jobs)
	for what in ["dead", "wounded"]:
		if not r[what].is_empty():
			_say("%s: %s" % [what.capitalize(), ", ".join(r[what])], 15, BAD, _jobs)
	if r["dead"].is_empty() and r["wounded"].is_empty():
		_say("Everyone came back unhurt.", 15, DIM, _jobs)


static func _days(n: int) -> String:
	return "1 day" if n == 1 else "%d days" % n


func _fill_side() -> void:
	var here := journey.here()
	_say(journey.name_of(here) if here != "" else "On the march" if not journey.route().is_empty() else "In open country", 24, GOLD)
	if here != "":
		_say(_well_text(here), 16, DIM)
	for line in journey.s["news"]:
		_say(line, 16, INK)
	if journey.condition() != "fit":
		_say({"worn": "The men are worn out and march slower. A day's rest with water and food helps.", "dying": "The men are close to collapse. They need water, food and rest now."}[journey.condition()], 16, BAD)
	if not journey.route().is_empty():
		var f := journey.forecast()
		var where := journey.place_near(journey.goal())
		_side.add_child(HSeparator.new())
		_say("To %s" % (journey.name_of(where) if where != "" else "the marked spot"), 20, INK)
		_say("%d miles, %s" % [roundi(journey.route_miles()), _days(f["days"])], 16, INK)
		if f["dry_day"] > 0:
			_say("The water you can count on runs out on day %d of the march." % f["dry_day"], 16, BAD)
		if f["hungry_day"] > 0:
			_say("The food runs out on day %d of the march." % f["hungry_day"], 16, BAD)
	else:
		_say("Click the map to choose where to go.", 16, DIM)
	if journey.s["water"] == 0:
		var key := journey.nearest_water()
		if key != "" and journey.goal() != journey.place_at(key):
			_button(_side, "Make for water at %s" % journey.name_of(key), _go_to.bind(journey.place_at(key)), 300)
	_meeting()
	if here != "" and not journey.well_known(here) in ["good", "sweet"]:
		var why := campaign.well_problem()
		if campaign.s["digging"].get("place", "") == here:
			_say("Your engineer is sinking a well here. It will be ready on day %d." % campaign.s["digging"]["day"], 16, DIM)
		else:
			_button(_side, "Sink a well, %s and %s" % [_pounds(int(campaign.def["well"]["cost"])), _days(int(campaign.work["dig_days"]))], _dig, 300).disabled = why != ""
			_say("Your engineer stays behind to dig." if why == "" else "%s%s." % [why[0].to_upper(), why.substr(1)], 14, DIM)
	if journey.market():
		_side.add_child(HSeparator.new())
		_say("Market: £%d for a day's food" % int(journey.def["supply_price"]), 16, DIM)
		var row := HBoxContainer.new()
		_side.add_child(row)
		_button(row, "Buy 1 day", _buy.bind(1), 146).disabled = journey.can_buy(1) == 0
		var most := journey.can_buy(99)
		_button(row, "Fill up, £%d" % (most * int(journey.def["supply_price"])), _buy.bind(99), 146).disabled = most == 0


func _meeting() -> void:
	var i := campaign.caravan_near()
	if i < 0 or campaign.over():
		return
	var cv: Dictionary = campaign.s["caravans"][i]
	_side.add_child(HSeparator.new())
	_say("A caravan, %s to %s" % [journey.name_of(cv["from"]), journey.name_of(cv["to"])], 18, INK)
	_say("Sells %s of food at %s each." % [_days(cv["food"]), _pounds(int(journey.def["caravans"]["price"]))], 15, DIM)
	var row := HBoxContainer.new()
	_side.add_child(row)
	var most := campaign.can_trade(99)
	_button(row, "Buy %s" % _days(most) if most > 0 else "Buy food", _trade.bind(99), 146).disabled = most == 0
	_button(row, "Ask for news", _ask, 146).disabled = cv["told"]


func _draw_marks() -> void:
	for c in _marks.get_children():
		_marks.remove_child(c)
		c.queue_free()
	var cm := journey.cell_miles()
	_marks.add_child(ground.patch(journey.reach().keys(), cm, Color(1.0, 0.95, 0.75, 0.2)))
	var route := journey.route()
	if route.is_empty():
		return
	var f := journey.forecast()
	var line := PackedVector2Array([_stand()])
	var tonight := 0
	for c in route:
		line.append(_spot(c))
		if c == f["camps"][0]:
			tonight = line.size() - 1
	line = _smooth(line)
	if tonight > 0:
		_marks.add_child(ground.ribbon(line.slice(0, tonight + 1), 0.34, GOLD, 0.13))
	if tonight < line.size() - 1:
		_marks.add_child(ground.ribbon(line.slice(tonight), 0.26, Color("f4ead0"), 0.12))
	for i in f["camps"].size():
		var dry: bool = f["dry_day"] > 0 and i + 1 >= f["dry_day"]
		var peg := Node3D.new()
		MapPieces._part(peg, MapPieces._disc(0.36, 0.12), Vector3.ZERO, Color("b5402f") if dry else (GOLD if i == 0 else Color("f4ead0")), true)
		peg.position = ground.on(_spot(f["camps"][i]), 0.16)
		_marks.add_child(peg)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var bar := _panel(root)
	bar.position = Vector2(16, 14)
	_top = HBoxContainer.new()
	_top.add_theme_constant_override("separation", 18)
	bar.add_child(_top)
	var menu := HBoxContainer.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(menu)
	_button(menu, "Reflections: %s" % ("on" if _mirror_wanted() else "off"), _switch_mirror, 160).name = "Mirror"
	_button(menu, "Start again", _press_again, 120).name = "Again"
	var level: Array[Button] = []
	level.append(SettingsMenu.add_button(self, menu, 190, func():
		SettingsMenu.take_up(data)
		SettingsMenu.label(level[0], data)
		_refresh()))
	_button(menu, "Your company", _company, 140).add_theme_color_override("font_color", GOLD)
	_button(menu, "Main screen", _leave, 130)
	var side := _panel(root)
	side.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	side.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_side = VBoxContainer.new()
	_side.custom_minimum_size.x = 300
	side.add_child(_side)
	var jobs := _panel(root)
	jobs.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	jobs.offset_top = 70
	jobs.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_jobs = VBoxContainer.new()
	_jobs.custom_minimum_size.x = JOBS_W
	jobs.add_child(_jobs)
	_end = _button(root, "", _end_day, 260)
	_end.custom_minimum_size.y = 58
	_end.add_theme_font_size_override("font_size", 21)
	_end.add_theme_color_override("font_color", GOLD)
	_end.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_end.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_end.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tip = Label.new()
	_tip.add_theme_font_size_override("font_size", 17)
	_tip.add_theme_color_override("font_color", INK)
	_tip.add_theme_color_override("font_outline_color", Color("1d1812"))
	_tip.add_theme_constant_override("outline_size", 6)
	_tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	_tip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(_tip)


## Asks once before it throws the journey away.
func _press_again() -> void:
	_start_again()
	(find_child("Again", true, false) as Button).text = "Really start?" if _sure else "Start again"


func _panel(parent: Control) -> PanelContainer:
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL
	box.set_content_margin_all(12)
	box.set_corner_radius_all(4)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box)
	parent.add_child(p)
	return p


func _fact(what: String, much: String, bad := false) -> void:
	var row := HBoxContainer.new()
	_top.add_child(row)
	for part in [[what, DIM], [much, BAD if bad else INK]]:
		var l := Label.new()
		l.text = part[0]
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", part[1])
		row.add_child(l)


func _say(text: String, size: int, colour: Color, parent: Control = null) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = 300.0 if parent == null else JOBS_W
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	(_side if parent == null else parent).add_child(l)


func _button(parent: Control, text: String, action: Callable, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 42)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

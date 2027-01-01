## Plays the sim's events back as something to watch: men run at a believable
## speed, a burst goes off round by round, each hit lands when its bullet does,
## and the camera follows. Presentation only; the outcome is already decided.
##
## Camera modes (C cycles, saved between games):
##   FULL    glides to the action, with close-ups for big moments
##   FOLLOW  glides, never cuts in close
##   MANUAL  never moves by itself
class_name BattleDirector
extends Node

enum { FULL, FOLLOW, MANUAL }
const MODE_NAMES := ["close-ups", "follow", "manual"]
const SETTINGS := "user://settings.cfg"

const HOUSE_RUN_MPS := 4.6
const ENEMY_RUN_MPS := 5.2
const RIDER_MPS := 12.0
const MAX_MOVE_S := 3.4            # long charges speed up rather than drag on
const BURST_GAP_S := 0.075
const VOLLEY_GAP_S := 0.16
const STRIKE_GAP_S := 0.30
const REACTION_GAP_S := 0.45      # between one overwatch shot and the next
const MAX_REACTION_S := 6.0
const MAX_VOLLEY_S := 2.6          # many shots or strikes in one step are squeezed into this
const FAST_FORWARD := 3.5
const LONG_SHOT_M := 13.0
const FREEZE_S := 0.07
const HEAVY_WEAPONS := ["spats_25a"]

var battle: Node3D                 # scenes/battle.gd
var sim: BattleSim
var cam: OrbitCamera
var fx: BattleFx
var sound: BattleSound
var mode := FULL

var _banner: Label
var _banner_tw: Tween
var _freeze_left := 0.0
var _shot_volley := false          # someone was hit since the last volley began
var _close_used_turn := -1


func setup(b: Node3D, ui: CanvasLayer) -> void:
	battle = b
	sim = b.sim
	cam = b.cam
	fx = b.fx
	sound = b.sound
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		mode = clampi(int(cfg.get_value("camera", "mode", FULL)), FULL, MANUAL)
	_banner = Label.new()
	_banner.anchor_left = 0.0
	_banner.anchor_right = 1.0
	_banner.anchor_top = 0.29
	_banner.anchor_bottom = 0.29
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 40)
	_banner.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.04, 0.9))
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	ui.add_child(_banner)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func cycle_mode() -> void:
	mode = (mode + 1) % MODE_NAMES.size()
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("camera", "mode", mode)
	cfg.save(SETTINGS)


func _process(delta: float) -> void:
	# One place decides the speed of time: freeze on a kill, else fast forward
	# while Shift is held during playback.
	var real := delta / maxf(Engine.time_scale, 0.001)
	_freeze_left = maxf(0.0, _freeze_left - real)
	var fast: bool = battle != null and battle._busy and Input.is_key_pressed(KEY_SHIFT)
	if fast:
		Engine.time_scale = FAST_FORWARD
	elif _freeze_left > 0.0:
		Engine.time_scale = 0.08
	else:
		Engine.time_scale = 1.0


func banner(text: String, color := Color("fff2d8"), hold := 1.0) -> void:
	if _banner_tw != null:
		_banner_tw.kill()
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.modulate.a = 0.0
	_banner_tw = create_tween()
	_banner_tw.tween_property(_banner, "modulate:a", 1.0, 0.12)
	_banner_tw.tween_interval(hold)
	_banner_tw.tween_property(_banner, "modulate:a", 0.0, 0.35)


# --- playback ------------------------------------------------------------------------

func play(events: Array) -> void:
	cam.allow_glide()
	var chunk: Array = []
	for e in events:
		if e["t"] == "group":
			await _play_chunk(chunk)
			chunk = []
		else:
			chunk.append(e)
	await _play_chunk(chunk)


func _wait(seconds: float) -> void:
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout


func _figure(id: int) -> UnitFigure:
	return battle._figures[id]


## One step: everyone's moves together, then the shooting and striking in order,
## then what came of it (log lines, a band breaking).
func _play_chunk(chunk: Array) -> void:
	if chunk.is_empty():
		return
	var moves: Array = []
	var beats: Array = []          # [[lead event(s)], [results]]
	var after: Array = []
	var enters: Array = []
	var ability := {}
	var reacting := -1             # an overwatch shot is about to start
	var shown := {}                # raiders who come into view before they move
	for e in chunk:
		if e["t"] == "blast":
			battle.world.set_process(false)          # walls stand until it goes off
		elif e["t"] == "reveal" and chunk.any(func(m): return m["t"] == "move" and m["id"] == e["id"]):
			shown[e["id"]] = true
			_reveal(e)
	for e in chunk:
		match e["t"]:
			"move":
				moves.append(e)
			"enter":
				enters.append(e)
			"ability":
				ability = e
			"react":
				reacting = e["id"]
			"shot":
				if reacting >= 0:
					beats.append([[e], [], reacting])
					reacting = -1
				# All pellets of one trigger pull share a round number.
				elif not beats.is_empty() and beats[-1][0][0]["t"] == "shot" and beats[-1][0][0]["id"] == e["id"] and beats[-1][0][0]["round"] == e["round"]:
					beats[-1][0].append(e)
				else:
					beats.append([[e], []])
			"melee":
				beats.append([[e], []])
			"blast":
				e["shell"] = not beats.is_empty() and beats[-1][0][0]["t"] == "shot"
				beats.append([[e], []])
			"hit", "block", "death", "state":
				if beats.is_empty():
					after.append(e)
				else:
					beats[-1][1].append(e)
			"reveal":
				if not shown.has(e["id"]):
					after.append(e)
			_:
				after.append(e)
	_place_arrivals(enters, chunk)
	if ability.is_empty():
		_announce(moves, beats, enters)
	else:
		await _show_ability(ability)

	if not moves.is_empty():
		var secs := 0.0
		for e in moves:
			secs = maxf(secs, _animate_move(e))
		_follow(_centre_of_moves(moves), clampf(secs, 0.3, 1.0))
		await _wait(secs)

	if not beats.is_empty():
		var close := _maybe_close_up(beats, after)
		if not close:
			_follow(_centre_of_beats(beats), 0.35)
		await _turn_first_shooter(beats)
		await _play_beats(beats)
		if close:
			await _wait(0.9)
			_end_close_up()

	for e in after:
		match e["t"]:
			"momentum":
				battle.show_momentum(e["now"])
				if e["now"] >= sim.momentum_max():
					sound.flat("your_turn")
					banner("Momentum full: heroic move ready", Color("ffd24a"), 1.0)
			"reload":
				_figure(e["id"]).reload()
				sound.at("reload", _figure(e["id"]).position)
			"stance":
				battle._pose(sim.units[e["id"]])
				sound.at("step", _figure(e["id"]).position, 4.0)
				await _wait(UnitFigure.LIE_DOWN_S)
			"walls":
				battle.dressing.refresh_supports()
			"hit":
				_land_hit(e)
				if battle._labels.has(e["id"]):
					battle._set_label(sim.units[e["id"]], e["hp"])
			"heal", "saved":
				await _show_aid(e)
			"death":
				_land_death(e, Vector3.ZERO)
			"state":
				_land_state(e)
			"fled":
				_figure(e["id"]).visible = false
			"pepper":
				for id in e["ids"]:
					fx.pepper(_figure(id).position)
				await _wait(0.8)
			"broken":
				await _band_breaks(sim.bands[e["band"]])
			"rally":
				await _band_rallies(e)
			"regroup":
				await _band_news(e["band"], "%s turns round!", Color("e0a0ff"), "charge")
			"mood":
				if e["mood"] == "fury":
					await _band_news(e["band"], "%s: avenge him!", Color("ff6a50"), "charge")
				else:
					await _band_news(e["band"], "%s wavers", Color("9fd0ff"), "")
			"sham":
				await _gets_up(e)
			"log":
				var txt: String = e["text"]
				battle._log_line("[color=#a0e0a0]%s[/color]" % txt if txt.ends_with("runs!") else txt)
			_:
				await _play_other(e)


func _place_arrivals(enters: Array, chunk: Array) -> void:
	for e in enters:
		var fig := _figure(e["id"])
		# Place at the spawn cell: the first move event starts from there.
		var first: Vector2i = sim.units[e["id"]].cell
		for m in chunk:
			if m["t"] == "move" and m["id"] == e["id"]:
				first = m["path"][0]
				break
		fig.position = sim.walk.world_pos(first)
		fig.visible = not sim.bands[sim.units[e["id"]].band].orders.get("sneak", false)       # see _reveal
	for gun in sim.guns:
		battle._guns[gun.id].visible = gun.here


## A short headline for each enemy band's step, so the turn can be read without the log.
func _announce(moves: Array, beats: Array, enters: Array) -> void:
	var id := -1
	for e in moves + enters:
		id = e["id"]
		break
	if id < 0 and not beats.is_empty():
		id = beats[0][0][0]["id"]
	if id < 0:
		return
	var u: BattleSim.Unit = sim.units[id]
	if u.side == BattleSim.ENEMY and not enters.is_empty() and sim.bands[u.band].orders.get("sneak", false):
		return                         # nobody has noticed
	if u.side == BattleSim.NEUTRAL:
		banner("The horses bolt!")
		return
	if u.side == BattleSim.ENEMY and sim.side_to_move == BattleSim.HOUSE and beats.size() == 1 and moves.is_empty() and enters.is_empty() \
			and beats[0][0][0]["t"] == "melee":
		return                         # one man who was shamming, already announced
	if u.side != BattleSim.ENEMY:
		return
	var b: BattleSim.Band = sim.bands[u.band]
	var strikes := false
	var shots := false
	for beat in beats:
		if beat[0][0]["t"] == "melee":
			strikes = true
		elif sim.units[beat[0][0]["id"]].side == BattleSim.ENEMY:
			shots = true
	if not enters.is_empty():
		banner("Enemy in the scrub: %s" % b.name)
	elif strikes and not moves.is_empty():
		banner("%s charges!" % b.name, Color("ff9a80"))
		sound.at("charge", _figure(id).position)
	elif strikes:
		banner("%s closes in" % b.name, Color("ff9a80"))
	elif shots:
		banner("%s opens fire" % b.name, Color("ffd890"))
	elif b.broken:
		banner("%s is running" % b.name, Color("b8e6b0"), 0.6)
	else:
		banner("%s advances" % b.name, Color("fff2d8"), 0.6)


func _show_ability(e: Dictionary) -> void:
	var u: BattleSim.Unit = sim.units[e["id"]]
	_follow(_figure(u.id).position, 0.3)
	sound.at("order", _figure(u.id).position)
	if e["key"] == "aim":
		var fig := _figure(u.id)
		fig.aim(Vector3(sin(fig.rotation.y), 0, cos(fig.rotation.y)), 1.2)
	banner("%s: %s" % [battle._short(u), sim.data.abilities[e["key"]]["name"]], Color("ffe08a"), 0.8)
	await _wait(0.6)


## The medic at work: he kneels to the man, and a number or a word says what it did.
func _show_aid(e: Dictionary) -> void:
	var medic := _figure(e["by"])
	var fig := _figure(e["id"])
	if fig != medic:
		medic.face_dir(fig.position - medic.position)
	medic.set_stance(maxi(BattleSim.KNEEL, sim.units[e["by"]].stance))
	sound.at("bandage", fig.position)
	await _wait(0.5)
	var healed: bool = e["t"] == "heal"
	fx.floating_text(fig.position + Vector3(0, 2.0, 0), "+%d" % e["gain"] if healed else "Saved", Color("9fe08a"))
	if healed:
		battle._set_label(sim.units[e["id"]], e["hp"])
	await _wait(0.5)
	battle._pose(sim.units[e["by"]])


func _animate_move(e: Dictionary) -> float:
	var fig := _figure(e["id"])
	var path: Array = e["path"]
	var u: BattleSim.Unit = sim.units[e["id"]]
	if path.size() < 2:
		battle._pose(u)
		return 0.0
	var length := 0.0
	for i in range(1, path.size()):
		length += sim.walk.world_pos(path[i - 1]).distance_to(sim.walk.world_pos(path[i]))
	var speed := maxf(_speed_of(u) * float(sim.stance_rule(u.stance)["move_pct"]) / 100.0, length / MAX_MOVE_S)
	fig.set_stance(u.stance)
	fig.set_moving(speed)
	var tw := create_tween()
	for i in range(1, path.size()):
		var from := sim.walk.world_pos(path[i - 1])
		var to := sim.walk.world_pos(path[i])
		tw.tween_callback(fig.face_dir.bind(to - from))
		tw.tween_property(fig, "position", to, from.distance_to(to) / speed)
	tw.tween_callback(fig.set_moving.bind(0.0))
	tw.tween_callback(battle._pose.bind(u))
	sound.footsteps(fig, length / speed, speed, u.kind == "riders" or u.kind == "horse")
	fx.dust_trail(fig, length / speed, u.kind == "riders" or u.kind == "horse" or u.side == BattleSim.ENEMY)
	return length / speed


func _speed_of(u: BattleSim.Unit) -> float:
	if u.kind == "riders" or u.kind == "horse":
		return RIDER_MPS
	if u.side == BattleSim.ENEMY:
		return ENEMY_RUN_MPS * (0.92 + 0.16 * float((u.id * 37) % 10) / 9.0)   # a mob is not a parade
	return HOUSE_RUN_MPS


## Events only some battles have.
func _play_other(e: Dictionary) -> void:
	match e["t"]:
		"cut":
			sound.at("hit_ground", _figure(e["id"]).position)
			fx.puff(_figure(e["id"]).position)
		"alarm":
			banner("The alarm is up!", Color("ff6a50"), 1.2)
			sound.flat("enemy_turn")
			await _wait(0.8)
		"wake":
			for id in sim.bands[e["band"]].members:
				if sim.units[id].active():
					battle._pose(sim.units[id])
			await _band_news(e["band"], "%s wakes!", Color("ffb040"), "charge")
		"gun":
			battle._guns[e["n"]].wreck()
		"reveal":
			_reveal(e)
			sound.at("shout", _figure(e["id"]).position, -6.0)
			fx.floating_text(_figure(e["id"]).position + Vector3(0, 2.4, 0), "Raider!", Color("ff6a50"))
			await _wait(0.4)
		"store":
			_follow(sim.walk.world_pos(sim.goal.stores[e["n"]]), 0.4)
			battle.burn_store(e["n"])
			var ours: bool = sim.goal.kind == "guard"
			banner("A store is burning!", Color("ff6a50") if ours else Color("ffd24a"), 1.2)
			sound.flat("ui_refuse" if ours else "your_turn")
			await _wait(1.0)
		"freed":
			battle._refresh()
			fx.floating_text(_figure(e["id"]).position + Vector3(0, 2.4, 0), "Free!", Color("9fe08a"))
			await _wait(0.3)
		"seen", "taken":
			battle._show_goal()
			var names: Array = sim.goal.def.get("names", [])
			banner("%s: %s" % [names[e["n"]] if e["n"] < names.size() else "The place", "seen" if e["t"] == "seen" else "taken"], Color("ffd24a"), 1.0)
			sound.flat("your_turn")
			await _wait(0.6)
		"out":
			_figure(e["id"]).visible = false


## A raider who has been hidden steps into the light.
func _reveal(e: Dictionary) -> void:
	var fig := _figure(e["id"])
	fig.position = sim.walk.world_pos(e["cell"])
	fig.visible = true


## Everyone about to fire turns and brings his rifle up before the first round.
## (On overwatch each man does so in his own turn, see _play_beats.)
func _turn_first_shooter(beats: Array) -> void:
	if beats[0][0][0]["t"] != "shot":
		return
	var seen := {}
	for beat in beats:
		var e: Dictionary = beat[0][0]
		if e["t"] == "shot" and not seen.has(e["id"]) and (beat.size() == 2 or seen.is_empty()):
			seen[e["id"]] = true
			_take_aim(e, MAX_VOLLEY_S)
	await _wait(0.28)


func _take_aim(e: Dictionary, hold_s := UnitFigure.AIM_HOLD_S) -> void:
	var fig := _figure(e["id"])
	if e["weapon"] == "thrown_axe":
		fig.hold(e["weapon"])
		fig.face_dir(e["to"] - e["from"])
		return
	var by: BattleSim.Unit = sim.units[e["id"]]
	if int(e.get("man", 0)) == 0 and (by.melee.is_empty() or not by.slung.is_empty()):
		fig.hold(e["weapon"])           # on overwatch he may have drawn his pistol
	fig.face_dir(e["to"] - e["from"])
	fig.aim(e["to"] - e["from"], hold_s)


func _play_beats(beats: Array) -> void:
	_shot_volley = false
	var gap := 0.0
	var total := 0.0
	for i in beats.size() - 1:
		total += _gap_after(beats, i)
	var limit := MAX_REACTION_S if beats[0].size() > 2 else MAX_VOLLEY_S
	var squeeze := minf(1.0, limit / total) if total > 0.0 else 1.0
	var last := 0.0
	for i in beats.size():
		var lead: Array = beats[i][0]
		if beats[i].size() > 2:
			fx.floating_text(_figure(beats[i][2]).position + Vector3(0, 2.2, 0), "Overwatch", Color("9fd0ff"))
		if lead[0]["t"] == "blast":
			last = maxf(last - gap, _boom(lead[0], beats[i][1]))
		elif lead[0]["t"] == "shot":
			last = maxf(last - gap, _fire(lead, beats[i][1]))
		else:
			last = maxf(last - gap, _strike(lead[0], beats[i][1]))
		if i < beats.size() - 1:
			gap = _gap_after(beats, i) * squeeze
			if beats[i + 1].size() > 2:
				_take_aim(beats[i + 1][0][0])
			await _wait(gap)
	await _wait(last + 0.4)
	var first: Dictionary = beats[0][0][0]
	if first["t"] == "shot" and not _shot_volley and first["target"] >= 0:
		var t: BattleSim.Unit = sim.units[first["target"]]
		if sim.units[first["id"]].side == BattleSim.HOUSE and t.active():
			fx.floating_text(_figure(t.id).position + Vector3(0, t.height + 0.3, 0), "Miss", Color("e8e0d0"))


func _gap_after(beats: Array, i: int) -> float:
	var a: Dictionary = beats[i][0][0]
	var b: Dictionary = beats[i + 1][0][0]
	if a["t"] == "melee" or b["t"] == "melee":
		return STRIKE_GAP_S
	if b["t"] == "blast":
		return 0.02
	if beats[i + 1].size() > 2:
		return REACTION_GAP_S
	return BURST_GAP_S if a["id"] == b["id"] else VOLLEY_GAP_S


## A shell bursts, or a stick is thrown and goes off. Returns how long until it does.
func _boom(e: Dictionary, results: Array) -> float:
	var by := _figure(e["id"])
	var delay := BattleFx.flight_time(by.position.distance_to(e["at"]))
	if not e["shell"]:
		delay = 0.75
		by.face_dir(e["at"] - by.position)
		fx.toss(by.position + Vector3(0, 1.5, 0), e["at"], delay)
	_later(delay, func():
		fx.blast(e["at"], e["radius"])
		sound.at("blast", e["at"])
		cam.shake(0.5 + float(e["radius"]) * 0.2)
		battle.world.set_process(true))
	_land_later(results, delay, e["at"] - by.position, true)
	return delay


## Fires one round. Its hits land when the bullet arrives. Returns that delay.
func _fire(shots: Array, results: Array) -> float:
	var e: Dictionary = shots[0]
	var shooter: BattleSim.Unit = sim.units[e["id"]]
	var fig := _figure(shooter.id)
	_take_aim(e)
	if e["weapon"] == "thrown_axe":
		return _throw_axe(e, results)
	var man := fig.man(int(e.get("man", 0)))
	var heavy: bool = e["weapon"] in HEAVY_WEAPONS
	man.kick(heavy)
	if shooter.weapons.any(func(w): return w.has("gun") and w["key"] == e["weapon"]):
		var gun: GunModel = battle._guns[shooter.weapons.filter(func(w): return w.has("gun"))[0]["gun"]]
		gun.face(e["to"] - e["from"])
		gun.kick()
	# The sim fires every round from the leader's place; draw it from the man's.
	var shift := man.global_position - fig.global_position
	fx.muzzle(e["from"] + shift, e["to"], shooter.side == BattleSim.ENEMY)
	sound.shot(e["weapon"], man.global_position)
	var delay := 0.0
	for s in shots:
		fx.tracer(s["from"] + shift, s["to"], not battle._hits_body(s["to"]))
		var t := BattleFx.flight_time(s["from"].distance_to(s["to"]))
		var path: Array = s.get("path", [])
		for n in range(1, path.size() - 1):          # skipped off something, or turned aside in it
			var a: Vector3 = path[n]
			var b: Vector3 = path[n + 1]
			_later(t, func(): fx.tracer(a, b, not battle._hits_body(b)))
			t += BattleFx.flight_time(a.distance_to(b))
		delay = maxf(delay, t)
	if shooter.side == BattleSim.HOUSE:
		cam.shake(0.45 if heavy else 0.16)
	if not battle._hits_body(e["to"]):
		_later(delay, func(): sound.at("hit_ground", e["to"]))
	_land_later(results, delay, e["to"] - e["from"], heavy)
	return delay


## The axe leaves his hand as the blow would land. Returns when it hits.
func _throw_axe(e: Dictionary, results: Array) -> float:
	var fig := _figure(e["id"])
	var wind_up := fig.strike(e["to"] - e["from"])
	var flight := 0.35
	_later(wind_up, func():
		fig.hold("")
		sound.shot(e["weapon"], fig.global_position)
		fx.toss(e["from"], e["to"], flight, UnitFigure._scene("res://art/units/hand_axe.glb"), 0.3))
	if not battle._hits_body(e["to"]):
		_later(wind_up + flight, func(): sound.at("hit_ground", e["to"]))
	_land_later(results, wind_up + flight, e["to"] - e["from"])
	return wind_up + flight


func _strike(e: Dictionary, results: Array) -> float:
	var a := _figure(e["id"])
	var b := _figure(e["target"])
	var dir := b.position - a.position
	a.face_dir(dir)
	if sim.units[e["target"]].alive:
		b.face_dir(-dir)
	if sim.units[e["id"]].axes > 0:
		a.hold("hand_axe")
	var delay := a.strike(dir)
	if e.get("miss", false):
		_later(delay, func():
			fx.floating_text(b.position + Vector3(0, 2.0, 0), "Parried", Color("e8e0d0"))
			sound.at("parry", b.position))
	else:
		_later(delay, func(): sound.at("blade", b.position))
	_land_later(results, delay, dir)
	return delay


func _later(delay: float, what: Callable) -> void:
	get_tree().create_timer(delay).timeout.connect(what)


func _land_later(results: Array, delay: float, dir: Vector3, heavy := false) -> void:
	if results.is_empty():
		return
	await _wait(delay)
	# Several pellets in one man read as one number.
	var totals := {}
	var parts := {}               # where the worst of them hit
	for e in results:
		if e["t"] == "hit":
			totals[e["id"]] = totals.get(e["id"], 0) + e["dmg"]
			if not parts.has(e["id"]) or e["dmg"] > parts[e["id"]][0]:
				parts[e["id"]] = [e["dmg"], e["part"]]
	for e in results:
		if e["t"] == "hit" and totals.has(e["id"]):
			_land_hit(e, totals[e["id"]], dir, parts[e["id"]][1])
			totals.erase(e["id"])
		elif e["t"] == "block" and not totals.has(e["id"]) and not parts.has(e["id"]):
			_land_block(e)
			parts[e["id"]] = []
		elif e["t"] == "death":
			_land_death(e, dir, heavy)
		elif e["t"] == "state":
			_land_state(e)
	for e in results:
		if e["t"] == "hit" and battle._labels.has(e["id"]):
			battle._set_label(sim.units[e["id"]], e["hp"], dir)


func _land_block(e: Dictionary) -> void:
	_shot_volley = true
	var fig := _figure(e["id"])
	fx.floating_text(fig.position + Vector3(0, sim.units[e["id"]].height + 0.3, 0), "Shield", Color("e8e0d0"))
	sound.at("parry", fig.position)


func _land_hit(e: Dictionary, dmg := -1, dir := Vector3.ZERO, part: String = "") -> void:
	_shot_volley = true
	var u: BattleSim.Unit = sim.units[e["id"]]
	var fig := _figure(u.id)
	fig.flash()
	fig.flinch(dir)
	sound.at("hit_body", fig.position)
	var ours := u.side == BattleSim.HOUSE
	fx.floating_text(fig.position + Vector3(0, u.height + 0.3, 0), str(dmg if dmg >= 0 else e["dmg"]) + (" " + part if part not in ["", "body"] else ""),
		Color("ff6a50") if ours else Color("ffe9b0"))
	if ours:
		cam.shake(0.4)


func _land_death(e: Dictionary, dir: Vector3, heavy := false) -> void:
	var u: BattleSim.Unit = sim.units[e["id"]]
	var secs: float = battle._fall(u.id, dir, heavy)
	var pos := _figure(u.id).position
	if u.kind != "horse":
		sound.at("cry", pos, 4.0 if u.side == BattleSim.HOUSE else 0.0)
	_later(secs, func(): sound.at("body_fall", pos))
	cam.shake(0.8 if u.side == BattleSim.HOUSE else 0.3)
	_freeze_left = FREEZE_S * (2.0 if u.side == BattleSim.HOUSE else 1.0)
	if u.side == BattleSim.HOUSE:
		banner("%s is down!" % u.name, Color("ff6a50"), 1.4)


func _land_state(e: Dictionary) -> void:
	var u: BattleSim.Unit = sim.units[e["id"]]
	if not u.alive:
		return
	battle.show_state(u, e["level"])
	if e["level"] == BattleSim.PINNED:
		fx.floating_text(_figure(u.id).position + Vector3(0, u.height + 0.3, 0), "Pinned", Color("ffb040"))


func _band_breaks(b: BattleSim.Band) -> void:
	await _band_news(b.id, "%s breaks!", Color("b8e6b0"), "rout")


## Looks at a band and says what has come over it.
func _band_news(id: int, text: String, colour: Color, noise: String) -> void:
	var b: BattleSim.Band = sim.bands[id]
	var c := Vector3.ZERO
	var n := 0
	for m in b.members:
		if sim.units[m].active():
			c += _figure(m).position
			n += 1
	if n > 0:
		_follow(c / n, 0.4)
		if noise != "":
			sound.at(noise, c / n)
	banner(text % b.name, colour, 1.2)
	await _wait(1.1)


## A man left for dead gets to his feet.
func _gets_up(e: Dictionary) -> void:
	battle.raise_fallen(e["id"])
	var fig := _figure(e["id"])
	_follow(fig.position, 0.3)
	sound.at("shout", fig.position)
	banner("He was only wounded!", Color("ff6a50"), 1.0)
	await _wait(UnitFigure.LIE_DOWN_S + 0.3)


func _band_rallies(e: Dictionary) -> void:
	var b: BattleSim.Band = sim.bands[e["band"]]
	var chief := _figure(e["id"])
	var c := Vector3.ZERO
	var n := 0
	for id in b.members:
		if sim.units[id].active():
			c += _figure(id).position
			n += 1
	c /= maxi(n, 1)
	_follow(chief.position.lerp(c, 0.5), 0.4)
	sound.at("shout", chief.position)
	_later(0.5, func(): sound.at("charge", c, -4.0))
	fx.floating_text(chief.position + Vector3(0, 2.4, 0), "Rally!", Color("e0a0ff"))
	banner("The commander rallies %s!" % b.name, Color("e0a0ff"), 1.4)
	var toward: Vector3 = battle._camp_middle()
	for id in b.members:
		if sim.units[id].active() and id != e["id"]:
			_figure(id).face_dir(toward - _figure(id).position)
	await _wait(1.3)


# --- camera ----------------------------------------------------------------------------

func _follow(point: Vector3, seconds: float) -> void:
	if mode != MANUAL:
		cam.glide_to(point, seconds)


func _centre_of_moves(moves: Array) -> Vector3:
	var c := Vector3.ZERO
	for e in moves:
		c += sim.walk.world_pos(e["path"][-1])
	return c / moves.size()


## Between the shooters and what they shoot at, nearer the target.
func _centre_of_beats(beats: Array) -> Vector3:
	var c := Vector3.ZERO
	for beat in beats:
		var e: Dictionary = beat[0][0]
		var a := _figure(e["id"]).position
		var b: Vector3 = e.get("at", a)
		if e["target"] >= 0:
			b = _figure(e["target"]).position
		c += a.lerp(b, 0.6)
	return c / beats.size()


## Close-ups are for big moments only: a House unit going down, a shot that
## kills a leader or rider, kills two or more, or breaks a band; and no more
## than one a turn for each side.
func _maybe_close_up(beats: Array, after: Array) -> bool:
	if mode != FULL or cam.player_took_over:
		return false
	var lead: Dictionary = beats[0][0][0]
	var key := sim.turn * 2 + (0 if sim.units[lead["id"]].side == BattleSim.HOUSE else 1)
	if key == _close_used_turn or lead["target"] < 0:
		return false
	var deaths := 0
	var big := false
	for beat in beats:
		for r in beat[1]:
			if r["t"] == "death":
				var v: BattleSim.Unit = sim.units[r["id"]]
				deaths += 1
				big = big or v.side == BattleSim.HOUSE or v.kind == "leader" or v.kind == "riders"
	for e in after:
		big = big or e["t"] == "broken"
	if not big and deaths < 2:
		return false
	var actor := _figure(lead["id"]).position
	var victim := _figure(lead["target"]).position
	var view := _find_close_view(actor, victim, lead["t"] == "melee")
	if view.is_empty():
		return false
	_close_used_turn = key
	battle.show_overlays(false)
	cam.close_up(view[0], view[1])
	return true


func _end_close_up() -> void:
	cam.end_close_up()
	battle.show_overlays(true)


## Over the shoulder for a short shot, near the target for a long one (he would
## be a speck otherwise), side-on for a melee. Tries both sides and a
## higher angle, and gives up if walls or scrub block the view.
func _find_close_view(actor: Vector3, victim: Vector3, melee: bool) -> Array:
	var d := victim - actor
	d.y = 0
	if d.length() < 0.5:
		return []
	var long_shot := not melee and d.length() > LONG_SHOT_M
	d = d.normalized()
	var side := Vector3(-d.z, 0, d.x)
	var look := (actor.lerp(victim, 0.5) if melee else victim) + Vector3(0, 1.0, 0)
	for lift: float in [0.0, 1.2, 2.4]:
		for s: float in [1.0, -1.0]:
			var pos: Vector3 = actor - d * 3.6 + side * s * 1.5 + Vector3(0, 2.2 + lift, 0)
			if melee:
				pos = look + side * s * 5.0 - d * 1.5 + Vector3(0, 1.3 + lift, 0)
			elif long_shot:
				pos = victim - d * 6.0 + side * s * 3.0 + Vector3(0, 2.0 + lift, 0)
			if sim.bal.clear_line(pos, victim + Vector3(0, 1.3, 0)) and long_shot:
				return [pos, look]
			if sim.bal.clear_line(pos, victim + Vector3(0, 1.3, 0)) and sim.bal.clear_line(pos, actor + Vector3(0, 1.5, 0)):
				return [pos, look]
	return []

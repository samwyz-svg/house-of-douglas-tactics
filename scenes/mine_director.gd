## Plays back the old mine: what the lanterns find, doors, pit props, falling roofs, the
## strongbox and men who bleed. Everything else is BattleDirector's.
class_name MineDirector
extends BattleDirector

var mine: MineSim


func play(events: Array) -> void:
	await super(events)
	battle.redraw()


## Down here a band is often one man, but its name is for several.
func banner(text: String, color := Color("fff2d8"), hold := 1.0) -> void:
	for pair in [[" advances", " advance"], [" breaks!", " give up!"], [" opens fire", " open fire"], [" closes in", " close in"], [" charges!", " charge!"]]:
		if text.ends_with(pair[0]) and text.begins_with("Gang boss"):
			text = "The " + text
		elif text.ends_with(pair[0]):
			text = text.trim_suffix(pair[0]) + pair[1]
	super(text, color, hold)


func _announce(moves: Array, beats: Array, enters: Array) -> void:
	if not enters.is_empty():
		banner("More of the gang!", Color("ff9a80"))
		return
	super(moves, beats, enters)


## Whoever fires out of the dark is seen as he does.
func _take_aim(e: Dictionary, hold_s := UnitFigure.AIM_HOLD_S) -> void:
	var fig := _figure(e["id"])
	if not fig.visible and sim.units[e["id"]].side == BattleSim.ENEMY:
		fig.position = sim.feet(sim.units[e["id"]])
		fig.visible = true
	super(e, hold_s)


func _boom(e: Dictionary, results: Array) -> float:
	var delay := super(e, results)
	_later(delay, battle.redraw)
	return delay


func _play_other(e: Dictionary) -> void:
	match e["t"]:
		"explore":
			battle.light_up(e["cells"])
			await _wait(0.1)
		"door":
			var at: Vector3 = sim.walk.world_pos(e["cells"][0])
			sound.at("parry", at, 2.0)
			fx.puff(at)
			battle.light_up(e["cells"])
			await _wait(0.25)
		"room":
			if e["stunned"]:
				banner("Stunned by the blast!", Color("9fe08a"), 1.2)
			else:
				banner("They have seen you!", Color("ff9a80"), 0.9)
				sound.flat("enemy_turn")
			await _wait(0.5)
		"reveal":
			_reveal(e)
			sound.at("shout", _figure(e["id"]).position, -8.0)
			await _wait(0.15)
		"prop":
			await _shoot_prop(e)
		"collapse":
			await _collapse(e)
		"goods":
			battle.show_goods()
			sound.at("reload", _figure(e["id"]).position)
			banner("You have the strongbox. Get out!", Color("ffd24a"), 1.4)
			sound.flat("your_turn")
			await _wait(1.0)
		"dropped":
			battle.show_goods()
		"surrender":
			var fig := _figure(e["id"])
			fig.hold("")
			fig.set_stance(BattleSim.KNEEL)
			fx.floating_text(fig.position + Vector3(0, 1.9, 0), "Gives up", Color("b8e6b0"))
			_later(1.6, fig.set_visible.bind(false))
			await _wait(0.3)
		"bled":
			_follow(_figure(e["id"]).position, 0.3)
			var dies := int(mine.hard["left_death_pct"]) > 0
			banner("%s is dead" % sim.units[e["id"]].name if e.get("at_once", false) else "%s has bled to death" % sim.units[e["id"]].name if dies else "%s is out cold, but will live" % sim.units[e["id"]].name, Color("ff6a50") if dies else Color("fff2d8"), 1.6)
			await _wait(1.2)


func _shoot_prop(e: Dictionary) -> void:
	var fig := _figure(e["id"])
	_follow(e["from"].lerp(e["to"], 0.6), 0.3)
	fig.face_dir(e["to"] - e["from"])
	fig.aim(e["to"] - e["from"], 0.8)
	await _wait(0.35)
	fig.man(0).kick(false)
	fx.muzzle(e["from"], e["to"], false)
	sound.shot(sim.units[e["id"]].weapon()["key"], fig.position)
	fx.tracer(e["from"], e["to"], true)
	await _wait(BattleFx.flight_time(e["from"].distance_to(e["to"])))
	sound.at("parry", e["to"], 4.0)
	battle.redraw()
	await _wait(0.35)


func _collapse(e: Dictionary) -> void:
	_follow(e["at"], 0.25)
	sound.at("rout", e["at"], 2.0)
	for k in mini(e["cells"].size(), 14):
		var c: Vector2i = e["cells"][k * e["cells"].size() / mini(e["cells"].size(), 14)]
		_later(0.03 * k, _fall_on.bind(sim.walk.world_pos(c)))
	await _wait(0.45)
	sound.at("blast", e["at"])
	cam.shake(1.2)
	battle.redraw()
	for u in sim.units:                                   # the rubble lifts whoever stands on it
		if not u.waiting:
			_figure(u.id).position = sim.feet(u)
	await _wait(0.5)


## One lump of the roof.
func _fall_on(at: Vector3) -> void:
	var lump := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.5, 0.35, 0.45) * randf_range(0.7, 1.5)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("6f6256")
	m.roughness = 1.0
	mesh.material = m
	lump.mesh = mesh
	lump.position = Vector3(at.x, 4.2, at.z)
	lump.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
	fx.add_child(lump)
	var tw := create_tween()
	tw.tween_property(lump, "position:y", at.y + 0.1, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(lump, "rotation:x", randf() * TAU, 0.42)
	tw.tween_callback(func():
		fx.puff(at, true)
		lump.queue_free())

## Plays the old mine in the real screen with the simple computer player, to check the
## screen end to end, and saves a picture now and then. Without a display it only checks.
##   godot --path . --script res://tools/mine_play.gd -- out_dir map difficulty [turns] [speed] [shot every n frames]
extends SceneTree

const Bot := preload("res://sim/mine_bot.gd")


## Remembers what every order gave, for the screen to play.
class Taped extends MineSim:
	var tape: Array = []
	var _deep := 0

	func _keep(f: Callable) -> Array:
		_deep += 1
		var ev: Array = f.call()
		_deep -= 1
		if _deep == 0 and not ev.is_empty():
			tape.append([ev, outcome])
		return ev

	func move_to(u: Unit, c: Vector2i) -> Array:
		return _keep(func(): return super.move_to(u, c))

	func shoot(u: Unit, target: Unit) -> Array:
		return _keep(func(): return super.shoot(u, target))

	func strike(u: Unit, target: Unit) -> Array:
		return _keep(func(): return super.strike(u, target))

	func use_ability(u: Unit, key: String, target: Unit = null) -> Array:
		return _keep(func(): return super.use_ability(u, key, target))

	func throw_at(u: Unit, key: String, c: Vector2i) -> Array:
		return _keep(func(): return super.throw_at(u, key, c))

	func shoot_prop(u: Unit, n: int) -> Array:
		return _keep(func(): return super.shoot_prop(u, n))

	func reload(u: Unit) -> Array:
		return _keep(func(): return super.reload(u))

	func end_turn() -> Array:
		return _keep(func(): return super.end_turn())


class Screen extends "res://scenes/mine.gd":
	func _make_sim() -> BattleSim:
		mine = MineSim.open(data, grid, layout, Taped.new())
		return mine


var _dir := ""
var _every := 0
var _n := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_every = int(args[5]) if args.size() > 5 else 0
	await process_frame
	GameData.chosen = args[2]
	BattleChoice.mine = {"map": int(args[1]), "party": Bot.party(GameData.load_all())}
	var b := Screen.new()
	root.add_child(b)
	current_scene = b
	await process_frame
	var s: Taped = b.mine
	b.director.set_process(false)
	b.director.mode = BattleDirector.FOLLOW
	Engine.time_scale = float(args[4]) if args.size() > 4 else 20.0
	process_frame.connect(_snap)
	var t0 := Time.get_ticks_msec()
	while s.outcome == BattleSim.ONGOING and s.turn <= (int(args[3]) if args.size() > 3 else 40):
		Bot.turn(s)
		await _play_tape(b, s)
		s.end_turn()
		await _play_tape(b, s)
	await process_frame
	_every = 1
	_snap()
	print("played to turn %d in %d ms, outcome %d; end panel: %s" % [s.turn, Time.get_ticks_msec() - t0, s.outcome, b._end_label.text.replace("\n", " / ") if b._end_panel.visible else "not shown"])
	quit()


func _play_tape(b: Node, s: Taped) -> void:
	var tape := s.tape
	s.tape = []
	for t in tape:
		await b._play(t[0])


func _snap() -> void:
	_n += 1
	if _every > 0 and _n % _every == 0 and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("%s/%05d.png" % [_dir, _n])

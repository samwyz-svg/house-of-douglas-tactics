## Screenshots of the old mine through the real screen, played by the simple computer
## player in between. Needs a display.
##   godot --path . --script res://tools/mine_shots.gd -- out_dir map [difficulty]
extends SceneTree

const Bot := preload("res://sim/mine_bot.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	await process_frame
	GameData.chosen = args[2] if args.size() > 2 else "normal"
	BattleChoice.mine = {"map": int(args[1]), "party": Bot.party(GameData.load_all())}
	change_scene_to_file("res://scenes/mine.tscn")
	await _wait(10)
	var b := current_scene
	var s: MineSim = b.mine
	await _shot(args[0] + "/1_start.png")
	# The whole mine, as if it had all been seen.
	var all: Array = []
	for i in s.explored.size():
		if s.grid.mat[s.grid.idx(i % 64 * 2, 7, i / 64 * 2)] != s._rock:
			all.append(Vector2i(i % 64, i / 64))
	b.light_up(all)
	b.cam.target = Vector3(32, 1, 30)
	b.cam.distance = 62.0
	b.cam.pitch_deg = 72.0
	while not b.world._pending.is_empty() or not b.world.grid.dirty_chunks.is_empty():
		await process_frame
	await _shot(args[0] + "/2_all.png")
	# The goods room, with our men in it.
	var at := s.goods_cell
	b.cam.target = Vector3(at.x, 1, at.y)
	b.cam.distance = 18.0
	b.cam.pitch_deg = 52.0
	await _shot(args[0] + "/3_goods.png")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(path: String) -> void:
	await _wait(6)
	root.get_texture().get_image().save_png(path)

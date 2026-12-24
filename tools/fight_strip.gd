## Contact sheet of the fighting moves as the battle calls them: a row per move,
## a column every few frames. Needs a display.
##   godot --path . --fixed-fps 30 --script res://tools/fight_strip.gd -- out.png [frames per column] [columns] [yaw] [rows]
## rows: a comma list out of the names in ROWS, or nothing for all.
extends SceneTree

const CELL := Vector2i(190, 200)
# name: [body, weapon, mounted, kneeling, what happens]; prone and moving rows say so in what happens
const ROWS := {
	"officer_shot": ["house_officer", "express_mk3", false, false, "shot"],
	"big_sword": ["house_big_man", "broadsword", false, false, "strike"],
	"big_pistol": ["house_big_man", "broadsword", false, false, "shot"],
	"big_reload": ["house_big_man", "broadsword", false, false, "reload"],
	"big_walk": ["house_big_man", "broadsword", false, false, "run"],
	"big_hit": ["house_big_man", "broadsword", false, false, "hit"],
	"big_kneel": ["house_big_man", "broadsword", false, true, "none"],
	"big_prone": ["house_big_man", "broadsword", false, false, "prone burst"],
	"big_crawl": ["house_big_man", "broadsword", false, false, "prone walk"],
	"big_prone_death": ["house_big_man", "broadsword", false, false, "prone death"],
	"big_death": ["house_big_man", "broadsword", false, false, "death"],
	"rifle_burst": ["house_rifleman", "express_mk1", false, false, "burst"],
	"kneel_burst": ["house_rifleman", "express_mk1", false, true, "burst"],
	"kneel_hit": ["house_rifleman", "express_mk1", false, true, "hit"],
	"kneel_walk": ["house_rifleman", "express_mk1", false, true, "walk"],
	"lie_down": ["house_rifleman", "express_mk1", false, false, "lie"],
	"prone_burst": ["house_rifleman", "express_mk1", false, false, "prone burst"],
	"prone_pistol": ["house_rifleman", "helical_pistol", false, false, "prone burst"],
	"prone_reload": ["house_rifleman", "express_mk1", false, false, "prone reload"],
	"prone_crawl": ["house_rifleman", "express_mk1", false, false, "prone walk"],
	"prone_death": ["house_rifleman", "express_mk1", false, false, "prone death"],
	"crossbow": ["house_rifleman", "dsl_cx", false, false, "shot"],
	"reload": ["house_rifleman", "express_mk1", false, false, "reload"],
	"enemy_shot": ["enemy_rifle", "remington_rolling_block", false, false, "shot"],
	"spear": ["enemy_spear", "spear", false, false, "strike"],
	"spear_kneel": ["enemy_spear", "spear", false, true, "none"],
	"sword": ["enemy_rider", "sword", false, false, "strike"],
	"rider": ["enemy_rider", "rider_spear", true, false, "strike"],
	"rider_death": ["enemy_rider", "rider_spear", true, false, "death"],
	"hit_house": ["house_rifleman", "express_mk1", false, false, "hit"],
	"hit_spear": ["enemy_spear", "spear", false, false, "hit"],
	"death_front": ["house_rifleman", "express_mk1", false, false, "death"],
	"death_back": ["enemy_rifle", "remington_rolling_block", false, false, "death_behind"],
	"death_heavy": ["enemy_spear", "spear", false, false, "death_heavy"],
	"death_kneel": ["house_rifleman", "express_mk1", false, true, "death"],
	"death_spear": ["enemy_spear", "spear", false, false, "death"],
	"death_sword": ["enemy_rider", "sword", false, false, "death_behind"],
}


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var step := int(a[1]) if a.size() > 1 else 3
	var cols := int(a[2]) if a.size() > 2 else 11
	var yaw := float(a[3]) if a.size() > 3 else 0.9
	var rows: Array = Array(a[4].split(",")) if a.size() > 4 else ROWS.keys()
	await process_frame
	seed(int(a[5]) if a.size() > 5 else 3)
	var views: Array[SubViewport] = []
	var figs: Array[UnitFigure] = []
	for r in rows:
		var d: Array = ROWS[r]
		var view := SubViewport.new()
		view.size = CELL
		view.own_world_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.msaa_3d = Viewport.MSAA_4X
		root.add_child(view)
		views.append(view)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color("b8b0a0")
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
		view.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-50, 30, 0)
		view.add_child(sun)
		var ground := MeshInstance3D.new()
		ground.mesh = PlaneMesh.new()
		(ground.mesh as PlaneMesh).size = Vector2(12, 12)
		view.add_child(ground)
		var cam := Camera3D.new()
		view.add_child(cam)
		cam.current = true
		cam.fov = 30
		cam.position = Vector3(sin(yaw), 0.3, cos(yaw)) * (7.5 if d[2] else 5.0)
		cam.look_at(Vector3(0, 1.1 if d[2] else 0.8, 0))
		var label := Label.new()
		label.text = r
		label.add_theme_color_override("font_color", Color.BLACK)
		label.add_theme_font_size_override("font_size", 13)
		view.add_child(label)
		var f := UnitFigure.new()
		view.add_child(f)
		f.setup(d[0], d[2])
		f.hold(d[1])
		if d[1] == "broadsword":
			f.hold_pistol("pistol_50")
		f.set_crouch(d[3])
		if d[4].begins_with("prone"):
			f.set_stance(BattleSim.PRONE)
		f.face_now(Vector3(0, 0, 1))
		figs.append(f)
	for i in 20:
		await process_frame
	var sheet := Image.create(CELL.x * cols, CELL.y * rows.size(), false, Image.FORMAT_RGB8)
	for frame in step * cols:
		for i in rows.size():
			_do(figs[i], ROWS[rows[i]][4], frame)
		await process_frame
		if frame % step == 0:
			await RenderingServer.frame_post_draw
			for i in rows.size():
				var img := views[i].get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(frame / step * CELL.x, i * CELL.y))
	sheet.save_png(a[0])
	quit()


func _do(f: UnitFigure, what: String, frame: int) -> void:
	var ahead := Vector3(0, 0, 1)
	match what.trim_prefix("prone "):
		"walk":
			if frame == 1:
				f.set_moving(1.0)
		"lie":
			if frame == 1:
				f.set_stance(BattleSim.PRONE)
		"shot", "burst":
			if frame == 1:
				f.aim(ahead * 20.0 + Vector3(0, 0.5, 0))
			if frame == 10 or (what.ends_with("burst") and frame in [12, 14, 16]):
				f.aim(ahead * 20.0 + Vector3(0, 0.5, 0))
				f.kick()
		"reload":
			if frame == 1:
				f.reload()
		"run":
			if frame == 1:
				f.set_moving(3.0)
		"strike":
			if frame == 1:
				f.strike(ahead)
		"hit":
			if frame == 1:
				f.flinch(-ahead)
		"death":
			if frame == 1:
				f.fall(-ahead)
		"death_behind":
			if frame == 1:
				f.fall(ahead)
		"death_heavy":
			if frame == 1:
				f.fall(-ahead, true)

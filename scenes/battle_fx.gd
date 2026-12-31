## Shot, impact and movement effects for the battle scene. Presentation only.
## Everything is CPU particles and unshaded quads so it runs on the
## Compatibility renderer.
##   muzzle()      flash, a brief light and a powder-smoke puff
##   tracer()      a bright streak flying from muzzle to impact, then impact()
##   impact()      a spurt of dust (and grit) where a round lands
##   dust_trail()  dust kicked up behind a moving figure
##   floating_text()  damage numbers and "Miss"
##   blast()       an explosion: flash, earth thrown up, smoke
##   toss()        a stick or a grenade on its way
##   pepper()      an orange cloud round a man's head
##   puff()        a low dust cloud (a man falling, a melee scuffle)
class_name BattleFx
extends Node3D

const SAND := Color(0.8, 0.7, 0.53)
const ROUND_SPEED_MPS := 260.0      # drawn speed, slower than real so the eye can follow it

static var _soft: Texture2D
static var _quad: QuadMesh
var _text_n := 0


static func soft_texture() -> Texture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.55))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_soft = t
	return _soft


## Shared unit quad for particles (vertex colour drives the fade).
static func particle_quad() -> QuadMesh:
	if _quad == null:
		_quad = soft_quad(1.0)
	return _quad


static func soft_quad(size: float, additive := false) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.albedo_texture = soft_texture()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	return q


static func fade_ramp(c: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(c.r, c.g, c.b, 0.0))
	g.set_color(1, Color(c.r, c.g, c.b, 0.0))
	g.add_point(0.06, c)
	g.add_point(0.5, Color(c.r, c.g, c.b, c.a * 0.7))
	return g


func _burst(at: Vector3, amount: int, life: float, col: Color, size_min: float, size_max: float,
		dir: Vector3, spread: float, v_min: float, v_max: float, grav: Vector3, damping := 0.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	# Not one_shot: on this Godot build a one_shot emitter added at run time
	# never fires. Emit everything at once, then stop after the first frame.
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.mesh = particle_quad()
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = v_min
	p.initial_velocity_max = v_max
	p.gravity = grav
	p.damping_min = damping
	p.damping_max = damping
	p.scale_amount_min = size_min
	p.scale_amount_max = size_max
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = curve
	p.color_ramp = fade_ramp(col)
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.06).timeout.connect(p.set_emitting.bind(false))
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)
	return p


func muzzle(from: Vector3, to: Vector3, black_powder: bool) -> void:
	var dir := (to - from).normalized()
	var at := from + dir * 0.6
	# Flash: an additive quad and a short orange light.
	var flash := MeshInstance3D.new()
	flash.mesh = soft_quad(0.9, true)
	flash.position = at
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fm := (flash.mesh as QuadMesh).material as StandardMaterial3D
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.vertex_color_use_as_albedo = false
	fm.albedo_color = Color(1.0, 0.75, 0.35)
	add_child(flash)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.35)
	light.light_energy = 3.0
	light.omni_range = 6.0
	light.position = at
	add_child(light)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(fm, "albedo_color:a", 0.0, 0.09)
	tw.tween_property(light, "light_energy", 0.0, 0.1)
	tw.chain().tween_callback(func():
		flash.queue_free()
		light.queue_free())
	# Smoke: black powder leaves a thick white cloud that hangs and drifts.
	if black_powder:
		_burst(at, 22, 4.0, Color(0.94, 0.93, 0.9, 0.8), 2.0, 4.5, dir + Vector3(0, 0.2, 0), 25.0, 1.5, 4.0, Vector3(0.25, 0.18, 0.1), 2.5)
	else:
		_burst(at, 8, 1.6, Color(0.9, 0.89, 0.85, 0.5), 0.8, 1.6, dir, 20.0, 1.0, 2.5, Vector3(0.2, 0.2, 0.0), 2.0)


## Seconds a drawn round takes to cover a distance.
static func flight_time(dist: float) -> float:
	return clampf(dist / ROUND_SPEED_MPS, 0.05, 0.35)


## A number or word that rises from a point and fades. Same size at any zoom.
func floating_text(at: Vector3, text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0011
	l.font_size = 34
	l.outline_size = 10
	l.modulate = color
	l.render_priority = 4
	l.outline_render_priority = 3
	add_child(l)
	# Spread out a burst's numbers so they don't stack.
	_text_n += 1
	l.position = at + Vector3(sin(_text_n * 2.4) * 0.45, 0.12 * (_text_n % 3), cos(_text_n * 2.4) * 0.45)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + 0.6, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.tween_callback(l.queue_free)


func tracer(a: Vector3, b: Vector3, kick_dust: bool) -> void:
	var d := b - a
	var dist := d.length()
	if dist < 0.1:
		return
	var streak := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, 0.035, minf(2.5, dist))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.93, 0.6)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.material = m
	streak.mesh = bm
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(streak)
	streak.position = a
	if absf(d.normalized().dot(Vector3.UP)) < 0.99:
		streak.look_at_from_position(a, b, Vector3.UP)
	var t := flight_time(dist)
	var tw := create_tween()
	tw.tween_property(streak, "position", b, t)
	tw.tween_callback(func():
		streak.queue_free()
		impact(b, kick_dust))


func impact(at: Vector3, dusty: bool) -> void:
	if dusty:
		_burst(at, 16, 1.3, Color(SAND.r, SAND.g, SAND.b, 0.9), 0.8, 1.8, Vector3.UP, 35.0, 1.5, 4.0, Vector3(0, -6, 0), 1.0)
		_burst(at, 8, 2.8, Color(SAND.r, SAND.g, SAND.b, 0.55), 1.8, 3.4, Vector3.UP, 60.0, 0.3, 0.9, Vector3(0.3, 0.1, 0), 0.5)
	else:
		_burst(at, 8, 0.6, Color(0.45, 0.16, 0.1, 0.7), 0.25, 0.5, Vector3.UP, 70.0, 0.8, 2.2, Vector3(0, -6, 0))


func puff(at: Vector3, big := false) -> void:
	_burst(at + Vector3(0, 0.2, 0), 18 if big else 12, 2.2, Color(SAND.r, SAND.g, SAND.b, 0.6), 1.2, 3.2 if big else 2.2,
		Vector3.UP, 80.0, 0.6, 1.8, Vector3(0.2, 0.05, 0), 1.5)


func blast(at: Vector3, radius: float) -> void:
	var flash := MeshInstance3D.new()
	flash.mesh = soft_quad(radius * 2.2, true)
	flash.position = at + Vector3(0, 0.5, 0)
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fm := (flash.mesh as QuadMesh).material as StandardMaterial3D
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.vertex_color_use_as_albedo = false
	fm.albedo_color = Color(1.0, 0.72, 0.32)
	add_child(flash)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.3)
	light.light_energy = 8.0
	light.omni_range = radius * 5.0
	light.position = at + Vector3(0, 1.0, 0)
	add_child(light)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(fm, "albedo_color:a", 0.0, 0.22)
	tw.tween_property(light, "light_energy", 0.0, 0.3)
	tw.chain().tween_callback(func():
		flash.queue_free()
		light.queue_free())
	var big := radius / 2.0
	_burst(at, 40, 1.4, Color(0.42, 0.34, 0.24, 0.95), 0.4 * big, 1.1 * big, Vector3.UP, 45.0, 4.0 * big, 9.0 * big, Vector3(0, -14, 0), 0.5)
	_burst(at, 30, 3.6, Color(0.55, 0.5, 0.44, 0.75), 1.6 * big, 3.6 * big, Vector3.UP, 70.0, 0.8 * big, 2.6 * big, Vector3(0.3, 0.5, 0.1), 1.5)


## model: what flies, if not a stick of dynamite. arc: how high, as a share of the usual.
func toss(from: Vector3, to: Vector3, seconds: float, model: PackedScene = null, arc := 1.0) -> void:
	var stick: Node3D = MeshInstance3D.new() if model == null else model.instantiate()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.04
	cm.height = 0.28
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("a03a28")
	cm.material = m
	if model == null:
		(stick as MeshInstance3D).mesh = cm
	add_child(stick)
	stick.rotation.y = atan2(to.x - from.x, to.z - from.z)
	var high := (1.0 + from.distance_to(to) * 0.18) * arc
	var tw := create_tween()
	tw.tween_method(func(k: float):
		stick.position = from.lerp(to, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)
		stick.rotation.x = k * 14.0, 0.0, 1.0, seconds)
	tw.tween_callback(stick.queue_free)


## A cloud of pepper round a man's head, that hangs for a while.
func pepper(at: Vector3) -> void:
	_burst(at + Vector3(0, 1.5, 0), 9, 3.0, Color(0.8, 0.52, 0.3, 0.28), 0.8, 2.2, Vector3.UP, 180.0, 0.3, 0.9, Vector3(0.2, 0.05, 0), 1.0)


## Dust behind a figure for `seconds`; heavy for horses and mobs.
func dust_trail(fig: Node3D, seconds: float, heavy: bool) -> void:
	var p := CPUParticles3D.new()
	p.amount = 26 if heavy else 10
	p.lifetime = 2.2 if heavy else 1.4
	p.local_coords = false
	p.mesh = particle_quad()
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0.3, 0.15, 0.1)
	p.damping_min = 0.5
	p.damping_max = 0.8
	p.scale_amount_min = 1.4 if heavy else 0.8
	p.scale_amount_max = 3.2 if heavy else 1.8
	p.color_ramp = fade_ramp(Color(SAND.r, SAND.g, SAND.b, 0.45 if heavy else 0.3))
	p.position = Vector3(0, 0.25, 0)
	fig.add_child(p)
	p.emitting = true
	var stop := get_tree().create_timer(maxf(seconds, 0.2))
	stop.timeout.connect(func():
		if is_instance_valid(p):
			p.emitting = false
			get_tree().create_timer(p.lifetime + 0.2).timeout.connect(p.queue_free))

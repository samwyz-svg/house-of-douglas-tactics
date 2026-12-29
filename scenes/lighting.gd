## Light for battles that are not fought by day, and camp fires. Presentation only.
class_name Lighting
extends RefCounted


## A clear night with a moon.
static func night(parent: Node) -> void:
	_sky(parent, ["0b1424", "26344d", "1c2638", "0b0f18"], "6f8fc8", 0.27, "1b2740", 0.004, 0.95)
	_sun(parent, Vector3(-48, -35, 0), "a9c2f0", 0.36)


## Just before sunrise: a pale band on the horizon and long shadows.
static func dawn(parent: Node) -> void:
	_sky(parent, ["46618a", "e8b48a", "7a6a5c", "3a3430"], "a9b4d0", 0.5, "c9a58c", 0.005, 1.0)
	_sun(parent, Vector3(-14, 105, 0), "ffc08a", 0.85)


static func _sky(parent: Node, colours: Array, ambient: String, strength: float, haze: String, density: float, saturation: float) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(colours[0])
	sm.sky_horizon_color = Color(colours[1])
	sm.ground_horizon_color = Color(colours[2])
	sm.ground_bottom_color = Color(colours[3])
	sm.sun_angle_max = 4.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(ambient)
	e.ambient_light_energy = strength
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true              # soft shadow where things meet the ground
	e.ssao_radius = 2.5
	e.ssao_intensity = 6.0
	e.ssao_light_affect = 0.8
	e.fog_enabled = true
	e.fog_light_color = Color(haze)
	e.fog_density = density
	e.fog_sky_affect = 0.3
	e.adjustment_enabled = true
	e.adjustment_saturation = saturation
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_hdr_threshold = 1.1
	env.environment = e
	parent.add_child(env)


static func _sun(parent: Node, angle: Vector3, colour: String, energy: float) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = angle
	sun.light_color = Color(colour)
	sun.light_energy = energy
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.shadow_normal_bias = 2.0
	sun.shadow_opacity = 0.8
	parent.add_child(sun)


## A wood fire. Returns its light, which flicker() keeps alive.
static func fire(parent: Node3D, at: Vector3, reach: float, size := 1.0) -> OmniLight3D:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("2a1a10")
	for k in 5:
		var logs := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.08
		cm.height = 0.9
		cm.material = wood
		logs.mesh = cm
		logs.position = at + Vector3(0, 0.15, 0)
		logs.rotation = Vector3(1.25, k * TAU / 5.0, 0)
		parent.add_child(logs)
	var flames := CPUParticles3D.new()
	flames.amount = 26
	flames.lifetime = 0.7
	flames.preprocess = 1.0
	flames.mesh = BattleFx.soft_quad(0.6 * size, true)
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.2 * size
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.gravity = Vector3(0, 1.5, 0)
	flames.initial_velocity_min = 0.5 * size
	flames.initial_velocity_max = 1.1 * size
	flames.scale_amount_min = 0.5
	flames.scale_amount_max = 1.2
	flames.color_ramp = BattleFx.fade_ramp(Color(1.0, 0.5, 0.15, 0.7))
	flames.position = at + Vector3(0, 0.2, 0)
	parent.add_child(flames)
	var light := OmniLight3D.new()
	light.light_color = Color("ff9a48")
	light.light_energy = 2.6
	light.omni_range = reach + 3.0
	light.omni_attenuation = 1.2
	light.position = at + Vector3(0, 1.3, 0)
	parent.add_child(light)
	return light


static func flicker(fires: Array) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in fires.size():
		fires[i].light_energy = 2.5 + 0.35 * sin(t * 9.0 + i * 2.1) + 0.2 * sin(t * 23.0 + i)

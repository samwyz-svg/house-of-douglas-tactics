## Draws the battle's units as stand-in figures: capsules in team and band
## colours, a banner over each band's leader, a label with name and state, and
## the reachable-area ring for the selected unit. Reads Battle state only.
class_name UnitLayer
extends Node3D

const HOUSE_COLOR := Color("3d5a80")
const HOUSE_TRIM := Color("b3202a")          # the House's red
const BAND_COLORS := [Color("c98b2b"), Color("a4452c"), Color("6b4f8a"), Color("4f7a5a"), Color("8a6b3d")]
const RING_COLORS := [Color(0.35, 0.85, 0.45, 0.55), Color(0.95, 0.85, 0.3, 0.5), Color(0.95, 0.6, 0.25, 0.45), Color(0.9, 0.35, 0.3, 0.4)]

var battle: Battle
var voxel_m := 0.5
var selected: Battle.Unit = null
var _nodes: Dictionary = {}          # unit id -> Node3D
var _bodies: Dictionary = {}         # unit id -> Array of MeshInstance3D (one per member)
var _labels: Dictionary = {}         # unit id -> Label3D
var _ring: MultiMeshInstance3D
var _mats: Dictionary = {}


## Collision bodies of one unit's members (for excluding the shooter's own).
func bodies_of(u: Battle.Unit) -> Array:
	var out: Array = []
	for b in _bodies.get(u.id, []):
		var sb = (b as Node).get_child(0)
		if sb is StaticBody3D:
			out.append(sb)
	return out


## Where a member's muzzle is: chest height on its figure.
func muzzle_of(u: Battle.Unit, member: int) -> Vector3:
	var b: MeshInstance3D = _bodies[u.id][member]
	return b.global_position + Vector3(0, 0.55, 0)


func setup(b: Battle, vm: float) -> void:
	battle = b
	voxel_m = vm
	_ring = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.92, 0.92)
	var qm := StandardMaterial3D.new()
	qm.vertex_color_use_as_albedo = true
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = qm
	mm.mesh = quad
	_ring.multimesh = mm
	add_child(_ring)
	var band := 0
	for u in battle.units:
		var col: Color = HOUSE_COLOR
		if u.side == Battle.ENEMY:
			col = BAND_COLORS[band % BAND_COLORS.size()]
			band += 1
		_make_unit(u, col)
	refresh(false)


## World position of a cell's centre, standing on its floor.
func cell_pos(c: Vector2i) -> Vector3:
	var fy := battle.walk.height(c)
	return Vector3(c.x + 0.5, maxi(fy, 0) * voxel_m, c.y + 0.5)


func _mat(col: Color) -> StandardMaterial3D:
	var k := col.to_html()
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.9
		_mats[k] = m
	return _mats[k]


func _make_unit(u: Battle.Unit, col: Color) -> void:
	var root := Node3D.new()
	add_child(root)
	_nodes[u.id] = root
	var bodies: Array = []
	var n := u.members.size()
	for i in n:
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		var bd: Dictionary = battle.data.rule("body_builds").get(u.members[i].get("build", "average"), {"radius_m": 0.22, "height_m": 1.74})
		cap.radius = float(bd["radius_m"])
		cap.height = float(bd["height_m"])
		body.mesh = cap
		# Collision capsule for free-aim sweeps (ShotCaster), same size as the figure.
		var sb := StaticBody3D.new()
		sb.collision_layer = ShotCaster.BODY_LAYER
		sb.collision_mask = 0
		sb.set_meta("unit_id", u.id)
		sb.set_meta("member", i)
		var cs := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = cap.radius
		shape.height = cap.height
		cs.shape = shape
		sb.add_child(cs)
		body.add_child(sb)
		var leader := u.side == Battle.ENEMY and i == 0
		body.material_override = _mat(col.darkened(0.25) if leader else col)
		body.position = _member_offset(u, i, n) + Vector3(0, 0.85, 0)
		root.add_child(body)
		bodies.append(body)
		if u.side == Battle.HOUSE:
			var trim := MeshInstance3D.new()
			var band := CylinderMesh.new()
			band.top_radius = 0.24
			band.bottom_radius = 0.24
			band.height = 0.12
			trim.mesh = band
			trim.material_override = _mat(HOUSE_TRIM)
			trim.position = Vector3(0, 0.45, 0)
			body.add_child(trim)
		if leader:
			var pole := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.03
			pm.bottom_radius = 0.03
			pm.height = 2.6
			pole.mesh = pm
			pole.material_override = _mat(Color("3b2a1c"))
			pole.position = Vector3(0.3, 0.6, 0)
			body.add_child(pole)
			var flag := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(0.7, 0.45, 0.03)
			flag.mesh = fm
			flag.material_override = _mat(col.lightened(0.15))
			flag.position = Vector3(0.65, 1.65, 0)
			body.add_child(flag)
	_bodies[u.id] = bodies
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 30
	label.fixed_size = true
	label.pixel_size = 0.0008
	label.outline_size = 12
	label.no_depth_test = true
	label.position = Vector3(0, 3.0, 0)
	root.add_child(label)
	_labels[u.id] = label


## Stand-in formation: House teams in a tight cluster, mobs in a loose block.
func _member_offset(u: Battle.Unit, i: int, n: int) -> Vector3:
	if n == 1:
		return Vector3.ZERO
	if u.side == Battle.HOUSE:
		var a := TAU * i / n
		return Vector3(cos(a), 0, sin(a)) * 0.35
	var cols := 4
	var row := i / cols
	var colm := i % cols
	return Vector3((colm - 1.5) * 0.8 + (0.2 if row % 2 else 0.0), 0, (row - 1.0) * 0.8)


## Updates positions, casualties, labels and the reach ring.
func refresh(animate: bool = true) -> void:
	for u in battle.units:
		var root: Node3D = _nodes[u.id]
		var target := cell_pos(u.cell)
		root.visible = u.active()
		if animate and root.position.distance_to(target) > 0.01 and root.position != Vector3.ZERO:
			var tw := create_tween()
			tw.tween_property(root, "position", target, 0.35)
		else:
			root.position = target
		var bodies: Array = _bodies[u.id]
		for i in bodies.size():
			var b: MeshInstance3D = bodies[i]
			b.visible = u.members[i]["hp"] > 0 and u.active()
			var sb := b.get_child(0) as StaticBody3D
			if sb != null:
				sb.collision_layer = ShotCaster.BODY_LAYER if b.visible else 0
			b.rotation_degrees.x = 80.0 if (u.state == Battle.SHAKEN and u.side == Battle.ENEMY) else 0.0
		var label: Label3D = _labels[u.id]
		var txt := "%s  %d/%d" % [u.name, u.alive_count(), u.start_count]
		if u.side == Battle.ENEMY:
			txt += "  " + u.state
			label.modulate = Color(1, 0.9, 0.7) if u.state == Battle.STEADY else (Color(1, 0.75, 0.3) if u.state == Battle.SHAKEN else Color(1, 0.45, 0.4))
		else:
			txt += "  AP %d" % u.ap
			if u.pinned:
				txt += "  PINNED"
			label.modulate = Color(1, 1, 0.6) if u == selected else Color(0.85, 0.92, 1)
		label.text = txt
	_update_ring()


func _update_ring() -> void:
	var mm := _ring.multimesh
	if selected == null or not selected.active() or selected.side != battle.side or selected.ap <= 0:
		mm.instance_count = 0
		return
	var r := battle.reachable(selected)
	var cells: Array = []
	for c in r:
		if c != selected.cell:
			cells.append(c)
	mm.instance_count = cells.size()
	var leg := maxi(1, battle.leg_dm(selected))
	for i in cells.size():
		var c: Vector2i = cells[i]
		var legs: int = clampi((int(r[c][0]) + leg - 1) / leg, 1, 4)
		mm.set_instance_transform(i, Transform3D(Basis(), cell_pos(c) + Vector3(0, 0.03, 0)))
		mm.set_instance_color(i, RING_COLORS[legs - 1])

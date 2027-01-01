## Shows on the player's turn what each enemy band is about to do: a word over
## the band, and for charges and volleys an arrow to the unit it is after.
class_name IntentMarkers
extends Node3D

const LOOKS := {
	"charge": ["CHARGE", "ff6a50"],
	"shoot": ["FIRE", "ffc850"],
	"advance": ["Advance", "f0e6d2"],
	"pinned": ["Pinned", "9fd0ff"],
	"flee": ["Running", "b8e6b0"],
	"reform": ["Will come back", "e0a0ff"],
	"regroup": ["Will come back", "e0a0ff"],
	"waver": ["Wavering", "9fd0ff"],
	"enter": ["Movement in the scrub", "f0e6d2"],
	"hold": ["Holding", "d8c8a8"],
	"asleep": ["Asleep", "9fd0ff"],
	"bolt": ["GETTING AWAY", "ffc850"],
}
const SENTENCES := {
	"charge": "will charge the %s",
	"shoot": "will fire on the %s",
	"advance": "will advance, not attack",
	"pinned": "is pinned and will do nothing",
	"flee": "is running away",
	"reform": "is broken, but the commander is about to rally it",
	"regroup": "is broken, but is about to turn round and come on again",
	"waver": "has lost its leader and will stand still",
	"hold": "will hold its ground until somebody comes close",
	"asleep": "is asleep until the alarm",
	"bolt": "is making for the edge of the map",
}
const WIDTH_M := 0.34
const HEAD_M := 1.5

var _labels: Array[Label3D] = []
var _arrows: MeshInstance3D
var _commander: Label3D


func _ready() -> void:
	_arrows = MeshInstance3D.new()
	_arrows.mesh = ImmediateMesh.new()
	_arrows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	_arrows.material_override = m
	add_child(_arrows)


func update(sim: BattleSim) -> void:
	var im: ImmediateMesh = _arrows.mesh
	im.clear_surfaces()
	while _labels.size() < sim.bands.size():
		_labels.append(_make_label())
	for b: BattleSim.Band in sim.bands:
		var lbl := _labels[b.id]
		var it := sim.intent(b)
		lbl.visible = LOOKS.has(it["kind"]) and not b.orders.get("sneak", false) and not _unknown(sim, b)
		if not lbl.visible:
			continue
		var look: Array = LOOKS[it["kind"]]
		var colour := Color(look[1])
		var from := _middle(sim, b)
		lbl.text = look[0]
		lbl.modulate = colour
		lbl.font_size = 40 if it["target"] >= 0 else 28
		lbl.position = from + Vector3(0, 3.2, 0)
		if it["target"] >= 0:
			_arrow(im, from, sim.feet(sim.units[it["target"]]), colour)
	_show_commander(im, sim)


## In the dark of a mine: is there nobody of this band whom the player has found?
func _unknown(sim: BattleSim, b: BattleSim.Band) -> bool:
	return sim is MineSim and not b.members.any(func(id): return sim.units[id].active() and not sim.units[id].hidden)


## Over the enemy commander, always; with an arrow to the band he is about to rally.
func _show_commander(im: ImmediateMesh, sim: BattleSim) -> void:
	if _commander == null:
		_commander = _make_label()
	_commander.visible = sim.commander >= 0 and sim.units[sim.commander].active()
	if not _commander.visible:
		return
	var u: BattleSim.Unit = sim.units[sim.commander]
	var b := sim.rally_target()
	var colour := Color(LOOKS["reform"][1])
	_commander.text = "Commander" if b == null else "Commander: RALLY"
	_commander.modulate = colour
	_commander.font_size = 28 if b == null else 40
	_commander.position = sim.feet(u) + Vector3(0, 4.4, 0)
	if b != null:
		_arrow(im, sim.feet(u), _middle(sim, b), colour)


## What the pointer adds about the commander, or "" for anyone else.
static func commander_sentence(sim: BattleSim, u: BattleSim.Unit) -> String:
	if u.id != sim.commander:
		return ""
	var b := sim.rally_target()
	if sim.rallies >= int(sim.data.rule("rally_max")):
		return "Enemy commander: he has rallied all the men he can"
	if b == null:
		return "Enemy commander: while he lives, more broken bands come back"
	return "Enemy commander: will bring back %d men of %s. Kill or pin him to stop it" % [b.members.filter(func(id): return sim.units[id].alive).size(), b.name]


## How the band this man belongs to holds, and how much more it will take.
static func resolve_sentence(sim: BattleSim, u: BattleSim.Unit) -> String:
	if u.band < 0:
		return ""
	var b: BattleSim.Band = sim.bands[u.band]
	if b.broken:
		return ""
	var kind: String = sim.resolve(b)["name"]
	if b.rallied or b.regrouped:
		kind = "Came back once"
	return "%s: %d of %d still fighting, breaks at %d" % [kind, sim.band_alive(b), b.start_count, sim.breaks_at(b)]


## "West band A will charge the Officer", or "" with nothing to say.
static func sentence(sim: BattleSim, b: BattleSim.Band) -> String:
	var it := sim.intent(b)
	if not SENTENCES.has(it["kind"]):
		return ""
	var text: String = SENTENCES[it["kind"]]
	if it["target"] >= 0 and text.contains("%s"):
		text = text % sim.units[it["target"]].name
	return "%s %s" % [b.name, text]


func _middle(sim: BattleSim, b: BattleSim.Band) -> Vector3:
	if sim.intent(b)["kind"] == "enter":
		return sim.walk.world_pos(b.spawn)
	var sum := Vector3.ZERO
	var n := 0
	# A band he is calling back may be off the map: mark where its men left it.
	var gone := not b.members.any(func(id): return sim.units[id].active() and id != sim.commander)
	for id in b.members:
		if sim is MineSim and sim.units[id].hidden:
			continue
		if sim.units[id].active() and not (gone and id == sim.commander) or (gone and sim.units[id].fled and sim.units[id].alive):
			sum += sim.feet(sim.units[id])
			n += 1
	return sum / maxi(n, 1)


func _make_label() -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0009
	l.outline_size = 12
	l.render_priority = 3
	l.outline_render_priority = 2
	add_child(l)
	return l


## A flat arrow just above the ground, faint where it leaves the band.
func _arrow(im: ImmediateMesh, from: Vector3, to: Vector3, colour: Color) -> void:
	from.y += 0.25
	to.y += 0.25
	var dir := to - from
	if dir.length() < 2.5:
		return
	dir = dir.normalized()
	to -= dir * 0.8
	var neck := to - dir * HEAD_M
	var side := dir.cross(Vector3.UP).normalized()
	var strong := Color(colour, 0.75)
	var faint := Color(colour, 0.15)
	var half := side * WIDTH_M * 0.5
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner in [[from - half, faint], [from + half, faint], [neck + half, strong],
			[from - half, faint], [neck + half, strong], [neck - half, strong],
			[neck - side * 0.6, strong], [neck + side * 0.6, strong], [to, strong]]:
		im.surface_set_color(corner[1])
		im.surface_add_vertex(corner[0])
	im.surface_end()

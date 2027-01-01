## Places put together from the three building kits (Suakin coral stone, mud brick, British
## forts). data/kit.json says how big each piece is and where its walls are; data/kit_places.json
## says which pieces make up a place and where they stand. A place is its own kind of site:
## RegionMap builds it in the middle of the map, by name or, where its "regions" say so, by chance.
class_name KitPlaces
extends RefCounted

const DIGITS := "0123456789abcdefghijklmnopqrstuvwxyz"


## Where the box of a piece lies, in voxels from the middle of the place.
## entry: [piece, x, z, quarter turns to the left, voxels off the ground (may be left out)]
static func box(data: GameData, entry: Array) -> Rect2i:
	var s: Array = data.kit["pieces"][entry[0]]["size"]
	var size := Vector2i(int(s[0]), int(s[1]))
	if int(entry[3]) % 2 == 1:
		size = Vector2i(size.y, size.x)
	return Rect2i(Vector2i(int(entry[1]), int(entry[2])), size)


## A box of a piece ([x0, z0, x1, z1, ...] in its own squares) in voxels from the middle of the place.
static func part(data: GameData, entry: Array, b: Array) -> Rect2i:
	var s: Array = data.kit["pieces"][entry[0]]["size"]
	var w := int(s[0])
	var d := int(s[1])
	var i := Vector2i(int(b[0]), int(b[2]))
	var j := Vector2i(int(b[1]), int(b[3]))
	var r := [Rect2i(i.x, j.x, 0, 0), Rect2i(j.x, w - 1 - i.y, 0, 0), Rect2i(w - 1 - i.y, d - 1 - j.y, 0, 0), Rect2i(d - 1 - j.y, i.x, 0, 0)][int(entry[3])] as Rect2i
	r.size = Vector2i(i.y - i.x + 1, j.y - j.x + 1) if int(entry[3]) % 2 == 0 else Vector2i(j.y - j.x + 1, i.y - i.x + 1)
	r.position += Vector2i(int(entry[1]), int(entry[2]))
	return r


## Its walls as [x, z, tall] in voxels from the middle of the place; no entry where it is open.
static func walls(data: GameData, entry: Array) -> Array:
	var rows: Array = data.kit["pieces"][entry[0]]["rows"]
	var w: int = rows[0].length()
	var d: int = rows.size()
	var at := Vector2i(int(entry[1]), int(entry[2]))
	var out := []
	for j in d:
		for i in w:
			if rows[j][i] != ".":
				var p: Vector2i = at + [Vector2i(i, j), Vector2i(j, w - 1 - i), Vector2i(w - 1 - i, d - 1 - j), Vector2i(d - 1 - j, i)][int(entry[3])]
				out.append([p.x, p.y, DIGITS.find(rows[j][i])])
	return out


## Builds it into the map with its middle at mid (voxels) on ground already level, and returns
## what the dressing needs to draw it.
static func stamp(g: VoxelGrid, m: Dictionary, data: GameData, key: String, mid: Vector2i, ground: int) -> Array:
	var out := []
	for entry in data.kit_places["places"][key]["pieces"]:
		var mat: int = m[data.kit["pieces"][entry[0]]["material"]]
		var base := ground + (int(entry[4]) if entry.size() > 4 else 0)
		for v in walls(data, entry):
			g.fill_box(mid.x + v[0], base, mid.y + v[1], mid.x + v[0], base + v[2] - 1, mid.y + v[1], mat)
		var r := box(data, entry)
		r.position += mid
		var room := Rect2i()
		for b in data.kit["pieces"][entry[0]].get("carve", []):
			var hole := part(data, entry, b)
			hole.position += mid
			g.fill_box(hole.position.x, base + int(b[4]), hole.position.y, hole.end.x - 1, base + int(b[5]), hole.end.y - 1, VoxelGrid.AIR)
			if room.size.x == 0:
				room = hole
		out.append({"room": room, "kind": entry[0], "model": "res://art/kit/%s.glb" % entry[0], "at": r, "floor": base - 1, "turn": int(entry[3]), "material": mat})
	return out

## Builds a battle map by its key (the "map" field of a data/battles file).
class_name MapLibrary
extends RefCounted


static func build(key: String, data: GameData) -> VoxelGrid:
	match key:
		"tofrek":
			return TofrekMap.build(data)
		_:
			return VillageEdgeMap.build(data)


static func for_battle(battle_key: String, data: GameData) -> VoxelGrid:
	return build(String(data.battles[battle_key].get("map", "village_edge")), data)

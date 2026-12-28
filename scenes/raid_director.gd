## Plays back the night raid. While the camp is quiet the guards walk their rounds
## all at once and the camera stays with our men; after the alarm it is a battle
## like any other.
class_name RaidDirector
extends BattleDirector

const GUARD_MPS := 1.95             # as fast as the walking clip goes before it turns into a run
const SNEAK_MPS := 3.0

var raid: StealthSim
var _rounds := false                # this step is only guards on their rounds


func _play_chunk(chunk: Array) -> void:
	_rounds = not raid.alarm and not chunk.is_empty() and chunk.all(func(e): return e["t"] == "move" and raid.guards.has(e["id"]))
	await super(chunk)
	_rounds = false


func _announce(moves: Array, beats: Array, enters: Array) -> void:
	if raid.alarm:
		super(moves, beats, enters)


func _follow(point: Vector3, seconds: float) -> void:
	if not _rounds:
		super(point, seconds)


func _speed_of(u: BattleSim.Unit) -> float:
	if raid.alarm:
		return super(u)
	return GUARD_MPS if u.side == BattleSim.ENEMY else (HOUSE_RUN_MPS if raid.running.get(u.id, false) else SNEAK_MPS)


func _play_other(e: Dictionary) -> void:
	match e["t"]:
		"guard":
			var u: BattleSim.Unit = sim.units[e["id"]]
			if not u.alive:
				return
			battle.show_guard(u.id, e["state"])
			if e["state"] == StealthSim.CALM:
				return
			var alert: bool = e["state"] == StealthSim.ALERT
			_follow(sim.feet(u), 0.35)
			_figure(u.id).face_dir(Vector3(WalkGrid.DIRS[raid.guards[u.id]["dir"]].x, 0, WalkGrid.DIRS[raid.guards[u.id]["dir"]].y))
			fx.floating_text(sim.feet(u) + Vector3(0, 2.6, 0), "Spotted!" if alert else "What was that?", Color("ff6a50") if alert else Color("ffd24a"))
			sound.at("shout" if alert else "order", sim.feet(u), -8.0 if alert else -6.0)
			await _wait(0.8 if alert else 0.45)
		"noise":
			battle.show_noise(sim.walk.world_pos(e["at"]), float(e["radius"]))
		"take":
			battle.carry(e["id"], e["body"])
			sound.at("reload", _figure(e["id"]).position, -8.0)
		"lay":
			battle.lay(e["body"], sim.walk.world_pos(e["cell"]), e["box"])
			if e["hidden"]:
				fx.floating_text(sim.walk.world_pos(e["cell"]) + Vector3(0, 1.6, 0), "Hidden" if e["box"] < 0 else "In the box", Color("a9e08a"))
		"charge":
			battle.show_charge()
			sound.at("reload", _figure(e["id"]).position)
		"alarm":
			banner("The alarm is up!", Color("ff6a50"), 1.6)
			sound.flat("enemy_turn")
			battle.on_alarm()
			await _wait(1.4)

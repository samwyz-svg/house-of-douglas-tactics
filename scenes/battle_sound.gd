## Plays the battle's sounds. Which file a weapon uses and how loud each sound
## is come from data/sounds.json; the files are in audio/sfx/. A bought sound
## goes in audio/bought/ under the same name and is played instead. Git ignores
## that folder: the repository is public, and shops do not allow sharing files.
class_name BattleSound
extends Node

const DIRS := ["res://audio/bought/", "res://audio/sfx/"]
const SETTINGS := "user://settings.cfg"
const VOLUMES := [100, 60, 30, 0]
const VOICES := 40                 # sounds in the world at once; the oldest gives way
const WALKERS := 5                 # figures whose feet are heard at once
const STRIDE_M := 1.5
const GALLOP_M := 2.4

var volume := 100

var _levels: Dictionary = {}
var _weapons: Dictionary = {}
var _streams: Dictionary = {}      # name -> its versions
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0
var _flat: AudioStreamPlayer       # buttons, drums and horns: not in the world
var _walking := 0


func setup(data: GameData) -> void:
	_levels = data.sounds.get("levels", {})
	_weapons = data.sounds.get("weapons", {})
	for key in _levels:
		_streams[key] = versions(key)
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 28.0          # about as far as the camera sits from the fight
		p.attenuation_filter_cutoff_hz = 20500.0
		p.panning_strength = 0.7
		add_child(p)
		_voices.append(p)
	_flat = AudioStreamPlayer.new()
	var many := AudioStreamPolyphonic.new()
	many.polyphony = 12
	_flat.stream = many
	add_child(_flat)
	_flat.play()
	# Twenty guns at once must not crackle.
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		volume = clampi(int(cfg.get_value("sound", "volume", 100)), 0, 100)
	_apply_volume()
	_start_wind()


## Every file for a sound, from the first folder that has any.
static func versions(key: String) -> Array[AudioStream]:
	for dir in DIRS:
		var found := versions_in(dir, key)
		if not found.is_empty():
			return found
	return []


## name.ogg, or name_1.ogg, name_2.ogg and so on. WAV files do as well.
static func versions_in(dir: String, key: String) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	var single := _file(dir + key)
	if single != "":
		out.append(load(single))
	var i := 1
	while _file("%s%s_%d" % [dir, key, i]) != "":
		out.append(load(_file("%s%s_%d" % [dir, key, i])))
		i += 1
	return out


static func _file(stem: String) -> String:
	for ending in [".ogg", ".wav"]:
		if ResourceLoader.exists(stem + ending):
			return stem + ending
	return ""


func cycle_volume() -> void:
	volume = VOLUMES[(VOLUMES.find(volume) + 1) % VOLUMES.size()]
	_apply_volume()
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("sound", "volume", volume)
	cfg.save(SETTINGS)


func volume_text() -> String:
	return "%d%%" % volume if volume > 0 else "off"


func _apply_volume() -> void:
	AudioServer.set_bus_mute(0, volume == 0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 1) / 100.0))


func _start_wind() -> void:
	if _streams.get("wind", []).is_empty():
		return
	var p := AudioStreamPlayer.new()
	p.stream = _streams["wind"][0]
	p.finished.connect(p.play)
	p.volume_db = _levels["wind"]
	add_child(p)
	p.play()


## A sound from the interface or the army as a whole.
func flat(key: String) -> void:
	var picks: Array = _streams.get(key, [])
	if not picks.is_empty():
		(_flat.get_stream_playback() as AudioStreamPlaybackPolyphonic).play_stream(picks.pick_random(), 0.0, _levels[key])


## A sound at a place on the battlefield, never pitched quite the same twice.
func at(key: String, pos: Vector3, extra_db := 0.0) -> void:
	var picks: Array = _streams.get(key, [])
	if picks.is_empty():
		return
	var p := _voices[_next]
	_next = (_next + 1) % VOICES
	p.stream = picks.pick_random()
	p.position = pos
	p.volume_db = _levels[key] + extra_db
	p.pitch_scale = randf_range(0.94, 1.06)
	p.play()


func shot(weapon: String, pos: Vector3) -> void:
	at(_weapons.get(weapon, "rifle"), pos)


## Feet or hooves under a figure while it runs. Only a few of a crowd are heard.
func footsteps(fig: Node3D, seconds: float, speed: float, mounted: bool) -> void:
	if _walking >= WALKERS or seconds <= 0.0:
		return
	_walking += 1
	var gap := (GALLOP_M if mounted else STRIDE_M) / speed
	var left := seconds
	while left > 0.0:
		var wait := gap * randf_range(0.9, 1.1)
		await get_tree().create_timer(wait).timeout
		at("hoof" if mounted else "step", fig.global_position)
		left -= wait
	_walking -= 1

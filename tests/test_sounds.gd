## Every sound the game asks for has a loudness and a file.
extends TestBase


func test_every_sound_has_files() -> void:
	var levels: Dictionary = GameData.load_all().sounds["levels"]
	for key in levels:
		check(not BattleSound.versions(key).is_empty(), "%s has a file" % key)


func test_every_weapon_and_call_has_a_sound() -> void:
	var sounds: Dictionary = GameData.load_all().sounds
	for weapon in sounds["weapons"]:
		check(sounds["levels"].has(sounds["weapons"][weapon]), "%s has a sound" % weapon)
	var call := RegEx.create_from_string("sound\\.(?:at|flat)\\(\"(\\w+)\"")
	for script in ["battle", "battle_director", "raid", "raid_director", "squad_picker"]:
		for m in call.search_all(FileAccess.get_file_as_string("res://scenes/%s.gd" % script)):
			check(sounds["levels"].has(m.get_string(1)), "%s asks for %s" % [script, m.get_string(1)])


func test_versions_are_numbered_without_gaps() -> void:
	for key in ["blade", "hoof", "cry", "charge", "parry", "shout"]:
		check(BattleSound.versions(key).size() >= 3, "%s has several versions" % key)
	check_eq(BattleSound.versions("no_such_sound").size(), 0, "a missing sound is empty, not an error")

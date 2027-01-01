extends SceneTree
# How often the adobe houses find room, where, and how long a map takes.
func _initialize() -> void:
	var data := GameData.load_all()
	for site in ["farm", "depot", "wells"]:
		var t := Time.get_ticks_msec()
		var n := {}
		for sd in range(1, 9):
			var l: Dictionary = RegionMap.build(data, sd, "sudan", site)["layout"]
			var line := []
			for h in l["homestead"]:
				n[h["kind"]] = n.get(h["kind"], 0) + 1
				line.append("%s at %s turn %d" % [h["kind"], h["at"].get_center() / 2, h["turn"]])
			print("HOME %s %d camp %s %s" % [site, sd, l["camp"], line])
		print("HOME %s of 8: %s, %d ms a map" % [site, n, (Time.get_ticks_msec() - t) / 8])
	quit()

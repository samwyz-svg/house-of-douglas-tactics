extends SceneTree
# Holds each pose on one frozen clip frame: nothing may move. Prints the worst frame-to-frame change.
func _init() -> void:
	await process_frame
	for kind in OS.get_cmdline_user_args():
		for pose in ["aim", "kneelaim", "prone", "idle"]:
			var f = load("res://scenes/unit_figure.gd").new()
			root.add_child(f)
			f.setup(kind)
			f.hold("martini_henry")
			await process_frame
			var sk: Skeleton3D = f.skel
			var now := {}
			f._carry.modification_processed.connect(func():
				now["yaw"] = sk.get_bone_global_pose(sk.find_bone("Spine")).basis.orthonormalized()
				now["gun"] = f._carry.holder.transform.origin
				now["hand"] = sk.get_bone_global_pose(sk.find_bone("LeftHand")).origin
				now["k"] = f._carry.holder.transform.basis.x.length())
			if pose in ["aim", "kneelaim"]: f.aim(Vector3(0, 0, 1), 60.0)
			if pose == "kneelaim": f.set_stance(1)
			if pose == "prone": f.set_stance(2)
			await create_timer(1.3).timeout
			var was := {}
			var w := [0.0, 0.0, 0.0]
			var T: float = 0.4
			for i in 130:
				f.anim.seek(T, true)
				await process_frame
				if i > 10:
					w[0] = maxf(w[0], rad_to_deg(was["yaw"].get_rotation_quaternion().angle_to(now["yaw"].get_rotation_quaternion())))
					w[1] = maxf(w[1], was["gun"].distance_to(now["gun"]) / now["k"] * 1000.0)
					w[2] = maxf(w[2], was["hand"].distance_to(now["hand"]) / now["k"] * 1000.0)
				was = now.duplicate()
			print("STEADY %-16s %-9s chest %.3f deg  rifle %.3f mm  left hand %.3f mm" % [kind, pose, w[0], w[1], w[2]])
			f.queue_free()
	quit()

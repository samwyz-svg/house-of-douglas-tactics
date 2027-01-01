extends SceneTree
# How far each palm is from its place on the rifle, and how far each wrist bends, through every clip.
func _init() -> void:
	await process_frame
	var bad := 0
	for kind in OS.get_cmdline_user_args():
		for pose in ["Idle", "Walk", "Run", "aim", "kneel", "kneelaim", "prone"]:
			var f = load("res://scenes/unit_figure.gd").new()
			root.add_child(f)
			f.setup(kind)
			f.hold("martini_henry")
			await process_frame
			var m := {"bend": 0.0, "gap": 0.0, "up": 1.0, "wring": 0.0}
			var sk: Skeleton3D = f.skel
			f._carry.modification_processed.connect(func():
				var hm: Transform3D = f._carry.holder.transform
				var k: float = hm.basis.x.length()
				for h in ["Right", "Left"]:
					var hi := sk.find_bone(h + "Hand")
					var fi := sk.find_bone(h + "ForeArm")
					var hp := sk.get_bone_global_pose(hi)
					var hr := sk.get_bone_global_rest(hi)
					var t := hp.basis.orthonormalized() * hr.basis.orthonormalized().inverse()
					var d := (hr.origin - sk.get_bone_global_rest(fi).origin).normalized()
					var n: Vector3 = (t * (Vector3.DOWN - d * Vector3.DOWN.dot(d))).normalized()
					var g: Vector3 = hm * f._carry.grip_r
					var palm: Vector3 = hp.origin + t * d * (0.065 if h == "Right" else 0.045) * k + n * (0.028 if h == "Right" else 0.035) * k
					m["bend"] = maxf(m["bend"], rad_to_deg((t * d).angle_to((hp.origin - sk.get_bone_global_pose(fi).origin).normalized())))
					if h == "Left":          # nearest place on the forend he may hold
						var e0: Vector3 = hm * f._carry.grip_l
						g = Geometry3D.get_closest_point_to_segment(palm, e0, hm * (f._carry.grip_l + Vector3(0.13, 0, 0)))
					m["gap" + h[0]] = maxf(m.get("gap" + h[0], 0.0), palm.distance_to(g) / k * 100.0)
					# Twist left in the wrist: the hand's turn about the forearm, against the rest pose.
					var fb := sk.get_bone_global_pose(fi).basis.orthonormalized() * Basis(sk.get_bone_rest(hi).basis.get_rotation_quaternion())
					var q := (hp.basis.orthonormalized() * fb.inverse()).get_rotation_quaternion()
					var ax := (hp.origin - sk.get_bone_global_pose(fi).origin).normalized()
					m["wring"] = maxf(m["wring"], absf(rad_to_deg(wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ax), q.w), -PI, PI))))
					if h == "Left": m["up"] = minf(m["up"], n.dot((hm.basis * Vector3.UP).normalized())))
			if pose in ["aim", "kneelaim"]: f.aim(Vector3(0, 0, 1), 9.0)
			if pose.begins_with("kneel"): f.set_stance(1)
			if pose == "prone": f.set_stance(2)
			await create_timer(0.5).timeout
			m["bend"] = 0.0; m["wring"] = 0.0; m["gapR"] = 0.0; m["gapL"] = 0.0; m["up"] = 1.0
			if pose in ["Idle", "Walk", "Run"]: f.anim.play(pose)
			var L: float = f.anim.current_animation_length
			for i in 24:
				f.anim.seek(L * i / 24.0, true)
				await process_frame
			print("GRIP %-16s %-9s bend %3d  twist %3d  gap right %4.1f cm left %4.1f cm  left palm up %.2f" % [kind, pose, m["bend"], m["wring"], m["gapR"], m["gapL"], m["up"]])
			f.queue_free()
	quit()

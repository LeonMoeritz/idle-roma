extends SceneTree
## Plays the round of a plane (scripts/flight.gd) and stops at what a plane cannot do: a part of it below the ground, a jump in speed or direction,
## a start that takes the whole runway. godot --headless --path . --script res://tools/fly.gd [-- table]
const PARTS := [Vector3(0, 0, -0.6), Vector3(0, 0, 2.3), Vector3(5, 0.9, -2), Vector3(-5, 0.9, -2), Vector3(0, 0.5, -5), Vector3(0, 0.99, -6.9), Vector3(0, 0.5, 3.9)]      # wheels, wings, the tail from below, nose

func _init() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("path="): FileAccess.open(a.substr(5), FileAccess.WRITE).store_string(JSON.stringify(range(0, Flight.at.size(), 6).map(func(i): return [Flight.at[i].x, Flight.at[i].y, Flight.at[i].z])))
	var bad := []
	var was: Transform3D = Flight.pose(0)
	var speed := -1.0
	var air := []
	for i in range(1, int(Flight.length * 60) + 1):
		var t := i / 60.0
		var now: Transform3D = Flight.pose(t)
		for q: Vector3 in PARTS: if (now * q).y < -0.03: bad.append("%.1f s: %s is %.2f below the ground" % [t, q, -(now * q).y])
		var v := (now.origin - was.origin).length() * 60
		if speed >= 0 and absf(v - speed) > 0.6: bad.append("%.1f s: from %.1f to %.1f m/s at once" % [t, speed, v])
		var turned := rad_to_deg(now.basis.get_rotation_quaternion().angle_to(was.basis.get_rotation_quaternion())) * 60
		if turned > 75: bad.append("%.1f s: turns by %d degrees a second" % [t, turned])
		var wheels := (now * Vector3(0, 0, -0.6)).y
		if air.is_empty() or (wheels > 0.02) != air[-1][1]: air.append([t, wheels > 0.02, (now * Vector3(0, 0, -0.6)).x])
		if "table" in OS.get_cmdline_user_args() and i % 15 == 0:
			var e: Vector3 = Flight.how[int(t / Flight.STEP)]
			print("%5.1f s  x %6.1f  z %6.1f  up %5.1f  %5.1f m/s  heading %4d  nose %5.1f  bank %5.1f" % [t, now.origin.x, now.origin.z, wheels, v, rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z)])
		was = now
		speed = v
	print("at the stand from %.1f to %.1f s of %.1f" % [Flight.arrived, Flight.leaves, Flight.length])
	for a in air: print("%.1f s: %s at x = %.1f" % [a[0], "in the air" if a[1] else "on the ground", a[2]])
	if air.size() != 3 or air[2][2] > 6: bad.append("the start takes too much of the runway (it ends at 24)")
	var stand: Transform3D = Flight.pose((Flight.arrived + Flight.leaves) / 2)
	if stand.origin.distance_to(Vector3(Flight.STAND.x, 0, Flight.STAND.y)) > 0.05: bad.append("stands at %s" % stand.origin)
	was = Flight.tug(0)
	for i in range(1, int(Flight.length * 30) + 1):      # the tug: no jump, and never in the way of the plane
		var t := i / 30.0
		var now: Transform3D = Flight.tug(t)
		var plane: Transform3D = Flight.pose(t)
		var far := (now.origin - was.origin).length() * 30
		if far > 7 or rad_to_deg(now.basis.get_rotation_quaternion().angle_to(was.basis.get_rotation_quaternion())) * 30 > 130: bad.append("%.1f s: the tug jumps (%.1f m/s)" % [t, far])
		if "tug" in OS.get_cmdline_user_args() and i % 12 == 0 and t > Flight.tug_from - 0.5: print("%5.1f s  tug x %6.1f  z %5.1f  heading %4d  %4.1f m/s" % [t, now.origin.x, now.origin.z, rad_to_deg(now.basis.get_euler().y), far])
		was = now
		if t > Flight.tug_from and t < Flight.let_go + 1.5: continue
		var q := plane.affine_inverse() * now.origin
		if q.y > -1.5 and absf(q.x) < 1.2 and q.z > -7.5 and q.z < 5: bad.append("%.1f s: the plane runs into the tug (%s)" % [t, q])
	print("the tug from %.1f to %.1f s" % [Flight.tug_from, Flight.tug_from + Flight.tug_at.size() * Flight.STEP])
	for b in bad.slice(0, 12): print("FAIL ", b)
	quit(1 if bad else 0)

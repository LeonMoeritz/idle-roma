class_name Swing extends Node
## Does the same spot of the ground keep its colour while the camera goes round, up, down and away? (swing=1 in scripts/dev/pictures.gd; prints and quits)

const NET := 26               # spots along one side
var FRAMES := 72
var hold := false              # hold=1: the camera rests, and everything is compared with the first picture

var main: Node3D

func _init(m: Node3D) -> void: main = m

func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	var shot: Dictionary = main.pictures.shot
	FRAMES = maxi(int(shot.swing), 2) if int(shot.swing) > 1 else 72
	hold = shot.has("hold")
	var cam: Object = main.camera
	var from: Dictionary = cam.now.duplicate()
	var wide: float = from.dist * 0.5
	var spots: Array[Vector3] = []
	for i in NET * NET:
		var x: float = from.x + (float(i % NET) / (NET - 1) - 0.5) * wide
		var z: float = from.z + (float(i / NET) / (NET - 1) - 0.5) * wide
		spots.append(Vector3(x, Relief.rise(x, z) + 0.13, z))
	var seen: Array[PackedFloat32Array] = []
	var lit: Array[Vector3] = []
	for n in FRAMES:
		var t := float(n) / FRAMES
		if not hold:
			cam.aim.az = from.az + TAU * t
			cam.aim.dist = from.dist * (1 + 0.35 * sin(TAU * t * 2))
			cam.aim.tilt = clampf(from.tilt + 0.3 * sin(TAU * t * 3), 0.45, 1.2)
			for k in cam.now: cam.now[k] = cam.aim[k]
		for i in int(shot.get("still", "1")): await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		var eye := get_viewport().get_camera_3d()
		var row := PackedFloat32Array()
		for p in spots:
			var u := eye.unproject_position(p) * Vector2(pic.get_size()) / get_viewport().get_visible_rect().size
			row.append(-1.0 if u.x < 1 or u.y < 1 or u.x >= pic.get_width() - 1 or u.y >= pic.get_height() - 1 else pic.get_pixelv(Vector2i(u)).get_luminance())
		seen.append(row)
		lit.append(Vector3(Weather.gloom, Weather.damp, 1.0 if main.plate.shown else 0.0))
		if shot.has("keep"): pic.save_png("%s_%02d.png" % [shot.keep, n])
	var usual := PackedFloat32Array()
	for i in spots.size():
		if hold:
			usual.append(seen[0][i])
			continue
		var all: Array[float] = []
		for row in seen: if row[i] >= 0: all.append(row[i])
		all.sort()
		usual.append(all[all.size() / 2] if all.size() > FRAMES / 3 else -1.0)
	var worst := 0.0
	for n in FRAMES:
		var off: Array[float] = []
		for i in spots.size(): if seen[n][i] >= 0 and usual[i] > 0.02: off.append(seen[n][i] / usual[i])
		off.sort()
		var mid: float = off[off.size() / 2] if off.size() > 20 else 1.0
		worst = maxf(worst, absf(mid - 1))
		var s: Sunlight = main.sunlight
		print("swing %02d: %.3f of the usual light, %d %% of the spots much darker, gloom %.2f, damp %.2f, resting %s, sun %s" % [n, mid, 100 * off.filter(func(v): return v < 0.72).size() / maxi(1, off.size()), lit[n].x, lit[n].y, lit[n].z > 0, s.held])
	print("swing: the light of the ground changes by up to %.1f %%" % (worst * 100))
	get_tree().quit()

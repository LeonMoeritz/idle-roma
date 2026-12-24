# For tools/clash.py: every triangle of the still city with the name of what it belongs to. Files $OUT.bin (nine floats and a number each) and $OUT.txt (the names).
# cp tools/clash.gd models/_x.gd && OUT=/tmp/clash godot --headless --path . --script res://models/_x.gd -- rome ; rm models/_x.gd
extends SceneTree

func _init() -> void:
	var city: String = OS.get_cmdline_user_args()[0]
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
	var out := PackedFloat32Array()
	var names := []
	for q in d.statics: names.append([q.name, Transform3D()])
	for n in ["cafes", "gelato", "lamps", "bus_stops"]: names.append([n, Transform3D()])
	for s in d.sites: for k in ["_5", "_line5", "_desk", "_fast"]: names.append([s + k, Transform3D(Basis(Vector3.UP, d.sites[s].ry), Vector3(d.sites[s].x, 0, d.sites[s].z)) if k == "_5" else Transform3D()])
	if d.has("service"): names.append(["service_3", Transform3D(Basis(Vector3.UP, d.service.ry), Vector3(d.service.x, 0, d.service.z))])
	for q in d.transit: names.append([q.id + "_5", Transform3D()])
	for t in d.trees:
		if t.name.begins_with("around"): continue
		for i in t.at.size() / 16:
			var a: Array = t.at.slice(i * 16, i * 16 + 16)
			names.append([t.name, Transform3D(Vector3(a[0], a[1], a[2]), Vector3(a[4], a[5], a[6]), Vector3(a[8], a[9], a[10]), Vector3(a[12], a[13], a[14]))])
	for q in d.get("parked", []):
		for i in q.at.size() / 16:
			var a: Array = q.at.slice(i * 16, i * 16 + 16)
			names.append(["../car_" + q.car, Transform3D(Vector3(a[0], a[1], a[2]), Vector3(a[4], a[5], a[6]), Vector3(a[8], a[9], a[10]), Vector3(a[12], a[13], a[14]))])
	for n in names.size():
		var file := ("res://models/%s/%s.res" % [city, names[n][0]]).simplify_path()
		if not ResourceLoader.exists(file): continue
		var m = load(file)
		if not m is Mesh: continue
		var at: Transform3D = names[n][1]
		for s in m.get_surface_count():
			var a: Array = m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for t in range(0, idx.size(), 3):
				for k in 3:
					var p: Vector3 = at * v[idx[t + k]]
					out.append(p.x); out.append(p.y); out.append(p.z)
				out.append(n)
	# the poles of the lights stand where data/<city>_streets.json has them, not where the old model does
	var streets = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s_streets.json" % city))
	for j in (streets.signals if streets else []): for arm in j.arms: for k in ["post", "twin"]:
		if not arm.get(k): continue
		var p := Vector3(arm[k][0], 0.1, arm[k][1])
		for i in 4:
			var a := p + Vector3(0.09, 0, 0).rotated(Vector3.UP, i * PI / 2)
			var b := p + Vector3(0.09, 0, 0).rotated(Vector3.UP, i * PI / 2 + PI / 2)
			for q in [a, b, b + Vector3(0, 2.5, 0), a, b + Vector3(0, 2.5, 0), a + Vector3(0, 2.5, 0)]:
				out.append(q.x); out.append(q.y); out.append(q.z)
				if (out.size() + 1) % 10 == 0: out.append(names.size())
	names.append(["signals", null])
	var f := FileAccess.open(OS.get_environment("OUT") + ".bin", FileAccess.WRITE)
	f.store_buffer(out.to_byte_array())
	f.close()
	f = FileAccess.open(OS.get_environment("OUT") + ".txt", FileAccess.WRITE)
	for n in names: f.store_line(n[0])
	f.close()
	quit()

# What stands in a city between knee and head, as triangles seen from above, for tools/life.py: x, z, x, z, x, z as floats.
# ROOF=/tmp/roof.bin: also what is above their heads (2 to 6.5 metres), where people take shelter from the rain.
# tools/ is hidden from Godot, so:
# cp tools/solid.gd models/_t.gd && OUT=/tmp/solid.bin godot --headless --path . --script res://models/_t.gd -- rome ; rm models/_t.gd
extends SceneTree

func _init() -> void:
	var city: String = OS.get_cmdline_user_args()[0]
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
	var out := PackedFloat32Array()
	var roof := PackedFloat32Array()
	var names := []
	for q in d.statics: names.append(q.name)
	for n in ["cafes", "gelato", "lamps", "lights", "bus_stops", "plots", "signals", "metro", "rail", "islands", "outer_harbour"]: names.append(n)
	for s in d.sites: for k in ["_5", "_frame"]: names.append(s + k)
	for s in ["airport_5", "parking_5", "termini_5"]: names.append(s)
	for n: String in names:
		var at := Transform3D()
		var who := n.get_slice("_", 0)
		if d.sites.has(who): at = Transform3D(Basis(Vector3.UP, d.sites[who].ry), Vector3(d.sites[who].x, 0, d.sites[who].z))
		for q in d.transit: if q.id == who: at = Transform3D(Basis(Vector3.UP, q.ry), Vector3(q.x, 0, q.z))
		if not ResourceLoader.exists("res://models/%s/%s.res" % [city, n]):
			continue
		var m = load("res://models/%s/%s.res" % [city, n])
		if not m is Mesh: continue
		for s in m.get_surface_count():
			var a: Array = m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for t in range(0, idx.size(), 3):
				var p: Vector3 = at * v[idx[t]]
				var q: Vector3 = at * v[idx[t + 1]]
				var r: Vector3 = at * v[idx[t + 2]]
				if minf(p.y, minf(q.y, r.y)) > 1.95 and maxf(p.y, maxf(q.y, r.y)) < 6.5:
					for w in [p.x, p.z, q.x, q.z, r.x, r.z]: roof.append(w)
				if minf(p.y, minf(q.y, r.y)) > 2.2 or maxf(p.y, maxf(q.y, r.y)) < 0.25: continue
				for w in [p.x, p.z, q.x, q.z, r.x, r.z]: out.append(w)
	for t in d.trees:
		if t.name.begins_with("around"): continue
		for i in t.at.size() / 16:
			var x: float = t.at[i * 16 + 12]
			var z: float = t.at[i * 16 + 14]
			for w in [x - .3, z - .3, x + .3, z - .3, x, z + .3]: out.append(w)
	for q in d.get("parked", []):
		for i in q.at.size() / 16:
			var mid := Vector2(q.at[i * 16 + 12], q.at[i * 16 + 14])
			var ahead := Vector2(q.at[i * 16 + 8], q.at[i * 16 + 10]) * 1.45
			var side := Vector2(q.at[i * 16], q.at[i * 16 + 2]) * 0.8
			for c: Vector2 in [ahead + side, ahead - side, -ahead - side, ahead + side, -ahead - side, side - ahead]: out.append_array([mid.x + c.x, mid.y + c.y])
	var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
	f.store_buffer(out.to_byte_array())
	f.close()
	print(out.size() / 6)
	if OS.has_environment("ROOF"):
		f = FileAccess.open(OS.get_environment("ROOF"), FileAccess.WRITE)
		f.store_buffer(roof.to_byte_array())
		f.close()
		print(roof.size() / 6)
	quit()

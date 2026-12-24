# What stands around the parks of a city, as triangles (x, y, z three times, floats), for tools/parks.py.
# tools/ is hidden from Godot, so: cp tools/park_near.gd models/_n.gd && OUT=/tmp/near.bin godot --headless --path . --script res://models/_n.gd -- rome 84 -55 20 ; rm models/_n.gd*
# (the city, the middle of the part to look at, how far from it)
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var city: String = a[0]
	var mid := Vector2(float(a[1]), float(a[2]))
	var far := float(a[3])
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
	var out := PackedFloat32Array()
	var names: Array = d.statics.map(func(q): return q.name)
	for n in ["park", "cafes", "gelato", "lamps", "lights", "bus_stops", "plots", "signals"]: if n not in names: names.append(n)
	for s in d.sites: for k in ["_5", "_frame"]: names.append(s + k)
	for n: String in names:
		var at := Transform3D()
		var who := n.get_slice("_", 0)
		if d.sites.has(who): at = Transform3D(Basis(Vector3.UP, d.sites[who].ry), Vector3(d.sites[who].x, 0, d.sites[who].z))
		var file := "res://models/%s/%s.res" % [city, n]
		if not ResourceLoader.exists(file): continue
		var m = load(file)
		if not m is Mesh: continue
		for s in m.get_surface_count():
			var q: Array = m.surface_get_arrays(s)
			var v: PackedVector3Array = q[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = q[Mesh.ARRAY_INDEX] if q[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for t in range(0, idx.size(), 3):
				var p := [at * v[idx[t]], at * v[idx[t + 1]], at * v[idx[t + 2]]]
				if not p.any(func(w: Vector3): return Vector2(w.x, w.z).distance_to(mid) < far): continue
				for w: Vector3 in p: out.append_array([w.x, w.y, w.z])
	for t in d.trees:
		if t.name.begins_with("around"): continue
		for i in t.at.size() / 16:
			var x: float = t.at[i * 16 + 12]
			var z: float = t.at[i * 16 + 14]
			if Vector2(x, z).distance_to(mid) < far: out.append_array([x - .3, 0, z - .3, x + .3, 2, z - .3, x, 1, z + .3])
	var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
	f.store_buffer(out.to_byte_array())
	f.close()
	print(out.size() / 9, " triangles")
	quit()

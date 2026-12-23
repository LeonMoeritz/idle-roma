# The opposite of tools/build_models.gd: writes the still models of a city back to tools/raw/<city>/ as triangles, so that the town around
# the centre can be built anew (`python3 tools/outskirts.py again rome`) without exporting the whole city from the web version.
# tools/ is hidden from Godot, so:
# cp tools/raw_again.gd models/_a.gd && godot --headless --path . --script res://models/_a.gd -- rome ; rm models/_a.gd*
extends SceneTree

func _init() -> void:
	for city in OS.get_cmdline_user_args():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
		var to := ProjectSettings.globalize_path("res://tools/raw/%s/again/" % city)
		DirAccess.make_dir_recursive_absolute(to)
		var names: Array = d.statics.map(func(q): return q.name)
		for n: String in names + ["cafes", "gelato", "bus_stops", "lights", "around_ground"]:
			var path := "res://models/%s/%s.res" % [city, n]
			if not ResourceLoader.exists(path): continue
			var out := PackedFloat32Array([0])
			var m: Mesh = load(path)
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
				var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
				for i in idx: out.append_array([v[i].x, v[i].y, v[i].z, c[i].r, c[i].g, c[i].b, uv[i].x, uv[i].y, 0])
			out[0] = (out.size() - 1) / 9
			FileAccess.open(to + n + ".bin", FileAccess.WRITE).store_buffer(out.to_byte_array())
		print(city, ": ", names.size(), " still models")
	quit()

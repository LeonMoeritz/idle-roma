# Makes models/globe_*.res out of what tools/globe.py has written:
# cp tools/globe.gd models/_g.gd && godot --headless --path . --script res://models/_g.gd ; rm models/_g.gd*
extends SceneTree

func _init() -> void:
	for part in ["land", "sea", "clouds", "lights"]:
		var raw := FileAccess.get_file_as_bytes("res://tools/raw/globe/%s.bin" % part)
		var n := raw.decode_u32(0)
		var t := raw.decode_u32(4)
		var at := raw.slice(8, 8 + n * 12).to_float32_array()
		var places := PackedVector3Array()
		var colors := PackedColorArray()
		for i in n:
			places.append(Vector3(at[i * 3], at[i * 3 + 1], at[i * 3 + 2]))
			var o := 8 + n * 12 + i * 4
			colors.append(Color8(raw[o], raw[o + 1], raw[o + 2], raw[o + 3]))
		var index := raw.slice(8 + n * 16, 8 + n * 16 + t * 12).to_int32_array()
		for i in range(0, index.size(), 3):      # Godot draws clockwise triangles
			var k := index[i + 1]
			index[i + 1] = index[i + 2]
			index[i + 2] = k
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = places
		a[Mesh.ARRAY_COLOR] = colors
		a[Mesh.ARRAY_INDEX] = index
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		ResourceSaver.save(m, "res://models/globe_%s.res" % part, ResourceSaver.FLAG_COMPRESS)
		print(part, " ", FileAccess.get_file_as_bytes("res://models/globe_%s.res" % part).size(), " bytes")
	quit()

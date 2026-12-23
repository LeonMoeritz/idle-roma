# Takes the houses off the plot of the city service ("service" in data/<city>.json): out of models/<city>/plots.res.
# Run once after tools/build_models.gd has made that file, and tools/tile_models.gd afterwards. tools/ is hidden from Godot, so:
# cp tools/clear_plot.gd models/_p.gd && godot --headless --path . --script res://models/_p.gd ; rm models/_p.gd
extends SceneTree

const HALF := Vector2(5.0, 4.0)      # half the plot, with its eaves

func _init() -> void:
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for city: String in world.cities:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
		var inv := Transform3D(Basis(Vector3.UP, d.service.ry), Vector3(d.service.x, 0, d.service.z)).affine_inverse()
		var path := "res://models/%s/plots.res" % city
		var m: ArrayMesh = load(path)
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var keep := PackedInt32Array()
		var all: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, all.size(), 3):
			var p := inv * ((v[all[t]] + v[all[t + 1]] + v[all[t + 2]]) / 3.0)
			if absf(p.x) > HALF.x or absf(p.z) > HALF.y: keep.append_array(all.slice(t, t + 3))
		a[Mesh.ARRAY_INDEX] = keep
		var done := ArrayMesh.new()
		done.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		ResourceSaver.save(done, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d of %d triangles taken away" % [city, (all.size() - keep.size()) / 3, all.size() / 3])
	quit()

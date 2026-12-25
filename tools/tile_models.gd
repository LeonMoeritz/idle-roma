# Cuts the still part of each city (the static*.res meshes, plots, edge, and the ground around it) into square tiles, so Godot only draws
# and shadows the tiles the camera can see. Run after build_models.gd; tools/ is hidden from Godot, so:
# cp tools/tile_models.gd models/_t.gd && godot --headless --path . --script res://models/_t.gd [city ...] ; rm models/_t.gd
# Writes models/<city>/town.scn: one MeshInstance3D per tile and shadow setting, all with the same arrays as before.
extends SceneTree

var CELL := 32.0   # metres; bigger = fewer draw calls, smaller = less drawn outside the picture
const AROUND := 64.0   # the same for the ground around the city, which is seen from further away

func _init() -> void:
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var only := OS.get_cmdline_user_args()
	for city: String in world.cities:
		if not only.is_empty() and not only.has(city): continue
		_tile(city)
	quit()

func _tile(city: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
	var buckets := {}   # "i,j,cast" -> {v, n, c, uv, uv2, idx, map}
	var before := 0
	for q in data.statics + [{"name": "around_ground", "cast": false}]:
		var cell := AROUND if q.name == "around_ground" else CELL * 2 if q.has("project") else CELL
		var up := "res://models/%s/up_%s.res" % [city, q.name]      # laid onto a mountain (tools/relief.sh)
		var m: Mesh = load(up if ResourceLoader.exists(up) else "res://models/%s/%s.res" % [city, q.name])
		if ResourceLoader.exists(up): DirAccess.remove_absolute(ProjectSettings.globalize_path(up))
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			before += idx.size() / 3
			for t in range(0, idx.size(), 3):
				var mid := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
				var key := "%s%d,%d,%d" % ["g" if q.name == "around_ground" else "p_%s_" % q.project if q.has("project") else "", floori(mid.x / cell), floori(mid.z / cell), 1 if q.cast else 0]
				if not buckets.has(key):
					buckets[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "idx": PackedInt32Array(), "map": {}}
				var b: Dictionary = buckets[key]
				for k in 3:
					var src: int = idx[t + k]
					var id := "%s:%d:%d" % [q.name, s, src]
					if not b.map.has(id):
						b.map[id] = b.v.size()
						b.v.append(v[src])
						b.n.append(a[Mesh.ARRAY_NORMAL][src] if a[Mesh.ARRAY_NORMAL] != null else Vector3.UP)
						b.c.append(a[Mesh.ARRAY_COLOR][src] if a[Mesh.ARRAY_COLOR] != null else Color.WHITE)
						b.uv.append(a[Mesh.ARRAY_TEX_UV][src] if a[Mesh.ARRAY_TEX_UV] != null else Vector2.ZERO)
						b.uv2.append(a[Mesh.ARRAY_TEX_UV2][src] if a[Mesh.ARRAY_TEX_UV2] != null else Vector2.ZERO)
					b.idx.append(b.map[id])
	var root := Node3D.new()
	root.name = "Town"
	var after := 0
	var keys := buckets.keys()
	keys.sort()
	for key: String in keys:
		var b: Dictionary = buckets[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = b.v
		arrays[Mesh.ARRAY_NORMAL] = b.n
		arrays[Mesh.ARRAY_COLOR] = b.c
		arrays[Mesh.ARRAY_TEX_UV] = b.uv
		arrays[Mesh.ARRAY_TEX_UV2] = b.uv2
		arrays[Mesh.ARRAY_INDEX] = b.idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		after += b.idx.size() / 3
		var node := MeshInstance3D.new()
		node.name = "t" + key.replace(",", "_").replace("-", "m")
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key.ends_with(",1") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
		node.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	ResourceSaver.save(scene, "res://models/%s/town.scn" % city, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles in %d tiles (%d before)" % [city, after, keys.size(), before])
	root.free()

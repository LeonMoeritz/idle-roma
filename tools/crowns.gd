# Gives every tree and bush of a town a number of its own (UV2.x, from 0 to 1), the same for its whole crown, so that the seasons paint a
# crown as one: in autumn it is red or yellow, in spring it blossoms or not ("leafy" in shaders/lowpoly.gdshaderinc). Part of tools/make_city.sh, after
# tools/tile_models.gd: cp tools/crowns.gd models/_k.gd && godot --headless --path . --script res://models/_k.gd [-- city ...] ; rm models/_k.gd
extends SceneTree

const SAME := 1.15      # metres: crowns with their middles so close to each other belong to one tree

func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for city in DirAccess.get_directories_at("res://models"):
		var path := "res://models/%s/town.scn" % city
		if ResourceLoader.exists(path) and (only.is_empty() or only.has(city)): _town(city, path)
	quit()

func _town(city: String, path: String) -> void:
	var root: Node = load(path).instantiate()
	var tiles := root.get_children().filter(func(n): return n is MeshInstance3D and n.mesh is ArrayMesh)
	var all := []                       # the arrays of each tile
	var up := PackedInt32Array()        # corner -> another corner of the same crown
	var at := {}                        # place -> its number in up
	var spots: Array[Vector3] = []
	for t: MeshInstance3D in tiles:     # a crown may lie across the edge of a tile
		var a: Array = t.mesh.surface_get_arrays(0)
		all.append(a)
		if a[Mesh.ARRAY_TEX_UV] == null: continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3):
			if not (_leaf(uv[ix[i]]) or _leaf(uv[ix[i + 1]]) or _leaf(uv[ix[i + 2]])): continue
			var first := -1
			for k in 3:
				var p := v[ix[i + k]]
				var key := Vector3i((p * 200).round())
				if not at.has(key):
					at[key] = up.size()
					up.append(up.size())
					spots.append(p)
				var r := _root(up, at[key])
				if first < 0: first = r
				else: up[r] = first
	# the middle of each piece, then the pieces of one tree together, the largest first
	var piece := {}
	for i in up.size():
		var r := _root(up, i)
		var q: Array = piece.get_or_add(r, [Vector2.ZERO, 0])
		q[0] += Vector2(spots[i].x, spots[i].z)
		q[1] += 1
	var order := piece.keys()
	order.sort_custom(func(a, b): return piece[a][1] > piece[b][1] or piece[a][1] == piece[b][1] and a < b)
	var near := {}
	var number := {}
	var trees := 0
	for r: int in order:
		var m: Vector2 = piece[r][0] / piece[r][1]
		var cell := Vector2i((m / SAME).floor())
		var mine := -1.0
		for x in range(-1, 2):
			for y in range(-1, 2):
				for q: Array in near.get(cell + Vector2i(x, y), []):
					if mine < 0 and q[0].distance_to(m) < SAME: mine = q[1]
		if mine < 0:
			mine = 0.01 + 0.98 * fposmod(trees * 0.618034 + 0.3, 1.0)
			trees += 1
			near.get_or_add(cell, []).append([m, mine])
		number[r] = mine
	for i in tiles.size():
		var a: Array = all[i]
		if a[Mesh.ARRAY_TEX_UV] == null: continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var some := false
		for k in v.size():
			if not _leaf(uv[k]): continue
			uv2[k] = Vector2(number[_root(up, at[Vector3i((v[k] * 200).round())])], 0)
			some = true
		if not some: continue
		a[Mesh.ARRAY_TEX_UV2] = uv2
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		tiles[i].mesh = m
	var scene := PackedScene.new()
	scene.pack(root)
	ResourceSaver.save(scene, path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d trees and bushes" % [city, trees])
	root.free()

func _leaf(uv: Vector2) -> bool: return uv.x > 0.0 and uv.x < 0.05

func _root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i: i = up[i]
	return i

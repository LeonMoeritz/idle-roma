extends SceneTree
## Which beams of light (extras.towers) have no lamp under them any more? Houses go again after they were built (tools/hotels.gd).
## Prints their numbers for tools/beams.py: godot --headless --path . --script res://tools/beams.gd -- <city> | python3 tools/beams.py <city>
func _init() -> void:
	var city: String = OS.get_cmdline_user_args()[0]
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city)).extras.get("towers", [])
	var hits := PackedInt32Array()
	hits.resize(all.size())
	var root: Node = null if all.is_empty() else (load("res://models/%s/town.scn" % city) as PackedScene).instantiate()
	for n: MeshInstance3D in (root.find_children("*", "MeshInstance3D", true, false) if root else []):
		if n.mesh == null: continue
		for s in n.mesh.get_surface_count():
			for p: Vector3 in n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if p.y + n.position.y < 6: continue
				var q := n.transform * p
				for i in all.size():
					if absf(q.y - all[i][1] + 0.4) < 0.35 and absf(q.x - all[i][0]) < 0.6 and absf(q.z - all[i][2]) < 0.6: hits[i] += 1
	var bare := []
	for i in all.size(): if hits[i] < 20: bare.append(i)
	print("bare beams: ", JSON.stringify(bare))
	if root: root.free()
	quit()

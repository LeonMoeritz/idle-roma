# Writes out every triangle of the still city that lies more or less flat near the ground, for tools/flicker.py.
#   godot --headless --path . --script res://tools/flicker.gd -- <folder> <city>...      (tools is not imported: copy it to models/ first)
extends SceneTree

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for c in args.slice(1):
		var out := PackedFloat32Array()
		var town: Node3D = load("res://models/%s/town.scn" % c).instantiate()
		for t in town.get_children():
			if not t is MeshInstance3D or not t.mesh: continue
			for s in t.mesh.get_surface_count():
				var a: Array = t.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = t.transform * (a[0] as PackedVector3Array)
				var k: PackedColorArray = a[3]
				var ix: PackedInt32Array = a[12] if a[12] else PackedInt32Array(range(v.size()))
				for i in range(0, ix.size(), 3):
					var A := v[ix[i]]
					var B := v[ix[i + 1]]
					var C := v[ix[i + 2]]
					var n := (B - A).cross(C - A)
					if n.length() < 1e-7 or n.normalized().y > -0.85: continue
					var q := k[ix[i]]
					out.append_array([A.x, A.y, A.z, B.x, B.y, B.z, C.x, C.y, C.z, q.r, q.g, q.b])
		town.free()
		var f := FileAccess.open("%s/%s.flat" % [args[0], c], FileAccess.WRITE)
		f.store_buffer(out.to_byte_array())
		print(c, " ", out.size() / 12, " flat triangles")
	quit()

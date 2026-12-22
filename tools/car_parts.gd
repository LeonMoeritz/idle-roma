# Marks the parts of the cars that do something, so that the shader (TINTED in lowpoly.gdshaderinc) can find them, and gives
# each car its four indicators. Run it after the car models were built anew (tools/build_models.gd), before weld_models.gd:
# cp tools/car_parts.gd models/_k.gd && godot --headless --path . --script res://models/_k.gd ; rm models/_k.gd
# UV2.y says what a corner belongs to: 1 = left indicators, 2 = right ones, 3 = tail light,
#   from 20 on = front wheel. That turns about a line through x = -2 - UV2.x, z = UV2.y - 40.
extends SceneTree

const AMBER := Color("#f08a1d")

func _init() -> void:
	for kind in ["cinque", "berlina", "taxi", "van", "ape"]: _car("res://models/car_%s.res" % kind)
	quit()

func _car(path: String) -> void:
	var m: ArrayMesh = load(path)
	if m.has_meta("ready"):
		print(path, " is welded already: start from the model as it was built")
		return
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var tyre := func(i: int) -> bool: return absf(c[i].r - 0.247) < 0.02 and absf(c[i].g - 0.257) < 0.02 and absf(c[i].b - 0.32) < 0.02
	# the front wheels: by the side they are on, a three-wheeler has one in the middle
	var wheels := {}
	for i in v.size():
		if not tyre.call(i) or v[i].z < 0: continue
		var side := 0 if path.contains("ape") else int(signf(v[i].x))
		if not wheels.has(side): wheels[side] = AABB(v[i], Vector3.ZERO)
		wheels[side] = wheels[side].expand(v[i])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var turned := 0
	var ends := AABB(v[0], Vector3.ZERO)
	var lamp := {}          # where the lights are, in front and behind
	for t in range(0, ix.size(), 3):
		var mark := Vector2.INF
		for side in wheels:
			var b: AABB = wheels[side].grow(0.03)
			if range(3).all(func(k): return b.has_point(v[ix[t + k]])) and (tyre.call(ix[t]) or absf(c[ix[t]].r - 0.91) < 0.02 and c[ix[t]].b > c[ix[t]].g):
				mark = Vector2(-2 - b.get_center().x, 40 + b.get_center().z)
				turned += 1
		if mark == Vector2.INF and absf(uv[ix[t]].y - 0.25) < 0.01: mark = Vector2(0, 3)
		for k in 3:
			var i := ix[t + k]
			if uv[i].y > 0.2 and v[i].y < 0.8:
				var end := 1 if v[i].z > 0 else -1
				if not lamp.has(end): lamp[end] = AABB(v[i], Vector3.ZERO)
				lamp[end] = lamp[end].expand(v[i])
			ends = ends.expand(v[i])
			st.set_normal(a[Mesh.ARRAY_NORMAL][i])
			st.set_color(c[i])
			st.set_uv(uv[i])
			st.set_uv2(uv2[i] if mark == Vector2.INF else mark)
			st.add_vertex(v[i])
	for end: int in [1, -1]:
		# outside of the lights, round the corner of the car; without lights on the corner itself
		var b: AABB = lamp.get(end, AABB(Vector3(-0.5, 0.48, end * 1.16), Vector3(1.0, 0.16, 0)))
		var x := b.end.x + 0.05 if b.end.x > 0.3 else 0.44
		var z := b.end.z if end > 0 else b.position.z
		for side: int in [1, -1]: _box(st, Vector3(side * x, b.get_center().y, z - end * 0.08), Vector3(0.15, 0.17, 0.19), Vector2(0, 1 if side > 0 else 2))
	st.index()
	ResourceSaver.save(st.commit(), path, ResourceSaver.FLAG_COMPRESS)
	print(path, ": ", wheels.size(), " front wheels, ", turned, " triangles, lights ", lamp)

func _box(st: SurfaceTool, at: Vector3, size: Vector3, mark: Vector2) -> void:
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1
			var w := n.cross(u)
			var q := [n - u - w, n + u - w, n + u + w, n - u + w]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.set_color(AMBER)
				st.set_uv(Vector2.ZERO)
				st.set_uv2(mark)
				st.add_vertex(at + q[k] * size / 2)

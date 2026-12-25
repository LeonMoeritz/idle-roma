# The three clouds all cities share: heaps of low-poly balls on a flat base, 14 m long, white above and blue-grey below. What lies within another ball is left out.
# cp tools/clouds.gd models/_f.gd && godot --headless --path . --script res://models/_f.gd ; rm models/_f.gd
# scripts/main.gd hangs them over the hills (_fly), where data/<city>.json `clouds` says.
extends SceneTree

const LIGHT := Color("#e6edf6")
const SHADE := Color("#8499bd")
const GLOW := 0.08      # a little light of their own, so that they stay soft

func _init() -> void:
	for kind in 3: _cloud(kind)
	quit()

func _cloud(kind: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11 + kind * 7
	var balls := []
	var top := dice.randf_range(-1.6, 1.6)       # where it is highest
	for i in 7:
		var x := (i - 3) * 1.95 + dice.randf_range(-0.4, 0.4)
		balls.append([Vector3(x, 0.35, dice.randf_range(-0.5, 0.5)), (1.25 + 1.5 * exp(-pow((x - top) / 3.4, 2))) * dice.randf_range(0.92, 1.1)])
	for i in 6: balls.append([Vector3((i % 3 - 1) * 3.1 + dice.randf_range(-0.7, 0.7), 0.1, (1 if i > 2 else -1) * dice.randf_range(1.5, 2.1)), dice.randf_range(1.15, 1.75)])
	for i in 3: balls.append([Vector3(top + (i - 1) * 1.7, 2.0 + dice.randf_range(-0.3, 0.4) - absf(i - 1) * 0.5, dice.randf_range(-0.6, 0.6)), dice.randf_range(1.2, 1.6)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for b in balls:
		var turn := Basis(Vector3(dice.randf(), dice.randf(), dice.randf()).normalized(), dice.randf() * TAU)
		for f in _faces():
			var p: Array = f.map(func(q: Vector3) -> Vector3:
				var v: Vector3 = b[0] + turn * q * b[1] * Vector3(1, 0.82, 1)
				v.y = maxf(v.y, -0.35)
				return v)
			var face: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
			if face.length() < 0.001 or balls.any(func(o) -> bool: return o != b and p.all(func(v: Vector3) -> bool: return ((v - o[0]) / Vector3(1, 0.82, 1)).length() < o[1] * 0.97)): continue
			face = face.normalized()
			var mid: Vector3 = (p[0] + p[1] + p[2]) / 3
			if face.dot(mid - b[0]) < 0:
				p.reverse()
				face = -face
			var tone := SHADE.lerp(LIGHT, clampf(0.25 + smoothstep(-0.3, 2.2, mid.y) * 0.55 + face.y * 0.35 + dice.randf_range(-0.04, 0.04), 0, 1))
			for v: Vector3 in p:
				st.set_normal(face)
				st.set_color(tone)
				st.set_uv(Vector2(0, GLOW))
				st.add_vertex(v)
			n += 1
	ResourceSaver.save(st.commit(), "res://models/cloud%d.res" % kind, ResourceSaver.FLAG_COMPRESS)
	print("cloud", kind, " ", n, " triangles")

## The 80 faces of a ball: an icosahedron, every face cut into four
func _faces() -> Array:
	var t := (1 + sqrt(5.0)) / 2
	var v := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)].map(func(q: Vector3) -> Vector3: return q.normalized())
	var out := []
	for f in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		var a: Vector3 = v[f[0]]
		var b: Vector3 = v[f[1]]
		var c: Vector3 = v[f[2]]
		var ab := (a + b).normalized()
		var bc := (b + c).normalized()
		var ca := (c + a).normalized()
		out.append_array([[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]])
	return out

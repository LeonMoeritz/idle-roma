class_name Roses extends Object
## The roses Matteo sells: his bunch, and the one somebody has bought.

## Roses held in front of the body, with the arm that holds them if sleeve is set. Same size and origin as a person.
static func bunch(n: int, sleeve: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hand := Vector3(0.27, 0.2, 0.36)
	if sleeve: _block(st, Vector3(0.27, 0.27, 0.16), Vector3(0.13, 0.13, 0.36), Color("#2a2a33"))
	_block(st, hand, Vector3(0.13, 0.13, 0.12), Color("#e8b48a"))
	for i in n:
		var a := i * 2.4
		var r := 0.0 if i == 0 else 0.13 + 0.02 * (i % 2)
		var top := hand + Vector3(cos(a) * r, 0.42 - r * 0.5, 0.06 + sin(a) * r)
		var mid := (hand + top) / 2
		_block(st, mid, Vector3(0.03, 0.4, 0.03), Color("#3f8a3a"))
		_block(st, top, Vector3(0.13, 0.12, 0.13), Color("#e0213a") if i % 3 else Color("#f0384f"))
		_block(st, top + Vector3(0, 0.07, 0), Vector3(0.08, 0.05, 0.08), Color("#b3142b"))
	return st.commit()

static func _block(st: SurfaceTool, c: Vector3, s: Vector3, color: Color) -> void:
	var q := func(a: Vector3, b: Vector3, d: Vector3, e: Vector3):
		for v in [a, b, d, a, d, e]:
			st.set_color(color)
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2.ZERO)
			st.set_normal(Vector3.UP)
			st.add_vertex(c + v * s / 2)
	for k in [1.0, -1.0]:
		q.call(Vector3(-1, k, -1), Vector3(1, k, -1), Vector3(1, k, 1), Vector3(-1, k, 1))
		q.call(Vector3(k, -1, -1), Vector3(k, 1, -1), Vector3(k, 1, 1), Vector3(k, -1, 1))
		q.call(Vector3(-1, -1, k), Vector3(1, -1, k), Vector3(1, 1, k), Vector3(-1, 1, k))

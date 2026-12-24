class_name Relief
## How high the city lies. Only Bad Gastein has mountains it is built into; everywhere else the ground is flat and nothing here does anything.
## Ways, streets, queues, taps: all the game knows is the flat city. The height is added where something is drawn: tools/relief.py has done it
## for the still city, shaders/rise.gdshaderinc does it for what moves in a MultiMesh, and rise() is for what a script puts somewhere.
## The ground is a net of triangles, S metres wide, and exactly flat in each of them.

static var on := false
static var S := 4.0
static var half := 200.0
static var n := 0
static var h := PackedFloat32Array()

## Another city: call it as soon as Game.data is there.
static func enter() -> void:
	on = Game.data.has("rise")
	h.clear()
	if not on:
		RenderingServer.global_shader_parameter_set("g_rise", Vector4.ZERO)
		return
	S = Game.data.rise.S
	half = Game.data.rise.half
	n = int(Game.data.rise.n)
	var raw := FileAccess.get_file_as_bytes("res://data/%s_rise.bin" % Game.city)
	h.resize(n * n)
	for i in n * n: h[i] = raw.decode_u16(i * 2) / 100.0
	RenderingServer.global_shader_parameter_set("g_relief", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, h.to_byte_array())))
	RenderingServer.global_shader_parameter_set("g_rise", Vector4(S, half, n, 1))

static func rise(x: float, z: float) -> float:
	if not on: return 0.0
	var a := clampf((x + half) / S, 0, n - 1.001)
	var b := clampf((z + half) / S, 0, n - 1.001)
	var i := int(a)
	var j := int(b)
	a -= i
	b -= j
	var k := j * n + i
	if a + b > 1: return h[k + n + 1] * (a + b - 1) + h[k + 1] * (1 - b) + h[k + n] * (1 - a)
	return h[k] * (1 - a - b) + h[k + 1] * a + h[k + n] * b

## The same spot, but up on the ground
static func up(p: Vector3) -> Vector3: return Vector3(p.x, p.y + rise(p.x, p.z), p.z) if on else p
static func lift(t: Transform3D) -> Transform3D: return Transform3D(t.basis, up(t.origin))

## A vehicle: both axles stand on the road, so many metres in front of its middle and behind it, and it tilts with the slope.
## For cars in a MultiMesh lowpoly.gdshaderinc does the same (WHEELS).
static func ride(t: Transform3D, axle := 0.75) -> Transform3D:
	if not on: return t
	var f := Vector3(t.basis.z.x, 0, t.basis.z.z).normalized() * axle
	var fore := rise(t.origin.x + f.x, t.origin.z + f.z)
	var aft := rise(t.origin.x - f.x, t.origin.z - f.z)
	return Transform3D(Basis(f.cross(Vector3.UP).normalized(), -atan2(aft - fore, axle * 2)) * t.basis, t.origin + Vector3(0, (fore + aft) / 2, 0))

## The height of the wider surroundings: does not jerk when the camera travels
static func around(x: float, z: float) -> float:
	if not on: return 0.0
	var t := 0.0
	for a in 5: for b in 5: t += rise(x + (a - 2) * 4.0, z + (b - 2) * 4.0)
	return t / 25

## Lays a model onto the ground that was made for the flat city, corner by corner. close = it lies flat on the street (markings): then it is cut
## along the net first, or the ground would come up through it.
static func lay(m: Mesh, close := false) -> Mesh:
	if not on or not m or m.get_surface_count() == 0: return m
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		if close: a = _cut(a)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size(): v[i] = up(v[i])
		a[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out

static func _cut(a: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var todo := []             # corners as [place, which triangle: all its corners look the same but for their place]
	for i in range(0, ix.size(), 3): todo.append([v[ix[i]], v[ix[i + 1]], v[ix[i + 2]], ix[i]])
	for f: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1)]:
		var done := []
		while not todo.is_empty():
			var t: Array = todo.pop_back()
			var d := [t[0].dot(f) / S, t[1].dot(f) / S, t[2].dot(f) / S]
			var line := floorf(minf(d[0], minf(d[1], d[2])) + 1e-3) + 1
			if line > maxf(d[0], maxf(d[1], d[2])) - 1e-3:
				done.append(t)
				continue
			var low := []
			var high := []
			for i in 3:
				var j := (i + 1) % 3
				(low if d[i] <= line else high).append(t[i])
				if (d[i] < line) != (d[j] < line) and d[i] != line and d[j] != line:
					var p: Vector3 = t[i].lerp(t[j], (line - d[i]) / (d[j] - d[i]))
					low.append(p)
					high.append(p)
				elif d[i] == line and d[j] > line or d[i] > line and d[j] == line: high.append(t[i] if d[i] == line else t[j])
			for i in range(1, low.size() - 1): done.append([low[0], low[i], low[i + 1], t[3]])
			for i in range(1, high.size() - 1): todo.append([high[0], high[i], high[i + 1], t[3]])
		todo = done
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var place := PackedVector3Array()
	for t in todo: for i in 3: place.append(t[i])
	out[Mesh.ARRAY_VERTEX] = place
	for k: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if a[k] == null: continue
		var from: Variant = a[k]
		var to: Variant = from.duplicate()
		to.clear()
		for t in todo: for i in 3: to.append(from[t[3]])
		out[k] = to
	return out

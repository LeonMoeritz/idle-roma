class_name Racers extends Node3D
## Three racing cyclists, one in the slipstream of the other. In the traffic they are a single vehicle (Traffic.Car), so they
## keep to every rule together; here each of them is put on the lane at a distance of their own and turns the pedals.
## Drawn in five pieces: three bodies on their bikes, all wheels, all legs.

const APART := 1.85 * Glide.SCALE          # metres from one to the next
const HALF := 2.7 * Glide.SCALE            # half the length of the whole group
const SPEED := 6.4
const PAUSE := Vector2(70, 150)   # seconds until they come through town again
const WHEEL := 0.34
const REAR := -0.5           # the axles, seen from the middle of the bike
const FRONT := 0.54
const CRANK := Vector3(0, 0.32, -0.06)
const HIP := Vector3(0, 1.0, -0.25)
const THIGH := 0.46
const SHIN := 0.47
const SKIN := Color("#f0bf98")
const BLACK := Color("#262a35")
const SHIRTS := ["#e23b3b", "#2f7de0", "#ffc629"]

var bodies: Array[MeshInstance3D] = []
var wheels := MultiMesh.new()
var legs := MultiMesh.new()
var anytime := false         # sent off from the settings, even at night
var way := 0.0               # metres ridden, turns wheels and pedals ...
var before := 0.0            # ... and at the start of this step
var steps: Array[Transform3D] = [Transform3D(), Transform3D(), Transform3D()]   # of each of them, see scripts/glide.gd

func setup(mat: Material) -> void:
	for c in SHIRTS:
		var m := MeshInstance3D.new()
		m.mesh = _body(Color(c))
		_show(m, mat)
		bodies.append(m)
	for q in [[wheels, _wheel(), 6], [legs, _limb(), 18]]:
		var mm: MultiMesh = q[0]
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = q[1]
		mm.instance_count = q[2]
		for i in q[2]: mm.set_instance_color(i, Color.WHITE)
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.custom_aabb = Traffic.BOX
		_show(n, mat)
	for i in 18: legs.set_instance_color(i, [BLACK, SKIN, Color.WHITE][i % 3])
	visible = false

func _show(n: GeometryInstance3D, mat: Material) -> void:
	n.material_override = mat
	Sunlight.moves(n)
	add_child(n)

## The group has got on by this much: everybody to their place in the line, within so many seconds.
func place(c: Traffic.Car, traffic: Traffic, moved: float, t: float, sec: float) -> void:
	var u := Glide.part(steps[0], t)
	before = lerpf(before, way, u) if visible else way
	way += moved
	var size := c.room * Glide.SCALE
	for i in 3:
		var o := (1 - i) * APART
		var f: Vector2 = _on(c, traffic, o + FRONT * Glide.SCALE)
		var r: Vector2 = _on(c, traffic, o + REAR * Glide.SCALE)
		var d := (f - r).normalized() if f.distance_squared_to(r) > 1e-6 else Vector2(0, 1)
		var to := Vector3(r.x - d.x * REAR * Glide.SCALE, 0.125, r.y - d.y * REAR * Glide.SCALE)
		var yaw := atan2(d.x, d.y)
		var x := steps[i]
		if not visible: steps[i] = Glide.say(to, to, yaw, yaw, t, size, size, sec, 0)
		else:
			var y := lerpf(x.basis.z.x, x.basis.z.y, u)
			steps[i] = Glide.say(x.basis.x.lerp(x.basis.y, u), to, y, y + angle_difference(y, yaw), t, lerpf(x.origin.x, x.origin.y, u), size, sec, 0)

## In between, in every frame.
func ride(t: float) -> void:
	if not visible: return
	var gone := lerpf(before, way, Glide.part(steps[0], t))
	for i in 3:
		var at := Relief.ride(Glide.pose(steps[i], t), FRONT * Glide.SCALE)
		bodies[i].transform = at
		for k in 2:
			wheels.set_instance_transform(i * 2 + k, at * Transform3D(Basis(Vector3.RIGHT, gone / WHEEL / Glide.SCALE), Vector3(0, WHEEL, FRONT if k else REAR)))
			_leg(i * 6 + k * 3, at, -1.0 if k else 1.0, gone * 1.15 + i * 1.9 + k * PI)

func _on(c: Traffic.Car, traffic: Traffic, o: float) -> Vector2: return traffic.ahead(c, o) if o >= 0 else traffic.behind(c, -o)

## Thigh, shin and shoe, with the foot on the pedal and the knee in front.
func _leg(n: int, at: Transform3D, side: float, turn: float) -> void:
	var hip := HIP + Vector3(side * 0.1, 0, 0)
	var foot := CRANK + Vector3(side * 0.13, cos(turn) * 0.16 + 0.04, sin(turn) * 0.16)
	var to := foot - hip
	var l := minf(to.length(), THIGH + SHIN - 0.005)
	var along := (THIGH * THIGH - SHIN * SHIN + l * l) / (2 * l)
	var dir := to.normalized()
	var knee := hip + dir * along + Vector3.RIGHT.cross(dir).normalized() * -sqrt(maxf(0, THIGH * THIGH - along * along))
	legs.set_instance_transform(n, at * _between(hip, knee, 1.25))
	legs.set_instance_transform(n + 1, at * _between(knee, foot, 0.9))
	legs.set_instance_transform(n + 2, at * _between(foot - Vector3(0, 0, 0.09), foot + Vector3(0, -0.02, 0.17), 0.85))

func _between(a: Vector3, b: Vector3, thick: float) -> Transform3D:
	var y := b - a
	var x := Vector3.RIGHT
	return Transform3D(Basis(x * thick, y, x.cross(y.normalized()) * thick), a)

# ---- the models ----
func _new() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, mid: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot((a + b + c) / 3 - mid) < 0:
		n = -n
		var t := b
		b = c
		c = t
	for p in [a, c, b]:   # Godot's front faces run clockwise
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(Vector2(0, 0.002))   # glows a tiny bit: the shader lays no snow on that
		st.set_uv2(Vector2.ZERO)
		st.add_vertex(p)

## A bar from a to b with a six-sided cross-section, w wide and h high, w1 and h1 at its end.
func _bar(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color, w1 := -1.0, h1 := -1.0) -> void:
	var y := (b - a).normalized()
	var x := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD
	x = (x - y * x.dot(y)).normalized()
	var z := x.cross(y)
	var A := []
	var B := []
	for i in 6:
		var t := i * TAU / 6
		A.append(a + x * cos(t) * w / 2 + z * sin(t) * h / 2)
		B.append(b + x * cos(t) * (w if w1 < 0 else w1) / 2 + z * sin(t) * (h if h1 < 0 else h1) / 2)
	var mid := (a + b) / 2
	for i in 6:
		var j := (i + 1) % 6
		_tri(st, A[i], A[j], B[j], col, mid)
		_tri(st, A[i], B[j], B[i], col, mid)
		_tri(st, a, A[i], A[j], col, mid)
		_tri(st, b, B[i], B[j], col, mid)

func _limb() -> Mesh:
	var st := _new()
	_bar(st, Vector3.ZERO, Vector3.UP, 0.125, 0.14, Color.WHITE, 0.095, 0.1)
	return st.commit()

func _wheel() -> Mesh:
	var st := _new()
	for i in 14:
		var a := i * TAU / 14
		var b := (i + 1) * TAU / 14
		var p := func(t: float, r: float, x: float) -> Vector3: return Vector3(x, cos(t) * r, sin(t) * r)
		var hub: Vector3 = p.call((a + b) / 2, WHEEL - 0.03, 0)
		for q in [[WHEEL, -0.02, WHEEL, 0.02], [WHEEL, 0.02, WHEEL - 0.065, 0.02], [WHEEL, -0.02, WHEEL - 0.065, -0.02]]:
			_tri(st, p.call(a, q[0], q[1]), p.call(b, q[0], q[1]), p.call(b, q[2], q[3]), BLACK, hub)
			_tri(st, p.call(a, q[0], q[1]), p.call(b, q[2], q[3]), p.call(a, q[2], q[3]), BLACK, hub)
	for i in 4:
		var t := i * PI / 4
		var e := Vector3(0, cos(t), sin(t)) * (WHEEL - 0.05)
		_bar(st, -e, e, 0.018, 0.018, Color("#c9ced8"))
	return st.commit()

func _body(shirt: Color) -> Mesh:
	var st := _new()
	var frame := shirt.lerp(Color.WHITE, 0.15)
	var rear := Vector3(0, WHEEL, REAR)
	var front := Vector3(0, WHEEL, FRONT)
	var seat := Vector3(0, 0.86, -0.24)
	var neck := Vector3(0, 0.8, 0.38)
	var low := Vector3(0, 0.68, 0.42)
	for q in [[CRANK, seat], [seat, neck], [CRANK, low], [neck, low]]: _bar(st, q[0], q[1], 0.055, 0.055, frame)
	for q in [[rear, CRANK], [rear, seat], [front, low]]: _bar(st, q[0], q[1], 0.04, 0.04, BLACK)
	_bar(st, Vector3(0, 0.92, -0.38), Vector3(0, 0.93, -0.1), 0.13, 0.06, BLACK, 0.05, 0.05)   # saddle
	_bar(st, Vector3(-0.21, 0.88, 0.5), Vector3(0.21, 0.88, 0.5), 0.05, 0.05, BLACK)
	for s: float in [-1.0, 1.0]:
		_bar(st, Vector3(s * 0.2, 0.88, 0.48), Vector3(s * 0.2, 0.72, 0.56), 0.05, 0.05, BLACK)
		_bar(st, Vector3(s * 0.19, 1.33, 0.2), Vector3(s * 0.23, 1.08, 0.34), 0.12, 0.12, shirt, 0.1, 0.1)
		_bar(st, Vector3(s * 0.23, 1.08, 0.34), Vector3(s * 0.2, 0.9, 0.52), 0.085, 0.085, SKIN)
	_bar(st, HIP + Vector3(0, -0.03, -0.05), HIP + Vector3(0, 0.12, 0.13), 0.36, 0.28, BLACK)
	_bar(st, HIP + Vector3(0, 0.11, 0.1), Vector3(0, 1.38, 0.24), 0.36, 0.28, shirt, 0.46, 0.27)
	_bar(st, HIP + Vector3(0, 0.2, 0.2), HIP + Vector3(0, 0.26, 0.27), 0.42, 0.292, Color.WHITE)     # a white stripe across the back
	_bar(st, Vector3(0, 1.36, 0.27), Vector3(0, 1.66, 0.37), 0.24, 0.24, SKIN, 0.32, 0.32)
	_bar(st, Vector3(0, 1.63, 0.2), Vector3(0, 1.66, 0.58), 0.3, 0.26, shirt, 0.24, 0.16)            # helmet
	_bar(st, Vector3(0, 1.72, 0.18), Vector3(0, 1.74, 0.52), 0.12, 0.13, Color.WHITE, 0.08, 0.08)
	return st.commit()

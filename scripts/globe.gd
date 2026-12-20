class_name Globe extends Node3D
## The world menu: a low-poly Earth with each city's finest attraction standing on it.
## It sits far below the city with a camera of its own; the city keeps running while it is open.

signal landed
const AT := Vector3(0, -3000, 0)
const SKY := Color("#24406e")

var R := 10.0
var ball := Node3D.new()
var eye := Camera3D.new()
var plane: MeshInstance3D
var pins := {}          # city -> {node, base, h, s}
var puffs: Array[MeshInstance3D] = []
var on := false
var sel := ""
var yaw := 0.0
var pitch := 0.0
var t_yaw := 0.0
var t_pitch := 0.0
var zoom := 0.0
var lift := 0.0         # pixels the globe sits above the middle of the screen, to clear the cards below
var band := 600.0       # pixels of free height for it
var flight := {}
var clock := 0.0

func _mesh(n: String, parent: Node3D, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = load("res://models/%s.res" % n)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func setup(mat: Material) -> void:
	var g: Dictionary = Game.world.globe
	R = g.R
	position = AT
	visible = false
	add_child(ball)
	eye.fov = 30
	eye.near = 1
	eye.far = 200
	add_child(eye)
	_mesh("globe", ball, mat)
	_mesh("globe_hills", ball, mat)
	for c in Game.cities:
		var a: Array = g.pins[c].at
		var m := _mesh("pin_" + c, ball, mat)
		var base := Transform3D(Basis(Vector3(a[0], a[1], a[2]), Vector3(a[4], a[5], a[6]), Vector3(a[8], a[9], a[10])).orthonormalized(), Vector3(a[12], a[13], a[14]))
		pins[c] = {"node": m, "base": base, "h": float(g.pins[c].h), "s": 0.0}
	for i in g.puffs.size(): puffs.append(_mesh("globe_puff%d" % (i % 3), ball, mat))
	plane = _mesh("globe_plane", ball, mat)
	plane.visible = false

static func ll(lat: float, lon: float, r: float) -> Vector3:
	var a := deg_to_rad(lat)
	var b := deg_to_rad(lon)
	return Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b)) * r

func _stand(m: Node3D, lat: float, lon: float, r: float) -> void:
	var p := ll(lat, lon, r)
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, p.normalized())), p)

func _pin(c: String) -> Array: return Game.meta(c).get("pin", [Game.meta(c).lat, Game.meta(c).lon])

func _tall() -> bool:
	var s := get_viewport().get_visible_rect().size
	return s.x < s.y * 0.85

func show_globe(c: String) -> void:
	on = true
	visible = true
	zoom = 0
	eye.current = true
	look(c, true)

func hide_globe() -> void:
	on = false
	visible = false

## Cities sit a little above the middle, so their attractions are seen from the side.
func look(c: String, now := false) -> void:
	sel = c
	var p := _pin(c)
	_turn(p[0], p[1])
	if now:
		yaw = t_yaw - 1.1
		pitch = t_pitch

func _turn(lat: float, lon: float) -> void:
	t_yaw = -deg_to_rad(lon)
	t_pitch = clampf(deg_to_rad(lat - (4 if _tall() else 20)), -0.6, 1)
	yaw = t_yaw - angle_difference(yaw, t_yaw)

func drag(rel: Vector2) -> void:
	if not flight.is_empty(): return
	t_yaw += rel.x * 0.0042
	t_pitch = clampf(t_pitch + rel.y * 0.0042, -1.1, 1.25)

func fly(a: String, b: String, sec: float) -> void:
	var A := ll(_pin(a)[0], _pin(a)[1], 1)
	var B := ll(_pin(b)[0], _pin(b)[1], 1)
	flight = {"A": A, "B": B, "t": 0.0, "sec": sec, "high": 0.06 + A.angle_to(B) * 0.14}
	sel = b

func _at(u: float) -> Vector3:
	var e := u * u * (3 - 2 * u)
	var A: Vector3 = flight.A
	var B: Vector3 = flight.B
	return A.slerp(B, e) * R * (1.1 + sin(e * PI) * flight.high)

func update(dt: float) -> void:
	if not on: return
	clock += dt
	var k := 1 - exp(-dt * 4.5)
	if not flight.is_empty():
		flight.t = minf(1, flight.t + dt / flight.sec)
		var p := _at(flight.t)
		var dir := (_at(minf(1, flight.t + 0.02)) - _at(maxf(0, flight.t - 0.02))).normalized()
		var up := p.normalized()
		_turn(rad_to_deg(asin(up.y)), rad_to_deg(atan2(up.x, up.z)))
		var x := up.cross(dir).normalized()
		plane.visible = true
		plane.transform = Transform3D(Basis(x, dir.cross(x), dir), p)
		if flight.t >= 1:
			flight = {}
			plane.visible = false
			landed.emit()
	yaw += (t_yaw - yaw) * k
	pitch += (t_pitch - pitch) * k
	zoom += (1 - zoom) * (1 - exp(-dt * 3))
	ball.basis = Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, yaw)
	var s := get_viewport().get_visible_rect().size
	var tn := tan(deg_to_rad(eye.fov) / 2)
	# the globe fits between the text at the top and the cards below, and on a phone just about fills the width
	var dist := maxf(maxf(40.0, 8.6 / (tn * s.x / s.y)), R * s.y / (maxf(200, band) * tn)) + (1 - zoom) * 26
	eye.position = Vector3(0, 0, dist)
	eye.v_offset = -lift / s.y * 2 * dist * tan(deg_to_rad(eye.fov) / 2)
	var g: Dictionary = Game.world.globe
	for i in puffs.size():
		var u: Dictionary = g.puffs[i]
		_stand(puffs[i], u.lat, u.lon + clock * u.v, R * 1.09)
	for c in pins:
		var p: Dictionary = pins[c]
		var want := (1.16 + sin(clock * 3) * 0.02 if c == sel else 0.86) * (1.0 if Game.is_open_city(c) else 0.86)
		p.s = want if p.s == 0 else p.s + (want - p.s) * k
		p.node.transform = Transform3D(p.base.basis.scaled_local(Vector3.ONE * p.s), p.base.origin)

## Where a city's name goes on screen, just clear of its model; and whether it faces us.
func spot(c: String) -> Array:
	var p: Dictionary = pins[c]
	var q: Vector3 = ball.basis * p.base.origin
	var sn := maxf(0, q.y / R)
	var cs := sqrt(maxf(0, 1 - sn * sn))
	var v := q
	v.y += p.s * maxf(0.72 * cs + p.h * sn * 0.6, p.h * sn) + 0.14
	v.x += q.x / R * p.h * p.s * 0.5
	return [eye.unproject_position(AT + v), q.z / R > 0.3]

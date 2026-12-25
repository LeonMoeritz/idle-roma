class_name Globe extends Node3D
## The world menu: a low-poly Earth. The cities on it are small dots with a name, drawn by ui/world_menu.gd.
## It sits far below the city with a camera of its own; the city keeps running while it is open.

signal arriving        # the plane goes down: time for the clouds
const AT := Vector3(0, -3000, 0)
const SKY := Color("#24406e")
const LOW := 16.0       # so near to the middle of the Earth the camera dives after the plane
const PARTS := ["land", "sea", "clouds", "lights"]      # as `part` in shaders/globe.gdshader
const DRIFT := 0.006   # how quickly the clouds go round
const FRONT := 0.3      # cities nearer to the edge than this are not shown

var R := 10.0
var ball := Node3D.new()
var eye := Camera3D.new()
var plane: MeshInstance3D
var pins := {}          # city -> its place on the ball
var parts: Array[ShaderMaterial] = []
var space := ShaderMaterial.new()
var on := false
var sel := ""
var yaw := 0.0
var pitch := 0.0
var t_yaw := 0.0
var t_pitch := 0.0
var zoom := 0.0
var shift := 0.0
var near := 1.0         # zoomed in with two fingers or the wheel, 1 = the whole globe
var t_near := 1.0
var lift := 0.0         # pixels the globe sits above the middle of the screen, to clear the buttons below
var band := 600.0       # pixels of free height for it
var side := 0.0         # pixels it moves to the left, beside the card on a wide screen
var flight := {}
var far := 40.0         # from here the whole globe can be seen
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
	eye.cull_mask &= ~(Sunlight.STILL | Sunlight.MOVES)
	add_child(eye)
	for i in PARTS.size():
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/globe.gdshader")
		m.set_shader_parameter("part", i)
		if i < 2: m.set_shader_parameter("shadow", preload("res://models/globe_shadow.png"))
		parts.append(m)
		_mesh("globe_" + PARTS[i], ball, m)
	for c in Game.cities: pins[c] = ll(_pin(c)[0], _pin(c)[1], R * 1.01)
	plane = _mesh("globe_plane", ball, mat)
	plane.visible = false
	# the stars, and thin air around the edge of the world
	space.shader = preload("res://shaders/space.gdshader")
	var back := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2.ONE * R * 16
	back.mesh = pane
	back.material_override = space
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(back)

static func ll(lat: float, lon: float, r: float) -> Vector3:
	var a := deg_to_rad(lat)
	var b := deg_to_rad(lon)
	return Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b)) * r

func _pin(c: String) -> Array: return Game.meta(c).get("pin", [Game.meta(c).lat, Game.meta(c).lon])

func _tall() -> bool:
	var s := get_viewport().get_visible_rect().size
	return s.x < s.y * 0.85

func show_globe(c: String) -> void:
	on = true
	visible = true
	zoom = 0
	near = 1.55 if _tall() else 1.3   # close enough to tell the cities of Europe apart
	t_near = near
	eye.current = true
	look(c, true)

func hide_globe() -> void:
	on = false
	visible = false

## Cities sit a little above the middle, clear of the card.
func look(c: String, now := false) -> void:
	sel = c
	var p := _pin(c)
	_turn(p[0], p[1])
	if now:
		yaw = t_yaw - 1.1
		pitch = t_pitch

func _turn(lat: float, lon: float) -> void:
	t_yaw = -deg_to_rad(lon)
	t_pitch = clampf(deg_to_rad(lat - 10), -0.6, 1)
	yaw = t_yaw - angle_difference(yaw, t_yaw)

func drag(rel: Vector2) -> void:
	if not flight.is_empty(): return
	t_yaw += rel.x * 0.0042 / near
	t_pitch = clampf(t_pitch + rel.y * 0.0042 / near, -1.1, 1.25)

func closer(k: float) -> void:
	if flight.is_empty(): t_near = clampf(t_near * k, 1, 2.6)

## The city that stands within so many pixels of a spot on screen, or "".
func city_at(p: Vector2, reach: float) -> String:
	var best := ""
	for c in pins:
		var at := spot(c)
		if at[1] < FRONT: continue
		var d: float = at[0].distance_to(p)
		if d < reach:
			reach = d
			best = c
	return best

func fly(a: String, b: String, sec: float) -> void:
	var A := ll(_pin(a)[0], _pin(a)[1], 1)
	var B := ll(_pin(b)[0], _pin(b)[1], 1)
	t_near = 1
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
		var dive := smoothstep(0.55, 1.0, flight.t)
		_turn(rad_to_deg(asin(up.y)) + 10 * dive, rad_to_deg(atan2(up.x, up.z)))      # the city ahead moves to the middle
		t_near = lerpf(1, maxf(1, far / LOW), dive)
		if flight.t > 0.74 and not flight.has("told"):
			flight.told = true
			arriving.emit()
		var x := up.cross(dir).normalized()
		plane.visible = true
		plane.transform = Transform3D(Basis(x, dir.cross(x), dir), p)
		if flight.t >= 1:
			flight = {}
			plane.visible = false
	yaw += (t_yaw - yaw) * k
	pitch += (t_pitch - pitch) * k
	near += (t_near - near) * k
	zoom += (1 - zoom) * (1 - exp(-dt * 3))
	ball.basis = Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, yaw)
	var s := get_viewport().get_visible_rect().size
	var tn := tan(deg_to_rad(eye.fov) / 2)
	# the whole globe fits between the counters and the buttons, with a little air around it
	far = R * 1.09 / tn * maxf(s.y / s.x, s.y / maxf(200, band))
	var dist := far / near + (1 - zoom) * 26
	eye.position = Vector3(0, 0, dist)
	eye.v_offset = -lift / s.y * 2 * dist * tan(deg_to_rad(eye.fov) / 2)
	shift += (side - shift) * k
	eye.h_offset = shift / s.y * 2 * dist * tn
	# the sun stands where it is noon now: the clock of the world runs in the time of Rome, and in summer it is high over the north
	var noon: float = 12.5 - (Game.w.day / Game.data.day.hour - 12) * 15
	var sun := ll(23.4 * sin(Game.year * PI / 2), noon, 1)
	var from := ball.basis.inverse() * Vector3(0, 0, dist)
	for m in parts:
		m.set_shader_parameter("sun", sun)
		m.set_shader_parameter("eye", from)
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("drift", clock * DRIFT)
	space.set_shader_parameter("sun", ball.basis * sun)
	space.set_shader_parameter("edge", R * dist / sqrt(maxf(1, dist * dist - R * R)))
	space.set_shader_parameter("clock", clock)
	space.set_shader_parameter("turn", Vector2(-yaw, pitch) * 6)

## Where a city lies on screen, and how far it faces us (1 = straight on, below 0 = behind).
func spot(c: String) -> Array:
	var q: Vector3 = ball.basis * pins[c]
	return [eye.unproject_position(AT + q), q.z / R]

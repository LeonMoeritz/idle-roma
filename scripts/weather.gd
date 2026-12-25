class_name Weather extends Node3D
## Showers over the city: clouds gather, it begins to rain, umbrellas open, those without one run for shelter; later it
## clears up and the puddles dry. What people do about it is in people.gd, life.gd and scenes.gd: they only read `rain`.
## Some of the showers in Bad Gastein's summer are thunderstorms (`storm`), with lightning from lightning.gd.
## The clouds change the light in night.gd, the wet ground is in lowpoly.gdshaderinc (g_wet).

const DRY := [200.0, 400.0]          # seconds between two showers
const SHOWER := [75.0, 120.0]        # and how long one lasts
const STORMY := 0.6                  # how many of the summer showers in the mountains are thunderstorms
const BOLTS := [6.0, 16.0]           # seconds between two flashes of lightning
const FIRST := 100.0                 # until the first one
const WET := 0.15                    # from here on people mind it
const DROPS := 2400                  # (about half of them are in the picture, see cell_of in rain.gdshader)
const RINGS := 640
const PUDDLES := 170
static var rain := 0.0               # how hard it rains, 0 to 1
static var gloom := 0.0              # how thick the clouds are
static var damp := 0.0               # how wet the ground is
static var storm := 0.0              # how much of a thunderstorm it is
var force := -1.0                    # for pictures: 1 = it rains all the time, 0 = never
var starts := 0.0                    # for pictures: not before so many seconds
var falls := false                   # is there a shower now?
var thunders := false                # ... and is it a thunderstorm?
var next_bolt := 0.0
var lightning := Lightning.new()
var left := FIRST
var showers := 0
var told := -1.0
var seen := Vector3.ZERO             # what the camera looks at, and from how far
var span := 60.0
var drops: MultiMeshInstance3D
var puddles: MultiMeshInstance3D

static func wet() -> bool: return rain > WET

func setup(people: People) -> void:
	rain = 0
	gloom = 0
	damp = 0
	storm = 0
	add_child(lightning)
	_tell()
	if force > 0 and starts <= 0: begin()      # for pictures
	left = FIRST * _dry()
	drops = _field("res://shaders/rain.gdshader", DROPS + RINGS, QuadMesh.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in DROPS + RINGS:
		drops.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf(), rng.randf(), rng.randf())))
		drops.multimesh.set_instance_custom_data(i, Color(1.0 if i >= DROPS else 0.0, rng.randf(), rng.randf(), 0))
	_lay_puddles(people, rng)

func _field(shader: String, n: int, mesh: Mesh) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_custom_data = true
	m.multimesh.use_colors = true
	m.multimesh.mesh = mesh
	m.multimesh.instance_count = n
	for i in n: m.multimesh.set_instance_color(i, Color.WHITE)
	m.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 300, 1000))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = load(shader)
	m.visible = false
	add_child(m)
	return m

## Along the kerbs, where the water gathers, and a few on the squares
func _lay_puddles(people: People, rng: RandomNumberGenerator) -> void:
	var mesh := QuadMesh.new()
	mesh.orientation = PlaneMesh.FACE_Y
	puddles = _field("res://shaders/puddle.gdshader", PUDDLES, mesh)
	puddles.material_override.render_priority = -1
	var paths: Array = Game.data.traffic.paths
	var n := 0
	var at: Array[Vector2] = []
	for k in PUDDLES * 40:
		if n >= PUDDLES: break
		var p := Vector2.ZERO
		var turn := rng.randf() * TAU
		var size := Vector2(0.7 + rng.randf() * 0.9, 0.35 + rng.randf() * 0.3)
		var high := 0.128
		if k % 3:
			var way: Array = paths[rng.randi() % paths.size()].pts
			var i := rng.randi() % maxi(1, way.size() - 1)
			var a := Vector2(way[i][0], way[i][1])
			var b := Vector2(way[mini(i + 1, way.size() - 1)][0], way[mini(i + 1, way.size() - 1)][1])
			if a.distance_to(b) < 0.1: continue
			var f := (b - a).normalized()
			p = a.lerp(b, rng.randf()) + f.orthogonal() * (-1.0 if rng.randf() < 0.75 else 1.0) * (0.85 + rng.randf() * 0.3)
			turn = -f.angle()
			high = 0.156
			if people.stands(p.x, p.y) or people.zebra(p.x, p.y): continue
		else:
			p = Vector2(rng.randf() * people.gw * people.gs + people.gx, rng.randf() * people.gh * people.gs + people.gz)
			size.y += 0.35
			if not [Vector2.ZERO, Vector2(0.8, 0), Vector2(-0.8, 0), Vector2(0, 0.8), Vector2(0, -0.8)].all(func(v): return people.stands(p.x + v.x, p.y + v.y)): continue
		if at.any(func(v): return v.distance_to(p) < 3.0): continue
		at.append(p)
		puddles.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, turn).scaled_local(Vector3(size.x, 1, size.y)), Vector3(p.x, high, p.y)))
		puddles.multimesh.set_instance_custom_data(n, Color(rng.randf(), size.x, size.y, 0.0))
		n += 1
	puddles.multimesh.visible_instance_count = n

## In Cairo it hardly ever rains.
func _dry() -> float: return 4.0 if Game.city == "cairo" else 1.0

## Thunderstorms belong to the summer in Bad Gastein, the only city with seasons.
static func stormy_season() -> bool: return Game.has_seasons() and int(Game.year) % 4 == 1

## It rains from now on, or stops
func turn_to(on: bool) -> void:
	falls = on
	thunders = on and force < 0 and stormy_season() and randf() < STORMY
	showers += 1 if on else 0
	left = lerpf(SHOWER[0], SHOWER[1], randf()) if on else lerpf(DRY[0], DRY[1], randf()) * _dry()

func tick(dt: float) -> void:
	starts -= dt
	if force >= 0:
		if falls != (force > 0 and starts <= 0): turn_to(not falls)
	elif Game.stress.rain:
		if not falls: turn_to(true)
	else:
		left -= dt
		if left < 0: turn_to(not falls and not (Game.has_seasons() and Game.year >= 3))       # in winter it is snow, and that lies there already
	gloom = move_toward(gloom, 1.0 if falls or rain > 0.2 else 0.0, dt / 8.0)
	rain = move_toward(rain, 1.0 if falls and gloom > 0.7 else 0.0, dt / 7.0)
	storm = move_toward(storm, 1.0 if falls and thunders and stormy_season() else 0.0, dt / 8.0)
	_flash(dt)
	damp = clampf(damp + (dt / 14.0 * rain if rain > 0 else -dt / 50.0), 0, 1)
	_tell()

## Lightning comes once the storm is right over the town.
func _flash(dt: float) -> void:
	lightning.tick(dt)
	if storm < 1 or rain < 0.5 or lightning.held: return
	next_bolt -= dt
	if next_bolt > 0: return
	next_bolt = randf_range(BOLTS[0], BOLTS[1])
	if visible: strike()

func strike() -> void:
	var eye := get_viewport().get_camera_3d()
	if eye: lightning.strike(seen, span, eye.global_basis)

## From the developer page: a thunderstorm gathers now
func brew() -> void:
	turn_to(true)
	thunders = true
	next_bolt = 0

## From the switch on the developer page: always rain, or showers again
func keep(on: bool) -> void:
	Game.stress.rain = on
	if falls != on: turn_to(on)

## At once as it is in the middle of a shower, for pictures
func begin(thunder := false) -> void:
	turn_to(true)
	thunders = thunder
	storm = 1.0 if thunder else 0.0
	gloom = 1
	rain = 1
	damp = 1
	_tell()

func _tell() -> void:
	var v := snappedf(damp, 0.02)
	if v == told: return
	told = v
	RenderingServer.global_shader_parameter_set("g_wet", v)

func update(focus: Vector3, dist: float, on: bool) -> void:
	if not drops: return
	visible = on
	seen = focus
	span = dist
	lightning.update(on)
	drops.visible = rain > 0.01
	puddles.visible = damp > 0.05
	if puddles.visible:
		puddles.material_override.set_shader_parameter("rain", rain)
	if drops.visible:
		drops.material_override.set_shader_parameter("strength", rain)
		drops.material_override.set_shader_parameter("focus", focus)
		drops.material_override.set_shader_parameter("span", dist * 0.95)

class_name Mood extends Node3D
## What makes the valley of Bad Gastein feel alive: mist in the morning, paragliders over the slopes by day,
## and snow showers while it is winter outside. Every other city has none of this.

const MIST := [[-1, -52], [-6, -30], [3, -8], [11, 14], [10, 38], [-38, 44], [-66, 8], [-28, -34], [40, 50], [74, 10], [70, -30], [-52, 34]]   # over the river and at the foot of the mountains
const FLAKES := 1200           # about half of them are in the picture, see cell_of in snow.gdshader
var mist: MultiMeshInstance3D
var snow: MultiMeshInstance3D
var gliders: Array[MeshInstance3D] = []
var force := -1.0        # for pictures: how hard it snows
var pair: MeshInstance3D # two people on the chimney of the abandoned hotel, on some nights only
var star: MeshInstance3D # the shooting star they wait for
var meet := -1           # do they come tonight? -1 = not decided yet
var tryst := false       # for pictures: they always come

func _field(shader: String, n: int) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_custom_data = true
	m.multimesh.use_colors = true
	m.multimesh.mesh = QuadMesh.new()
	m.multimesh.instance_count = n
	m.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 300, 1000))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = load(shader)
	m.visible = false
	add_child(m)
	return m

func setup(mat: Material) -> void:
	if not Game.data.get("valley", false): return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	if Game.has_res("pair"):
		var at: Array = Game.data.extras.pair
		pair = MeshInstance3D.new()
		pair.mesh = Game.res("pair")
		pair.material_override = mat
		pair.position = Vector3(at[0], at[1] + Game.data.extras.get("pair_up", 0.0), at[2])
		pair.basis = Basis(Vector3.UP, at[3]) * Basis.from_scale(Vector3.ONE * 1.2)
		pair.visible = false
		add_child(pair)
		star = MeshInstance3D.new()
		star.mesh = PrismMesh.new()
		star.mesh.size = Vector3(0.09, 3.4, 0.09)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color("#fff6d8")
		star.material_override = glow
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.visible = false
		add_child(star)
	mist = _field("res://shaders/mist.gdshader", MIST.size())
	for i in MIST.size():
		mist.multimesh.set_instance_color(i, Color.WHITE)
		mist.multimesh.set_instance_custom_data(i, Color(rng.randf(), 34 + rng.randf() * 20, 8 + rng.randf() * 5, 0))
	snow = _field("res://shaders/snow.gdshader", FLAKES)
	for i in FLAKES:
		snow.multimesh.set_instance_color(i, Color.WHITE)
		snow.multimesh.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
		snow.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf(), rng.randf(), rng.randf())))
	for i in 3:
		var g := MeshInstance3D.new()
		g.mesh = Game.res("glider%d" % i)
		g.material_override = mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
		gliders.append(g)

func _couple(t: float, h: float) -> void:
	if h < 21.7 and h > 4.2:
		meet = -1
		pair.visible = false
		star.visible = false
		return
	if meet < 0: meet = 1 if tryst or randf() < 0.4 else 0
	pair.visible = meet == 1
	var u := fmod(t, 11.0) / 0.9
	star.visible = pair.visible and u < 1.0
	if star.visible:
		star.position = pair.position + Vector3(-9, 9, 1).lerp(Vector3(7, 5, -3), u)
		var way := -Vector3(16, -4, -4).normalized()
		star.basis = Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(1, maxf(0.05, sin(u * PI)), 1))

## Snow falls in winter, in showers with sunshine in between; the season begins with one.
func _snowing(t: float) -> float:
	if force >= 0: return force
	var u := Game.year - 3
	if u < 0 or u > 0.93: return 0.0
	return maxf(1 - smoothstep(0.12, 0.17, u), smoothstep(0.1, 0.6, sin(t * 0.021 + 1.2)))

var stage := -1              # the same in steps ...
var turned := false          # ... and whether the last one is new: the town mirrored in the water needs its new leaves
var season := []             # how much there is of each, for plate.gd
var _paint_on := false
var _paint_year := -1.0
var _paint_city := ""
var _paint_t := -1.0
var _last_season := Vector3(INF, INF, INF)
var _last_leaves := Vector4(INF, INF, INF, INF)
const GLIDER_CENTERS: Array[Vector3] = [Vector3(-58, 34, -20), Vector3(46, 30, -34), Vector3(-34, 40, 30)]
## How the trees of a city go through the year: how many turn in autumn, how many bloom in spring, how withered they are in winter, 1 = the pink ones are cherry trees.
## Palms, pines, cypresses and olives stay green. Only Bad Gastein has snow.
const LEAVES := {"rome": [0.45, 0.2, 0.5, 0], "paris": [0.9, 0.35, 0.7, 0], "cairo": [0.0, 0.0, 0.0, 0], "kyoto": [0.9, 0.0, 0.7, 1], "berlin": [0.95, 0.15, 0.85, 0], "shanghai": [0.8, 0.25, 0.6, 0]}
const ELSEWHERE := [0.9, 0.3, 0.7, 0]
static func _season_part(y: float, n: float) -> float:
	return smoothstep(0.0, 0.1, y - n) * (1.0 - smoothstep(1.0, 1.07, y - n)) if y >= n else 0.0

## What the shader paints: snow on everything, autumn leaves, blossoms. Each season comes slowly and goes slowly.
func _paint(on: bool, t := -1.0) -> void:
	turned = false
	var y := Game.year
	var city := Game.city
	if _last_season.x != INF and on == _paint_on and city == _paint_city:
		if not on: return
		if absf(y - _paint_year) < 0.0001 and (t < 0.0 or t - _paint_t < 0.1 and t >= _paint_t): return
	_paint_on = on
	_paint_year = y
	_paint_city = city
	_paint_t = t
	var c := Vector3.ZERO
	var trees := Vector4(1, 1, 0, 0)
	if on:
		c = Vector3(_season_part(y, 3.0) + (1.0 - smoothstep(0.0, 0.07, y)), _season_part(y, 2.0), _season_part(y, 0.0))
		if not Game.has_seasons():
			var a: Array = LEAVES.get(Game.data.id, ELSEWHERE)
			trees = Vector4(a[0], a[1], a[2] * c.x, a[3])
			c = Vector3(0, c.y, c.z) if a[0] > 0 else Vector3.ZERO
		if season.size() != 3: season.resize(3)
		season[0] = c.x + trees.z
		season[1] = c.y
		season[2] = c.z
		var now := roundi(float(season[0]) * 4.0) + 8 * roundi(c.y * 4.0) + 64 * roundi(c.z * 4.0)
		turned = stage >= 0 and now != stage
		stage = now
	if c != _last_season:
		_last_season = c
		RenderingServer.global_shader_parameter_set("g_season", c)
	if trees != _last_leaves:
		_last_leaves = trees
		RenderingServer.global_shader_parameter_set("g_leaves", trees)

func update(t: float, focus: Vector3, dist: float, eye: Vector3, night: float, on: bool) -> void:
	_paint(on, t)
	if mist == null: return
	visible = on
	if not on: return
	var h := Game.hour()
	if pair: _couple(t, h)
	var fog := smoothstep(4.6, 6.2, h) * (1 - smoothstep(8.0, 10.2, h))
	mist.visible = fog > 0.01
	if mist.visible:
		mist.material_override.set_shader_parameter("strength", fog)
		for i in MIST.size():
			mist.multimesh.set_instance_transform(i, Transform3D(Basis(), Relief.up(Vector3(MIST[i][0] + sin(t * 0.05 + i * 2) * 5, 2.6 + sin(t * 0.09 + i) * 0.5, MIST[i][1] + cos(t * 0.04 + i) * 4))))
	var fall := _snowing(t)
	snow.visible = fall > 0.02
	if snow.visible:
		snow.material_override.set_shader_parameter("strength", fall)
		snow.material_override.set_shader_parameter("focus", focus)
		snow.material_override.set_shader_parameter("span", dist * 0.95)
	for i in gliders.size():                             # wide circles in the warm air over the slopes, banking into the turn; nobody flies in a thunderstorm
		var g := gliders[i]
		var a := t * (0.075 + i * 0.012) * (-1 if i == 1 else 1) + i * 2.3
		var c: Vector3 = GLIDER_CENTERS[i]
		var r := 17.0 + i * 3
		g.position = c + Vector3.UP * Relief.rise(c.x, c.z) + Vector3(cos(a) * r, sin(t * 0.13 + i) * 3, sin(a) * r * 0.8)
		var ahead := Vector3(-sin(a), 0, cos(a) * 0.8) * (-1 if i == 1 else 1)
		var size := (1 - smoothstep(0.35, 0.6, night)) * (1 - Weather.storm) * smoothstep(0.33, 0.56, g.position.distance_to(eye) / dist)
		g.visible = size > 0.02
		g.basis = Basis(Vector3.UP, atan2(ahead.x, ahead.z)) * Basis(Vector3.BACK, 0.22 * (-1 if i == 1 else 1)) * Basis.from_scale(Vector3.ONE * maxf(0.01, size) * 1.15)

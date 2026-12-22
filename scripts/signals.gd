class_name Signals extends Node3D
## Traffic lights: a city project. Each junction shows green to one pair of streets after the other.
## Cars ask open() before they turn in; people wait at a crossing while the cars of that street have green.

const GREEN := 6.0
const YELLOW := 1.2
const TURN := 8.0           # one phase: green, yellow and a moment of red for everybody
const LIT := ["#ff3b30", "#ffc629", "#37d15f"]
const DARK := ["#4a1f22", "#4a3d1c", "#1d4028"]

var on := false
var clock := 0.0
var spots := {}             # junction -> {phases, shift, from: {street end: phase}}
var arm_of := {}            # crossing -> [junction, phase]
var posts := []             # [junction, phase, state on show, lens positions]
var lens := MultiMesh.new()
var glow := MultiMesh.new()
var check := 0.0

func setup() -> void:
	var y: Array = Game.data.lightY
	for j in Game.data.signals:
		var q := {"phases": int(j.phases), "shift": spots.size() * 2.7, "from": {}}
		spots[j.node] = q
		for a in j.arms:
			q.from[a.from] = int(a.phase)
			if a.zebra >= 0: arm_of[int(a.zebra)] = [j.node, int(a.phase)]
			if a.post == null: continue
			var b := Basis(Vector3.UP, a.post[2])
			posts.append([j.node, int(a.phase), -1, y.map(func(h): return Vector3(a.post[0], h, a.post[1]) + b.z * 0.17)])
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	ball.radial_segments = 8
	ball.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	_layer(lens, ball, posts.size() * 3, m)
	var g := ShaderMaterial.new()
	g.shader = preload("res://shaders/halo.gdshader")
	_layer(glow, QuadMesh.new(), posts.size(), g)
	for i in posts.size():
		for k in 3: lens.set_instance_transform(i * 3 + k, Transform3D(Basis(), posts[i][3][k]))
	visible = false

func _layer(mm: MultiMesh, mesh: Mesh, n: int, m: Material) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	for i in n: mm.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -10, -400), Vector3(800, 60, 800))
	add_child(node)

func show_all(yes: bool) -> void:
	on = yes
	visible = yes

## 0 red, 1 yellow, 2 green
func state(node: String, phase: int) -> int:
	var q: Dictionary = spots[node]
	var t := fmod(clock + q.shift, q.phases * TURN) - phase * TURN
	return 0 if t < 0 or t >= GREEN + YELLOW else 2 if t < GREEN else 1

## May a car that comes from this street turn into the junction?
func open(node: String, from: String) -> bool:
	return not on or not spots.has(node) or state(node, spots[node].from.get(from, 0)) == 2

## Two junctions so close together that a bus does not fit in between get one control: half a phase apart, so that every
## street of one has a moment of green together with the way on through the other.
func couple(a: String, b: String) -> void:
	if spots.has(a) and spots.has(b): spots[b].shift = spots[a].shift + TURN / 2

## Yellow after green: whoever stands in the junction may clear it.
func clearing(node: String, from: String) -> bool:
	return on and spots.has(node) and state(node, spots[node].from.get(from, 0)) == 1

## Do people have to wait here because the cars of this street have green, or are about to?
func cars_first(crossing: int) -> bool:
	if not on or not arm_of.has(crossing): return false
	var a: Array = arm_of[crossing]
	var q: Dictionary = spots[a[0]]
	var all: float = q.phases * TURN
	return state(a[0], a[1]) > 0 or fposmod(a[1] * TURN - fmod(clock + q.shift, all), all) < 1.6

func update(dt: float) -> void:
	clock += dt
	check -= dt
	if not on or check > 0: return
	check = 0.1
	for i in posts.size():
		var p: Array = posts[i]
		var s := state(p[0], p[1])
		if s == p[2]: continue
		p[2] = s
		for k in 3: lens.set_instance_color(i * 3 + k, Color(LIT[k] if k == s else DARK[k]))
		var c := Color(LIT[s]).srgb_to_linear()
		glow.set_instance_transform(i, Transform3D(Basis(), p[3][s]))
		glow.set_instance_custom_data(i, Color(c.r, c.g, c.b, 1.9))

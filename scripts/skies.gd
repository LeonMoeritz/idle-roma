class_name Skies extends Control
## The sky between two cities: low-poly clouds in the colours of the city ahead. The loading screen (loading.gd) shows it on a journey.
## It is one flight forward: into the clouds, a rest among them while the city is built, and out of them down to the streets.

const LOOKS := {       # sky above, sky below, clouds in the light, clouds in the shade
	"rome": ["#8fa6bd", "#eedccb", "#f8f3e9", "#dcc6b2"], "paris": ["#9a9fbd", "#ead8d5", "#f8f5f2", "#cabccb"],
	"gastein": ["#87abbf", "#dae6e9", "#f9fafa", "#b6cad4"], "cairo": ["#c4a788", "#eedfc0", "#f9f3e5", "#dcc4a1"],
	"kyoto": ["#b796a2", "#ecdbd9", "#f9f5f3", "#d8c0c4"], "berlin": ["#8c9fb8", "#e6e0da", "#f8f6f3", "#c2c3cd"], "hongkong": ["#8b9cc4", "#e6d6e2", "#f7f4f8", "#bdb6d2"]}      # pale, so that dark words can be read on them
const PASSING := [[-0.16, 0.1, 0.9], [0.2, -0.06, 0.8], [0.02, 0.24, 1.0], [-0.1, -0.24, 0.7], [0.24, 0.2, 0.85]]     # flown through on the way out: from the middle, how wide
const NIGHT := ["#1b2336", "#566079", "#a7aec2", "#565f79"]
const LIGHT := Vector3(-0.42, -0.74, 0.52)      # from above on the left; y points down
const KINDS := 3
const INTO := 1.0       # seconds
const OUT := 1.3
# where the clouds rest: x and y as parts of the screen, how wide, how near. The middle stays free for the name.
const RESTS := [[0.12, 0.05, 0.5, 0.5], [0.9, 0.1, 0.62, 0.7], [0.5, -0.02, 0.45, 0.4], [-0.02, 0.27, 0.46, 0.8], [1.04, 0.36, 0.42, 0.6], [-0.05, 0.56, 0.4, 0.5], [1.05, 0.62, 0.5, 0.8],
	[0.3, 0.75, 0.6, 0.3], [0.74, 0.74, 0.66, 0.35], [0.03, 0.8, 0.8, 0.6], [0.98, 0.83, 0.8, 0.7], [0.5, 0.85, 0.9, 0.65], [0.2, 0.95, 1.0, 0.9], [0.78, 0.98, 1.05, 1.0], [0.48, 1.03, 1.1, 1.1]]

var night := false
var at := -1.0          # -1: still outside, 0: at rest among the clouds, 1: through
var clock := 0.0
var clouds: Array[ArrayMesh] = []
var stars := PackedVector2Array()
var above: Color
var below: Color

func _init(c: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hour := fposmod(Game.w.day / Game.world.day.hour + Game.zone(c), 24.0)
	night = hour < 5.5 or hour > 20
	var look: Array = NIGHT if night else LOOKS.get(c, LOOKS.gastein)
	above = Color(look[0])
	below = Color(look[1])
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i in KINDS: clouds.append(_cloud(dice, Color(look[2]), Color(look[3])))
	if night: for i in 70: stars.append(Vector2(dice.randf(), dice.randf() * 0.7))

## Fly in. The clouds have come to rest when the time is up.
func enter() -> void:
	create_tween().tween_property(self, "at", 0.0, INTO).from(-1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

## Fly on, out of the clouds.
func leave() -> Tween:
	var t := create_tween()
	t.tween_property(self, "at", 1.0, OUT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return t

## How much is to be seen of the words: they come last and go first.
func words() -> float: return smoothstep(-0.4, -0.03, at) * (1 - smoothstep(0.0, 0.22, at))

func _process(dt: float) -> void:
	clock += minf(dt, 0.034)        # frames can be long here: the clouds wait instead of jumping
	queue_redraw()

func _draw() -> void:
	var sky := smoothstep(-0.85, -0.3, at) * (1 - smoothstep(0.12, 0.6, at))
	var up := Color(above, sky)
	var down := Color(below, sky)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([up, up, down, down]))
	for i in stars.size(): draw_circle(stars[i] * size, 1.0 + (i % 3) * 0.4, Color(1, 1, 1, sky * (0.45 + 0.35 * sin(clock * 1.5 + i))))
	var unit := clampf(minf(size.x, size.y * 1.1), 300, 900)
	var mid := size / 2
	var seen := smoothstep(-0.95, -0.35, at) * (1 - smoothstep(0.55, 1.0, at))
	for i in RESTS.size():
		var q: Array = RESTS[i]
		var near: float = q[3]
		var grown := exp(at * (0.9 + near * 0.9) * (0.45 if at < 0 else 1.0))         # what is near rushes past, what is far hardly moves
		var drift := Vector2(sin(clock * 0.23 + i * 1.7) * 13, sin(clock * 0.37 + i * 2.3) * 5) * (0.4 + near)
		var p := mid + (Vector2(q[0], q[1]) * size + drift - mid) * grown
		var wide := unit * float(q[2]) * grown * (1.0 if size.x < size.y else 0.8 + 0.25 * size.x / size.y)
		draw_mesh(clouds[i % KINDS], null, Transform2D(0, Vector2(wide, wide), 0, p), Color(1, 1, 1, seen))
	if at <= 0: return
	for i in PASSING.size():
		var q: Array = PASSING[i]
		var u := clampf((at - i * 0.05) / 0.8, 0, 1)
		var wide := unit * float(q[2]) * 0.5 * exp(u * 2.0)
		draw_mesh(clouds[i % KINDS], null, Transform2D(0, Vector2(wide, wide), 0, mid + Vector2(q[0], q[1]) * size * exp(u * 1.9)), Color(1, 1, 1, smoothstep(0, 0.3, u) * (1 - smoothstep(0.55, 1.0, u))))

## One cloud, a unit wide: a heap of rough balls with a flat bottom, every face in one colour.
func _cloud(dice: RandomNumberGenerator, light: Color, shade: Color) -> ArrayMesh:
	var heap := []
	for i in 6:
		var x := (i - 2.5) / 2.5
		heap.append([Vector3(x * 0.36, dice.randf_range(-0.03, 0.02), dice.randf() * 0.1), lerpf(0.19, 0.11, absf(x)) * dice.randf_range(0.9, 1.15)])
	for i in 3: heap.append([Vector3((i - 1) * 0.17 + dice.randf_range(-0.04, 0.04), dice.randf_range(-0.15, -0.09), -0.1), dice.randf_range(0.11, 0.17)])
	heap.sort_custom(func(a, b): return a[0].z < b[0].z)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for ball in heap:
		var turn := Basis(Vector3(dice.randf(), dice.randf(), 1).normalized(), dice.randf() * TAU)
		for f in _faces():
			var a: Vector3 = turn * f[0]
			var b: Vector3 = turn * f[1]
			var c: Vector3 = turn * f[2]
			var n := (a + b + c).normalized()
			if (b - a).cross(c - a).z * (1 if (b - a).cross(c - a).dot(n) > 0 else -1) <= 0: continue
			var tone := shade.lerp(light, clampf(0.5 + n.dot(LIGHT) * 0.62 + dice.randf_range(-0.05, 0.05), 0, 1))
			for v: Vector3 in [a, b, c]:
				var p: Vector3 = ball[0] + v * ball[1]
				points.append(Vector2(p.x, minf(p.y, 0.07)))
				colors.append(tone)
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_COLOR] = colors
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return m

## The 80 faces of a ball: an icosahedron with every face cut into four.
static var ball_faces := []
static func _faces() -> Array:
	if not ball_faces.is_empty(): return ball_faces
	var g := (1 + sqrt(5.0)) / 2
	var v: Array[Vector3] = []
	for q in [[-1, g, 0], [1, g, 0], [-1, -g, 0], [1, -g, 0], [0, -1, g], [0, 1, g], [0, -1, -g], [0, 1, -g], [g, 0, -1], [g, 0, 1], [-g, 0, -1], [-g, 0, 1]]: v.append(Vector3(q[0], q[1], q[2]).normalized())
	for t in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		var a := v[t[0]]
		var b := v[t[1]]
		var c := v[t[2]]
		var ab := (a + b).normalized()
		var bc := (b + c).normalized()
		var ca := (c + a).normalized()
		ball_faces.append_array([[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]])
	return ball_faces

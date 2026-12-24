class_name Wildlife extends Node3D
## The wild animals on the mountains around a town: ibex, chamois, deer and marmots. `wild` in data/<city>.json (alps() in tools/outskirts.py) has the
## spots each of them walks between; every way from one spot to the next is free and even. Most of the time they graze or look around. As with people
## and dogs a script only says "from here to there" (Glide); legs and heads move on the graphics card (PET in shaders/lowpoly.gdshaderinc: 5 = it
## grazes, 6 = it holds its head up).

const SIZES := {"ibex": 1.55, "chamois": 1.3, "stag": 1.8, "hind": 1.5, "marmot": 0.8}
const PACE := {"ibex": 0.75, "chamois": 0.9, "stag": 0.8, "hind": 0.8, "marmot": 1.2}     # metres per second
const FAR := 190.0                  # from further away nobody sees them
const NECK := Vector3(0, 0.78, 0.42)     # around this point the head goes down (as in the shader)

class Beast:
	var kind := ""
	var at: Array[Vector3] = []
	var i := 0
	var pos := Vector3.ZERO
	var ry := 0.0
	var size := 1.0
	var until := 0.0            # when it does something else
	var does := 5
	var coat := Color.WHITE
	var own := randf() * 0.99
	var msg := Transform3D()
	var shown := false

var herd: Array[Beast] = []
var herds := {}                  # kind -> Glide
var turn := 0

func setup() -> void:
	var count := {}
	var last := ""
	var nth := 0
	var before := Vector3.INF
	for q: Dictionary in Game.data.get("wild", []):
		var b := Beast.new()
		for p: Array in q.at: b.at.append(Vector3(p[0], p[1] - 0.04, p[2]))
		nth = nth + 1 if q.kind == last and b.at[0].distance_to(before) < 18 else 0       # the n-th of its herd
		last = q.kind
		before = b.at[0]
		b.kind = ("stag" if nth == 0 else "hind") if q.kind == "deer" else q.kind
		b.size = SIZES[b.kind] * (0.62 if nth == 3 and b.kind != "marmot" else randf_range(0.9, 1.08))      # one of them is young
		b.pos = b.at[0]
		b.ry = randf() * TAU
		b.coat = Color.WHITE * randf_range(0.86, 1.1)
		b.coat.a = 5
		count[b.kind] = count.get(b.kind, 0) + 1
		herd.append(b)
	for kind: String in count:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true          # the simpler OpenGL mode reads a missing colour as black
		mm.mesh = _model(kind)
		mm.instance_count = count[kind]
		for i in mm.instance_count: mm.set_instance_color(i, Color.WHITE)
		var node := MultiMeshInstance3D.new()
		herds[kind] = Glide.new(mm)
		node.multimesh = mm
		node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 90, 400))
		node.material_override = ShaderMaterial.new()
		node.material_override.shader = Scenes.SHADER
		node.material_override.set_shader_parameter("shade", 0.0)
		Sunlight.moves(node)
		add_child(node)

## Each frame a few of them get a turn; what they do lasts for seconds.
func update(clock: float) -> void:
	for k in mini(herd.size(), 6):
		turn = (turn + 1) % herd.size()
		var b := herd[turn]
		var there := Relief.up(b.pos)
		var seen := Glide.sees(b.pos + Vector3.UP * (there.y - b.pos.y) * 0.5) and Glide.dist < FAR and not (b.kind == "marmot" and int(Game.year) % 4 == 3)
		if not seen:
			if b.shown: herds[b.kind].take(b)
			b.shown = false
			continue
		if clock < b.until and b.shown: continue
		if not b.shown: b.until = 0
		_next(b, clock)
		b.shown = true
		herds[b.kind].put(b, b.msg, Color(b.coat, b.does))

func _next(b: Beast, clock: float) -> void:
	if b.shown and b.does != 5 and randf() < 0.75 or b.at.size() < 2 or not b.shown or randf() < 0.35:
		b.does = 5 if randf() < 0.75 and b.kind != "marmot" else 6             # it stays where it is
		var sec := randf_range(6, 16)
		b.until = clock + sec
		b.msg = Glide.say(b.pos, b.pos, b.ry, b.ry, clock, b.size, b.size, 0.01, b.own)
		return
	# along its own line of spots, forth and back
	var step := 1 if b.i == 0 or b.i < b.at.size() - 1 and randf() < 0.5 else -1
	var to := b.at[b.i + step]
	var way := Vector2(to.x - b.pos.x, to.z - b.pos.z)
	var ry := atan2(way.x, way.y)
	b.does = 6
	if absf(angle_difference(b.ry, ry)) > 0.25:      # it turns round first
		var sec := 0.4 + absf(angle_difference(b.ry, ry)) * 0.5
		b.msg = Glide.say(b.pos, b.pos, b.ry, b.ry + angle_difference(b.ry, ry), clock, b.size, b.size, sec, b.own)
		b.ry = ry
		b.until = clock + sec
		return
	var sec: float = way.length() / PACE[b.kind]
	b.msg = Glide.say(b.pos, to, b.ry, b.ry, clock, b.size, b.size, sec, b.own)
	b.pos = to
	b.i += step
	b.until = clock + sec

# ---- what they look like: the nose points to +z. Parts as in PET: 0 body, 1 and 2 two pairs of legs, 6 the head with the neck
static func _tube(st: SurfaceTool, rings: Array, color: Color, part := 0, sides := 6) -> void:      # rings: [middle, half its width, half its height]
	var last := []
	for r: Array in rings:
		var ring := []
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			ring.append(r[0] + Vector3(cos(a) * r[1], sin(a) * r[2], 0))
		for i in sides if last else 0:
			var j := (i + 1) % sides
			var mid: Vector3 = (last[i] + last[j] + ring[i] + ring[j]) / 4 - (rings[0][0] + rings[-1][0]) / 2
			var c := color if mid.y > -0.06 or part != 0 else color.lerp(Color("#d9c7a8"), 0.35)
			_face(st, last[i], last[j], ring[j], mid, c, part)
			_face(st, last[i], ring[j], ring[i], mid, c, part)
		last = ring
	for e in [0, -1]:
		var c: Vector3 = rings[e][0]
		var out: Vector3 = c - rings[1 if e == 0 else -2][0]
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			var b := TAU * (i + 1.5) / sides
			_face(st, c, c + Vector3(cos(a) * rings[e][1], sin(a) * rings[e][2], 0), c + Vector3(cos(b) * rings[e][1], sin(b) * rings[e][2], 0), out, color, part)

static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, color: Color, part: int) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12: return
	n = n.normalized()
	if n.dot(out) < 0:
		var t := b
		b = c
		c = t
		n = -n
	Roads._tri(st, a, c, b, n, color, 0.0, part)      # Godot's front faces run clockwise

static func _horn(st: SurfaceTool, line: Array, thick: float, color: Color) -> void:
	for x: float in [-1, 1]:
		for i in line.size() - 1:
			var a: Vector3 = line[i] * Vector3(x, 1, 1)
			var b: Vector3 = line[i + 1] * Vector3(x, 1, 1)
			var w0 := thick * (1 - i / float(line.size()))
			var w1 := thick * (1 - (i + 1) / float(line.size()))
			var dir := (b - a).normalized()
			var u := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.8 else Vector3.UP).normalized()
			var v := dir.cross(u)
			for k in 3:
				var p := u * cos(TAU * k / 3) + v * sin(TAU * k / 3)
				var q := u * cos(TAU * (k + 1) / 3) + v * sin(TAU * (k + 1) / 3)
				_face(st, a + p * w0, a + q * w0, b + q * w1, p + q, color, 6)
				_face(st, a + p * w0, b + q * w1, b + p * w1, p + q, color, 6)

static func _model(kind: String) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == "marmot":
		var fur := Color("#9a7448")
		_tube(st, [[Vector3(0, 0.2, -0.42), 0.08, 0.09], [Vector3(0, 0.24, -0.25), 0.21, 0.2], [Vector3(0, 0.27, 0.05), 0.2, 0.2], [Vector3(0, 0.4, 0.25), 0.14, 0.14], [Vector3(0, 0.5, 0.4), 0.1, 0.09], [Vector3(0, 0.46, 0.52), 0.04, 0.04]], fur)
		_tube(st, [[Vector3(0, 0.16, -0.4), 0.05, 0.05], [Vector3(0, 0.12, -0.72), 0.04, 0.03]], Color("#5a4330"), 0, 4)
		for x: float in [-1, 1]:
			for z: float in [-0.25, 0.18]: Scenes._box(st, Vector3(x * 0.13, 0.05, z), Vector3(0.09, 0.14, 0.14), "#6e5236")
			Scenes._box(st, Vector3(x * 0.075, 0.54, 0.43), Vector3(0.03, 0.03, 0.03), "#1c1714")
		return st.commit()
	var look: Dictionary = {
		"ibex": {"coat": "#8f7a60", "dark": "#5b4a3a", "face": "#a18a6c", "deep": 0.27, "wide": 0.2, "neck": 0.17},
		"chamois": {"coat": "#a77b4b", "dark": "#3d2c20", "face": "#e8d6b4", "deep": 0.23, "wide": 0.17, "neck": 0.13},
		"stag": {"coat": "#93603a", "dark": "#5a3c28", "face": "#8a6242", "deep": 0.25, "wide": 0.18, "neck": 0.16},
		"hind": {"coat": "#a06d43", "dark": "#6a4830", "face": "#9a7450", "deep": 0.23, "wide": 0.17, "neck": 0.11}}[kind]
	var coat := Color(look.coat)
	var dark := Color(look.dark)
	var d: float = look.deep
	var w: float = look.wide
	_tube(st, [[Vector3(0, 0.74, -0.58), w * 0.55, d * 0.6], [Vector3(0, 0.74, -0.42), w * 0.95, d * 0.95], [Vector3(0, 0.71, -0.05), w * 1.05, d * 0.98], [Vector3(0, 0.74, 0.32), w, d * 1.08], [Vector3(0, 0.77, 0.5), w * 0.6, d * 0.65]], coat)
	var n: float = look.neck
	_tube(st, [[Vector3(0, 0.76, 0.36), n * 0.95, n * 1.35], [Vector3(0, 0.97, 0.56), n * 0.72, n * 0.95], [Vector3(0, 1.16, 0.66), n * 0.55, n * 0.8]], coat, 6)
	_tube(st, [[Vector3(0, 1.21, 0.58), 0.07, 0.07], [Vector3(0, 1.2, 0.7), 0.095, 0.1], [Vector3(0, 1.13, 0.87), 0.062, 0.07], [Vector3(0, 1.08, 0.98), 0.045, 0.05]], Color(look.face), 6)
	_tube(st, [[Vector3(0, 1.085, 0.965), 0.048, 0.045], [Vector3(0, 1.075, 1.005), 0.034, 0.032]], Color("#2a211c"), 6, 5)
	for x: float in [-1, 1]:
		_face(st, Vector3(x * 0.07, 1.26, 0.6), Vector3(x * 0.07, 1.2, 0.64), Vector3(x * 0.24, 1.29, 0.55), Vector3(0, 0, 1), coat, 6)      # its ears
		Scenes._box(st, Vector3(x * 0.088, 1.21, 0.75), Vector3(0.02, 0.035, 0.035), "#17120f", 6)
		if kind == "chamois": _face(st, Vector3(x * 0.09, 1.25, 0.72), Vector3(x * 0.097, 1.17, 0.76), Vector3(x * 0.056, 1.1, 0.94), Vector3(x, 0.2, 0), dark, 6)      # the dark stripe over its eye
		for z: float in [-0.42, 0.34]:
			var part := 1 if x * z > 0 else 2
			_tube(st, [[Vector3(x * w * 0.62, 0.0, z - 0.01), 0.04, 0.03], [Vector3(x * w * 0.62, 0.3, z - (0.05 if z < 0 else 0.0)), 0.036, 0.036], [Vector3(x * w * 0.6, 0.66, z), 0.075, 0.1]], coat.lerp(dark, 0.65), part, 4)
	_tube(st, [[Vector3(0, 0.86, -0.56), 0.035, 0.035], [Vector3(0, 0.74, -0.66), 0.03, 0.03]], dark if kind != "hind" else Color("#e6d3b0"), 0, 4)
	match kind:
		"ibex":       # heavy horns that bend far back, and a beard
			_horn(st, [Vector3(0.05, 1.27, 0.66), Vector3(0.09, 1.5, 0.62), Vector3(0.14, 1.65, 0.46), Vector3(0.18, 1.68, 0.26), Vector3(0.21, 1.6, 0.08), Vector3(0.22, 1.47, 0.0)], 0.05, Color("#6b5a48"))
			_tube(st, [[Vector3(0, 1.05, 0.86), 0.03, 0.03], [Vector3(0, 0.95, 0.85), 0.008, 0.008]], dark, 6, 4)
		"chamois": _horn(st, [Vector3(0.04, 1.28, 0.66), Vector3(0.055, 1.46, 0.69), Vector3(0.065, 1.55, 0.66), Vector3(0.07, 1.53, 0.59)], 0.02, Color("#241c18"))
		"stag":
			var bone := Color("#b99b72")
			_horn(st, [Vector3(0.05, 1.27, 0.62), Vector3(0.2, 1.48, 0.5), Vector3(0.33, 1.72, 0.48), Vector3(0.34, 1.95, 0.58), Vector3(0.28, 2.1, 0.68)], 0.032, bone)
			_horn(st, [Vector3(0.1, 1.33, 0.58), Vector3(0.15, 1.42, 0.78), Vector3(0.17, 1.55, 0.86)], 0.022, bone)
			_horn(st, [Vector3(0.24, 1.55, 0.49), Vector3(0.36, 1.62, 0.66), Vector3(0.38, 1.74, 0.74)], 0.02, bone)
			_horn(st, [Vector3(0.33, 1.8, 0.5), Vector3(0.46, 1.95, 0.42), Vector3(0.49, 2.08, 0.42)], 0.02, bone)
	return st.commit()

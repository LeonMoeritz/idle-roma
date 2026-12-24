# Takes the picture of the loading screen, textures/title.webp: sights of all cities in one green valley below the mountains. The sky stays see-through.
# The light is that of a real day: the picture is taken many times, each time with the sun and a piece of the sky at a slightly different place, and the mean
# of all is kept. That gives soft shadows, shade in the corners and smooth edges. LOOKS=6 in the environment gives a quick, grainy one, OUT=<file> puts it elsewhere.
# Run it again when a sight in SIGHTS gets a new look (it needs a screen: xvfb-run will do; tools is not imported, so copy it to models/ first):
#   cp tools/title_art.gd models/_t.gd; xvfb-run -a godot --path . --rendering-driver opengl3 --script res://models/_t.gd; rm -f models/_t.gd*
extends SceneTree

const SIZE := Vector2i(1600, 780)
# model, how far to the right and to the front, how high its ground lies, turned by so many degrees, how big. The middle 40 % are all that a phone shows
const SIGHTS := [
	["paris/eiffel_5", 1, -24, 5, 20, 1.2], ["rome/colosseum_5", -26, 3, 3, 15, 0.82], ["cairo/giza_5", 35, 12, 2.5, -20, 0.78],
	["kyoto/pagoda_5", -25, -42, 12, 25, 1.3], ["rome/peter_5", 50, -32, 9, -28, 1.1], ["kyoto/castle_5", -66, -36, 17, 25, 1.2],
	["cairo/citadel_5", 82, -30, 15, -25, 1.1], ["paris/arc_5", -66, 12, 5, 28, 1.0], ["paris/moulin_5", 72, 14, 4, -28, 1.05],
	["kyoto/inari_5", -93, -12, 10, 30, 1.1], ["rome/pantheon_5", 100, 0, 8, -32, 1.1]]
const RIVER := [[30, -128], [25, -95], [35, -66], [27, -40], [24, -14], [10, 10], [-4, 27], [-7, 45], [4, 66], [-2, 95], [-22, 130]]
const ROAD := [[78, 130], [56, 84], [46, 56], [24, 41], [-4, 35], [-27, 32], [-46, 20], [-47, -4], [-42, -28], [-44, -58], [-62, -90]]
const BALLOONS := [["rome/balloon0", -37, 37, -50, 1.0], ["rome/balloon1", 30, 46, -70, 0.8], ["rome/balloon2", 73, 40, -40, 0.95]]
const CLOUDS := [["cloud0", -62, 62, -170, 2.0], ["cloud3", 42, 78, -200, 2.0], ["cloud1", 112, 66, -180, 2.3], ["cloud2", -128, 72, -190, 2.0]]
# how far along the road (0 to 1), which side, how big
const TRAFFIC := [["bus", 0.40, 1, 1.25], ["car_cinque", 0.31, -1, 1.25], ["car_berlina", 0.545, -1, 1.25], ["vespa1", 0.47, -1, 1.3], ["car_taxi", 0.23, 1, 1.25]]
const EYE := Vector3(0, 27, 200)
const TARGET := Vector3(0, 13.5, 0)
const PART := 55.0           # 32 of the shader below, and nearly twice that because the light has half its strength
const HALF_ROAD := 2.1
const LOOK := """shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform float water = 0.0;
uniform float hazy = 1.0;
uniform float soil = 0.0;
varying vec3 paint;
varying vec3 at;
vec3 lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
void vertex() { paint = lin(COLOR.rgb); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	vec3 c = paint, shine = vec3(0.0);
	if (water > 0.5) {
		float wave = noise(at.xz * vec2(0.22, 0.5)) * 0.65 + noise(at.xz * vec2(0.9, 2.2) + 7.0) * 0.35;
		c = mix(vec3(0.05, 0.25, 0.32), vec3(0.08, 0.34, 0.39), smoothstep(0.2, 0.8, wave));
		shine = vec3(0.10, 0.22, 0.32) * (0.75 + 0.45 * smoothstep(0.4, 0.85, wave));
	}
	if (soil > 0.5) {      // the banks of the river, and meadows that are not all of one green
		float n = noise(at.xz * 0.9) * 0.6 + noise(at.xz * 2.7) * 0.4;
		c *= mix(0.86, 1.12, n);
		if (at.z > -120.0) c = mix(c, vec3(0.56, 0.45, 0.25), smoothstep(1.5, 1.0, at.y + (n - 0.5) * 1.2));
		if (at.z > -120.0) c *= mix(0.62, 1.0, smoothstep(0.45, 0.8, at.y));
	}
	float far = hazy * (1.0 - exp(-max(length(VERTEX) - 185.0, 0.0) / 260.0));
	ALBEDO = c * (1.0 - far);
	// light thrown back by the ground; all of it at half strength, so that nothing is cut off
	EMISSION = 0.5 * (mix(c * vec3(0.13, 0.13, 0.11) + shine, vec3(0.50, 0.74, 0.90), far));
}
void light() { DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI; }"""
const ADD := """shader_type canvas_item;
render_mode blend_add, unshaded;
uniform sampler2D shot : filter_nearest;
void fragment() { vec4 c = texture(shot, UV); COLOR = vec4(c.rgb / 32.0, c.a); }"""      # alpha counts how often there was something

var view := SubViewport.new()
var mat := ShaderMaterial.new()
var dice := RandomNumberGenerator.new()
var hills := FastNoiseLite.new()
var crags := FastNoiseLite.new()
var woods := FastNoiseLite.new()
var river: PackedVector2Array
var road: PackedVector2Array
var deck: PackedFloat32Array      # how high the road lies at each of its points
var plots := []                   # of the sights: where, how high, how far around

func curve(points: Array) -> PackedVector2Array:
	var c := Curve2D.new()
	for i in points.size():
		var a: Array = points[maxi(i - 1, 0)]
		var b: Array = points[mini(i + 1, points.size() - 1)]
		var pull := Vector2(b[0] - a[0], b[1] - a[1]) / 6
		c.add_point(Vector2(points[i][0], points[i][1]), -pull, pull)
	c.bake_interval = 1.5
	return c.get_baked_points()

# The nearest point of a line: how far away, and which one.
func near(line: PackedVector2Array, p: Vector2) -> Vector2:
	var best := INF
	var which := 0
	for i in line.size():
		var d := p.distance_squared_to(line[i])
		if d < best:
			best = d
			which = i
	return Vector2(sqrt(best), which)

func river_half(z: float) -> float: return remap(clampf(z, -100, 90), -100, 90, 2.6, 6.5)

# The land without the road.
func land(p: Vector2) -> float:
	var back := smoothstep(0, -100, p.y)
	var h := 3.0 + back * 9 + hills.get_noise_2dv(p) * lerpf(4, 13, back)
	h += smoothstep(35, 100, absf(p.x)) * lerpf(3, 9, back)                     # a valley: higher on both sides
	var rise := smoothstep(-100, -175, p.y + 14 * hills.get_noise_2d(p.x, 300))
	h += rise * (14 + 25 * (1 - absf(crags.get_noise_2dv(p)) * 2.0) + 9 * sin(p.x * 0.035 + 2.1))
	for q in plots: h = lerpf(q[1], h, smoothstep(q[2], q[2] + 8 + q[1], p.distance_to(q[0])))
	var r := near(river, p)
	var half := river_half(p.y)
	return lerpf(-2.5, h, smoothstep(half * 0.75, half + 9 + 6 * back, r.x)) if p.y > -128 else h

func height(p: Vector2) -> float:
	var h := land(p)
	var r := near(road, p)
	if r.x < 8 and near(river, p).x > river_half(p.y) + 1.5: h = lerpf(deck[int(r.y)] - 0.12, h, smoothstep(HALF_ROAD + 0.5, 8, r.x))
	return h

func put(mesh: Mesh, where: Transform3D, with: Material = mat) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = with
	m.transform = where
	view.add_child(m)

func face(st: SurfaceTool, c: Color, a: Vector3, b: Vector3, d: Vector3) -> void:
	st.set_color(c)
	st.set_normal((d - a).cross(b - a).normalized())
	for v in [a, b, d]: st.add_vertex(v)

func quad(st: SurfaceTool, c: Color, a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> void:
	face(st, c, a, b, d)
	face(st, c, a, d, e)

func ground() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := 104
	var deep := 158
	var p := []
	for j in deep: for i in wide * 2 + 1:
		var z := 125 - j * 2.1
		var x := (i - wide) * lerpf(1.3, 2.3, j / float(deep)) + (j & 1) * 0.9
		var at := Vector2(x + dice.randf_range(-0.5, 0.5), z + dice.randf_range(-0.5, 0.5))
		p.append(Vector3(at.x, height(at), at.y))
	var row := wide * 2 + 1
	for j in deep - 1: for i in row - 1:
		var k := j * row + i
		for t in ([[k, k + 1, k + row], [k + 1, k + row + 1, k + row]] if j & 1 == 0 else [[k, k + 1, k + row + 1], [k, k + row + 1, k + row]]):
			var a: Vector3 = p[t[0]]
			var b: Vector3 = p[t[1]]
			var c: Vector3 = p[t[2]]
			face(st, soil((a + b + c) / 3, absf((c - a).cross(b - a).normalized().y)), a, b, c)
	return st.commit()

# The colour of the land at a place, on a slope whose normal points up by so much.
func soil(at: Vector3, up: float) -> Color:
	var p := Vector2(at.x, at.z)
	var c := Color("#7da14a").lerp(Color("#5f8a3f"), clampf(0.5 + woods.get_noise_2dv(p) * 1.6, 0, 1))
	c = c.lerp(Color("#a9b65a"), smoothstep(0.08, 0.5, hills.get_noise_2d(p.x * 2.2 + 90, p.y * 2.2)) * 0.6)      # dry meadows
	for i in plots.size():                                                       # sand around the sights of Cairo
		if (SIGHTS[i][0] as String).begins_with("cairo"): c = c.lerp(Color("#dcc083"), 0.95 * smoothstep(13, 0, p.distance_to(plots[i][0]) - plots[i][2] + 5 * woods.get_noise_2d(p.x * 3, p.y * 3)))
	var far := smoothstep(-85, -125, at.z)
	c = c.lerp(Color("#4d7d3c"), far * 0.7)
	c = c.lerp(Color("#8b8a86").lerp(Color("#77767a"), dice.randf()), smoothstep(0.86, 0.68, up) * maxf(far, 0.35))
	c = c.lerp(Color("#8d8b8b"), smoothstep(27, 38, at.y + 8 * woods.get_noise_2dv(p)) * far)
	c = c.lerp(Color("#f6f9fc"), smoothstep(37, 42, at.y + 9 * woods.get_noise_2d(p.x * 2, p.y * 2)) * smoothstep(0.3, 0.5, up))
	return c.lightened(dice.randf_range(0, 0.05)).darkened(dice.randf_range(0, 0.05))

func way() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := func(i: int, off: float, up: float) -> Vector3:
		var t := (road[mini(i + 1, road.size() - 1)] - road[maxi(i - 1, 0)]).normalized()
		var p := road[i] + Vector2(-t.y, t.x) * off
		return Vector3(p.x, deck[i] + up, p.y)
	for i in road.size() - 1:
		var strip := func(c: Color, a: float, b: float, up: float): quad(st, c, side.call(i, a, up), side.call(i + 1, a, up), side.call(i + 1, b, up), side.call(i, b, up))
		strip.call(Color("#d9c9a0"), -HALF_ROAD - 0.45, HALF_ROAD + 0.45, 0.05)
		strip.call(Color("#7d7c80"), -HALF_ROAD, HALF_ROAD, 0.12)
		if i % 4 < 2: strip.call(Color("#efe6cf"), -0.09, 0.09, 0.17)
		var wet := near(river, road[i])
		if wet.x > river_half(road[i].y) + 7: continue
		# the bridge: a wall on both sides, open below in arches
		var arch := 2.7 * sqrt(maxf(0, 1 - pow(fposmod(wet.x * signf(road[i].x - river[int(wet.y)].x) + 3.4, 6.8) / 3.4 - 1, 2)))
		for s in [-1, 1]:
			var o: float = s * (HALF_ROAD + 0.45)
			var stone := Color("#cdbb95").darkened(dice.randf_range(0, 0.1))
			quad(st, stone, side.call(i, o, 0.8), side.call(i + 1, o, 0.8), side.call(i + 1, o, -4.0 + arch), side.call(i, o, -4.0 + arch))
			quad(st, stone.lightened(0.2), side.call(i, o, 0.8), side.call(i + 1, o, 0.8), side.call(i + 1, o - s * 0.45, 0.8), side.call(i, o - s * 0.45, 0.8))
			quad(st, stone, side.call(i, o - s * 0.45, 0.8), side.call(i + 1, o - s * 0.45, 0.8), side.call(i + 1, o - s * 0.45, 0), side.call(i, o - s * 0.45, 0))
		quad(st, Color("#a8976f"), side.call(i, -HALF_ROAD, -4.0 + arch), side.call(i + 1, -HALF_ROAD, -4.0 + arch), side.call(i + 1, HALF_ROAD, -4.0 + arch), side.call(i, HALF_ROAD, -4.0 + arch))
	return st.commit()

# The river comes down from the mountains.
func falls() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := river[0]
	var top := land(foot + Vector2(0, -6))
	for i in 9: for k in 14:
		var spot := func(a: int, b: int) -> Vector3:
			var down := b / 14.0
			return Vector3(foot.x + (a - 4.5) * lerpf(0.5, 0.85, down), lerpf(top + 0.6, 0.3, down), foot.y - 2.5 + 5.5 * sqrt(down) + 0.15 * sin(a * 2.4))
		quad(st, Color("#f4fbff").lerp(Color("#a9d8ea"), dice.randf_range(0, 0.7) * (1 - k / 14.0)), spot.call(i, k), spot.call(i + 1, k), spot.call(i + 1, k + 1), spot.call(i, k + 1))
	return st.commit()

# Many of the same: places and tints.
func crowd(mesh: Mesh, all: Array) -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = all.size()
	for i in all.size():
		m.set_instance_transform(i, all[i])
		m.set_instance_color(i, Color(dice.randf_range(0.86, 1.06), dice.randf_range(0.84, 1.0), dice.randf_range(0.8, 0.98)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	n.material_override = mat
	view.add_child(n)

# Does something this high at p stand in front of a sight?
func hides(p: Vector2) -> bool:
	var ray := (p.x - EYE.x) / (EYE.z - p.y)
	for q in plots:
		var away: float = EYE.z - q[0].y
		if p.y > q[0].y and p.y < q[0].y + 62 and absf(q[0].x / away - ray) * away < q[2] * 0.95: return true
	return false

# Woods where the ground is made for them, single trees and bushes between. Each city's own trees stand around its sights.
func trees() -> void:
	var all := {}
	var taken := {}
	for i in 26000:
		var p := Vector2(dice.randf_range(-190, 190), dice.randf_range(-165, 112))
		if absf(p.x) > (EYE.z - p.y) * 0.5 + 6: continue
		var wood := woods.get_noise_2dv(p) + smoothstep(-45, -95, p.y) * 0.45 + smoothstep(55, 110, absf(p.x)) * 0.12
		if dice.randf() > smoothstep(0.12, 0.42, wood) * 0.8 + 0.012: continue
		if near(road, p).x < HALF_ROAD + 2.2 or near(river, p).x < river_half(p.y) + 3.5 and p.y > -135: continue
		var close := INF
		var city := ""
		for k in plots.size():
			var d: float = p.distance_to(plots[k][0]) - plots[k][2]
			if d < close:
				close = d
				city = (SIGHTS[k][0] as String).get_slice("/", 0)
		if close < 1.5: continue
		var kind: String = ["paris/tree1", "paris/tree1", "paris/tree0", "rome/tree1", "gastein/tree0"][dice.randi() % 5]
		if p.y < -62 or p.y < -30 and dice.randf() < 0.4: kind = "gastein/tree0"
		elif close < 16:
			if city == "kyoto": kind = ["kyoto/tree2", "kyoto/tree2", "kyoto/tree3", "kyoto/tree1"][dice.randi() % 4]
			elif city == "rome": kind = ["rome/tree0", "rome/tree1", "rome/tree1"][dice.randi() % 3]
			elif city == "cairo":
				if close < 9 or dice.randf() < 0.6: continue
		if hides(p):
			if p.y < -62: pass
			elif dice.randf() < 0.25: kind = "paris/tree3"
			else: continue
		var cell := Vector2i((p / 2.1).round())
		if taken.has(cell): continue
		taken[cell] = true
		var h := height(p)
		if h > 31 + 8 * dice.randf(): continue
		var big := dice.randf_range(0.7, 1.25) * (0.9 if kind == "gastein/tree0" else 1.0)
		if not all.has(kind): all[kind] = []
		all[kind].append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(big, big * dice.randf_range(0.9, 1.15), big)), Vector3(p.x, h - 0.15, p.y)))
	for k in all:
		print(k, " ", all[k].size())
		crowd(load("res://models/%s.res" % k), all[k])

# Blades of grass, flowers and stones in the meadows in front.
func tufts() -> void:
	for q in [[Color("#6a9a3a"), 5200, 0.36, 0.12], [Color("#8dab49"), 1800, 0.45, 0.1], [Color("#f7f1de"), 700, 0.3, 0.13], [Color("#f0cb52"), 500, 0.3, 0.13], [Color("#d8655c"), 300, 0.3, 0.13], [Color("#a5a19a"), 150, 0.5, 0.6]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 5:
			var a := i * TAU / 5
			var b := a + TAU / 5
			var r: float = q[3]
			var top := Vector3(cos(a) * r, q[2], sin(a) * r) if r < 0.15 else Vector3(0, q[2], 0)
			face(st, q[0], Vector3(cos(a) * r, -0.1, sin(a) * r), top, Vector3(cos(b) * r, -0.1, sin(b) * r))
		var all := []
		while all.size() < q[1]:
			var p := Vector2(dice.randf_range(-95, 95), 118 - 105 * pow(dice.randf(), 1.4))
			if woods.get_noise_2d(p.x * 4 + q[1], p.y * 4) < 0.05 and dice.randf() < 0.9: continue
			if near(road, p).x < HALF_ROAD + 0.9 or near(river, p).x < river_half(p.y) + 2 or plots.any(func(t): return p.distance_to(t[0]) < t[2] + 1): continue
			all.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.6, 1.3)), Vector3(p.x, height(p), p.y)))
		crowd(st.commit(), all)

func _initialize() -> void:
	dice.seed = 5
	for q in [[hills, 3, 0.012, 3], [crags, 8, 0.016, 4], [woods, 21, 0.03, 2]]:
		q[0].seed = q[1]
		q[0].noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		q[0].frequency = q[2]
		q[0].fractal_octaves = q[3]
	var code := Shader.new()
	code.code = LOOK
	mat.shader = code
	view.size = SIZE
	view.transparent_bg = true
	view.own_world_3d = true
	view.positional_shadow_atlas_size = 0
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	var eye := Camera3D.new()
	eye.fov = 24
	eye.near = 20
	eye.far = 700
	view.add_child(eye)
	eye.look_at_from_position(EYE, TARGET)
	eye.current = true

	river = curve(RIVER)
	road = curve(ROAD)
	for q in SIGHTS:
		var box := (load("res://models/%s.res" % q[0]) as Mesh).get_aabb()
		plots.append([Vector2(q[1], q[2]), float(q[3]), maxf(box.size.x, box.size.z) * 0.53 * q[5]])
	var raw := PackedFloat32Array()
	for p in road: raw.append(maxf(land(p), 3.6 if near(river, p).x < river_half(p.y) + 7 else 1.2))
	for i in raw.size():       # an even road
		var sum := 0.0
		var n := 0
		for k in range(maxi(i - 7, 0), mini(i + 8, raw.size())):
			sum += raw[k]
			n += 1
		deck.append(sum / n)
	var earth := mat.duplicate()
	earth.set_shader_parameter("soil", 1.0)
	put(ground(), Transform3D(), earth)
	put(falls(), Transform3D())
	put(way(), Transform3D())
	var sea := PlaneMesh.new()
	sea.size = Vector2(300, 250)
	var wet := mat.duplicate()
	wet.set_shader_parameter("water", 1.0)
	put(sea, Transform3D(Basis(), Vector3(0, 0.35, 3)), wet)
	for q in SIGHTS:
		var mesh: Mesh = load("res://models/%s.res" % q[0])
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(q[4])).scaled(Vector3.ONE * q[5]), Vector3(q[1], q[3] - 0.12, q[2]))
		put(mesh, at)
		if q[0] == "paris/moulin_5":
			var hub: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/paris.json")).sites.moulin.stages[5].spin[0]
			put(load("res://models/paris/moulin_5_spin0.res"), at * Transform3D(Basis(Vector3.BACK, 0.4), Vector3(hub.x, hub.y, hub.z)))
	for q in TRAFFIC:
		var i := int(q[1] * (road.size() - 2))
		var t: Vector2 = (road[i + 1] - road[i - 1]).normalized() * q[2]
		var p := road[i] + Vector2(-t.y, t.x) * 1.05
		put(load("res://models/%s.res" % q[0]), Transform3D(Basis(Vector3.UP, atan2(t.x, t.y)).scaled(Vector3.ONE * q[3] * 0.8), Vector3(p.x, deck[i] + 0.12, p.y)))
	trees()
	tufts()
	var clear := mat.duplicate()       # the haze lies in the valley only
	clear.set_shader_parameter("hazy", 0.45)
	for q in CLOUDS: put(load("res://models/rome/%s.res" % q[0]), Transform3D(Basis().scaled(Vector3(1, 1.35, 1.2) * q[4]), Vector3(q[1], q[2], q[3])), clear)
	for b in BALLOONS: put(load("res://models/%s.res" % b[0]), Transform3D(Basis().scaled(Vector3.ONE * b[4]), Vector3(b[1], b[2], b[3])), clear)

	var lights := []
	for q in [[Color("#ffe3b8"), 1.25], [Color("#bcd8ff"), 0.95]]:      # the sun, and a piece of the sky
		var l := DirectionalLight3D.new()
		l.light_color = q[0]
		l.light_energy = q[1] * 0.5
		l.shadow_enabled = true
		l.shadow_blur = 0.5
		l.shadow_bias = 0.05
		l.shadow_normal_bias = 1.0
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		l.directional_shadow_max_distance = 440
		view.add_child(l)
		lights.append(l)
	var looks := int(OS.get_environment("LOOKS")) if OS.has_environment("LOOKS") else 40
	var sum := SubViewport.new()
	sum.size = SIZE
	sum.disable_3d = true
	sum.use_hdr_2d = true
	sum.transparent_bg = true
	sum.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	sum.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(sum)
	var sheet := ColorRect.new()
	sheet.size = SIZE
	var add := ShaderMaterial.new()
	add.shader = Shader.new()
	add.shader.code = ADD
	add.set_shader_parameter("shot", view.get_texture())
	sheet.material = add
	sum.add_child(sheet)
	for i in looks:
		var u := (i + 0.5) / looks
		var v := fposmod(i * 0.618034, 1.0)
		var w := fposmod(i * 0.754878, 1.0)
		lights[0].look_at_from_position(Vector3(-75, 62, 62).normalized() * 100 + Vector3(v - 0.5, w - 0.5, u - 0.5) * 3.5, Vector3.ZERO)
		var up := 1 - u * 0.95
		var around := v * TAU
		lights[1].look_at_from_position(Vector3(cos(around) * sqrt(1 - up * up), up, sin(around) * sqrt(1 - up * up)) * 100, Vector3.ZERO, Vector3(0.01, 0, 1).normalized())
		eye.look_at_from_position(EYE, TARGET)
		eye.rotate_object_local(Vector3.RIGHT, (w - 0.5) * deg_to_rad(24.0) / SIZE.y)      # less than a pixel: smooth edges
		eye.rotate_object_local(Vector3.UP, (fposmod(i * 0.569840, 1.0) - 0.5) * deg_to_rad(24.0) / SIZE.y)
		for k in 2: await process_frame
		sum.render_target_update_mode = SubViewport.UPDATE_ONCE
		await process_frame
		await RenderingServer.frame_post_draw
	var img := sum.get_texture().get_image()
	var out := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for y in SIZE.y: for x in SIZE.x:
		var c := img.get_pixel(x, y)
		if c.a > 0: out.set_pixel(x, y, Color(minf(c.r * PART / c.a, 1), minf(c.g * PART / c.a, 1), minf(c.b * PART / c.a, 1), c.a / looks).linear_to_srgb())
	out.fix_alpha_edges()
	out.save_webp(OS.get_environment("OUT") if OS.has_environment("OUT") else "res://textures/title.webp", true, 0.85)
	quit()

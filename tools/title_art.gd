# Takes the picture of the loading screen, textures/title.webp: sights of all cities side by side on one small world. The sky stays see-through.
# Run it again when a sight in ROW gets a new look (it needs a screen: xvfb-run will do; tools is not imported, so copy it to models/ first):
#   cp tools/title_art.gd models/_t.gd; xvfb-run -a godot --path . --rendering-driver opengl3 --script res://models/_t.gd; rm -f models/_t.gd*
extends SceneTree

const R := 150.0           # of the small world
const SIZE := Vector2i(1600, 780)
# model, how far to the right and to the front, turned by so many degrees, how big. The middle 40 % are all that a phone shows
const ROW := [
	["paris/eiffel_5", 2, -20, 20, 1.15], ["rome/colosseum_5", -14, 8, 15, 0.8], ["cairo/giza_5", 17, 10, -20, 0.72],
	["kyoto/pagoda_5", -23, -13, 25, 1.25], ["rome/peter_5", 27, -14, -28, 1.0], ["gastein/hirt_5", -40, 5, 28, 1.0],
	["paris/arc_5", 42, 6, -25, 1.0], ["kyoto/castle_5", -48, -20, 25, 1.1], ["cairo/citadel_5", 54, -16, -25, 1.05],
	["paris/moulin_5", 65, 6, -30, 1.05], ["rome/trevi_5", -62, 4, 32, 1.0], ["kyoto/inari_5", -78, -8, 30, 1.2], ["rome/pantheon_5", 80, -8, -35, 1.0]]
const TREES := ["gastein/tree0", "rome/tree0", "rome/tree1", "kyoto/tree1", "paris/tree0"]
const BALLOONS := [["rome/balloon0", -27, 30, -30, 0.75], ["rome/balloon1", 36, 26, -28, 0.6], ["rome/balloon2", 62, 35, -40, 0.7], ["rome/balloon1", -66, 32, -40, 0.7]]
const CLOUDS := [[-52, 34, -70, 15], [-14, 41, -75, 11], [22, 36, -70, 13], [56, 24, -65, 12], [90, 34, -75, 16], [-92, 26, -70, 14], [-30, 20, -65, 9], [8, 21, -80, 12]]
const TRAFFIC := [["bus", -9, 0, 1.5], ["car_taxi", 8, 0, 1.6], ["vespa1", 15, 0, 1.7], ["car_cinque", -26, 0, 1.6], ["bus", 38, 0, 1.5], ["car_berlina", -48, 0, 1.6]]
const ROAD := 29.0         # so far to the front
const LOOK := """shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
varying vec3 paint;
void vertex() { paint = COLOR.rgb; }
void fragment() {
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = paint;
	EMISSION = paint * mix(vec3(0.30, 0.24, 0.30), vec3(0.44, 0.50, 0.66), up.y * 0.5 + 0.5);
}
void light() { DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI; }"""

var view := SubViewport.new()
var mat := ShaderMaterial.new()
var dice := RandomNumberGenerator.new()

# The place on the ball above (x, z), standing upright there.
func stand(x: float, z: float, turn: float, big: float) -> Transform3D:
	var up := Vector3(x, sqrt(R * R - x * x - z * z), z) / R
	var tilt := Basis(Quaternion(Vector3.UP, up))
	return Transform3D((tilt * Basis(Vector3.UP, deg_to_rad(turn))).scaled(Vector3.ONE * big), up * R - Vector3(0, R, 0))

func put(mesh: Mesh, where: Transform3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.transform = where
	view.add_child(m)

# A stripe along the road: from z = a to z = b.
func stripe(st: SurfaceTool, a: float, b: float, c: Color, dashed := false) -> void:
	st.set_color(c)
	for i in range(-60, 60):
		if dashed and i & 1: continue
		var q := []
		for v in [[i, a], [i + 1, a], [i + 1, b], [i, b]]:
			var x: float = v[0] * 2.0
			q.append(Vector3(x, sqrt(R * R - x * x - v[1] * v[1]) - R + (0.32 if dashed else 0.25 + (b - a) * -0.01), v[1]))
		for k in [0, 1, 2, 0, 2, 3]: st.add_vertex(q[k])

func road() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	stripe(st, ROAD - 3.4, ROAD + 3.4, Color("#f1e3c4"))
	stripe(st, ROAD - 2.6, ROAD + 2.6, Color("#6d7180"))
	stripe(st, ROAD - 0.15, ROAD + 0.15, Color("#fff3d6"), true)
	return st.commit()

# A heap of rough balls.
func cloud(at: Vector3, wide: float) -> void:
	for i in 7:
		var x := (i - 3) / 3.0
		var ball := SphereMesh.new()
		ball.radius = wide * lerpf(0.24, 0.11, absf(x)) * dice.randf_range(0.9, 1.1)
		ball.height = ball.radius * 2
		ball.radial_segments = 9
		ball.rings = 5
		var st := SurfaceTool.new()
		st.create_from(ball, 0)
		var a := st.commit_to_arrays()
		var white := PackedColorArray()
		white.resize(a[0].size())
		white.fill(Color.WHITE)
		a[Mesh.ARRAY_COLOR] = white
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		put(m, Transform3D(Basis.from_euler(Vector3(dice.randf(), dice.randf() * 6, dice.randf())).scaled(Vector3(1, 0.85, 1)), at + Vector3(x * wide * 0.45, ball.radius * 0.6 + dice.randf_range(0, 0.03) * wide, dice.randf_range(-1, 1))))

# The meadow: a rough patchwork of greens.
func ground() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 5.0
	var p := {}
	for i in range(-26, 27): for j in range(-14, 23):
		var x := i * step + dice.randf_range(-1.6, 1.6) + (j & 1) * 2.5
		var z := j * step + dice.randf_range(-1.6, 1.6)
		p[Vector2i(i, j)] = Vector3(x, sqrt(maxf(R * R - x * x - z * z, 0)) - R, z)
	for i in range(-26, 26): for j in range(-14, 22):
		var q := [p[Vector2i(i, j)], p[Vector2i(i + 1, j)], p[Vector2i(i + 1, j + 1)], p[Vector2i(i, j + 1)]]
		for t in [[0, 1, 2], [0, 2, 3]]:
			var mid: Vector3 = (q[t[0]] + q[t[1]] + q[t[2]]) / 3
			var c := Color("#7cc243").lerp(Color("#5da637"), clampf(0.5 + 0.35 * sin(mid.x * 0.13) * cos(mid.z * 0.17) + dice.randf_range(-0.3, 0.3), 0, 1))
			st.set_color(c.lerp(Color("#2f7a3a"), smoothstep(16, 60, mid.z) * 0.8))       # darker where the bar and the words are
			for k in t: st.add_vertex(q[k])
	return st.commit()

func _initialize() -> void:
	dice.seed = 5
	var code := Shader.new()
	code.code = LOOK
	mat.shader = code
	view.size = SIZE * 2
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.positional_shadow_atlas_size = 0
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffe2b0")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.shadow_blur = 0.6
	sun.shadow_normal_bias = 4.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 420
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-60, 80, 70), Vector3.ZERO)
	var eye := Camera3D.new()
	eye.fov = 19.4
	eye.near = 10
	eye.far = 600
	view.add_child(eye)
	eye.look_at_from_position(Vector3(0, 48, 215), Vector3(0, 9.5, 0))
	eye.current = true
	put(ground(), Transform3D())
	put(road(), Transform3D())
	for q in TRAFFIC:
		var right: bool = q[1] % 2 == 0
		put(load("res://models/%s.res" % q[0]), stand(q[1], ROAD + (1.3 if right else -1.3), 90 if right else -90, q[3]).translated(Vector3(0, 0.3, 0)))
	for q in CLOUDS: cloud(Vector3(q[0], q[1], q[2]), q[3])
	var taken := []
	for q in ROW:
		var mesh: Mesh = load("res://models/%s.res" % q[0])
		var at := stand(q[1], q[2], q[3], q[4])
		put(mesh, at)
		var box := mesh.get_aabb()
		taken.append([Vector2(q[1], q[2]), maxf(box.size.x, box.size.z) * 0.62 * q[4]])
		if q[0] == "paris/moulin_5":
			var hub: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/paris.json")).sites.moulin.stages[5].spin[0]
			put(load("res://models/paris/moulin_5_spin0.res"), at * Transform3D(Basis(Vector3.BACK, 0.4), Vector3(hub.x, hub.y, hub.z)))
	for i in 900:
		var p := Vector2(dice.randf_range(-105, 105), dice.randf_range(-45, 42))
		if absf(p.y - ROAD) < 4.5: continue
		if taken.any(func(t): return p.distance_to(t[0]) < t[1] + 1.5): continue
		taken.append([p, 0.6])
		put(load("res://models/%s.res" % TREES[dice.randi() % TREES.size()]), stand(p.x, p.y, dice.randf() * 360, dice.randf_range(0.75, 1.15)))
	for b in BALLOONS: put(load("res://models/%s.res" % b[0]), Transform3D(Basis().scaled(Vector3.ONE * b[4]), Vector3(b[1], b[2], b[3])))
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	for y in SIZE.y: for x in SIZE.x:      # half covered pixels are mixed with black: take that out again
		var c := img.get_pixel(x, y)
		if c.a > 0 and c.a < 1: img.set_pixel(x, y, Color(minf(c.r / c.a, 1), minf(c.g / c.a, 1), minf(c.b / c.a, 1), c.a))
	img.fix_alpha_edges()
	img.save_webp("res://textures/title.webp", true, 0.8)
	quit()

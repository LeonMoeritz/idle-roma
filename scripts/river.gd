class_name River
## The river as a net of uneven triangles that rise, sink and move along with the current. The net itself never changes: it only
## numbers the corners, and the graphics card works out where they are (WATER in shaders/lowpoly.gdshaderinc). The colour and the light of
## a triangle are worked out once for all of it, so it costs less than still water that is worked out per pixel.
## The models have a river too, a flat one, which the shader leaves out.

const FACE := 0.95       # metres, about
const LENGTH := 0.85    # along the river
const PART := 34        # rows in one piece, so that what is out of sight is not drawn
const BAY := 6          # more columns in the east where a stream runs into the river (extras.river.mouth): its mouth is filled with the
						# river's own water, so there is no seam between the two

const MURKY := {"gastein": 0.42, "kyoto": 0.5, "rome": 0.62, "paris": 0.68, "cairo": 0.64, "berlin": 0.8, "shanghai": 0.66}   # how fast the bed fades with the depth
const GROWN := {"gastein": -0.35, "kyoto": 0.15, "berlin": 0.25, "cairo": 0.1}      # more or fewer weeds down there

const MOUTH_ENDS := 2.0  # metres in which the mouth opens and closes, see bay() in lowpoly.gdshaderinc

static var fall: Array = []    # from z to z, how many metres it comes down there: only where a city lies on a mountain (tools/relief.py)

## How high it stands at z above its lowest stretch, the same sum as in lowpoly.gdshaderinc
static func rise(z: float) -> float:
	var y := 0.0
	for q: Array in fall: y += q[2] * (1.0 - smoothstep(q[0], q[1], z))
	return y

## Drops that jump up where the current runs against the piers of the bridges (foam() in lowpoly.gdshaderinc does the rest), as jets for scripts/fx.gd
static func sprays() -> Array:
	var r: Dictionary = Game.data.extras.river
	var side: float = 0.1923 * (2 * r.half - 1.7) + 0.425
	var all := []
	for b: Array in r.get("spans", []):
		var along := Vector2(-b[3], b[2])
		for d in [-1, 1]:
			var p: Vector2 = Vector2(b[0], b[1]) + Vector2(b[2], b[3]) * d * side - along * 4.0
			all.append([p.x, r.y + 0.1, p.y, -along.x * 0.35, -along.y * 0.35, 0.16, 4, 0.62, r.y - 0.35])
	return all

static func build(parent: Node3D) -> ShaderMaterial:
	var r: Dictionary = Game.data.extras.river
	RenderingServer.global_shader_parameter_set("g_river", Vector4(r.x, r.amp, r.freq, r.phase))
	var half: float = r.get("wide", r.half)   # up to the bank, which is no wall everywhere
	RenderingServer.global_shader_parameter_set("g_river_half", half)
	for k in 2:
		var c := Color(r.water[k]).srgb_to_linear()
		RenderingServer.global_shader_parameter_set(["g_river_deep", "g_river_light"][k], Vector3(c.r, c.g, c.b))
	fall = r.get("fall", [])
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	var wide := roundi(2 * half / FACE) + 2   # with a narrow strip of foam on each side
	m.set_shader_parameter("grid", Vector2(wide, LENGTH))
	m.set_shader_parameter("level", r.y)
	var wild: bool = r.has("wide")      # a stream between banks of stones, not between walls
	m.set_shader_parameter("bed", Vector4(0.12 if wild else 0.4, minf(0.35 * half, 1.1) if wild else minf(0.9 + 0.16 * half, 2.6), MURKY.get(Game.city, 0.85), GROWN.get(Game.city, 0.0)))
	var spans: Array[Vector4] = []
	for b in r.get("spans", []): spans.append(Vector4(b[0], b[1], b[2], b[3]))
	while spans.size() < 8: spans.append(Vector4.ZERO)
	m.set_shader_parameter("spans", spans)
	var falls: Array[Vector4] = []
	for q in fall: falls.append(Vector4(q[0], q[1], q[2], 0))
	while falls.size() < 4: falls.append(Vector4(0, 1, 0, 0))
	m.set_shader_parameter("falls", falls)
	var mouth: Array = r.get("mouth", [])   # from z to z, how many metres past the bank
	m.set_shader_parameter("mouth", Vector4(mouth[0], mouth[1], mouth[2], BAY) if mouth else Vector4.ZERO)
	var first := floori(r.ends[0] / LENGTH)
	var last := ceili(r.ends[1] / LENGTH)
	for from in range(first, last, PART):
		var to := mini(from + PART, last)
		var v := PackedVector3Array()
		var bay := false
		for j in range(from, to):
			var here: bool = not mouth.is_empty() and (j + 2) * LENGTH > mouth[0] - MOUTH_ENDS and (j - 1) * LENGTH < mouth[1] + MOUTH_ENDS
			bay = bay or here
			for i in wide + (BAY if here else 0): for c in 6: v.append(Vector3(i, c, j))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var box := AABB(Vector3(r.x + r.amp * sin((from * LENGTH + r.phase) * r.freq), r.y + rise(from * LENGTH), from * LENGTH), Vector3.ZERO)
		for j in range(from, to + 3): box = box.expand(Vector3(r.x + r.amp * sin((j * LENGTH + r.phase) * r.freq), r.y + rise(j * LENGTH), j * LENGTH))
		var n := MeshInstance3D.new()
		n.mesh = mesh
		n.custom_aabb = box.grow(half + 0.5 + (mouth[2] if bay else 0.0))
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(n)
	return m

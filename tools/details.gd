# The small things of cars and people: seams of the doors, handles, mirrors, grille, plates, wheel arches, wipers; noses, collars, buttons,
# belts, hands, soles, straps. All of it is flat faces and little boxes, no texture. Run it once, after tools/car_parts.gd and before weld_models.gd:
# cp tools/details.gd models/_k.gd && godot --headless --path . --script res://models/_k.gd ; rm models/_k.gd
# Another folder with models: `-- /path/to/models`. What lies on the car is thrown onto it (`_onto`), so it follows its slanted sides,
# and it takes over what the face below belongs to (a front wheel that steers, see car_parts.gd).
extends SceneTree

const SEAM := Color("#6b6b72")      # times the colour of the car
const PAINT := Color.WHITE
const DARK := Color("#33343d")
const CHROME := Color("#dcdde2")
const PLATE := Color("#f6f4ea")
const LIFT := 0.012

var st: SurfaceTool
var faces: Array                     # [corner, corner, corner, normal, uv, uv2]
var part := -1                       # which part of a person is at work (the order of exportPerson() in tools/export.js), -1: a car

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args else "res://models"
	for kind in ["cinque", "berlina", "taxi", "van", "ape"]: _work("%s/car_%s.res" % [dir, kind], call.bind("_" + kind))
	_work(dir + "/person.res", _person)
	quit()

func _work(path: String, how: Callable) -> void:
	var m: ArrayMesh = load(path)
	if m.has_meta("ready") or m.has_meta("details"):
		print(path, " has its details already, or is welded: start from the model as car_parts.gd left it")
		return
	var a := m.surface_get_arrays(0)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	faces = []
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, ix.size(), 3):
		var q := [0, 1, 2].map(func(k): return a[Mesh.ARRAY_VERTEX][ix[t + k]])
		faces.append(q + [a[Mesh.ARRAY_NORMAL][ix[t]], a[Mesh.ARRAY_TEX_UV][ix[t]], a[Mesh.ARRAY_TEX_UV2][ix[t]]])
		for k in 3: _corner(q[k], a[Mesh.ARRAY_NORMAL][ix[t + k]], a[Mesh.ARRAY_COLOR][ix[t + k]], a[Mesh.ARRAY_TEX_UV][ix[t + k]], a[Mesh.ARRAY_TEX_UV2][ix[t + k]])
	part = -1
	how.call()
	st.index()
	var out := st.commit()
	out.set_meta("details", true)
	ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
	print(path, ": ", ix.size() / 3, " -> ", out.surface_get_array_index_len(0) / 3, " triangles")

# ---- the cars; x to the left, z ahead, metres of the model

func _cinque() -> void:
	for s: int in [-1, 1]:
		_doors(s, [0.385, -0.385], 0.355, 0.7)
		_pillar(s, -0.385, 0.75, 1.07)
		_handle(s, -0.27, 0.63)
		_mirror(s, 0.36, 0.79)
		_arches(s, [0.68, -0.68], 0.26)
	_front(Vector3(0, 0.35, 1.2), 0.0)
	_bar(Vector3.BACK, Vector2(-0.24, 0.6), Vector2(0.24, 0.6), 0.03, CHROME)       # the whiskers
	_bar(Vector3.BACK, Vector2(-0.055, 0.6), Vector2(0.055, 0.6), 0.09, Color("#c43a35"))
	for i in 3: _bar(Vector3.FORWARD, Vector2(-0.2, 0.53 + i * 0.055), Vector2(0.2, 0.53 + i * 0.055), 0.024, SEAM, true)
	_wipers(0.36, 0.8, 0.22)
	_flat(Vector3.UP, [Vector2(-0.33, -0.55), Vector2(0.33, -0.55), Vector2(0.33, 0.12), Vector2(-0.33, 0.12)], Color("#4b4a52"))      # folding roof
	_back(Vector3(0, 0.35, -1.2))
	_bar(Vector3.UP, Vector2(0, 0.52), Vector2(0, 1.0), 0.02, SEAM, true)

func _berlina() -> void:
	for s: int in [-1, 1]:
		_doors(s, [0.57, -0.05, -0.57], 0.35, 0.72)
		_pillar(s, -0.05, 0.78, 1.09)
		_mirror(s, 0.6, 0.83)
	_limousine()
	for s: int in [-1, 1]: _bar(Vector3(s, 0, 0), Vector2(-0.55, 0.5), Vector2(0.55, 0.5), 0.028, CHROME)

func _taxi() -> void:
	for s: int in [-1, 1]:
		for z in [0.57, -0.05, -0.57]:
			for y in [[0.36, 0.38], [0.38, 0.575], [0.575, 0.72]]: _bar(Vector3(s, 0, 0), Vector2(z, y[0]), Vector2(z, y[1]), 0.022, DARK if y[0] == 0.38 else SEAM, y[0] != 0.38)
		_pillar(s, -0.05, 0.78, 1.09)
		_mirror(s, 0.6, 0.83)
	_limousine()
	_box(Vector3(0, 0.36, 1.43), Vector3(1.2, 0.12, 0.08), Color("#4a4a55"), Vector3.FORWARD)
	_box(Vector3(0, 0.36, -1.43), Vector3(1.2, 0.12, 0.08), Color("#4a4a55"), Vector3.BACK)
	# TAXI, in strokes
	var word := [[-0.17, 0.17, -0.09, 0.17], [-0.13, 0.17, -0.13, 0], [-0.075, 0, -0.045, 0.17], [-0.045, 0.17, -0.015, 0], [-0.065, 0.06, -0.025, 0.06], [0.01, 0, 0.08, 0.17], [0.08, 0, 0.01, 0.17], [0.125, 0, 0.125, 0.17]]
	var sign := _reach(Vector3.BACK, Vector2(0, 0), 1.24, 2.0)
	for w in word:
		for s: int in [-1, 1]: _bar(Vector3(0, 0, s), Vector2(w[0] * s * 1.15, sign.x + 0.02 + w[1] * (sign.y - sign.x - 0.04) / 0.17), Vector2(w[2] * s * 1.15, sign.x + 0.02 + w[3] * (sign.y - sign.x - 0.04) / 0.17), 0.022, DARK)

func _limousine() -> void:
	for s: int in [-1, 1]:
		_handle(s, 0.06, 0.655)
		_handle(s, -0.46, 0.655)
		_arches(s, [0.9, -0.9], 0.28)
		_bar(Vector3.UP, Vector2(s * 0.44, 0.74), Vector2(s * 0.4, 1.32), 0.02, SEAM, true)
	_front(Vector3(0, 0.36, 1.45), 0.3)
	_wipers(0.67, 0.83, 0.24)
	_back(Vector3(0, 0.36, -1.45))
	_bar(Vector3.FORWARD, Vector2(-0.56, 0.67), Vector2(0.56, 0.67), 0.02, SEAM, true)
	_bar(Vector3.FORWARD, Vector2(-0.12, 0.6), Vector2(0.12, 0.6), 0.03, CHROME)

func _van() -> void:
	for s: int in [-1, 1]:
		_doors(s, [0.82, 0.1], 0.4, 0.78)
		_bar(Vector3(s, 0, 0), Vector2(0.1, 0.82), Vector2(0.1, 1.55), 0.022, SEAM, true)
		_handle(s, 0.22, 0.88)
		_mirror(s, 0.8, 1.08)
		_arches(s, [1.0, -1.0], 0.3)
		_flat(Vector3.FORWARD, [Vector2(s * 0.09, 1.12), Vector2(s * 0.52, 1.12), Vector2(s * 0.5, 1.5), Vector2(s * 0.09, 1.5)], Color("#3a4a66"), false, -1.0)
		_box(Vector3(s * 0.09, 0.95, -1.58), Vector3(0.05, 0.14, 0.05), CHROME, Vector3.BACK)
		_box(Vector3(s * 0.5, 1.8, -0.4), Vector3(0.05, 0.05, 2.0), DARK, Vector3.DOWN)
	for z in [0.5, -0.1, -0.7, -1.3]: _box(Vector3(0, 1.81, z), Vector3(0.96, 0.04, 0.06), DARK, Vector3.DOWN)
	_box(Vector3(0.12, 1.91, -0.72), Vector3(0.52, 0.18, 0.7), Color("#b98350"), Vector3.DOWN)
	for z in [-0.9, -0.54]: _box(Vector3(0.12, 1.915, z), Vector3(0.54, 0.19, 0.05), Color("#e9d9b0"), Vector3.DOWN)
	_bar(Vector3.FORWARD, Vector2(0, 0.4), Vector2(0, 0.79), 0.024, SEAM, true)
	_bar(Vector3.FORWARD, Vector2(0, 0.81), Vector2(0, 1.68), 0.024, SEAM, true)
	_box(Vector3(0, 0.37, 1.63), Vector3(1.3, 0.12, 0.08), Color("#4a4a55"), Vector3.FORWARD)
	_box(Vector3(0, 0.37, -1.63), Vector3(1.3, 0.12, 0.08), Color("#4a4a55"), Vector3.BACK)
	_front(Vector3(0, 0.37, 1.68), 0.3, 0.52, 0.72)
	_wipers(0.95, 1.08, 0.3)
	_back(Vector3(0, 0.37, -1.68))

func _ape() -> void:
	for s: int in [-1, 1]:
		_doors(s, [0.9, 0.34], 0.34, 0.74)
		_handle(s, 0.42, 0.68)
		_mirror(s, 0.9, 0.86)
		_arches(s, [-0.6], 0.24)
		for z in [-0.12, -0.92]: _bar(Vector3(s, 0, 0), Vector2(z, 0.44), Vector2(z, 0.8), 0.03, SEAM, true)
		_bar(Vector3(s, 0, 0), Vector2(-1.16, 0.76), Vector2(0.12, 0.76), 0.026, SEAM, true)
	_wipers(0.99, 0.86, 0.2)
	for x in [-0.4, 0.4]: _bar(Vector3.FORWARD, Vector2(x, 0.44), Vector2(x, 0.8), 0.03, SEAM, true)
	_plate(Vector3.FORWARD, Vector2(0, 0.52))
	_bar(Vector3.BACK, Vector2(-0.4, 0.36), Vector2(0.4, 0.36), 0.05, CHROME)

# ---- people. A shirt, trousers, skin and so on have the colour of whoever wears them, the colours here are times that one.
# The arms swing: whatever of the body is less than 0.1 from its middle (z) goes with them (PERSON in lowpoly.gdshaderinc)

func _person() -> void:
	var all := faces
	var of := func(p: int) -> void:
		part = p
		faces = all.filter(func(f): return int(f[5].x + 0.5) == p)
	for leg in 2:
		of.call(leg)
		var x := -0.1 if leg == 0 else 0.1
		var side := signf(x)
		_flat(Vector3.BACK, [Vector2(x - 0.085, -0.42), Vector2(x + 0.085, -0.42), Vector2(x + 0.085, -0.385), Vector2(x - 0.085, -0.385)], Color("#d8d5d0"))      # soles
		_flat(Vector3(side, 0, 0), [Vector2(-0.095, -0.42), Vector2(0.175, -0.42), Vector2(0.175, -0.385), Vector2(-0.095, -0.385)], Color("#d8d5d0"))
		_bar(Vector3.UP, Vector2(x - 0.05, 0.125), Vector2(x + 0.05, 0.125), 0.02, Color("#d8d5d0"))      # laces
		for out: Vector3 in [Vector3.BACK, Vector3.FORWARD]: _bar(out, Vector2(x - 0.08, -0.29), Vector2(x + 0.08, -0.29), 0.045, Color("#c9c9cf"))      # turn-ups
	of.call(2)
	for out: Vector3 in [Vector3.BACK, Vector3.FORWARD]: _bar(out, Vector2(-0.215, 0.026), Vector2(0.215, 0.026), 0.052, Color("#54463f"))      # belt
	_bar(Vector3.BACK, Vector2(-0.03, 0.026), Vector2(0.03, 0.026), 0.045, Color("#e6c874"), false, LIFT * 1.6)
	_bar(Vector3.BACK, Vector2(0, 0.055), Vector2(0, 0.4), 0.014, Color("#c4c0bd"))
	for y in [0.13, 0.22, 0.31]: _bar(Vector3.BACK, Vector2(-0.013, y), Vector2(0.013, y), 0.026, Color("#fffaf0"), false, LIFT * 1.6)
	for s: int in [-1, 1]: _flat(Vector3.BACK, [Vector2(s * 0.01, 0.4), Vector2(s * 0.1, 0.475), Vector2(s * 0.155, 0.475), Vector2(s * 0.075, 0.355)], Color("#fffaf0"))      # collar
	_flat(Vector3.BACK, [Vector2(0.06, 0.2), Vector2(0.15, 0.2), Vector2(0.15, 0.29), Vector2(0.06, 0.29)], Color("#d5d1ce"))
	_bar(Vector3.BACK, Vector2(0.06, 0.29), Vector2(0.15, 0.29), 0.02, Color("#aaa6a4"), false, LIFT * 1.6)
	var arms := faces.filter(func(f): return absf(f[0].x + f[1].x + f[2].x) > 0.7 and f[3].y < -0.8)
	for s: int in [-1, 1]: _hand(s, arms)
	of.call(3)
	_box(Vector3(0, 0.115, 0.235), Vector3(0.05, 0.06, 0.04), Color("#f3dcd0"), Vector3.FORWARD)      # nose
	_bar(Vector3.BACK, Vector2(-0.05, 0.045), Vector2(0.05, 0.045), 0.02, Color("#a4584f"))
	for s: int in [-1, 1]:
		_flat(Vector3.BACK, [Vector2(s * 0.13, 0.05), Vector2(s * 0.19, 0.05), Vector2(s * 0.19, 0.095), Vector2(s * 0.13, 0.095)], Color("#ffbfae"))      # cheeks
		_bar(Vector3.BACK, Vector2(s * 0.115, 0.195), Vector2(s * 0.092, 0.195), 0.022, Color.WHITE, false, LIFT * 0.6)      # a glint in the eye
		_box(Vector3(s * 0.245, 0.15, 0.0), Vector3(0.035, 0.09, 0.07), Color("#f3dcd0"), Vector3(-s, 0, 0))      # ears
	# short hair has the same crown as long hair, and the cleaner of the models once took it for a double
	var crown := all.filter(func(f): return int(f[5].x + 0.5) == 5 and range(3).all(func(k): return absf(f[k].y - 0.26) < 0.005 or absf(f[k].y - 0.46) < 0.005))
	if all.filter(func(f): return int(f[5].x + 0.5) == 4).size() < 36:
		for f in crown:
			for k in 3: _corner(f[k], f[3], Color.WHITE, Vector2.ZERO, Vector2(4, 0))
			all.append([f[0], f[1], f[2], f[3], Vector2.ZERO, Vector2(4, 0)])
	for hair in [4, 5]:
		of.call(hair)
		for x in [-0.09, 0.1]: _bar(Vector3.FORWARD, Vector2(x, 0.1 if hair == 4 else -0.1), Vector2(x, 0.27), 0.018, Color("#c8c2c0"))
		_bar(Vector3.UP, Vector2(-0.14, -0.2), Vector2(-0.1, 0.16), 0.018, Color("#c8c2c0"))      # the parting
	of.call(6)          # plaited straw
	for i in 10:
		var r := Vector2.from_angle(TAU * i / 10 + 0.3142)
		_bar(Vector3.UP, r * 0.31, r * 0.4, 0.02, Color("#d9cbb0"))
		if i % 2: _bar(Vector3.UP, r * 0.05, r * 0.19, 0.018, Color("#d9cbb0"))
	of.call(7)
	_bar(Vector3.FORWARD, Vector2(-0.17, 0.29), Vector2(0.17, 0.29), 0.018, Color("#8f8a86"))
	_bar(Vector3.FORWARD, Vector2(-0.1, 0.2), Vector2(0.1, 0.2), 0.018, Color("#77736f"))
	_box(Vector3(0, 0.44, -0.24), Vector3(0.1, 0.04, 0.03), Color("#8f8a86"), Vector3.DOWN)
	for s: int in [-1, 1]: _strap(s * 0.135)
	of.call(9)
	_bar(Vector3.BACK, Vector2(-0.03, 0.22), Vector2(0.03, 0.22), 0.06, Color("#dff2fb"))
	_bar(Vector3.BACK, Vector2(-0.115, 0.275), Vector2(-0.075, 0.275), 0.03, Color("#d8d5d0"))
	faces = all

# A strap of the backpack, down the front of the shirt; the body has its own part, so this one lies where its front is
func _strap(x: float) -> void:
	var at := func(y: float) -> float: return 0.15 * lerpf(1.0, 0.82, y / 0.48) + 0.02
	_quad([Vector3(x - 0.025, 0.08, at.call(0.08)), Vector3(x + 0.025, 0.08, at.call(0.08)), Vector3(x + 0.02, 0.485, at.call(0.485)), Vector3(x - 0.03, 0.485, at.call(0.485))], Vector3.BACK, Color("#a39d98"), Vector2.ZERO, Vector2(part, 0))
	_quad([Vector3(x - 0.03, 0.487, at.call(0.485)), Vector3(x + 0.02, 0.487, at.call(0.485)), Vector3(x + 0.02, 0.487, -0.16), Vector3(x - 0.03, 0.487, -0.16)], Vector3.UP, Color("#a39d98"), Vector2.ZERO, Vector2(part, 0))

# A hand grows out of the sleeve. UV2.y = 1: it has the skin of its owner, not the colour of the shirt
func _hand(s: int, under: Array) -> void:
	var mine := under.filter(func(f): return f[0].x * s > 0)
	var n: Vector3 = mine[0][3]
	var mid := Vector3.ZERO
	for f in mine: mid += (f[0] + f[1] + f[2]) / 3.0 / mine.size()
	var right := Vector3.BACK.cross(n).normalized()
	var a := []
	for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: a.append(mid + right * k.x * 0.045 + Vector3.BACK * k.y * 0.055 - n * 0.005)
	var b := a.map(func(q): return q + n * 0.075)
	for k in 4: _quad([a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]], ((a[k] + a[(k + 1) % 4]) / 2 - mid + n * 0.005).normalized(), Color("#f7ece6"), Vector2.ZERO, Vector2(part, 1))
	_quad(b, n, Color("#f7ece6"), Vector2.ZERO, Vector2(part, 1))

# ---- parts that all cars have

func _doors(s: int, at: Array, low: float, high: float) -> void:
	for z in at: _bar(Vector3(s, 0, 0), Vector2(z, low), Vector2(z, high), 0.022, SEAM, true)
	_bar(Vector3(s, 0, 0), Vector2(at[-1], low), Vector2(at[0], low), 0.022, SEAM, true)

func _pillar(s: int, z: float, low: float, high: float) -> void: _bar(Vector3(s, 0, 0), Vector2(z, low), Vector2(z, high), 0.065, PAINT, true)

func _handle(s: int, z: float, y: float) -> void:
	var p := _hit(Vector3(s, 0, 0), Vector2(z, y))
	if p: _box(p[0] + Vector3(s * 0.012, 0, 0), Vector3(0.03, 0.03, 0.13), CHROME, Vector3(-s, 0, 0))

func _mirror(s: int, z: float, y: float) -> void:
	var p := _hit(Vector3(s, 0, 0), Vector2(z - 0.12, y))
	if not p: return
	var at := Vector3(p[0].x + s * 0.066, y + 0.02, z)
	_box(at, Vector3(0.15, 0.1, 0.07), PAINT, Vector3.ZERO, true)
	_quad([at + Vector3(-0.06, -0.035, -0.045), at + Vector3(0.06, -0.035, -0.045), at + Vector3(0.06, 0.035, -0.045), at + Vector3(-0.06, 0.035, -0.045)], Vector3.FORWARD, Color("#b9d3e2"), Vector2.ZERO, Vector2.ZERO)

func _arches(s: int, at: Array, r: float) -> void:
	var out := Vector3(s, 0, 0)
	for z: float in at:
		for i in 5:
			var p := Vector2.from_angle(PI * (0.06 + 0.88 * i / 5)); var q := Vector2.from_angle(PI * (0.06 + 0.88 * (i + 1) / 5))
			var c := Vector2(z, r)
			_flat(out, [c + p * r, c + p * (r + 0.06), c + q * (r + 0.06), c + q * r], SEAM, true)
		for i in 4:          # holes of the rim
			var p := Vector2(z, r) + Vector2.from_angle(PI * (0.25 + 0.5 * i)) * r * 0.3; var d := r * 0.09
			_flat(out, [p + Vector2(-d, -d), p + Vector2(d, -d), p + Vector2(d, d), p + Vector2(-d, d)], DARK)

func _front(plate: Vector3, wide: float, low := 0.47, high := 0.65) -> void:
	if wide > 0.0:
		_flat(Vector3.BACK, [Vector2(-wide, low), Vector2(wide, low), Vector2(wide, high), Vector2(-wide, high)], DARK)
		for i in 3: _bar(Vector3.BACK, Vector2(-wide, lerpf(low, high, 0.2 + 0.3 * i)), Vector2(wide, lerpf(low, high, 0.2 + 0.3 * i)), 0.02, CHROME, false, LIFT * 2)
	_plate(Vector3.BACK, Vector2(plate.x, plate.y))

func _back(plate: Vector3) -> void:
	_plate(Vector3.FORWARD, Vector2(plate.x, plate.y))
	_box(Vector3(-0.4, plate.y - 0.13, plate.z + 0.08), Vector3(0.08, 0.07, 0.16), DARK, Vector3.BACK)

func _plate(out: Vector3, at: Vector2) -> void:
	var w := 0.17
	var h := 0.045
	_flat(out, [at + Vector2(-w, -h), at + Vector2(w, -h), at + Vector2(w, h), at + Vector2(-w, h)], PLATE)
	var s := 1.0 if out.z > 0 else -1.0        # the blue end is on the left of who looks at it
	_flat(out, [at + Vector2(-s * w, -h), at + Vector2(-s * (w - 0.05), -h), at + Vector2(-s * (w - 0.05), h), at + Vector2(-s * w, h)], Color("#2f5fb5"), false, 0.0, LIFT * 1.5)
	_bar(out, at + Vector2(-s * 0.09, 0), at + Vector2(-s * 0.01, 0), 0.04, DARK, false, LIFT * 1.5)
	_bar(out, at + Vector2(s * 0.03, 0), at + Vector2(s * 0.13, 0), 0.04, DARK, false, LIFT * 1.5)

func _wipers(z: float, y: float, long: float) -> void:
	for x: float in [-0.3, 0.06]: _bar(Vector3.BACK, Vector2(x, y), Vector2(x + long, y + long * 0.42), 0.02, DARK)

# ---- how it gets onto the car

func _corner(p: Vector3, n: Vector3, c: Color, uv: Vector2, uv2: Vector2) -> void:
	st.set_normal(n)
	st.set_color(c)
	st.set_uv(uv)
	st.set_uv2(uv2)
	st.add_vertex(p)

func _quad(p: Array, n: Vector3, c: Color, uv: Vector2, uv2: Vector2) -> void:
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0: p = [p[3], p[2], p[1], p[0]]        # clockwise is in front
	for k in [0, 1, 2, 0, 2, 3]: _corner(p[k], n, c, uv, uv2)

# A point on the picture of the car that somebody sees who looks against `out`: from ahead and behind (x, y), from the side (z, y), from above (x, z)
func _seen(out: Vector3, q: Vector2, far: float) -> Vector3:
	if absf(out.x) > 0.5: return Vector3(out.x * far, q.y, q.x)
	return Vector3(q.x, far, q.y) if out.y > 0.5 else Vector3(q.x, q.y, out.z * far)

# The outermost face there: [point, face]
func _hit(out: Vector3, q: Vector2) -> Array:
	var best := []
	var from := _seen(out, q, 9.0)
	for f in faces:
		if f[3].dot(out) < 0.05: continue
		var p = Geometry3D.ray_intersects_triangle(from, -out, f[0], f[1], f[2])
		if p != null and (not best or p.dot(out) > best[0].dot(out)): best = [p, f]
	return best

# From where to where, in height, the topmost thing in the middle goes (the sign of the taxi)
func _reach(_out: Vector3, q: Vector2, low: float, high: float) -> Vector2:
	var top := low
	for f in faces:
		for k in 3: if absf(f[k].x) < 0.4: top = maxf(top, minf(high, f[k].y))
	var bottom := top
	for f in faces:
		if absf(f[3].z) > 0.9 and maxf(f[0].y, maxf(f[1].y, f[2].y)) > top - 0.01: for k in 3: bottom = minf(bottom, f[k].y)
	return Vector2(bottom, top)

func _flat(out: Vector3, points: Array, c: Color, painted := false, glow := 0.0, lift := LIFT) -> void:
	var mid := Vector2.ZERO
	for q: Vector2 in points: mid += q / points.size()
	var h := _hit(out, mid)
	if not h:
		print("nothing there to put it on: ", out, " ", mid)
		return
	var f: Array = h[1]
	var plane := Plane(f[3], f[0] + f[3] * lift)
	var mark: Vector2 = f[5] if part >= 0 or f[5].y >= 20 else Vector2(1, 0) if painted else Vector2.ZERO
	_quad(points.map(func(q): return plane.intersects_ray(_seen(out, q, 9.0), -out)), f[3], c, Vector2(0, glow), mark)

func _bar(out: Vector3, a: Vector2, b: Vector2, wide: float, c: Color, painted := false, lift := LIFT) -> void:
	var n := (b - a).orthogonal().normalized() * wide / 2
	_flat(out, [a - n, b - n, b + n, a + n], c, painted, 0.0, lift)

# A little box; the side that touches the car is left out
func _box(at: Vector3, size: Vector3, c: Color, hidden: Vector3, painted := false) -> void:
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			if n == hidden: continue
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1
			var w := n.cross(u)
			var q := [n - u - w, n + u - w, n + u + w, n - u + w].map(func(e): return at + e * size / 2)
			_quad(q, n, c, Vector2.ZERO, Vector2(part, 0) if part >= 0 else Vector2(1, 0) if painted else Vector2.ZERO)
			for t in [[0, 1, 2], [0, 2, 3]]: faces.append([q[t[0]], q[t[1]], q[t[2]], n, Vector2.ZERO, Vector2.ZERO])      # plates go onto bumpers

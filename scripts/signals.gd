class_name Signals extends Node3D
## Traffic lights: a city project. Each junction shows green to one pair of streets after the other.
## Cars ask open() before they turn in; people wait at a crossing while the cars of that street have green.

const GREEN := 6.0
const YELLOW := 1.2
const TURN := 8.0           # one phase: green, yellow and a moment of red for everybody
const LIT := ["#ff3b30", "#ffc629", "#37d15f"]
const WIDE := 6.6           # from pavement to pavement
const DARK := ["#4a1f22", "#4a3d1c", "#1d4028"]

var on := false
var clock := 0.0
var spots := {}             # junction -> {phases, shift, from: {street end: phase}}
var arm_of := {}            # crossing -> [junction, phase]
var posts := []             # [junction, phase, state on show, lens positions]
var lens := MultiMesh.new()
var glow := MultiMesh.new()
var check := 0.0
var walkers := []           # [crossing, are people shown green?], two heads each: one on either side of the street
var smart := false          # lights that look at the traffic: in the test city, see _decide()
var look := 0.0
var traffic: Traffic
var men := [MultiMesh.new(), MultiMesh.new()]   # the red man who stands, the green man who walks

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
			posts.append([j.node, int(a.phase), -1, y.map(func(h): return Vector3(a.post[0], h, a.post[1]) + b.z * 0.17), b])
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	ball.radial_segments = 8
	ball.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	_layer(lens, _front(ball), posts.size() * 3, m)
	var g := ShaderMaterial.new()
	g.shader = preload("res://shaders/halo.gdshader")
	_layer(glow, QuadMesh.new(), posts.size(), g)
	for i in posts.size():
		for k in 3: lens.set_instance_transform(i * 3 + k, Transform3D(posts[i][4], posts[i][3][k]))
	visible = false

## The poles of the lights for cars, as in the model "lights" (tools/web), but where Game.data.signals has them now.
static func poles() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in Game.data.signals:
		for a in j.arms:
			if a.post == null: continue
			var at := Transform3D(Basis(Vector3.UP, a.post[2]), Vector3(a.post[0], 0, a.post[1]))
			Roads.pole(st, at, 2.03, 0.1, Color("#3c4656"))
			Roads.box(st, at * Transform3D(Basis(), Vector3(0, 2.66, 0)), Vector3(0.5, 1.36, 0.3), Color("#2b333f"))
			Roads.box(st, at * Transform3D(Basis(), Vector3(0, 3.37, 0)), Vector3(0.6, 0.1, 0.42), Color("#3f4a5a"))
	return st.commit()

## Lights for people, on both sides of each crossing: one below the light for the cars, one on a pole across the street.
## They show what people do anyway (see cars_first). ok: (x, z) -> is there room for a pole?
func add_walkers(ok: Callable, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var places := []
	for j in Game.data.signals:
		for a in j.arms:
			if a.zebra < 0 or a.post == null: continue
			var b := Basis(Vector3.UP, a.post[2])
			var here := Vector3(a.post[0], 0, a.post[1])
			var there := Vector3(a.twin[0], 0, a.twin[1]) if a.has("twin") else here - b.x * WIDE
			# each head looks across the street, at whoever is waiting on the other side
			var heads := [Transform3D(Basis(Vector3.UP, a.post[2] - PI / 2), here)]
			if a.has("twin") or ok.call(there.x, there.z): heads.append(Transform3D(Basis(Vector3.UP, a.post[2] + PI / 2), there))
			for i in heads.size():
				if i == 1: Roads.pole(st, heads[i], 2.2)
				Roads.box(st, heads[i] * Transform3D(Basis(), Vector3(0, 1.88, 0.14)), Vector3(0.36, 0.74, 0.2), Color("#2c3440"))
				places.append(heads[i])
				walkers.append([int(a.zebra), -1])
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = mat
	Plate.still(node)
	add_child(node)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	for k in 2:
		_layer(men[k], _man(k == 1), places.size(), m)
		for i in places.size(): men[k].set_instance_transform(i, places[i] * Transform3D(Basis(), Vector3(0, 1.72 if k else 2.04, 0.26)))

## The half of a ball that looks out of its housing: there are hundreds of lights, and the back of each is hidden.
func _front(ball: SphereMesh) -> Mesh:
	var a := ball.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, ix.size(), 3):
		var p := v[ix[t]]
		var q := v[ix[t + 1]]
		var r := v[ix[t + 2]]
		if (q - p).cross(r - p).length() < 1e-6 or p.z + q.z + r.z < 0: continue
		for k in 3: st.add_vertex(v[ix[t + k]])
	st.index()
	return st.commit()

func _man(walks: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := [[0, 0.1, 0.07, 0.07, 0], [0, 0.02, 0.08, 0.12, 0]]   # head, body: x, y, width, height, lean
	parts += [[-0.04, -0.09, 0.045, 0.14, -0.45], [0.04, -0.09, 0.045, 0.14, 0.45], [0, 0.03, 0.2, 0.035, 0.5]] if walks else [[-0.024, -0.09, 0.04, 0.14, 0], [0.024, -0.09, 0.04, 0.14, 0], [0, 0.055, 0.24, 0.035, 0]]
	for p in parts: Roads.box(st, Transform3D(Basis(Vector3.BACK, p[4]), Vector3(p[0], p[1], 0)), Vector3(p[2], p[3], 0.02), Color.WHITE)
	return st.commit()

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

# ---- lights that look at the traffic (test city) ----
const LEAST := 4.0          # seconds of green at least ...
const MOST := 15.0          # ... and at most while others are waiting
const CLEAR := 1.3          # red for all, so that the junction gets empty
const WALK := 5.0           # so long people have green together with the cars beside them; then those who turn get their chance

## As real lights do: green lasts as long as cars keep coming, ends early when nobody uses it, and a street nobody waits
## in is left out. People ask with a button. at: phase, step: 2 green, 1 yellow, 0 red for all, t: seconds in this step.
func _decide(node: String, q: Dictionary, dt: float) -> void:
	q.t += dt
	if q.step == 1:
		if q.t >= YELLOW:
			q.step = 0
			q.t = 0.0
		return
	if q.step == 0:
		if q.t >= CLEAR:
			q.at = q.next
			q.step = 2
			q.t = 0.0
			q.walk = true
		return
	if q.t > WALK:
		if traffic.turners(node, q.at): q.turned = clock
		q.walk = clock - q.turned > 1.5
	if q.t < LEAST: return
	var on_ := -1
	for i in range(1, q.phases):
		var p: int = (q.at + i) % q.phases
		if traffic.queue(node, p):
			on_ = p
			break
	if on_ < 0 and traffic.people_wait(node, q.at): on_ = (q.at + 1) % q.phases
	if on_ < 0 or (q.t < MOST and traffic.queue(node, q.at)): return
	q.next = on_
	q.step = 1
	q.t = 0.0

func watch(t: Traffic) -> void:
	traffic = t
	smart = true
	for node in spots:
		var q: Dictionary = spots[node]
		if q.has("pair"): continue
		q.merge({"at": randi() % int(q.phases), "step": 2, "t": randf() * 4, "next": 0, "walk": true, "turned": -9.0})

## 0 red, 1 yellow, 2 green
func state(node: String, phase: int) -> int:
	var q: Dictionary = spots[node]
	if q.has("at"): return q.step if phase == q.at else 0
	var t := fmod(clock + q.shift, q.phases * TURN) - phase * TURN
	return 0 if t < 0 or t >= GREEN + YELLOW else 2 if t < GREEN else 1

## May a car that comes from this street turn into the junction?
func open(node: String, from: String) -> bool:
	return not on or not spots.has(node) or state(node, spots[node].from.get(from, 0)) == 2

## Two junctions so close together that a bus does not fit in between get one control: half a phase apart, so that every
## street of one has a moment of green together with the way on through the other.
func couple(a: String, b: String) -> void:
	if not spots.has(a) or not spots.has(b): return
	spots[b].shift = spots[a].shift + TURN / 2
	spots[a].pair = b
	spots[b].pair = a

## Yellow after green: whoever stands in the junction may clear it.
func clearing(node: String, from: String) -> bool:
	return on and spots.has(node) and state(node, spots[node].from.get(from, 0)) == 1

## Do people have to wait here because the cars of this street have green, or are about to?
func cars_first(crossing: int) -> bool:
	if not on or not arm_of.has(crossing): return false
	var a: Array = arm_of[crossing]
	var q: Dictionary = spots[a[0]]
	if q.has("at"):
		if q.step == 2: return q.at == a[1] or not q.walk
		return q.step == 1 or q.next == a[1]
	var all: float = q.phases * TURN
	return state(a[0], a[1]) > 0 or fposmod(a[1] * TURN - fmod(clock + q.shift, all), all) < 1.6

func update(dt: float) -> void:
	clock += dt
	check -= dt
	if not on: return
	if smart:
		look += dt
		if look >= 0.2:
			for n in spots: if spots[n].has("at"): _decide(n, spots[n], look)
			look = 0.0
	if check > 0: return
	check = 0.1
	for i in walkers.size():
		var w: Array = walkers[i]
		var go := 0 if cars_first(w[0]) else 1
		if go == w[1]: continue
		w[1] = go
		men[0].set_instance_color(i, Color(DARK[0] if go else LIT[0]))
		men[1].set_instance_color(i, Color(LIT[2] if go else DARK[2]))
	for i in posts.size():
		var p: Array = posts[i]
		var s := state(p[0], p[1])
		if s == p[2]: continue
		p[2] = s
		for k in 3: lens.set_instance_color(i * 3 + k, Color(LIT[k] if k == s else DARK[k]))
		var c := Color(LIT[s]).srgb_to_linear()
		glow.set_instance_transform(i, Transform3D(Basis(), p[3][s]))
		glow.set_instance_custom_data(i, Color(c.r, c.g, c.b, 1.9))

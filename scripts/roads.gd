class_name Roads extends Node3D
## Main roads (data/roads.json: chains of junctions, the most important first), their signs and their markings.
## After the German road traffic regulations (StVO): on a main road "priority road" (sign 306), "give way" (205) and a
## waiting line for whoever comes out of a side street, "give way" above "roundabout" (215) in front of a roundabout.
## A junction no main road runs through has no signs: right before left. Lights overrule the signs (§ 37).

const PACE := 1.15          # on a main road; elsewhere SLOW
const SLOW := 0.9
const POLE := Color("#8b95a1")
const BACK := Color("#a9b1bb")
const WHITE := Color("#fffdf6")
const RED := Color("#d8232f")
const YELLOW := Color("#ffc21a")
const BLUE := Color("#1f62c4")

var on := false
var arms := {}              # junction -> the two streets of the main road there, by the junction at their other end
var main := {}              # "a>b" -> is this lane part of a main road?
var missing: Array[String] = []     # approaches with no room for a sign
var bare := MeshInstance3D.new()    # signs on poles of their own
var lit := MeshInstance3D.new()     # the same while there are lights: lower down on the pole of the light
var paint := MeshInstance3D.new()

## Which streets have priority where. lanes: "a>b" -> Traffic.Way.
func find(lanes: Dictionary, deg: Dictionary) -> void:
	on = Game.testing()     # tried out in the test city first
	var all: Dictionary = Game.read_json("res://data/roads.json")
	for chain in all.get(Game.files(), []):
		for i in range(1, chain.size()):
			var k: String = chain[i - 1] + ">" + chain[i]
			assert(lanes.has(k), "no street " + k)
			main[k] = true
			main[chain[i] + ">" + chain[i - 1]] = true
			if i + 1 < chain.size() and deg[chain[i]] > 2 and not arms.has(chain[i]): arms[chain[i]] = [chain[i - 1], chain[i + 1]]

## Takes the stripes of crossings off the ground. at: x, z, x, z, ... of those that are gone.
static func strip(town: Node3D, at: Array) -> void:
	var spots := PackedVector2Array()
	for i in range(0, at.size(), 2): spots.append(Vector2(at[i], at[i + 1]))
	for t: MeshInstance3D in town.get_children():
		var box: AABB = t.transform * t.get_aabb()
		if box.position.y > 0.14 or box.end.y < 0.14: continue
		var area := Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(2)
		var mine := PackedVector2Array()
		for p in spots: if area.has_point(p): mine.append(p)
		if mine.is_empty(): continue
		var out := ArrayMesh.new()
		var taken := 0
		for s in t.mesh.get_surface_count():
			var a: Array = t.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var low := 0.139 - t.position.y
			var high := 0.141 - t.position.y
			var left := PackedInt32Array()
			for i in range(0, ix.size() - 2, 3):
				var p := v[ix[i]]
				if p.y > low and p.y < high:
					var q := v[ix[i + 1]]
					var r := v[ix[i + 2]]
					if absf(q.y - p.y) < 0.001 and absf(r.y - p.y) < 0.001:
						var m := t.transform * ((p + q + r) / 3)
						var hit := false
						for c in mine: if c.distance_squared_to(Vector2(m.x, m.z)) < 4: hit = true
						if hit: continue
				left.append(ix[i])
				left.append(ix[i + 1])
				left.append(ix[i + 2])
			taken += (ix.size() - left.size()) / 3
			a[Mesh.ARRAY_INDEX] = left
			if left.size(): out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if not taken: continue
		LivePart.made[out] = LivePart.of(t.mesh)     # nothing that moves has changed
		t.mesh = out

func has_priority(node: String, from: String) -> bool: return arms.has(node) and from in arms[node]

## Signs and markings. ok: (x, z) -> may people walk there, so is it pavement?
func build(lanes: Dictionary, deg: Dictionary, ok: Callable, mat: Material) -> void:
	if not on: return
	var st := []
	for i in 3:
		st.append(SurfaceTool.new())
		st[i].begin(Mesh.PRIMITIVE_TRIANGLES)
	var posts := {}
	for j in Game.data.signals:
		for a in j.arms: if a.post != null: posts[a.from + ">" + j.node] = a.post
	var ring := {}
	for k in lanes: if lanes[k].ring: ring[lanes[k].a] = true
	for k: String in lanes:
		var w: Traffic.Way = lanes[k]
		if w.ring or w.outer: continue
		if main.has(k): _edge_line(st[2], w)
		if deg[w.b] < 3: continue
		var round_: bool = ring.has(w.b)
		if not round_ and not arms.has(w.b): continue
		var first := not round_ and has_priority(w.b, w.a)
		if not first: _waiting_line(st[2], w)
		var at := _place(w, posts.get(k), ok)
		if at == Transform3D():
			missing.append(k)
			continue
		var light: bool = posts.has(k)
		_sign(st[0], at, 2.55, first, round_, true)
		_sign(st[1], at, 1.5 if light else 2.55, first, round_, not light)
	for i in 3:
		var m: MeshInstance3D = [bare, lit, paint][i]
		m.mesh = st[i].commit()
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if m == paint else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		Plate.still(m)
		add_child(m)

func lights(are_on: bool) -> void:
	bare.visible = on and not are_on
	lit.visible = on and are_on

func _dir(w: Traffic.Way) -> Vector2: return (w.pts[-1] - w.pts[-2]).normalized()

## Where the light stands or would stand, otherwise the first free spot on the pavement to the right.
func _place(w: Traffic.Way, post, ok: Callable) -> Transform3D:
	if post != null: return Transform3D(Basis(Vector3.UP, post[2]), Vector3(post[0], 0, post[1]))
	var f := _dir(w)
	var right := Vector2(-f.y, f.x)
	for back in [0.0, 0.6, 1.2, 2.0, 3.0]:
		if back > w.length - 0.5: break
		for side in [2.2, 1.9, 1.6]:
			var p: Vector2 = w.pts[-1] - f * back + right * side
			if ok.call(p.x, p.y): return Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.y)), Vector3(p.x, 0, p.y))
	return Transform3D()

# ---- shapes ----
static func pole(st: SurfaceTool, at: Transform3D, top: float) -> void:
	for i in 6:
		var a := Vector2.from_angle(TAU * i / 6) * 0.06
		var b := Vector2.from_angle(TAU * (i + 1) / 6) * 0.06
		var n := at.basis * Vector3(a.x + b.x, 0, a.y + b.y).normalized()
		var q := [at * Vector3(a.x, 0.08, a.y), at * Vector3(b.x, 0.08, b.y), at * Vector3(b.x, top, b.y), at * Vector3(a.x, top, a.y)]
		_tri(st, q[0], q[1], q[2], n, POLE)
		_tri(st, q[0], q[2], q[3], n, POLE)

static func box(st: SurfaceTool, at: Transform3D, size: Vector3, color: Color) -> void:
	for axis in 3:
		for side in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1
			var v := n.cross(u)
			var q := [n - u - v, n + u - v, n + u + v, n - u + v].map(func(p): return at * (p * size / 2))
			_tri(st, q[0], q[1], q[2], at.basis * n, color)
			_tri(st, q[0], q[2], q[3], at.basis * n, color)

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, color: Color) -> void:
	for v in [a, b, c]:
		st.set_color(color)
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2.ZERO)
		st.set_normal(n)
		st.add_vertex(v)

## A flat shape facing the cars, z metres in front of the pole.
func _plate(st: SurfaceTool, at: Transform3D, pts: Array, y: float, z: float, color: Color, back := false) -> void:
	var n := at.basis.z * (-1.0 if back else 1.0)
	for i in range(1, pts.size() - 1):
		_tri(st, at * Vector3(pts[0].x, y + pts[0].y, z), at * Vector3(pts[i].x, y + pts[i].y, z), at * Vector3(pts[i + 1].x, y + pts[i + 1].y, z), n, color)

func _poly(n: int, r: float, turn: float) -> Array: return range(n).map(func(i): return Vector2.from_angle(turn + TAU * i / n) * r)

func _face(st: SurfaceTool, at: Transform3D, y: float, n: int, turn: float, sizes: Array, colors: Array) -> void:
	_plate(st, at, _poly(n, sizes[0], turn), y, 0.1, BACK, true)
	for i in sizes.size(): _plate(st, at, _poly(n, sizes[i], turn), y, 0.15 + i * 0.035, colors[i])

func _sign(st: SurfaceTool, at: Transform3D, y: float, first: bool, round_: bool, own: bool) -> void:
	if own: pole(st, at, y + 0.3)
	if first:
		_face(st, at, y, 4, 0, [0.56, 0.4], [WHITE, YELLOW])
		return
	_face(st, at, y, 3, -PI / 2, [0.62, 0.37], [RED, WHITE])
	if not round_: return
	y -= 0.82
	_face(st, at, y, 14, 0, [0.4, 0.36], [WHITE, BLUE])
	for k in 3:   # three arrows that chase each other, anticlockwise as the traffic
		var a := TAU * k / 3 + 0.3
		var p := func(r: float, t: float) -> Vector2: return Vector2.from_angle(a + t) * r
		for i in 3: _plate(st, at, [p.call(0.17, i * 0.4), p.call(0.25, i * 0.4), p.call(0.25, i * 0.4 + 0.4), p.call(0.17, i * 0.4 + 0.4)], y, 0.22, WHITE)
		_plate(st, at, [p.call(0.11, 1.15), p.call(0.31, 1.15), p.call(0.21, 1.7)], y, 0.22, WHITE)

func _stripe(st: SurfaceTool, a: Vector2, b: Vector2, wide: float) -> void:
	var s := (b - a).normalized().orthogonal() * wide / 2
	var q := [a - s, b - s, b + s, a + s].map(func(v): return Vector3(v.x, 0.137, v.y))
	_tri(st, q[0], q[1], q[2], Vector3.UP, WHITE)
	_tri(st, q[0], q[2], q[3], Vector3.UP, WHITE)

## A broken thick line across the lane, just before the crossing.
func _waiting_line(st: SurfaceTool, w: Traffic.Way) -> void:
	var f := _dir(w)
	var right := Vector2(-f.y, f.x)
	var c: Vector2 = w.pts[-1] + f * 0.2
	for x in [-0.6, 0.0, 0.6]: _stripe(st, c + right * (x - 0.2), c + right * (x + 0.2), 0.3)

## A main road has a line along its edge.
func _edge_line(st: SurfaceTool, w: Traffic.Way) -> void:
	var old := Vector2.INF
	for i in w.pts.size():
		var d := w.cum[i]
		var f := (w.pts[mini(i + 1, w.pts.size() - 1)] - w.pts[maxi(i - 1, 0)]).normalized()
		var p := w.pts[i] + Vector2(-f.y, f.x) * 0.8
		var free := d > 0.3 and d < w.length - 0.3 and not w.zebras.any(func(z): return absf(z[1] - d) < 1.1)
		if free and old != Vector2.INF: _stripe(st, old, p, 0.09)
		old = p if free else Vector2.INF

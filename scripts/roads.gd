class_name Roads extends Node3D
## Main roads (data/roads.json: chains of junctions, the most important first), their signs and their markings.
## After the German road traffic regulations (StVO): on a main road "priority road" (sign 306), "give way" (205) and a
## waiting line for whoever comes out of a side street, "give way" above "roundabout" (215) in front of a roundabout.
## A junction no main road runs through has no signs: right before left. Lights overrule the signs (§ 37).

const SIZE := 0.8       # signs, lights and their poles are modelled for people of the old size
const PACE := 1.15          # on a main road; elsewhere SLOW
const SLOW := 0.9
const POLE := Color("#8b95a1")
const BACK := Color("#a9b1bb")
const WHITE := Color("#fffdf6")
const RED := Color("#d8232f")
const YELLOW := Color("#ffc21a")
const BLUE := Color("#1f62c4")
const INK := Color("#22252b")

var arms := {}              # junction -> the two streets of the main road there, by the junction at their other end
var chains := []            # the main roads: junction after junction
var main := {}              # "a>b" -> is this lane part of a main road?
var missing: Array[String] = []     # approaches with no room for a sign
var bare := MeshInstance3D.new()    # signs on poles of their own
var lit := MeshInstance3D.new()     # the same while there are lights: lower down on the pole of the light
var paint := MeshInstance3D.new()           # markings that are always there ...
var bare_paint := MeshInstance3D.new()      # ... without lights ...
var lit_paint := MeshInstance3D.new()       # ... and with lights

static var _all_roads: Dictionary = {}

## Which streets have priority where. lanes: "a>b" -> Traffic.Way.
func find(lanes: Dictionary, deg: Dictionary) -> void:
	if _all_roads.is_empty(): _all_roads = Game.read_json("res://data/roads.json")
	chains = _all_roads.get(Game.city, [])
	for chain in chains:
		for i in range(1, chain.size()):
			var k: String = chain[i - 1] + ">" + chain[i]
			assert(lanes.has(k), "no street " + k)
			main[k] = true
			main[chain[i] + ">" + chain[i - 1]] = true
			if i + 1 < chain.size() and deg[chain[i]] > 2 and not arms.has(chain[i]): arms[chain[i]] = [chain[i - 1], chain[i + 1]]

## Takes the stripes of the old crossings off the ground (at: x, z, x, z, ...), and the dashes in the middle of the street where new ones are, always whole.
static func strip(town: Node3D, at: Array, new: Array) -> void:
	var spots := PackedVector2Array()
	for i in range(0, at.size(), 2): spots.append(Vector2(at[i], at[i + 1]))
	var olds := spots.size()
	for q in new: spots.append(Vector2(q.x, q.z))
	for t: MeshInstance3D in town.get_children():
		var box: AABB = t.transform * t.get_aabb()
		if box.position.y > 0.155 or box.end.y < 0.1373: continue
		var area := Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(2)
		var mine := PackedVector2Array()
		var fresh := PackedVector2Array()
		for i in spots.size(): if area.has_point(spots[i]): (mine if i < olds else fresh).append(spots[i])
		if mine.is_empty() and fresh.is_empty(): continue
		var out := ArrayMesh.new()
		var taken := 0
		for s in t.mesh.get_surface_count():
			var a: Array = t.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var low := 0.1373 - t.position.y
			var high := 0.155 - t.position.y
			var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var left := PackedInt32Array()
			var flat := PackedInt32Array()      # what is painted there, as the first corner of each triangle in ix
			var gone := {}                      # corners of what goes: the rest of a stroke goes with it, half of one looks like a spike
			var key := func(k: int) -> Vector2i: return Vector2i(roundi(v[k].x * 50), roundi(v[k].z * 50))
			for i in range(0, ix.size() - 2, 3):
				var p := v[ix[i]]
				var q := v[ix[i + 1]]
				var r := v[ix[i + 2]]
				if p.y <= low or p.y >= high or absf(q.y - p.y) >= 0.001 or absf(r.y - p.y) >= 0.001: continue
				var m := t.transform * ((p + q + r) / 3)
				var near := 1e9
				for o in fresh: near = minf(near, o.distance_squared_to(Vector2(m.x, m.z)))
				if c[ix[i]].b > 0.9: for o in mine: near = minf(near, o.distance_squared_to(Vector2(m.x, m.z)))     # white: stripes
				if near < 16: flat.append(i)
				if near < 4: for k in 3: gone[key.call(ix[i + k])] = true
			var lost := {}
			var more := not gone.is_empty()
			while more:
				more = false
				for i in flat:
					if lost.has(i) or not range(3).any(func(k: int) -> bool: return gone.has(key.call(ix[i + k]))): continue
					lost[i] = true
					more = true
					for k in 3: gone[key.call(ix[i + k])] = true
			for i in range(0, ix.size() - 2, 3): if not lost.has(i): left.append_array([ix[i], ix[i + 1], ix[i + 2]])
			taken += (ix.size() - left.size()) / 3
			a[Mesh.ARRAY_INDEX] = left
			if left.size(): out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if not taken: continue
		LivePart.made[out] = LivePart.of(t.mesh)     # nothing that moves has changed
		t.mesh = out

func has_priority(node: String, from: String) -> bool: return arms.has(node) and from in arms[node]

## Signs and markings. ok: (x, z) -> may people walk there, so is it pavement?
func build(ways: Array, lanes: Dictionary, deg: Dictionary, ok: Callable, mat: Material, tram: Array = []) -> void:
	var st := []
	for i in 5:
		st.append(SurfaceTool.new())
		st[i].begin(Mesh.PRIMITIVE_TRIANGLES)
	var posts := {}
	for j in Game.data.signals:
		for a in j.arms: if a.post != null: posts[a.from + ">" + j.node] = a.post
	guides.clear()
	var lefts: Array = []
	islands.assign(Game.data.get("islands", []).map(func(q: Array) -> PackedVector2Array: return PackedVector2Array(range(0, q.size(), 2).map(func(i: int) -> Vector2: return Vector2(q[i], q[i + 1])))))
	var ring := {}
	for k in lanes: if lanes[k].ring: ring[lanes[k].a] = true
	var poles := []             # where signs stand: another one goes on the same pole
	for k: String in lanes:
		var w: Traffic.Way = lanes[k]
		if w.ring or w.outer: continue
		if not main.has(k) and deg[w.a] > 2 and (arms.has(w.a) or ring.has(w.a)): _zone(st, w, ok)
		if w.beyond: _lanes(st[2], w, deg[w.b] > 2)
		if deg[w.b] < 3: continue
		if w.beyond: pass
		elif lanes.has(w.b + ">" + w.a): _middle_line(st[2], w, lanes[w.b + ">" + w.a])
		var light: bool = posts.has(k)
		if light:
			_stop_line(st[4], w)
			if w.beyond: _stop_line(st[4], w.beyond)
			if w.beyond:
				for lane: Traffic.Way in [w, w.beyond]:
					if not lane.turns.is_empty() and lane.turns.all(func(t: Traffic.Way) -> bool: return t.says == 1): lefts.append_array(lane.turns)
					if OS.has_environment("GL"): print("lane ", k, " ", lane == w, " ", lane.turns.map(func(t: Traffic.Way) -> int: return t.says))
		var round_: bool = ring.has(w.b)
		if not round_ and not arms.has(w.b): continue
		var first := not round_ and has_priority(w.b, w.a)
		if not first:
			_waiting_line(st[3 if light else 2], w)
			if w.beyond: _waiting_line(st[3 if light else 2], w.beyond)
		var at := _place(w, posts.get(k), ok)
		if at == Transform3D():
			missing.append(k)
			continue
		poles.append(at)
		var own := _place(w, null, ok) if w.halt < w.length else at       # the light stands in front of the crossing, the sign at the corner
		if own == Transform3D(): own = at
		_sign(st[0], own, 2.55, first, round_, true)
		_sign(st[1], at, 1.5 if light else 2.55, first, round_, not light)
	lefts.sort_custom(func(a: Traffic.Way, b: Traffic.Way) -> bool: return a.length > b.length)
	for t: Traffic.Way in lefts: _guide(st[2], t)
	_crossings(st, ways, poles, ok)
	_rails(st[2], tram)
	var h: Array = Game.data.get("hatch", [])      # barred areas (sign 298) from tools/hatch.py
	for i in range(0, h.size() - 5, 6): _tri(st[2], Vector3(h[i], 0.15, h[i + 1]), Vector3(h[i + 2], 0.15, h[i + 3]), Vector3(h[i + 4], 0.15, h[i + 5]), Vector3.UP, WHITE)
	for i in 5:
		var m: MeshInstance3D = [bare, lit, paint, bare_paint, lit_paint][i]
		m.mesh = Relief.lay(st[i].commit(), i > 1)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if i > 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		Ground.tell(m)
		Plate.still(m)
		add_child(m)

func lights(are_on: bool) -> void:
	bare.visible = not are_on
	bare_paint.visible = not are_on
	lit.visible = are_on
	lit_paint.visible = are_on

## Where people cross. Without a light: zebra stripes (sign 293) and the blue sign 350 for each direction of the traffic.
## With one: two broken lines, because there the light says who goes.
## Nothing white beyond the kerb: ribbed stones there looked like stripes that run on over the pavement.
func _crossings(st: Array, ways: Array, poles: Array, ok: Callable) -> void:
	var over := {}             # crossing -> which ways cars drive over it
	for w: Traffic.Way in ways:
		for z in w.zebras:
			var i := clampi(w.cum.bsearch(z[1]), 1, w.pts.size() - 1)
			over.get_or_add(int(z[0]), []).append((w.pts[i] - w.pts[i - 1]).normalized())
	for i in Game.data.crossings.size():
		var q: Dictionary = Game.data.crossings[i]
		var c := Vector2(q.x, q.z)
		var n := Vector2(q.dx, q.dz)
		var f := n.orthogonal()
		var edge: Array = q.get("kerb", [-q.half, q.half])       # where the carriageway ends on both sides; the stripes stay inside
		var bars: Array = q.get("bars", [])
		if not q.has("bars"):
			var many := int((q.half * 2 - 0.1) / 0.72)
			for k in many: bars.append([(k - (many - 1) / 2.0) * 0.72, -0.8, 0.8])
		for b in bars: _stripe(st[3 if q.lit else 2], c + n * b[0] + f * b[1], c + n * b[0] + f * b[2], 0.36, 0.151)
		if q.lit:
			var dashes := int((edge[1] - edge[0] - 0.3) / 0.75)
			for k in dashes:
				var m: Vector2 = c + n * ((edge[0] + edge[1]) / 2 + (k - (dashes - 1) / 2.0) * 0.75)
				for side in [-0.95, 0.95]: _stripe(st[4], m + f * side - n * 0.22, m + f * side + n * 0.22, 0.12, 0.151)
		for side in [-1.0, 1.0]:
			var e: Vector2 = c + n * (edge[1] + 0.45 if side > 0 else edge[0] - 0.45)
			var way: Vector2 = f * side      # traffic that has this side to its right
			if way.orthogonal().dot(n * side) > 0: way = -way
			if not over.get(i, []).any(func(d): return d.dot(way) > 0.3): continue
			var at := Transform3D()
			var y := 2.5
			for o: Transform3D in poles:
				if Vector2(o.origin.x, o.origin.z).distance_to(e - way * 1.2) < 1.2 and Vector2(o.basis.z.x, o.basis.z.z).dot(way) < -0.7 * SIZE:
					at = o
					y = 1.62
			if at == Transform3D():
				for t in [Vector2(1.25, 0.15), Vector2(1.5, 0.15), Vector2(1.25, 0.45), Vector2(1.25, -0.1), Vector2(1.8, 0.2), Vector2(-1.3, 0.2)]:
					var p: Vector2 = e - way * t.x + n * side * t.y
					if ok.call(p.x, p.y):
						at = stand(atan2(-way.x, -way.y), Vector3(p.x, 0, p.y))
						break
			if at == Transform3D():
				missing.append("crossing %d" % i)
				continue
			for s in [0] if q.lit else [0, 1]:
				if y > 2: pole(st[s], at, y + 0.4)
				_crossing_sign(st[s], at, y)

## The side streets are zones of 30 km/h, where right goes before left: a sign and a number on the road where one drives in.
func _zone(st: Array, w: Traffic.Way, ok: Callable) -> void:
	var f := (w.pts[1] - w.pts[0]).normalized()
	var right := Vector2(-f.y, f.x)
	for t in [Vector2(0.6, 1.9), Vector2(1.2, 1.9), Vector2(0.6, 1.6), Vector2(2.0, 1.9), Vector2(1.2, 2.2), Vector2(3.0, 1.8)]:
		var p: Vector2 = _on(w, t.x) + right * t.y
		if not ok.call(p.x, p.y): continue
		var at := stand(atan2(-f.x, -f.y), Vector3(p.x, 0, p.y))
		for s in 2:
			pole(st[s], at, 2.8)
			_plate(st[s], at, [Vector2(-0.42, -0.5), Vector2(0.42, -0.5), Vector2(0.42, 0.5), Vector2(-0.42, 0.5)], 2.45, 0.1, BACK, true)
			_plate(st[s], at, [Vector2(-0.42, -0.5), Vector2(0.42, -0.5), Vector2(0.42, 0.5), Vector2(-0.42, 0.5)], 2.45, 0.13, WHITE)
			_plate(st[s], at, _poly(14, 0.37, 0), 2.53, 0.16, RED)
			_plate(st[s], at, _poly(14, 0.28, 0), 2.53, 0.19, WHITE)
			_digits(func(a, b): _plate(st[s], at, [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)], 2.53, 0.22, INK), 0.15, 0.3, 0.045)
			_plate(st[s], at, [Vector2(-0.27, -0.42), Vector2(0.27, -0.42), Vector2(0.27, -0.34), Vector2(-0.27, -0.34)], 2.45, 0.16, INK)      # stands for the word "ZONE"
		break
	if w.length < 22 or w.zebras.any(func(z): return z[1] < 4.6): return
	var c := _on(w, 2.6)
	var g := (_on(w, 3.2) - _on(w, 2.0)).normalized()
	var r := Vector2(-g.y, g.x)
	_digits(func(a, b): _flat(st[2], c + r * a.x + g * a.y, c + r * b.x + g * a.y, c + r * b.x + g * b.y, c + r * a.x + g * b.y, 0.15, WHITE), 0.5, 1.5, 0.12)

## "30" out of bars, put[a, b] draws one from corner to corner: each digit is wide and tall, the bars are thick.
func _digits(put: Callable, wide: float, tall: float, thick: float) -> void:
	var x := -wide - thick * 0.6
	for y in [-tall / 2, -thick * 0.7, tall / 2 - thick * 1.4]: put.call(Vector2(x, y), Vector2(x + wide - thick, y + thick * 1.4))
	put.call(Vector2(x + wide - thick, -tall / 2), Vector2(x + wide, tall / 2))
	x = thick * 0.6
	for y in [-tall / 2, tall / 2 - thick * 1.4]: put.call(Vector2(x + thick, y), Vector2(x + wide - thick, y + thick * 1.4))
	for at in [x, x + wide - thick]: put.call(Vector2(at, -tall / 2), Vector2(at + thick, tall / 2))

## Sign 350: a white triangle on blue with somebody who walks over stripes.
func _crossing_sign(st: SurfaceTool, at: Transform3D, y: float) -> void:
	_face(st, at, y, 4, PI / 4, [0.52, 0.47], [WHITE, BLUE])
	_plate(st, at, [Vector2(-0.29, -0.23), Vector2(0.29, -0.23), Vector2(0, 0.29)], y, 0.22, WHITE)
	_plate(st, at, _poly(6, 0.04, 0), y + 0.13, 0.25, INK)
	for b in [[Vector2(0, 0.08), Vector2(0.0, -0.05), 0.07], [Vector2(0, -0.04), Vector2(0.08, -0.17), 0.04], [Vector2(0, -0.04), Vector2(-0.08, -0.17), 0.04], [Vector2(-0.08, 0.0), Vector2(0.08, 0.05), 0.03]]:
		var s: Vector2 = (b[1] - b[0]).normalized().orthogonal() * b[2] / 2
		var pts := [b[0] - s, b[1] - s, b[1] + s, b[0] + s]
		_plate(st, at, pts, y, 0.25, INK)

func _on(w: Traffic.Way, d: float) -> Vector2:
	var i := clampi(w.cum.bsearch(d, false) - 1, 0, w.pts.size() - 2)
	return w.pts[i].lerp(w.pts[i + 1], clampf((d - w.cum[i]) / maxf(1e-4, w.cum[i + 1] - w.cum[i]), 0, 1))

func _dir(w: Traffic.Way) -> Vector2: return (w.pts[-1] - w.pts[-2]).normalized()

## Where the light stands or would stand, otherwise the first free spot on the pavement to the right.
func _place(w: Traffic.Way, post, ok: Callable) -> Transform3D:
	if post != null: return stand(post[2], Vector3(post[0], 0, post[1]))
	var f := _dir(w)
	var right := Vector2(-f.y, f.x)
	for back in [0.0, 0.6, 1.2, 2.0, 3.0]:
		if back > w.length - 0.5: break
		for side in [2.2, 1.9, 1.6]:
			var p: Vector2 = w.pts[-1] - f * back + right * side
			if ok.call(p.x, p.y): return stand(atan2(-f.x, -f.y), Vector3(p.x, 0, p.y))
	return Transform3D()

# ---- shapes ----
## Signs and lights belong to the same world as the people below them: SIZE makes them fit Glide.SCALE.
static func stand(ry: float, at: Vector3) -> Transform3D: return Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * SIZE), at)

static func pole(st: SurfaceTool, at: Transform3D, top: float, r := 0.06, color := POLE) -> void:
	for i in 6:
		var a := Vector2.from_angle(TAU * i / 6) * r
		var b := Vector2.from_angle(TAU * (i + 1) / 6) * r
		var n := at.basis * Vector3(a.x + b.x, 0, a.y + b.y).normalized()
		var q := [at * Vector3(a.x, 0.08, a.y), at * Vector3(b.x, 0.08, b.y), at * Vector3(b.x, top, b.y), at * Vector3(a.x, top, a.y)]
		_tri(st, q[0], q[1], q[2], n, color)
		_tri(st, q[0], q[2], q[3], n, color)

static func box(st: SurfaceTool, at: Transform3D, size: Vector3, color: Color, glow := 0.0, part := 0.0) -> void:
	for axis in 3:
		for side in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1
			var v := n.cross(u)
			var q := [n - u - v, n + u - v, n + u + v, n - u + v].map(func(p): return at * (p * size / 2))
			_tri(st, q[0], q[1], q[2], (at.basis * n).normalized(), color, glow, part)
			_tri(st, q[0], q[2], q[3], (at.basis * n).normalized(), color, glow, part)

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, color: Color, glow := 0.0, part := 0.0) -> void:
	for v in [a, b, c]:
		st.set_color(color)
		st.set_uv(Vector2(0, glow))
		st.set_uv2(Vector2(part, 0))
		st.set_normal(n)
		st.add_vertex(v)

## A flat shape facing the cars, z metres in front of the pole.
func _plate(st: SurfaceTool, at: Transform3D, pts: Array, y: float, z: float, color: Color, back := false) -> void:
	var n := at.basis.z.normalized() * (-1.0 if back else 1.0)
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

func _stripe(st: SurfaceTool, a: Vector2, b: Vector2, wide: float, y := 0.15, color := WHITE) -> void:
	var s := (b - a).normalized().orthogonal() * wide / 2
	var n := ceili(a.distance_to(b)) if Ground.top > 0 else 1      # short pieces follow the hills
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		_flat(st, p - s, q - s, q + s, p + s, y, color)

func _flat(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, y: float, color: Color) -> void:
	var q := [a, b, c, d].map(func(v): return Vector3(v.x, y, v.y))
	_tri(st, q[0], q[1], q[2], Vector3.UP, color)
	_tri(st, q[0], q[2], q[3], Vector3.UP, color)

## A broken thick line across the lane, just before the crossing (sign 341).
func _waiting_line(st: SurfaceTool, w: Traffic.Way) -> void:
	var f := _dir(w)
	var right := Vector2(-f.y, f.x)
	var c: Vector2 = w.pts[-1] + f * 0.2
	for x in [-0.6, 0.0, 0.6]: _stripe(st, c + right * (x - 0.2), c + right * (x + 0.2), 0.3)

## Where cars stop at a red light (sign 294).
func _stop_line(st: SurfaceTool, w: Traffic.Way) -> void:
	var f := _dir(w) if w.halt >= w.length else (_on(w, w.halt + 0.3) - _on(w, w.halt - 0.3)).normalized()
	var right := Vector2(-f.y, f.x)
	var c: Vector2 = _on(w, minf(w.halt, w.length)) + f * 0.2
	_stripe(st, c - right * 0.85, c + right * 0.85, 0.3)

## In front of a junction the line in the middle has no gaps (sign 295): nobody overtakes there.
func _middle_line(st: SurfaceTool, w: Traffic.Way, o: Traffic.Way) -> void:
	if w.length < 7: return
	var old := Vector2.INF
	for k in 9:
		var d := w.length - 0.1 - k * 0.6
		if w.zebras.any(func(z): return absf(z[1] - d) < 1.4): return
		var p := _on(w, d)
		var best := INF
		var m := p
		for i in range(1, o.pts.size()):
			var q := Geometry2D.get_closest_point_to_segment(p, o.pts[i - 1], o.pts[i])
			if q.distance_to(p) < best:
				best = q.distance_to(p)
				m = q
		var mid := (p + m) / 2
		if _on_island(mid): return
		if old != Vector2.INF: _stripe(st, old, mid, 0.11, 0.1505)
		old = mid

## Two lanes one way: strokes between them (sign 340), without gaps near the junction (295), where nobody may change over any more,
## and in every lane arrows for where it leads (297).
var islands: Array[PackedVector2Array] = []      # built between the lanes by tools/islands.py
func _on_island(p: Vector2) -> bool: return islands.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, q))

const GUIDE := [0.6, 0.6, 0.09]      # a dash, the gap behind it, its width
const HINT := 0.6                    # so much of the turn is marked, the rest finds itself
const LONG := 7.5                    # a shorter turn needs no help
var guides: Array[PackedVector2Array] = []

## Dashed lines (sign 340) only lead out of a lane that is for turning left alone, beside another one: where a street has one lane, or both lead straight on,
## nobody needs them. It goes on from the middle line of their street towards that of the
## next one, so each corner of a junction has one at most and none crosses another: one that would is left out as a whole.
func _guide(st: SurfaceTool, t: Traffic.Way) -> void:
	if t.length < LONG: return
	var mine := PackedVector2Array()
	var d := 0.6
	while d + GUIDE[0] < t.length * HINT:
		mine.append(_beside(t, d, -0.92))
		mine.append(_beside(t, d + GUIDE[0], -0.92))
		d += GUIDE[0] + GUIDE[1]
	if mine.size() < 6: return
	for g in guides:
		for i in range(1, g.size()):
			for k in range(1, mine.size()):
				var near := Geometry2D.get_closest_points_between_segments(g[i - 1], g[i], mine[k - 1], mine[k])
				if near[0].distance_squared_to(near[1]) < 0.8: return
	guides.append(mine)
	for i in range(0, mine.size(), 2):
		if not _on_island((mine[i] + mine[i + 1]) / 2): _stripe(st, mine[i], mine[i + 1], GUIDE[2], 0.1505)

func _beside(t: Traffic.Way, d: float, side: float) -> Vector2:
	var f := (_on(t, minf(d + 0.2, t.length)) - _on(t, maxf(d - 0.2, 0.0))).normalized()
	return _on(t, d) + Vector2(-f.y, f.x) * side

const STROKE := 1.3
const SOLID := 8.0
func _lanes(st: SurfaceTool, w: Traffic.Way, junction: bool) -> void:
	var o := w.beyond
	var end := minf(w.halt, w.length) if junction else w.length + 0.6
	var mid := func(d: float) -> Vector2: return (_on(w, d) + _on(o, d * o.length / w.length)) / 2
	var free := func(a: float, b: float) -> bool: return not w.zebras.any(func(z): return z[1] > a - 1.3 and z[1] < b + 1.3)
	var d := 0.4
	while d < end - 0.6:
		var solid := junction and d > end - SOLID
		var to := minf(d + STROKE, end - 0.1)
		if free.call(d, to): _stripe(st, mid.call(d), mid.call(to), 0.11, 0.1505)
		d = to if solid else d + STROKE * 2.4 if not junction or d + STROKE * 2.4 < end - SOLID else maxf(to, end - SOLID)
	if not junction: return
	for lane: Traffic.Way in [w, o]:
		var says := {}
		for t in lane.turns: says[t.says] = true
		if says.is_empty(): continue
		for back: float in [2.6, 9.5]:
			var a := minf(lane.halt, lane.length) - back
			if a > 3 and free.call(a - 1.2, a + 1.2): _arrow(st, _on(lane, a), (_on(lane, a + 0.5) - _on(lane, a - 0.5)).normalized(), says)

## says: 0 straight on, 1 left, 2 right, as in Way.says
func _arrow(st: SurfaceTool, at: Vector2, f: Vector2, says: Dictionary) -> void:
	var right := Vector2(-f.y, f.x)
	var p := func(along: float, side: float) -> Vector2: return at + f * along + right * side
	var head := func(tip: Vector2, dir: Vector2) -> void:
		var n := dir.orthogonal() * 0.27
		_flat(st, tip, tip, tip - dir * 0.62 + n, tip - dir * 0.62 - n, 0.1505, WHITE)
	_stripe(st, p.call(-1.1, 0), p.call(0.5 if says.has(0) else 0.02, 0), 0.13, 0.1505)
	if says.has(0): head.call(p.call(1.1, 0), f)
	for k in [1, 2]:
		if not says.has(k): continue
		var s := 1.0 if k == 2 else -1.0
		var from: float = -0.45 if says.has(0) else 0.0
		_stripe(st, p.call(from - 0.04, 0), p.call(from + 0.2, 0.24 * s), 0.13, 0.1505)
		head.call(p.call(from + 0.44, 0.72 * s), (f * 0.42 + right * s).normalized())

## The grooved rails of the trams, let into the lanes of their round.
func _rails(st: SurfaceTool, round_: Array) -> void:
	const HALF := 0.38
	var done := {}
	for w: Traffic.Way in round_:
		if done.has(w.i): continue
		done[w.i] = true
		if not w.up.is_empty(): push_warning("no rails on pillars: ", w.a, ">", w.b)
		for e: float in [-1.0, 1.0]:
			for q: Array in [[-0.055, 0.05, Color("#454b57")], [0.0, 0.07, Color("#959fab")], [0.055, 0.05, Color("#454b57")]]:      # the steel between its grooves, side by side: one over the other they flicker from afar
				var last := []
				for i in w.pts.size():
					var along := (w.pts[mini(i + 1, w.pts.size() - 1)] - w.pts[maxi(i - 1, 0)]).normalized().orthogonal()
					var mid: Vector2 = w.pts[i] + along * (e * HALF + q[0])
					var now := [mid - along * q[1] / 2, mid + along * q[1] / 2]
					if last and w.pts[i] != w.pts[i - 1]: _flat(st, last[0], now[0], now[1], last[1], 0.1495, q[2])
					last = now

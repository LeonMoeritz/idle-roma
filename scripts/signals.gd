class_name Signals extends Node3D
## Traffic lights: a city project. Each junction shows green to one pair of streets after the other.
## Cars ask open() before they turn in; people wait at a crossing while the cars of that street have green.

const LIT := ["#ff3b30", "#ffc629", "#37d15f"]
const WIDE := 6.6           # from pavement to pavement
const DARK := ["#4a1f22", "#4a3d1c", "#1d4028"]
const STEP_DUR: Array[float] = [CLEAR, AMBER, 0.0, READY]
const STEP_NEXT: Array[int] = [3, 0, 2, 2]
const PHASE_STRIDE := 64
const TILE := 64.0

class TiledMM extends RefCounted:
	var nodes: Array[MultiMeshInstance3D] = []
	var mms: Array[MultiMesh] = []
	var inst_tile := PackedInt32Array()
	var inst_local := PackedInt32Array()
	func set_xf(i: int, xf: Transform3D) -> void:
		mms[inst_tile[i]].set_instance_transform(inst_local[i], xf)
	func set_col(i: int, c: Color) -> void:
		mms[inst_tile[i]].set_instance_color(inst_local[i], c)
	func set_cust(i: int, c: Color) -> void:
		mms[inst_tile[i]].set_instance_custom_data(inst_local[i], c)

var _lit_col: Array[Color] = []
var _dark_col: Array[Color] = []
var _lit_col_lin: Array[Color] = []
var _dark_col_lin: Array[Color] = []
var _lit_lin: Array[Color] = []
var _node_ids: Dictionary[String, int] = {}
var _spot_box: Dictionary[String, Box] = {}
var _spot_from: Dictionary[String, Dictionary] = {}
var _spot_pair: Dictionary[String, String] = {}
var _arm_box: Array[Box] = []
var _arm_key := PackedInt32Array()
var cars_first_buf := PackedByteArray()
var _pw_bits := PackedByteArray()
var _post_box: Array[Box] = []
var _post_key := PackedInt32Array()

var on := false
var clock := 0.0
var spots := {}             # junction -> {phases, from: {street end: phase}, box: the control it belongs to}
var boxes: Array[Box] = []  # one for each junction, or for two that are too close together for a car to wait in between
var arm_of := {}            # crossing -> [junction, phase]
var posts := []             # [junction, phase, state on show, lens positions, where it stands, the street it is for]
var lens := TiledMM.new()
var glow := TiledMM.new()
var check := 0.0
var walkers := []           # [crossing, are people shown green?], two heads each: one on either side of the street
var look := 0.0
var traffic: Traffic
var men: Array[TiledMM] = [TiledMM.new(), TiledMM.new()]   # the red man who stands, the green man who walks

func setup() -> void:
	for k in 3:
		var lc := Color(LIT[k])
		var dc := Color(DARK[k])
		_lit_col.append(lc)
		_dark_col.append(dc)
		var lin := lc.srgb_to_linear()
		_lit_col_lin.append(lin)
		_dark_col_lin.append(dc.srgb_to_linear())
		_lit_lin.append(Color(lin.r, lin.g, lin.b, 1.9))
	var y: Array = Game.data.lightY
	for j in Game.data.signals:
		var q := {"phases": int(j.phases), "from": {}}
		spots[j.node] = q
		for a in j.arms:
			q.from[a.from] = int(a.phase)
			if a.zebra >= 0: arm_of[int(a.zebra)] = [j.node, int(a.phase)]
			if a.post == null: continue
			var b := Basis(Vector3.UP, a.post[2])
			posts.append([j.node, int(a.phase), -1, y.map(func(h): return Relief.up(Vector3(a.post[0], h * Roads.SIZE, a.post[1])) + b.z * 0.17 * Roads.SIZE), b.scaled(Vector3.ONE * Roads.SIZE), a.from])
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	ball.radial_segments = 8
	ball.rings = 4
	var lens_origins: Array[Vector3] = []
	var lens_pads: Array[Vector3] = []
	var lens_pad := Vector3.ONE * (0.25 * Roads.SIZE)
	var glow_origins: Array[Vector3] = []
	var glow_pads: Array[Vector3] = []
	for i in posts.size():
		var pts: Array = posts[i][3]
		var p0: Vector3 = pts[0]
		var p2: Vector3 = pts[pts.size() - 1]
		var gy := Ground.at(p0.x, p0.z)
		glow_origins.append((p0 + p2) * 0.5 + Vector3(0.0, gy * 0.5, 0.0))
		glow_pads.append(Vector3(1.0, absf(p2.y - p0.y) * 0.5 + absf(gy) * 0.5 + 1.0, 1.0))
		for k in 3:
			lens_origins.append(pts[k])
			lens_pads.append(lens_pad)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/signal.gdshader")
	_layer_tiled(lens, _front(ball), lens_origins, lens_pads, m)
	var g := ShaderMaterial.new()
	g.shader = preload("res://shaders/halo.gdshader")
	_layer_tiled(glow, QuadMesh.new(), glow_origins, glow_pads, g)
	for i in posts.size():
		for k in 3: lens.set_xf(i * 3 + k, Transform3D(posts[i][4], posts[i][3][k]))
	visible = false

## The poles of the lights for cars, as in the model "lights" (tools/web), but where Game.data.signals has them now.
static func poles() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in Game.data.signals:
		for a in j.arms:
			if a.post == null: continue
			var at := Roads.stand(a.post[2], Vector3(a.post[0], 0, a.post[1]))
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
			var heads := [Roads.stand(a.post[2] - PI / 2, here)]
			if a.has("twin") or ok.call(there.x, there.z): heads.append(Roads.stand(a.post[2] + PI / 2, there))
			for i in heads.size():
				if i == 1: Roads.pole(st, heads[i], 2.2)
				Roads.box(st, heads[i] * Transform3D(Basis(), Vector3(0, 1.88, 0.14)), Vector3(0.36, 0.74, 0.2), Color("#2c3440"))
				Roads.box(st, heads[i] * Transform3D(Basis(), Vector3(0, 0.95, -0.1)), Vector3(0.19, 0.3, 0.13), Color("#f0b71c"))      # the button, on the side of those who wait here
				Roads.box(st, heads[i] * Transform3D(Basis(), Vector3(0, 0.93, -0.17)), Vector3(0.09, 0.09, 0.03), Color("#2c3440"))
				places.append(heads[i])
				walkers.append([int(a.zebra), -1])
	var node := MeshInstance3D.new()
	node.mesh = Relief.lay(st.commit())
	node.material_override = mat
	Plate.still(node)
	add_child(node)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var men_pad := Vector3(0.3, 0.3, 0.3)
	for k in 2:
		var origins: Array[Vector3] = []
		var pads: Array[Vector3] = []
		var xfs: Array[Transform3D] = []
		for i in places.size():
			var xf: Transform3D = Relief.lift(places[i]) * Transform3D(Basis(), Vector3(0, 1.72 if k else 2.04, 0.26))
			xfs.append(xf)
			origins.append(xf.origin)
			pads.append(men_pad)
		_layer_tiled(men[k], _man(k == 1), origins, pads, m)
		for i in places.size(): men[k].set_xf(i, xfs[i])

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

func _layer_tiled(target: TiledMM, mesh: Mesh, origins: Array[Vector3], pads: Array[Vector3], m: Material) -> void:
	var n := origins.size()
	target.nodes.clear()
	target.mms.clear()
	target.inst_tile.resize(n)
	target.inst_local.resize(n)
	if n == 0: return
	var cells: Dictionary = {}
	for i in n:
		var p := origins[i]
		var key := Vector2i(floori(p.x / TILE), floori(p.z / TILE))
		if not cells.has(key): cells[key] = []
		cells[key].append(i)
	for key: Vector2i in cells:
		var ids: Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = ids.size()
		var tile_i := target.mms.size()
		var box := AABB()
		for local_i in ids.size():
			var idx: int = ids[local_i]
			target.inst_tile[idx] = tile_i
			target.inst_local[idx] = local_i
			mm.set_instance_color(local_i, Color.WHITE)
			var pt_box := AABB(origins[idx] - pads[idx], pads[idx] * 2.0)
			box = pt_box if local_i == 0 else box.merge(pt_box)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = m
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = box
		add_child(node)
		target.mms.append(mm)
		target.nodes.append(node)

func show_all(yes: bool) -> void:
	on = yes
	visible = yes

# ---- lights as in a real city ----
# After the German guidelines (RiLSA): all junctions share one cycle, so that green waves can run along the main roads. In it
# the main road has its green at a fixed time; the other streets get theirs only when a car or a button asks for it, and what
# they do not use goes back to the main road. Nobody waits for nothing: when no more cars come, green ends as soon as somebody
# else asks for it, whatever time it is in the cycle. In between come yellow, red for all until the junction is clear, and red with
# yellow. Everything in this little world moves about twice as fast as in a real one, and so the times are half as long.
const CYCLE := 28.0
const COMING := 5.0         # green on the main road goes on while a car gets to the line in so many seconds, so that a platoon stays together,
const GAP := 2.0            # and in the other streets in so many
const ASK := 3.0            # a red light notices a car so many seconds before it gets there
const AMBER := 2.0          # yellow
const CLEAR := 0.8          # red for all: a moment later people have green; with yellow and READY long enough for whoever has just set foot on the crossing
const READY := 0.5          # red with yellow. People have green already, so that who turns sees them on the road
const LATE := 5.0            # ... and so much longer at most for whoever is between two junctions with one control
const BETWEEN := AMBER + CLEAR + READY
const MORE := 3.0           # seconds of green more for a street that is jammed
const EXTRA := 7.0          # ... and for a car that has waited too long already
const LEAST := 5.0          # seconds of green at least
const WAVE := 5.0           # metres per second: the speed the green waves run at

## stages: what has green together, one after the other: [junction, phase], ... Two junctions with no room to wait in between are
## one with a single control, as in a real city: in each of their stages the bit of street in between has green on the way through,
## and whoever would drive towards it has red as long as the second light is red.
class Box:
	var stages: Array[Array] = []
	var stage_keys: Array[PackedInt32Array] = []
	var stage_news: Array = []          # [at][p] -> Array of [node, phase, key]
	var at := 0              # the stage now, the one before and the one to come
	var was := 0
	var next := 0
	var step := 2            # 2 green, 1 yellow, 0 red for all, 3 red with yellow
	var t := 0.0             # seconds in this step
	var since: Array[float] = []       # when each stage had green last
	var begin: Array[float] = []       # the green of each stage in the cycle
	var end: Array[float] = []
	var shift := 0.0         # when the cycle starts here
	var inner := []          # two junctions: [junction, phase, the bit of street that leads there from the other one]
	var inner_keys := PackedInt32Array()
	var late := 0.0          # seconds that red for all has waited for somebody in between
	var hold := -99.0        # when people beside the cars got red early, in seconds of this green (see _decide)
	func has_key(i: int, key: int) -> bool:
		var sk: PackedInt32Array = stage_keys[i]
		for k in sk.size():
			if sk[k] == key: return true
		return false
	func has(i: int, node: String, phase: int) -> bool:
		for e: Array in stages[i]:
			if e[0] == node and e[1] == phase: return true
		return false
	## What gets green with this stage that does not have it now?
	func news(i: int) -> Array:
		var out: Array = []
		var cur: Array = stages[at]
		for e: Array in stages[i]:
			var found := false
			for c: Array in cur:
				if c[0] == e[0] and c[1] == e[1]:
					found = true
					break
			if not found: out.append(e)
		return out
	## When does this phase have its green in the cycle? (the main road always in the first stage)
	func green(node: String, phase: int) -> Array:
		for i in stages.size(): if has(i, node, phase): return [begin[i], end[i]]
		return [0.0, 0.0]

func _has_waiting_people(key: int) -> bool:
	return key >= 0 and key < _pw_bits.size() and _pw_bits[key] != 0

func _refresh_pw() -> void:
	_pw_bits.fill(0)
	if traffic == null or traffic.people == null: return
	var n_arms := _arm_key.size()
	for p: People.Person in traffic.people.kerb:
		var asks := p.asks
		if asks == 0: continue
		var idx := asks - 1
		if idx < n_arms:
			var k := _arm_key[idx]
			if k >= 0: _pw_bits[k] = 1

func _any_overdue(q: Box, stage: int, secs: float) -> bool:
	for e: Array in q.stages[stage]:
		if traffic.overdue(e[0], e[1], secs): return true
	return false

func _any_queue(q: Box, stage: int, ahead: float, ending := false) -> bool:
	for e: Array in q.stages[stage]:
		if traffic.queue(e[0], e[1], ahead, ending): return true
	return false

func _any_spills(q: Box, stage: int, reach := 13.0) -> bool:
	for e: Array in q.stages[stage]:
		if traffic.spills(e[0], e[1], reach): return true
	return false

func _news_queue(news_list: Array, ahead: float) -> bool:
	for e: Array in news_list:
		if traffic.queue(e[0], e[1], ahead): return true
	return false

func _news_spills(news_list: Array) -> bool:
	for e: Array in news_list:
		if traffic.spills(e[0], e[1]): return true
	return false

func _any_leaves(q: Box) -> bool:
	var inn := q.inner
	for i in inn.size():
		if _leaves_key(q, inn[i], q.inner_keys[i]): return true
	return false

func _decide(q: Box, dt: float) -> void:
	q.t += dt
	if q.step != 2:
		if q.step == 0 and q.late < LATE and _any_leaves(q):      # red for all lasts until the bit of street between two junctions is empty, too
			q.late += dt
			q.t = 0.0
			return
		var dur := STEP_DUR[q.step]
		if q.t < dur: return
		q.t -= dur
		q.step = STEP_NEXT[q.step]
		if q.step != 3: return
		q.was = q.at
		q.at = q.next
		return
	if q.t < LEAST: return
	# who has waited for a whole red light and still has to let people or oncoming cars pass gets off with this green, not the next one
	var overdue := _any_overdue(q, q.at, CYCLE * 0.6)
	# people who cross the street they turn into have had their green as well: theirs ends a little before that of the cars, as in a
	# real city, or a dense stream of people never lets one car go. If the green lasts, people get theirs once more after that
	if overdue and q.t - q.hold > EXTRA + LEAST: q.hold = q.t
	elif not overdue and q.t - q.hold > 1.5: q.hold = minf(q.hold, q.t - EXTRA)      # the car is off: no red for everybody
	if q.t < LEAST + EXTRA and overdue: return
	# who asks for another stage? A car is seen a moment before it gets to the line, so that it need not stop if nobody else comes.
	var next := -1
	var cur_keys: PackedInt32Array = q.stage_keys[q.at]
	var cur_btn := PackedInt32Array()
	for i in cur_keys.size():
		var k := cur_keys[i]
		if _has_waiting_people(k): cur_btn.append(k)      # what people wait for to turn red
	var n_stages := q.stages.size()
	var news_row: Array = q.stage_news[q.at]
	for i in range(1, n_stages):      # whoever has had red for longest comes first
		var p: int = (q.at + i) % n_stages
		if next >= 0 and q.since[p] >= q.since[next]: continue
		var btn_hit := false
		for bi in cur_btn.size():
			if not q.has_key(p, cur_btn[bi]):
				btn_hit = true
				break
		if btn_hit or _news_queue(news_row[p], ASK): next = p
	# a short street that is full comes before them, or the junction before it gets stuck, but nobody misses a whole round for it
	var cur_spills := -1
	for p in n_stages:
		if p != q.at and (next < 0 or p == next or clock - q.since[next] < CYCLE * 0.5) and _news_spills(news_row[p]):
			if cur_spills < 0: cur_spills = 1 if _any_spills(q, q.at) else 0
			if cur_spills == 0:
				_change(q, p)
				return
	var used := _any_queue(q, q.at, COMING if q.at == 0 else GAP, true)
	if next < 0:
		if q.at != 0 and not used: _change(q, 0)
		return
	# green goes on while cars keep coming, in the time of this stage; when it is the turn of another one, or after a gap, it ends
	var u := fposmod(clock - q.shift, CYCLE)
	if used and u >= q.begin[q.at] and u < q.end[q.at]: return
	# a street that is jammed right back to the junction before it gets a little more, at the cost of the next ones
	if used and u >= q.end[q.at] and u < q.end[q.at] + MORE and q.t < MORE + 8 and _any_spills(q, q.at, 40.0): return
	if used and q.at != 0 and q.t < q.end[q.at] - q.begin[q.at] and not _any_queue(q, 0, ASK): return
	_change(q, next)

## Two junctions with one control: whoever is between them came in at green and does not stop at the second light, they clear both.
## Is it the end of green for this second light, with somebody still on their way to it?
func _leaves_key(q: Box, e: Array, key: int) -> bool:
	if q.step >= 2 or not q.has_key(q.at, key) or q.has_key(q.next, key): return false
	var w: Traffic.Way = e[2]
	for c: Traffic.Car in w.cars:
		if c.dwell <= 0: return true
	var hs: Variant = traffic.holds.get(w.a)
	if hs != null:
		for h: Array in hs:
			if h[1].to == w: return true
	return false

func _leaves(q: Box, e: Array) -> bool:
	return q.step < 2 and q.has(q.at, e[0], e[1]) and not q.has(q.next, e[0], e[1]) and _leaves_key(q, e, _key_of(e[0], e[1]))

func _key_of(node: String, phase: int) -> int:
	return _node_ids.get(node, -1) * PHASE_STRIDE + phase if _node_ids.has(node) else -1

func _any(q: Box, stage: int, asks: Callable) -> bool:
	for e in q.stages[stage]: if asks.call(e[0], e[1]): return true
	return false

func _change(q: Box, to: int) -> void:
	q.since[q.at] = clock
	q.next = to
	q.step = 1
	q.t = 0.0
	q.late = 0.0
	q.hold = -99.0

func watch(t: Traffic) -> void:
	traffic = t
	for node: String in spots:
		var s: Dictionary = spots[node]
		if s.has("box"): continue
		var q := Box.new()
		var arms: Variant = t.roads.arms.get(node)
		var has_arms: bool = arms != null and not (arms as Array).is_empty()
		var main: int = s.from.get((arms as Array)[0], 0) if has_arms else 0
		if s.has("pair"):
			var o: Dictionary = spots[s.pair]
			if not has_arms:
				arms = t.roads.arms.get(s.pair)
				has_arms = arms != null and not (arms as Array).is_empty()
			var here: int = s.from[s.pair]      # the way through
			var there: int = o.from[node]
			var to_there := _towards(node, s.pair)
			var to_here := _towards(s.pair, node)
			q.stages.append([[node, here], [s.pair, there]] + to_there + to_here)
			for p in int(o.phases): if p != there: q.stages.append([[node, here], [s.pair, p]])
			for p in int(s.phases): if p != here: q.stages.append([[node, p], [s.pair, there]])
			o.box = q
			q.inner = [[node, here, traffic.lanes[s.pair + ">" + node]], [s.pair, there, traffic.lanes[node + ">" + s.pair]]]
		else: for i in int(s.phases): q.stages.append([[node, (main + i) % int(s.phases)]])
		s.box = q
		boxes.append(q)
		var n := q.stages.size()
		var green := CYCLE - n * BETWEEN
		var most := green * (0.58 if n == 2 else 0.44) if has_arms else green / n
		var at := 0.0
		for i in n:
			q.begin.append(at)
			at += most if i == 0 else (green - most) / (n - 1)
			q.end.append(at)
			at += BETWEEN
			q.since.append(clock)
	_rebuild_keys()
	_plan_waves()

func _rebuild_keys() -> void:
	_node_ids.clear()
	_spot_box.clear()
	_spot_from.clear()
	_spot_pair.clear()
	var nid := 0
	for node: String in spots:
		var s: Dictionary = spots[node]
		_node_ids[node] = nid
		nid += 1
		_spot_box[node] = s.box
		_spot_from[node] = s.from
		_spot_pair[node] = s.get("pair", "")
	_pw_bits.resize(maxi(1, nid * PHASE_STRIDE))
	_pw_bits.fill(0)
	for q in boxes:
		var n := q.stages.size()
		q.stage_keys.resize(n)
		for i in n:
			var sk := PackedInt32Array()
			for e: Array in q.stages[i]:
				sk.append(_node_ids[e[0]] * PHASE_STRIDE + int(e[1]))
			q.stage_keys[i] = sk
		q.stage_news.resize(n)
		for a in n:
			var row: Array = []
			row.resize(n)
			for p in n:
				var diff: Array = []
				for e: Array in q.stages[p]:
					var k := _node_ids[e[0]] * PHASE_STRIDE + int(e[1])
					if not q.has_key(a, k): diff.append(e)
				row[p] = diff
			q.stage_news[a] = row
		q.inner_keys.resize(q.inner.size())
		for i in q.inner.size():
			var e: Array = q.inner[i]
			q.inner_keys[i] = _node_ids[e[0]] * PHASE_STRIDE + int(e[1])
	var max_z := traffic.zebras.size()
	_arm_box.resize(max_z)
	_arm_key.resize(max_z)
	_arm_key.fill(-1)
	for z_idx: int in arm_of:
		if z_idx < 0 or z_idx >= max_z: continue
		var a: Array = arm_of[z_idx]
		var node: String = a[0]
		_arm_box[z_idx] = _spot_box[node]
		_arm_key[z_idx] = _node_ids[node] * PHASE_STRIDE + int(a[1])
	_post_box.resize(posts.size())
	_post_key.resize(posts.size())
	for i in posts.size():
		var p: Array = posts[i]
		var node: String = p[0]
		_post_box[i] = _spot_box[node]
		_post_key[i] = _node_ids[node] * PHASE_STRIDE + int(p[1])

## Streets that lead to one junction of a pair from outside and have green together with the bit of street in between get a phase of
## their own: they may only go when the other junction lets them through as well. (People at them still go by the old one, or they
## would step in front of cars that come through from the other side.)
func _towards(node: String, pair: String) -> Array:
	var s: Dictionary = spots[node]
	var outer: Array = s.from.keys().filter(func(a): return a != pair and s.from[a] == s.from[pair])
	if outer.is_empty(): return []
	for a in outer: s.from[a] = int(s.phases)
	for p in posts: if p[0] == node and p[5] in outer: p[1] = int(s.phases)
	return [[node, int(s.phases)]]

## When the cycle of each junction starts: so that as many cars as possible find green on the next light of a main road, too.
func _plan_waves() -> void:
	var links := {}             # control -> [[other one, green here: begin, end, green there: begin, end, seconds, weight], ...]
	for q in boxes: links[q] = []
	var order: Array[Box] = []
	for chain: Array in traffic.roads.chains:
		for way: Array in [chain, chain.duplicate()]:
			if way != chain: way.reverse()
			var last: Box = null
			var from := []
			var far := 0.0
			for i in way.size():
				if i: far += traffic.lanes[way[i - 1] + ">" + way[i]].length + 6
				var node: String = way[i]
				if not spots.has(node): continue
				var q: Box = spots[node].box
				if not q in order: order.append(q)
				var main: int = q.stages[0].filter(func(e): return e[0] == node)[0][1]
				var green := q.green(node, spots[node].from.get(way[i - 1], main) if i else main)
				if last and last != q:
					var time := far / WAVE
					var weight := 1.0 if way == chain else 0.7        # both ways at once only works by halves: one of them comes first
					links[q].append([last, from[0], from[1], green[0], green[1], time, weight])
					links[last].append([q, green[0], green[1], from[0], from[1], -time, weight])
				last = q
				from = green
				far = 0.0
	for turn in 5:
		for q in order:
			var best := -1.0
			var shift := q.shift
			for s in int(CYCLE):
				var sum := 0.0
				for l in links[q]:
					if turn == 0 and order.find(l[0]) > order.find(q): continue
					sum += l[6] * _overlap(l[0].shift + l[1] + l[5], l[2] - l[1], s + l[3], l[4] - l[3])
				if sum > best + 0.01:
					best = sum
					shift = s
			q.shift = shift
	for q in boxes: if not q in order: q.shift = randf() * CYCLE       # not on a main road

## Seconds that two times of green have in common, each of which comes back in every cycle.
func _overlap(a: float, long_a: float, b: float, long_b: float) -> float:
	var d := fposmod(b - a, CYCLE)
	return maxf(0, minf(long_a, d + long_b) - d) + maxf(0, minf(long_a, d - CYCLE + long_b))

func _state_key(q: Box, key: int) -> int:
	if not q.has_key(q.at, key): return 0       # (at is the next one from red with yellow on)
	if q.step == 2 or q.has_key(q.was if q.step == 3 else q.next, key): return 2
	if q.step == 0 and q.late < LATE:
		var inn := q.inner
		for i in inn.size():
			if q.inner_keys[i] == key and _leaves_key(q, inn[i], key): return 1
	return q.step

## 0 red, 1 yellow, 2 green, 3 red with yellow. What has green in the next stage as well keeps it all the time.
func state(node: String, phase: int) -> int:
	return _state_key(_spot_box[node], _node_ids[node] * PHASE_STRIDE + phase)

## May a car that comes from this street turn into the junction?
func open(node: String, from: String) -> bool:
	if not on: return true
	var q: Box = _spot_box.get(node)
	if q == null: return true
	var ph: int = _spot_from[node].get(from, 0)
	var now := _state_key(q, _node_ids[node] * PHASE_STRIDE + ph)
	return now == 2 or (now == 1 and _spot_pair[node] == from)

## Two junctions so close together that a bus does not fit in between get one control, see Box.
func couple(a: String, b: String) -> void:
	if not spots.has(a) or not spots.has(b) or spots[a].has("pair") or spots[b].has("pair"): return
	spots[a].pair = b
	spots[b].pair = a

## Yellow after green: whoever stands in the junction may clear it.
func clearing(node: String, from: String) -> bool:
	if not on: return false
	var q: Box = _spot_box.get(node)
	if q == null: return false
	var ph: int = _spot_from[node].get(from, 0)
	if _state_key(q, _node_ids[node] * PHASE_STRIDE + ph) != 1: return false
	return q.t < AMBER - 0.4      # in time for its front to be over the line before it is red

## Seconds until yellow turns to red for the cars of this street.
func yellow_left(node: String, from: String) -> float:
	if _spot_pair[node] == from: return AMBER
	var q: Box = _spot_box[node]
	var ph: int = _spot_from[node].get(from, 0)
	return maxf(0.0, AMBER - q.t) if _state_key(q, _node_ids[node] * PHASE_STRIDE + ph) == 1 else 0.0

## Seconds in which cars from this street are sure to get over their line: while it is green, and nearly to the end of yellow.
func lasts(node: String, from: String) -> float:
	if not on or not _spot_box.has(node): return INF
	if not open(node, from): return yellow_left(node, from) - 0.3
	return green_left(node) + AMBER - 0.3

## Seconds for which the green light here is sure to last.
func green_left(node: String) -> float:
	if not on: return INF
	var q: Box = _spot_box.get(node)
	if q == null: return INF
	if q.step != 2: return LEAST if q.step == 3 else 0.0
	var u := fposmod(clock - q.shift, CYCLE)
	return maxf(LEAST - q.t, q.end[q.at] - u if u >= q.begin[q.at] else 0.0)

## Do people have to wait here because the cars of this street have green, or are about to?
func cars_first(crossing: int) -> bool:
	if not on or crossing < 0 or crossing >= _arm_key.size(): return false
	var key := _arm_key[crossing]
	if key < 0: return false
	var q := _arm_box[crossing]
	# cars red, people green: all the time, until the cars are about to get green again
	return q.has_key(q.at, key) or (q.step < 2 and q.has_key(q.next, key)) or (q.step == 2 and q.t - q.hold < EXTRA)

func refresh_cars_first() -> void:
	var n := _arm_key.size()
	if cars_first_buf.size() != n: cars_first_buf.resize(n)
	for i in n:
		var key := _arm_key[i]
		if key < 0:
			cars_first_buf[i] = 0
			continue
		var q := _arm_box[i]
		cars_first_buf[i] = 1 if (q.has_key(q.at, key) or (q.step < 2 and q.has_key(q.next, key)) or (q.step == 2 and q.t - q.hold < EXTRA)) else 0

func update(dt: float) -> void:
	clock += dt
	check -= dt
	if not on: return
	look += dt
	if look >= 0.2:
		_refresh_pw()
		for q in boxes: _decide(q, look)
		look = 0.0
	if check > 0: return
	check = 0.1
	for i in walkers.size():
		var w: Array = walkers[i]
		var go := 0 if cars_first(w[0]) else 1
		if go == w[1]: continue
		w[1] = go
		men[0].set_col(i, _dark_col[0] if go else _lit_col[0])
		men[1].set_col(i, _lit_col[2] if go else _dark_col[2])
	for i in posts.size():
		var p: Array = posts[i]
		var s := _state_key(_post_box[i], _post_key[i])
		if s == p[2]: continue
		p[2] = s
		for k in 3: lens.set_col(i * 3 + k, _lit_col_lin[k] if k == s or s == 3 and k < 2 else _dark_col_lin[k])
		s %= 3
		glow.set_xf(i, Transform3D(Basis.from_scale(Vector3.ONE * Roads.SIZE), p[3][s]))
		glow.set_cust(i, _lit_lin[s])

## How good the waves are: share of the green of one light that arrives in green at the next (for scripts/dev/simulation.gd).
func waves() -> String:
	var got := 0.0
	var all := 0.0
	for chain: Array in traffic.roads.chains:
		var last: Box = null
		var far := 0.0
		for i in chain.size():
			if i: far += traffic.lanes[chain[i - 1] + ">" + chain[i]].length + 6
			if not spots.has(chain[i]): continue
			var q: Box = spots[chain[i]].box
			if last and last != q:
				got += _overlap(last.shift + far / WAVE, last.end[0], q.shift, q.end[0])
				all += last.end[0]
			last = q
			far = 0.0
	return "%d %% of the green on main roads runs on to the next light" % (100 * got / maxf(1, all))

class_name Extras extends Node3D
## What city projects add to the map (carts, cafes, boats, balloons) and the little shows
## inside attractions: chariots racing round the circus, gladiators in the arena, windmill sails.

var mat: Material
var groups := {}                 # project -> Node3D, hidden until bought
var boats: Array[MeshInstance3D] = []
var _boat_aabbs: Array[AABB] = []
var wakes: Array[MeshInstance3D] = []      # the foam behind them
var balloons: Array[MeshInstance3D] = []
var chariots: Array[MeshInstance3D] = []
var fighters: Array[MeshInstance3D] = []
var spins := {}                  # attraction -> [[node, speed], ...]
var moves := {}                  # attraction -> what travels along a line: skiers, chairs, falling water, steam, lifts
var beacons := {}                # attraction -> its searchlights and what glitters on it at night

func _part(model: String, parent: Node3D, cast := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Game.res(model)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func setup(material: Material) -> void:
	mat = material
	for id in ["gelato", "lights", "signals", "bus", "boats", "balloon"]:
		var g := Node3D.new()
		g.visible = false
		add_child(g)
		groups[id] = g
	for q in [["gelato", "gelato"], ["cafes", "lights"], ["lights", "signals"], ["bus_stops", "bus"]]:
		var part := _part(q[0], groups[q[1]])
		if q[0] == "lights": part.mesh = Relief.lay(Signals.poles())     # they stand where tools/crossings.py wants them
		Plate.still(part)
	for i in 2:
		if Game.has_res("boat%d" % i):
			var boat := _part("boat%d" % i, groups.boats)
			boats.append(boat)
			_boat_aabbs.append(boat.mesh.get_aabb())
		if Game.has_res("boat2"): wakes.append(_part("boat2", groups.boats, false))
	for i in 3:
		if Game.has_res("balloon%d" % i): balloons.append(_part("balloon%d" % i, groups.balloon, false))
	if Game.data.extras.has("circus"):
		for i in 4: chariots.append(_part("chariot%d" % i, self))
		for i in 2:
			fighters.append(_part("fighter%d" % i, self))
			fighters[i].scale = Vector3.ONE * 1.25
	for m in boats + wakes + balloons + chariots + fighters: Sunlight.moves(m)
	for m in chariots + fighters: m.visible = false
	refresh()

func refresh() -> void:
	for id in groups: groups[id].visible = Economy.has_project(id) or get_parent().preview == 5

## The parts of an attraction's look that turn, put back each time the look changes.
func set_spin(id: String, node: Node3D, st: Dictionary, look: int) -> void:
	for q in spins.get(id, []): q[0].queue_free()
	spins[id] = []
	for i in st.get("spin", []).size():
		var sp: Dictionary = st.spin[i]
		var hub := Node3D.new()
		hub.position = Vector3(sp.x, sp.y, sp.z)
		hub.rotation.y = sp.ry
		node.add_child(hub)
		var part := _part("%s_%d_spin%d" % [id, look, i], hub)
		Sunlight.moves(part)
		spins[id].append([part, sp.speed])
	for q in moves.get(id, []): q.node.queue_free()
	moves[id] = []
	for i in st.get("move", []).size():
		var mv: Dictionary = st.move[i]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Game.res("%s_%d_move%d" % [id, look, i])
		mm.instance_count = int(mv.n)
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = mat
		if mv.mode in WATERS:
			m.material_override = ShaderMaterial.new()
			m.material_override.shader = WATERS[mv.mode]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mv.mode in ["ski", "chair", "lift"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Sunlight.moves(m)
		node.add_child(m)
		var pts: Array[Vector3] = []
		var cum: Array[float] = [0.0]
		for p in mv.pts:
			pts.append(Vector3(p[0], p[1], p[2]))
			if pts.size() > 1: cum.append(cum[-1] + pts[-1].distance_to(pts[-2]))
		moves[id].append({"node": m, "mm": mm, "mode": mv.mode, "sec": float(mv.sec), "off": float(mv.off), "pts": pts, "cum": cum,
			"cars": mv.get("cars", []).map(func(d): return Lifts.Car.new(d))})
	_light_up(id, node, st)

## Nobody and nothing moves there while it is closed.
func rest(id: String, on: bool) -> void:
	for q in moves.get(id, []): q.node.visible = not on

const WATERS := {"water": preload("res://shaders/cascade.gdshader"), "spray": preload("res://shaders/spray.gdshader")}      # what is drawn in a way of its own
const REACH := 135.0         # metres of a searchlight
const ROUND := 14.0          # seconds it takes to turn once
const FALLS := 0.21          # and how steeply it looks down, so that it sweeps over the roofs far away

func _light_up(id: String, node: Node3D, st: Dictionary) -> void:
	if beacons.has(id): for n: Node in beacons[id].values(): n.queue_free()
	beacons.erase(id)
	if not st.has("beacon"): return
	var b := {}
	var add := func(mesh: Mesh, shader: Shader) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = ShaderMaterial.new()
		m.material_override.shader = shader
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return m
	b.turn = add.call(_beams(), preload("res://shaders/searchlight.gdshader"))
	b.turn.position = Vector3(st.beacon[0], st.beacon[1], st.beacon[2])
	node.add_child(b.turn)
	if st.has("sparks"):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = st.sparks.size()
		for i in mm.instance_count:
			var p: Array = st.sparks[i]
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3(p[0], p[1], p[2])))
			mm.set_instance_custom_data(i, Color(fposmod(i * 0.61803, 1.0), 0, 0, 0))
			mm.set_instance_color(i, Color.WHITE)
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = ShaderMaterial.new()
		m.material_override.shader = preload("res://shaders/sparkle.gdshader")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(m)
		b.sparks = m
		b.much = -1.0
	beacons[id] = b

## Two cones of light, one opposite the other.
func _beams() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 20
	var along := [0.0, 0.03, 0.12, 0.3, 0.6, 1.0]
	for side: float in [0.0, PI]:
		var way := Basis(Vector3.UP, side) * Basis(Vector3.RIGHT, FALLS)
		for i in around:
			for j in along.size() - 1:
				for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
					var a: float = TAU * q[0] / around
					var v: float = along[q[1]]
					var out := Vector3(cos(a), sin(a), 0)
					st.set_normal(way * out)
					st.set_uv(Vector2(float(q[0]) / around, v))
					st.add_vertex(way * (out * lerpf(0.25, 8.0, v) + Vector3.BACK * v * REACH))
	return st.commit()

func _shine(t: float) -> void:
	var night: float = get_parent().night.night
	for id in beacons:
		var b: Dictionary = beacons[id]
		b.turn.visible = night > 0.02
		b.turn.rotation.y = fposmod(t / ROUND, 1.0) * TAU
		if not b.has("sparks"): continue
		var part := fposmod(Game.hour(), 1.0)       # of the hour
		var much := smoothstep(0.5, 0.9, night) * smoothstep(0.0, 0.02, part) * (1 - smoothstep(0.26, 0.32, part))
		b.sparks.visible = much > 0
		if much != float(b.much):
			b.much = much
			b.sparks.material_override.set_shader_parameter("much", much)

func _travel(q: Dictionary, t: float) -> void:
	if q.mode == "water":        # it stays where it is, what flows is in its shader
		q.mm.set_instance_transform(0, Transform3D())
		return
	for i in q.cars.size(): q.mm.set_instance_transform(i, Transform3D(Basis(), q.cars[i].at(t)))
	if q.cars: return
	var pts: Array[Vector3] = q.pts
	var cum: Array[float] = q.cum
	for i in q.mm.instance_count:
		var u := fposmod(t / q.sec + q.off + float(i) / q.mm.instance_count, 1.0)
		var d := u * cum[-1]
		var j := clampi(cum.bsearch(d) - 1, 0, pts.size() - 2)
		var a := pts[j]
		var b := pts[j + 1]
		var p := a.lerp(b, clampf((d - cum[j]) / maxf(0.001, cum[j + 1] - cum[j]), 0, 1))
		var s := 1.0
		var ry := atan2(b.x - a.x, b.z - a.z)
		match q.mode:
			"ski": s = minf(1, minf(u, 1 - u) * 30)       # nobody pops up out of nowhere
			"fall":
				s = minf(1, minf(u, 1 - u) * 12)
				ry = i * 2.1
			"spray":
				var h := fposmod(i * 0.618, 1.0)       # each somewhere else over the whole width
				p = Vector3(lerpf(pts[0].x, pts[-1].x, h), lerpf(pts[0].y, pts[-1].y, u), lerpf(pts[0].z, pts[-1].z, h))
				s = sin(u * PI) * (0.7 + 0.6 * h)
				ry = 0
			"puff":
				s = sin(u * PI) * (0.6 + u)
				ry = i * 1.7
		q.mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * maxf(0.001, s)), p))

func _world(l: Dictionary, x: float, z: float) -> Vector2:
	return Vector2(l.x + cos(l.ry) * x + sin(l.ry) * z, l.z - sin(l.ry) * x + cos(l.ry) * z)

func _boat_at(b: Array, r: Dictionary, wide: float, s: float) -> Vector2:
	var z: float = b[0] + b[1] * sin(s * b[2])
	var lean: float = r.amp * r.freq * cos(r.freq * (z + r.phase))      # how far the river goes sideways per metre
	return Vector2(r.x + r.amp * sin(r.freq * (z + r.phase)), z) + Vector2(-1, lean).normalized() * wide * cos(s * b[2])

## Each boat shuttles on its own stretch, since the bridges are too low to pass under.
## They go up and down their stretch of the river in a long loop: on the right-hand side both ways, and at its ends around in a curve.
func _sail(t: float) -> void:
	var E: Dictionary = Game.data.extras
	var R: Dictionary = E.river
	var wide: float = clampf((R.half - 3) * 0.45, 0.5, 1.5)      # clear of the banks
	for i in boats.size():
		var b: Array = E.boats[1 - i]
		var here := _boat_at(b, R, wide, t)
		var way := (_boat_at(b, R, wide, t + 0.1) - _boat_at(b, R, wide, t - 0.1)) / 0.2
		var turn := wrapf((_boat_at(b, R, wide, t + 0.6) - here).angle() - way.angle(), -PI, PI)
		var ry := atan2(way.x, way.y)
		var level: float = R.y + River.rise(here.y)
		boats[i].position = Vector3(here.x, level - 0.2 + sin(t * 1.7 + i) * 0.035, here.y)
		boats[i].rotation = Vector3(-atan((River.rise(here.y + 1) - River.rise(here.y - 1)) / 2 * cos(ry)) + sin(t * 1.1 + i * 2) * 0.008, ry, clampf(turn * 0.12, -0.05, 0.05) + sin(t * 0.9 + i) * 0.012)      # downhill with the water, and into the curve
		if wakes.is_empty(): continue
		var box := _boat_aabbs[i]
		wakes[i].position = Vector3(here.x, level + 0.07, here.y)
		wakes[i].rotation = Vector3(boats[i].rotation.x, ry, 0)
		wakes[i].scale = Vector3(box.size.x * 0.42, 1, maxf(0.05, way.length()) * box.size.z / 6.5)

## Where the boats are at that time, also when they were bought only now.
func sailing(t: float) -> Array:
	_sail(t)
	return boats.map(func(b): return b.position)

func update(t: float, dt: float, dist: float, eye: Vector3, look_of: Callable) -> void:
	for id in spins:
		for q in spins[id]: q[0].rotation.z += dt * q[1]
	for id in moves:
		for q in moves[id]: _travel(q, t)
	_shine(t)
	var E: Dictionary = Game.data.extras
	if groups.boats.visible: _sail(t)
	if groups.balloon.visible:   # anything flying shrinks away before it gets in front of the camera
		for i in balloons.size():
			var u: Dictionary = E.balloons[i]
			var m := balloons[i]
			m.position = Vector3(u.x + sin(t * 0.1 + i * 2) * 5, u.y + sin(t * 0.5 + i) * 0.7, u.z + cos(t * 0.08 + i) * 4)
			m.rotation.y = t * 0.1
			m.scale = Vector3.ONE * maxf(0.001, smoothstep(0.33, 0.56, m.position.distance_to(eye) / dist))
	if chariots.is_empty(): return
	var c: Dictionary = Game.site("circus")
	var cl: int = look_of.call("circus")
	var n: int = c.stages[cl].get("chariots", 0) if cl > 0 else 0
	var half: float = E.circus.half
	for i in chariots.size():
		var h := chariots[i]
		h.visible = i < n
		if i >= n: continue
		var r := 2.4 + i * 0.8
		var L := 4 * half + 2 * PI * r
		var u := fmod(i * 0.22 + t * (0.042 + i * 0.0022) - 0.18 * cos(t * 0.7 + i * 2) / 0.7 * (0.042 + i * 0.0022), 1.0)
		if u < 0: u += 1
		var d := u * L
		var x := 0.0
		var z := 0.0
		var ry := 0.0
		if d < 2 * half:
			x = half - d; z = -r; ry = -PI / 2
		else:
			d -= 2 * half
			if d < PI * r:
				var a := -PI / 2 - d / r
				x = -half + cos(a) * r; z = sin(a) * r; ry = atan2(sin(a), -cos(a))
			else:
				d -= PI * r
				if d < 2 * half:
					x = -half + d; z = r; ry = PI / 2
				else:
					d -= 2 * half
					var a := PI / 2 - d / r
					x = half + cos(a) * r; z = sin(a) * r; ry = atan2(sin(a), -cos(a))
		var p := _world(c, x, z)
		h.position = Vector3(p.x, 0.22 + absf(sin(t * 11 + i)) * 0.07, p.y)
		h.rotation.y = ry + c.ry
	var col: Dictionary = Game.site("colosseum")
	var coll: int = look_of.call("colosseum")
	var on: bool = coll > 0 and col.stages[coll].get("fighters", false)
	for i in fighters.size():
		var m := fighters[i]
		m.visible = on
		if not on: continue
		var a := t * 0.5 + i * PI
		var lunge := 0.85 + maxf(0, sin(t * 4 + i * PI)) * -0.3
		m.position = Vector3(col.x + cos(a) * lunge, 0.4 + absf(sin(t * 6 + i)) * 0.1, col.z + sin(a) * lunge)
		m.rotation.y = atan2(-cos(a), -sin(a))

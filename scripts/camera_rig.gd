class_name CameraRig extends Node
## The camera over the city: where it looks, and how it glides there.
## To move it, change `aim` and call limit(); `now` follows a little with every frame.

const TILT := 0.74        # how steeply it looks down at the start ...
const FLAT := 0.4         # flatter than this it looks along the streets rather than down on the roofs
const EYE_LEVEL := 0.1     # right among the people it can be laid nearly level
const STEEP := 1.36      # ... and how steep: nearly straight from above
const FAR_OFF := preload("res://shaders/lowpoly.gdshader")
const CLOSE := preload("res://shaders/near.gdshader")
const VEIL := preload("res://shaders/veil.gdshader")
const NEAR_PARAMS: Array[String] = ["flood", "shade", "drives", "shine", "squash"]
const TREES := [preload("res://shaders/tree.gdshader"), preload("res://shaders/tree_near.gdshader"), preload("res://shaders/tree_veil.gdshader")]
var steep := []          # [node, middle, half size] of all that reaches high
var veils := {}          # node -> its double that fades, drawn over the city
var _base_mats := {}     # node -> original ShaderMaterial (main.mat or a site's v.mat)
var _near_mats := {}     # original ShaderMaterial -> dedicated ShaderMaterial using CLOSE
var looked := 0           # when that was last put together
const NEAREST := 18.0
const RIM := 50.0        # so far past the border of the town the picture may reach: beyond it the haze and the ends of the models begin
const BESIDE := 20.0     # so far past the middle of a station or an airport one can look, from any distance

var main: Main
var eye := Camera3D.new()
# x, z: the spot it looks at, dist: how far away, az: turned how far, lift and side: the picture shifted beside an open panel
var now := {"x": 20.0, "z": -20.0, "dist": 96.0, "az": PI / 4, "lift": 0.0, "side": 0.0, "tilt": TILT}   # where it is
var aim := {"x": 18.0, "z": -21.0, "dist": 68.0, "az": PI / 4, "lift": 0.0, "side": 0.0, "tilt": TILT}   # where it is going
var tilt := TILT      # as it is now: flatter from far away where there are mountains to see, steeper where one is in the way
var wish := TILT      # what the player asked for (lean)
var over := 0.0       # how much of it is there because of a mountain
var base := 0.0          # how high the city is around the spot it looks at
var high := 0.0          # coming down after a journey: 1 = up at the clouds, 0 = there
var sinking := false
var moved := true        # has the camera moved since the labels were last put in their places? A finger moves it before the frame begins (snap)
var _has_placed := false
var _pl_x := 0.0
var _pl_z := 0.0
var _pl_dist := 0.0
var _pl_az := 0.0
var _pl_lift := 0.0
var _pl_side := 0.0
var _pl_tilt := 0.0
var _pl_size := Vector2.ZERO
var _pl_flying := false
var _pl_globe := false
var _pl_out_tilt := 0.0

func _ready() -> void:
	eye.far = 700
	eye.projection = Camera3D.PROJECTION_FRUSTUM
	add_child(eye)

## Where the camera looks when a city opens.
func start() -> void:
	var st = Game.data.city.get("start")
	var first: Dictionary = Game.site(Game.sites[0])
	var p := Vector2(st[0], st[1]) if st else Vector2(first.x, first.z + 5)
	aim.x = p.x; aim.z = p.y; aim.dist = 68.0
	now.x = p.x; now.z = p.y; now.dist = 96.0

## The title screen looks at the city from further away and circles slowly around it, then the camera comes down.
func title_view(on: bool) -> void:
	if on:
		aim.dist = 145.0 if tall() else 120.0
		now.dist = aim.dist
		return
	aim.az = now.az + angle_difference(now.az, PI / 4)
	aim.dist = 68.0
	limit()

## Glide the camera to a spot of the city.
func look(x: float, z: float, dist: float) -> void:
	aim.x = x
	aim.z = z
	aim.dist = dist
	limit()

## Glide to a sight, as close as it fits into the picture.
func focus(id: String) -> void:
	var s := Game.site(id)
	var back := maxf(0, main.height(id) - 10) / 2 / tan(aim.tilt) + (20.0 if s.has("mount") else 0.0)
	aim.x = s.x - sin(aim.az) * back
	aim.z = s.z - cos(aim.az) * back
	aim.dist = minf(aim.dist, (maxf(maxf(s.w, s.d), main.height(id) * 1.05) + 14) * (2.1 if tall() else 1.75))
	if s.has("mount"): aim.dist = 125.0 if tall() else 105.0   # the whole slope
	elif s.has("view"):
		aim.x = s.view.x - (12.0 if tall() else 0.0)
		aim.z = s.view.z
		aim.dist = float(s.view.dist) * (1.2 if tall() else 1.0)
	limit()

func focus_transit(id: String) -> void:
	var d: Dictionary = Economy.transit_info(id)
	if id == "airport":      # with the planes in front of it and the runway
		var out := Vector2(sin(d.ry), cos(d.ry)) * Flight.RUNWAY / 2
		look(d.cx + out.x, d.cz + out.y, 130.0 if tall() else 105.0)
		return
	look(d.cx, d.cz, 95.0 if tall() else 75.0)

## Glide to the nearest of these spots that nothing hides, y: how high above the ground, more: so much further away.
func visit(spots: Array, more := 0.0) -> void:
	if spots.is_empty(): return
	var here := Vector2(aim.x, aim.z)
	spots.sort_custom(func(a, b): return here.distance_squared_to(Vector2(a.x, a.z)) < here.distance_squared_to(Vector2(b.x, b.z)))
	var solid := {}
	var free := spots.slice(0, 8).find_custom(func(q): return q.y > 0 or not (_behind_tree(q) or _behind_house(q, solid)))
	var p: Vector3 = spots[maxi(0, free)]
	var back: float = p.y * (cos(aim.tilt) + aim.lift) / sin(aim.tilt)      # what floats is seen in front of the ground behind it
	look(p.x - sin(aim.az) * back, p.z - cos(aim.az) * back, (60.0 if tall() else 46.0) + p.y * 2 + more)

## Does a tree stand between the camera and this spot on the ground?
func _behind_tree(p: Vector3) -> bool:
	var out := Vector2(sin(aim.az), cos(aim.az))
	for q in Game.data.trees:
		var at: Array = q.at
		for i in range(0, at.size(), 16):
			var to := Vector2(at[i + 12] - p.x, at[i + 14] - p.z)
			var ahead := to.dot(out)
			if ahead > 0 and ahead < 5 and absf(to.cross(out)) < 1.5: return true
	return false

## Does a house or a sight? solid: keeps the meshes that were looked at, for the next spot.
func _behind_house(p: Vector3, solid: Dictionary) -> bool:
	var flat: float = cos(aim.tilt) + aim.lift
	var from := p + Vector3.UP * (Relief.rise(p.x, p.z) + 1.5)
	var to := from + Vector3(sin(aim.az) * flat, sin(aim.tilt), cos(aim.az) * flat).normalized() * 16
	var all: Array = main.sites.values().map(func(v): return v.body)
	if main.has_node("Town"): all.append_array(main.get_node("Town").get_children())
	for m: MeshInstance3D in all:
		if not m.mesh: continue
		var inside := m.global_transform.affine_inverse()
		var a := inside * from
		var b := inside * to
		if not m.mesh.get_aabb().intersects_segment(a, b): continue
		if not solid.has(m): solid[m] = m.mesh.generate_triangle_mesh()
		if solid[m] and solid[m].intersect_segment(a, b): return true
	return false

## As far away as the camera gets. A phone held upright sees less to the sides, so it may go a little further.
func farthest() -> float: return 270.0 if Game.city == "shanghai" else 225.0 if tall() else 205.0      # its towers are high

## Never past the edge of the map, never too close or too far, and never so that the ends of the models come into the picture:
## the further away the camera is, the closer to the middle of the town it has to stay. Only what there is to see can always be
## looked at, and whatever lies between: at the edge the picture slides along that line, it never jumps.
func limit() -> void:
	var m: Dictionary = Game.data.map
	aim.dist = clampf(aim.dist, NEAREST, farthest())
	aim.tilt = clampf(wish, flattest(), STEEP)
	var west: float = m.x - m.a + 8
	for id in Game.data.sites: west = minf(west, Game.site(id).get("view", {}).get("x", west + 14) - 14)   # a sight up in the mountains
	var seen := _reach()
	var to := Vector2(aim.x, aim.z)
	var free := func(p: Vector2) -> Vector2: return Vector2(
		_within(p.x, west, m.x + m.a - 8, m.x - m.a - RIM - seen.position.x, m.x + m.a + RIM - seen.end.x),
		_within(p.y, m.z - m.b + 6, m.z + m.b - 6, m.z - m.b - RIM - seen.position.y, m.z + m.b + RIM - seen.end.y))
	var best: Vector2 = free.call(to)
	if best != to and not Game.data.get("valley", false):
		var spots := _places()
		for q: Vector2 in [Vector2(-999, -999), Vector2(999, -999), Vector2(999, 999), Vector2(-999, 999)]: spots.append(free.call(q))
		var line := Geometry2D.convex_hull(spots)
		best = to
		if not Geometry2D.is_point_in_polygon(to, line):
			var least := INF
			for i in line.size() - 1:      # its last point is the first one again
				var q := Geometry2D.get_closest_point_to_segment(to, line[i], line[i + 1])
				if q.distance_squared_to(to) < least:
					least = q.distance_squared_to(to)
					best = q
	aim.x = best.x
	aim.z = best.y

## Everything there is to see: the sights, and the ground around the station and the airport.
func _places() -> PackedVector2Array:
	var all := PackedVector2Array()
	for id in Game.data.sites: all.append(Vector2(Game.site(id).x, Game.site(id).z))
	for d in Game.data.get("transit", []):
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: all.append(Vector2(d.cx, d.cz) + q * BESIDE)
	return all

## Between low and high, and between from and to as well. Is there no room, in the middle.
func _within(v: float, low: float, high_: float, from: float, to: float) -> float:
	low = maxf(low, from)
	high_ = minf(high_, to)
	return clampf(v, low, high_) if low < high_ else (from + to) / 2

## How far around the spot it looks at the picture reaches, on the ground. In a valley the slopes close the picture at the back;
## there it is the camera itself that must not get behind the ridge, or it sees the mountains from outside.
func _reach() -> Rect2:
	var out := Vector2(sin(aim.az), cos(aim.az))
	var all := Rect2(Vector2.ZERO, Vector2.ZERO)
	if Game.data.get("valley", false): return all.expand(out * cos(aim.tilt) * aim.dist)
	var half := fov() / 2
	for t: float in [aim.tilt - half, aim.tilt + half]:       # upper and lower edge of the picture
		t = maxf(t, 0.3)      # looking along the ground it would reach to the end of the world
		var ray: float = sin(aim.tilt) * aim.dist / sin(t)
		var wide := ray * sin(half) * size().x / size().y
		var mid: Vector2 = out * (cos(aim.tilt) * aim.dist - ray * cos(t))
		all = all.expand(mid + out.orthogonal() * wide).expand(mid - out.orthogonal() * wide)
	return all

## Is the screen higher than wide, like a phone?
func tall() -> bool: return size().x < size().y

func size() -> Vector2: return get_viewport().get_visible_rect().size

func fov() -> float: return deg_to_rad(34 if tall() else 28)

## The point of the city under a spot on the screen.
func ground(p: Vector2) -> Vector3:
	var o := eye.project_ray_origin(p)
	var d := eye.project_ray_normal(p)
	d.y = minf(d.y, -0.05)
	return Ground.hit(o, d, base if Relief.on else 0.0)

## The spot under a comes to lie under b.
func pan_from(a: Vector2, b: Vector2) -> void:
	var w := ground(a) - ground(b)
	if tilt < FLAT:      # near the horizon a finger's breadth is a hundred metres
		var d: Vector2 = (a - b) * eye.size / eye.near * now.dist / size().y
		w = eye.global_basis.x * d.x + Vector3(sin(now.az), 0, cos(now.az)) * d.y / sin(FLAT)
	aim.x += w.x
	aim.z += w.z
	limit()
	snap()

## Lays the camera flatter or lets it look down more steeply. Never further than the picture allows
func lean(by: float) -> void:
	wish = clampf(aim.tilt + by, flattest(), STEEP)
	limit()

## So flat that the horizon just stays out of the picture; only close to the ground it may come in.
func flattest() -> float: return lerpf(EYE_LEVEL, fov() / 2 + clampf(aim.dist / 780.0, 0.03, 0.28), smoothstep(26, 45, aim.dist))

## 1 = it looks along the streets, 0 = down on the roofs
func level() -> float: return smoothstep(FLAT, 0.2, tilt)

## While a finger is down the camera follows it at once instead of gliding after it.
func snap() -> void:
	for k in ["x", "z", "dist", "az", "tilt"]: now[k] = aim[k]
	place(0)

## Would the camera, or the way from it to what it looks at, be inside a mountain or a roof?
func _blocked(t: float) -> bool:
	var r: Dictionary = Game.data.relief
	var n := int(r.n)
	for i in 7:
		var s := 0.4 + i * 0.1
		var far: float = (cos(t) * s + now.lift) * now.dist
		var x := clampi(floori((now.x + sin(now.az) * far - r.at) / r.S), 0, n - 1)
		var z := clampi(floori((now.z + cos(now.az) * far - r.at) / r.S), 0, n - 1)
		var y: float = base + sin(t) * s * now.dist
		if y < r.land[z * n + x] + (3.0 + (1 - s) * now.dist * 0.38 if s > 0.55 else 0.0): return true
		if i == 6 and y < r.tops[z * n + x] + now.dist * 0.15 + 1.5: return true
	return false

## What stands so close to the camera that it would be cut open dissolves softly instead (g_near in lowpoly.gdshaderinc). Only the
## materials of what reaches up there wear the shader that can leave it out: it is a little slower. What fades is drawn as a veil.
func _dissolve() -> void:
	# seen level, half the way to what it looks at is cleared of houses
	var gone := lerpf(eye.near * 1.2, now.dist * 0.42, level())
	var starts := lerpf(eye.near * 2.4, now.dist * 0.62, level())
	var off: bool = main.globe.on or not Sunlight.used
	RenderingServer.global_shader_parameter_set("g_near", Vector3.ZERO if off else Vector3(gone, starts, now.dist * 0.8))
	if Time.get_ticks_msec() > looked:
		looked = Time.get_ticks_msec() + 5000
		steep.clear()
		var all: Array = main.plate.town + main.decor.high()
		for n: GeometryInstance3D in all:
			if not is_instance_valid(n) or n.material_override == main.land or not n.material_override is ShaderMaterial or not n.material_override.shader in [FAR_OFF, CLOSE, TREES[0], TREES[1]]: continue
			var b := n.global_transform * n.get_aabb()
			if b.end.y > 2.5: steep.append([n, b.get_center(), b.size / 2])
	var ahead := -eye.global_basis.z
	var flat := ahead.abs()
	var from := eye.global_position
	var open := tan(fov() / 2) * maxf(1, size().x / size().y) * starts * 1.5 + starts
	for b: Array in steep:
		var to: Vector3 = b[1] - from
		var near: bool = not off and to.dot(ahead) - b[2].dot(flat) < starts and absf(to.x) < b[2].x + open and absf(to.z) < b[2].z + open and to.y + b[2].y > -starts * 1.3
		var n: GeometryInstance3D = b[0]
		if not is_instance_valid(n): continue
		if near: near = _up_here(b, from, ahead, starts, open)
		var orig: ShaderMaterial = _base_mats.get(n)
		if orig == null:
			orig = n.material_override
			_base_mats[n] = orig
		if near and not veils.has(n): veils[n] = _veil(n, orig)
		var target: ShaderMaterial = _near_for(orig) if near else orig
		if n.material_override != target: n.material_override = target
		main.plate.dissolves(n, near)
		var lv: GeometryInstance3D = main.plate.live.get(n)
		if is_instance_valid(lv) and lv.material_override != target: lv.material_override = target
		if veils.has(n):
			veils[n].visible = near
			if near:
				if n is MeshInstance3D: veils[n].mesh = n.mesh
				var vf: Variant = orig.get_shader_parameter("flood")
				var vm: ShaderMaterial = veils[n].material_override
				if vm.get_shader_parameter("flood") != vf:
					vm.set_shader_parameter("flood", vf)
					if vm.next_pass is ShaderMaterial: vm.next_pass.set_shader_parameter("flood", vf)

func _near_for(orig: ShaderMaterial) -> ShaderMaterial:
	var m: ShaderMaterial = _near_mats.get(orig)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = TREES[1] if orig.shader in TREES else CLOSE
		_near_mats[orig] = m
	_sync_near(m, orig)
	return m

func _sync_near(dst: ShaderMaterial, src: ShaderMaterial) -> void:
	for k: String in NEAR_PARAMS:
		var v: Variant = src.get_shader_parameter(k)
		if dst.get_shader_parameter(k) != v:
			dst.set_shader_parameter(k, v)

## The box of a whole square of the town, as high as its highest tower, reaches up to the camera far more often than the town does: what counts is
## how high it is in every spot of a few metres. Worked out once, when the box is up here for the first time.
const SPOT := 8.0
func _up_here(b: Array, from: Vector3, ahead: Vector3, starts: float, open: float) -> bool:
	if b.size() < 4: b.append(_tops(b[0]))
	var reach := starts + SPOT / 2 * (absf(ahead.x) + absf(ahead.z))
	for p: Vector3 in b[3]:
		var to := p - from
		if to.dot(ahead) < reach and absf(to.x) < open + SPOT and absf(to.z) < open + SPOT: return true
	return false

func _tops(n: GeometryInstance3D) -> PackedVector3Array:
	var kept: PackedVector3Array = n.get_meta("tops", PackedVector3Array())
	if not kept.is_empty(): return kept
	if n is MultiMeshInstance3D:
		var top: float = n.multimesh.mesh.get_aabb().end.y
		for i in n.multimesh.instance_count: kept.append(n.global_transform * n.multimesh.get_instance_transform(i) * Vector3(0, top, 0))
	elif n is MeshInstance3D and n.mesh:
		var high := {}
		for s in n.mesh.get_surface_count():
			for v: Vector3 in n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if v.y < 2.0: continue
				var k := Vector2i(floori(v.x / SPOT), floori(v.z / SPOT))
				if v.y > high.get(k, 0.0): high[k] = v.y
		for k: Vector2i in high: kept.append(n.global_transform * Vector3((k.x + 0.5) * SPOT, high[k], (k.y + 0.5) * SPOT))
	n.set_meta("tops", kept)
	return kept

func _veil(n: GeometryInstance3D, orig: ShaderMaterial) -> GeometryInstance3D:
	var v: GeometryInstance3D = MultiMeshInstance3D.new() if n is MultiMeshInstance3D else MeshInstance3D.new()
	if n is MultiMeshInstance3D: v.multimesh = n.multimesh
	var m: Array[ShaderMaterial] = [ShaderMaterial.new(), ShaderMaterial.new()]
	for i in 2:
		m[i].shader = TREES[2] if n.material_override.shader in TREES else VEIL
		m[i].render_priority = i - 2
		m[i].set_shader_parameter("veil", float(i))
		m[i].set_shader_parameter("flood", orig.get_shader_parameter("flood"))
	m[0].next_pass = m[1]
	v.material_override = m[0]
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.set_meta("twin", true)
	n.add_child(v)
	return v

## Every frame: `now` glides towards `aim`, and the camera is put there.
func place(dt: float) -> void:
	var k := 1.0 - exp(-dt * 7.0)
	var nx: float = aim.x if absf(aim.x - now.x) < 0.0005 else now.x + (aim.x - now.x) * k
	var nz: float = aim.z if absf(aim.z - now.z) < 0.0005 else now.z + (aim.z - now.z) * k
	var nd: float = aim.dist if absf(aim.dist - now.dist) < 0.0005 else now.dist + (aim.dist - now.dist) * k
	var naz: float = aim.az if absf(aim.az - now.az) < 0.0005 else now.az + (aim.az - now.az) * k
	var nlift: float = aim.lift if absf(aim.lift - now.lift) < 0.0005 else now.lift + (aim.lift - now.lift) * k
	var nside: float = aim.side if absf(aim.side - now.side) < 0.0005 else now.side + (aim.side - now.side) * k
	var ntilt: float = aim.tilt if absf(aim.tilt - now.tilt) < 0.0005 else now.tilt + (aim.tilt - now.tilt) * k
	if high > 0:
		if sinking: high = maxf(0, high - dt / 2.0)
		nd = aim.dist * (1 + smoothstep(0, 1, high) * 1.1)
	now.x = nx
	now.z = nz
	now.dist = nd
	now.az = naz
	now.lift = nlift
	now.side = nside
	now.tilt = ntilt
	# nothing to work out while it stands still
	var vp_size := size()
	var is_flying := main.flying
	var is_globe := main.globe.on
	if (
		_has_placed
		and nx == _pl_x
		and nz == _pl_z
		and nd == _pl_dist
		and naz == _pl_az
		and nlift == _pl_lift
		and nside == _pl_side
		and ntilt == _pl_tilt
		and vp_size == _pl_size
		and is_flying == _pl_flying
		and is_globe == _pl_globe
		and tilt == _pl_out_tilt
	):
		return
	moved = true
	_has_placed = true
	_pl_x = nx
	_pl_z = nz
	_pl_dist = nd
	_pl_az = naz
	_pl_lift = nlift
	_pl_side = nside
	_pl_tilt = ntilt
	_pl_size = vp_size
	_pl_flying = is_flying
	_pl_globe = is_globe
	_pl_out_tilt = tilt
	base = 0.0 if main.globe.on else Relief.around(now.x, now.z) + Ground.at(now.x, now.z)
	var want: float = now.tilt - (0.13 * smoothstep(80, 200, now.dist) if Game.data.get("valley", false) else 0.0)
	var free := want
	if Game.data.has("relief") and not main.globe.on:   # look down more steeply where the camera would sink into the mountains
		while want < 1.36 and _blocked(want): want += 0.04
	if not main.globe.on:      # nor does it go under the ground of a hill
		while want < 1.36:
			var far: float = cos(want) * now.dist
			var x: float = now.x + sin(now.az) * far
			var z: float = now.z + cos(now.az) * far
			if base + sin(want) * now.dist > Relief.rise(x, z) + Ground.at(x, z) + 1.4: break
			want += 0.04
	var more := want - free
	over = more if absf(more - over) < 0.0002 else over + (more - over) * (1 - exp(-dt * (9 if more > over else 3)))
	tilt = free + over
	var out := Vector3(sin(now.az), 0, cos(now.az))
	var mid: Vector3 = Vector3(now.x, base, now.z) + out * now.lift * now.dist
	eye.look_at_from_position(mid + out * cos(tilt) * now.dist + Vector3.UP * sin(tilt) * now.dist, mid + Vector3.UP)
	# Depth has limited precision: start it as far out as the zoom allows, or distant surfaces flicker into each other.
	eye.near = now.dist * lerpf(0.14, 0.2, smoothstep(40, 90, now.dist))
	eye.size = 2 * eye.near * tan(fov() / 2)
	_dissolve()
	# Slide the picture sideways so an open side panel never covers the attraction.
	eye.frustum_offset = Vector2(now.side / size().y * eye.size, 0)
	main.sun.directional_shadow_max_distance = now.dist * 1.7
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(now.dist + 20, now.dist + 170))
	# Past the end of the haze everything has the haze's colour anyway: nothing there needs drawing.
	eye.far = now.dist + 180 if not main.flying else 700.0
	Glide.dist = now.dist
	Glide.look(eye, size(), base)

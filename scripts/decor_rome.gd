class_name DecorRome extends RefCounted
## What gems put up in Rome (the list with prices: Gems.ROME). Each dresses up one small spot of the city: a bar and a pool on two roofs, little
## bars that hang from the wall of the Tiber, a cinema on a raft in it ... Nothing of this is in the models, and nobody has to walk
## around it: all of it stands on roofs, on the water, on the roundabout or in a yard without a way through.
## The places below fit the houses as they stand now. After Rome was built anew, look at each once more (decor=all, PORTING.md).

const BAR := Vector3(2.42, 0, 34.82)          # the tall corner house, its longer side along x ...
const BAR_TURN := -0.036
const BAR_EAVES := 6.3                        # ... and from where on its roof is built over
const BAR_DECK := 8.27                         # how high one stands up there
const STAIRS := [2.95, -2.1]                  # the little house over its stairs, in the frame of the roof
const POOL := Vector3(4.18, 0, 7.73)          # the orange house beside the obelisk
const POOL_TURN := -0.169
const POOL_EAVES := 4.62
const RIVER_BARS := [46.4, 51.9, 57.4, 62.9]  # z of each, on the west wall, which the camera sees from the front
const CAP := 0.6                              # top of the wall of the quay and of the parapet of a bridge
const FILM := -3.0                            # z of the cinema: no boat sails between these two bridges
const RIDE := Vector3(90.6, 0, 26.1)
const BRIDGE := Vector3(-13.1, 0, 40.0)
const BRIDGE_TURN := -0.099
const ISLE := Vector3(14.0, 0, -2.0)          # the roundabout with the obelisk
const TIP := 5.75                             # where the lights are tied to it
const LANE := [[4.6, -58.4, 12.5, -58.6], [4.6, -57.0, 12.5, -57.2], [4.5, -55.6, 12.4, -55.8], [4.4, -54.2, 12.4, -54.4],
	[4.4, -52.6, 15.4, -52.3], [4.4, -51.2, 15.2, -50.8], [4.3, -49.8, 15.1, -49.3], [4.4, -48.4, 14.9, -47.9]]      # from wall to wall across the street
const BLOOM := ["#e8476a", "#fff3e2", "#f2a03c", "#d94fa0", "#ffd24a"]
const WHITE := "#f7f0df"
const GOLD := "#e3a21f"
const WOOD := "#9a6a40"
const EVENING := -1.4                         # glow of what stands under lamps: see lowpoly.gdshaderinc

const ROOFS := ["rooftop", "pool"]

var decor: Decor
var main: Main
var folk: Node3D                              # who is up at the rooftop bar as long as it is open, besides the tourists
var wheel: Node3D                             # of the carousel
var horses: MultiMesh
var reel: Array[MeshInstance3D] = []          # the pictures of the film
var floats: Array[Node3D] = []                # what rocks on the water
var high: Array[MeshInstance3D] = []          # what stands on a roof
var glows := {}                               # decoration -> its lights, as scripts/night.gd wants them

func _init(d: Decor) -> void:
	decor = d
	main = d.main

func make(id: String) -> Array: return call("_" + id)

## Where the camera looks when one of them is new, y: how high above the ground
func spots(id: String) -> Array:
	match id:
		"rooftop": return [BAR + Vector3.UP * 8]
		"pool": return [POOL + Vector3.UP * 6]
		"riverbars": return [_wall(RIVER_BARS[1]).origin * Vector3(1, 0, 1)]
		"cinema": return [Vector3(_middle(FILM), 0, FILM)]
		"carousel": return [RIDE]
		"bridge": return [BRIDGE]
		"lights": return [ISLE + Vector3.UP * 3]
		"umbrellas": return [Vector3(8.7, 3.8, -54)]
	return []

func _stand(p: Vector3, ry: float) -> Node3D: return decor._stand([p.x, p.z], ry)

## Puts a finished shape on its node and tells the night where its lights are.
func _put(k: DecorKit, node: Node3D, id: String, moves := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = k.mesh()
	n.material_override = main.mat
	if id in ROOFS:                            # a material of its own: it dissolves where the camera would cut it open (scripts/camera_rig.gd)
		n.material_override = main.mat.duplicate()
		n.material_override.shader = preload("res://shaders/lowpoly.gdshader")
		high.append(n)
	n.extra_cull_margin = Ground.top
	if moves: Sunlight.moves(n)
	node.add_child(n)
	var all: Array = glows.get_or_add(id, [])
	for b in k.bulbs:
		var p := node.transform * b
		all.append([p.x, p.y, p.z, 0.62, 0.27, 0.07, 1.5])
	return n

func lights() -> Array:
	var all := []
	for id: String in glows: if Gems.is_up(id): all.append_array(glows[id])
	return all

func _middle(z: float) -> float:
	var r: Dictionary = Game.data.extras.river
	return r.x + r.amp * sin((z + r.phase) * r.freq)

func _lean(z: float) -> float:
	var r: Dictionary = Game.data.extras.river
	return atan(r.amp * r.freq * cos((z + r.phase) * r.freq))

## The top edge of the west wall: x goes out over the water, z along it
func _wall(z: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, _lean(z)), Vector3(_middle(z) - float(Game.data.extras.river.half), CAP, z))

## A place on the roof of the bar, for people.gd
static func on_roof(x: float, z: float) -> Vector3: return BAR + Vector3(x, BAR_DECK, z).rotated(Vector3.UP, BAR_TURN)

func update(t: float, dt: float) -> void:
	if folk: folk.visible = RooftopBar.is_open()
	if wheel and Gems.is_up("carousel"):
		wheel.rotation.y += dt * 0.55
		for i in horses.instance_count:
			var a := TAU * i / horses.instance_count
			horses.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 1.42, 0.62 + 0.13 * sin(t * 2.1 + i * PI * 0.75), sin(a) * 1.42)))
	if reel and Gems.is_up("cinema"): for i in reel.size(): reel[i].visible = int(t / 4.0) % reel.size() == i
	for i in floats.size():
		var n := floats[i]
		n.position.y = n.get_meta("level") + sin(t * 1.3 + i * 1.9) * 0.025
		n.rotation.z = sin(t * 0.9 + i) * 0.012

# ---- on the roofs ----
## A storey in place of the roof, with a deck on top. y: where the eaves begin, up: how high the deck is; w and d reach past the eaves.
func _storey(k: DecorKit, w: float, d: float, y: float, up: float, wall: String, shutter: String) -> void:
	k.box(Vector3(0, y + 0.06, 0), Vector3(w + 0.16, 0.14, d + 0.16), WHITE)
	k.box(Vector3(0, (y + up) / 2, 0), Vector3(w, up - y, d), wall)
	k.box(Vector3(0, up - 0.02, 0), Vector3(w + 0.22, 0.16, d + 0.22), WHITE)
	var m := (y + up) / 2 + 0.02
	for side in 4:
		var long := side % 2 == 0
		var l := w if long else d
		var off := (d if long else w) / 2
		var n := maxi(2, roundi(l / 1.35))
		k.inside(Vector3.ZERO, side * PI / 2, func():
			for i in n:
				var x := (i + 0.5) / n * l - l / 2
				k.lit(-k.rng.randf_range(0.02, 0.6), func(): k.pane(DecorKit.SHUTTERS, Vector3(x, m, off + 0.03), Vector3(0.5, 0, 0), Vector3(0, minf(0.48, (up - y) / 2 - 0.2), 0), shutter, Vector3.BACK))
				k.box(Vector3(x + l / n / 2, y - 0.06, off - 0.06), Vector3(0.12, 0.18, 0.3), WHITE))
	k.lit(EVENING, func(): k.pane(DecorKit.BOARDS, Vector3(0, up + 0.065, 0), Vector3(w / 2, 0, 0), Vector3(0, 0, d / 2), "#c99563", Vector3.UP))

## A railing around the edge, with a rail of wood on it
func _railing(k: DecorKit, w: float, d: float, y: float, high := 0.5) -> void:
	for side in 4:
		var long := side % 2 == 0
		var l := w if long else d
		var off := (d if long else w) / 2
		k.inside(Vector3(0, y, 0), side * PI / 2, func():
			k.railing(Vector3(-l / 2, 0, off), Vector3(l / 2, 0, off), high, WHITE))

const LETTERS := {"B": ["110", "101", "110", "101", "110"], "A": ["010", "101", "111", "101", "101"], "R": ["110", "101", "110", "101", "101"],
	"C": ["111", "100", "100", "100", "111"], "I": ["1", "1", "1", "1", "1"], "N": ["1001", "1101", "1011", "1001", "1001"], "E": ["111", "100", "110", "100", "111"], "M": ["10001", "11011", "10101", "10001", "10001"]}
## A word of lights, p = the middle of its lower edge, one = the size of a dot
func _word(k: DecorKit, word: String, p: Vector3, one: float, color: String) -> void:
	var wide := 0
	for c in word: wide += LETTERS[c][0].length() + 1
	var x := p.x - (wide - 1) * one / 2
	k.lit(0.28, func():
		for c in word:
			var rows: Array = LETTERS[c]
			for j in 5: for i in rows[j].length(): if rows[j][i] == "1": k.box(Vector3(x + (i + 0.5) * one, p.y + (4.5 - j) * one, p.z), Vector3(one, one, one * 0.8), color)
			x += (rows[0].length() + 1) * one)

func _rooftop() -> Array:
	var k := DecorKit.new(11)
	var w := 7.3
	var d := 5.5
	var up := 8.2
	_storey(k, w, d, BAR_EAVES, up, "#f3dcae", "#4c7a4a")
	var y := up + 0.07
	_railing(k, w, d, y)
	k.lit(EVENING, func():
		# the bar stands in the middle, around the little room this house has on its roof
		var c := Vector3(1.9, y, 0)
		k.box(c + Vector3(0, 0.42, 0), Vector3(2.3, 0.84, 2.3), "#2f6f6a")
		for i in 6: for q: Array in [[Vector3(0, 0, 1.16), 0.0], [Vector3(1.16, 0, 0), PI / 2]]:
			k.inside(c + q[0], q[1], func(): k.box(Vector3(-0.96 + i * 0.385, 0.42, 0), Vector3(0.28, 0.6, 0.03), "#3d8a83"))
		k.box(c + Vector3(0, 0.87, 0), Vector3(2.6, 0.08, 2.6), "#f4efe4")
		k.box(c + Vector3(-0.1, 1.25, -0.1), Vector3(1.0, 0.7, 1.0), WOOD)
		for h: float in [1.0, 1.32]:
			k.box(c + Vector3(-0.1, h - 0.03, -0.1), Vector3(1.36, 0.04, 1.36), "#7a4e2c")
			k.bottles(c + Vector3(-0.72, h, 0.5), c + Vector3(0.52, h, 0.5), 8)
			k.bottles(c + Vector3(0.5, h, 0.5), c + Vector3(0.5, h, -0.7), 8)
		for x: float in [-1.15, 1.15]: for z: float in [-1.15, 1.15]: k.beam(c + Vector3(x, 0.84, z), c + Vector3(x, 2.25, z), 0.05, WOOD)
		for i in 5: k.spritz(c + Vector3(-0.8 + i * 0.42, 0.91, 1.05))
		for x: float in [-0.95, -0.35, 0.3, 0.95]: k.stool(c + Vector3(x, 0, 1.52), 0.5, "#e0a83a")
		# sofas around low tables
		for q: Array in [[Vector3(-2.75, y, 1.75), 0.0], [Vector3(-2.75, y, -1.6), 0.0]]: k.inside(q[0], q[1], func():
			for s: Array in [[Vector3(0, 0, -0.62), 0.0, 1.5], [Vector3(-0.58, 0, 0.2), PI / 2, 1.1]]: k.inside(s[0], s[1], func():
				k.box(Vector3(0, 0.17, 0), Vector3(s[2], 0.34, 0.46), "#f4efe4")
				k.box(Vector3(0, 0.45, -0.2), Vector3(s[2], 0.3, 0.13), "#f4efe4")
				for i in 2: k.box(Vector3(-0.32 + i * 0.62, 0.44, -0.08), Vector3(0.26, 0.24, 0.1), ["#e0527a", "#2f8fae"][i]))
			k.box(Vector3(0.2, 0.16, 0.16), Vector3(0.62, 0.3, 0.5), WOOD)
			k.spritz(Vector3(0.1, 0.32, 0.1))
			k.spritz(Vector3(0.34, 0.32, 0.24)))
		for q: Vector3 in [Vector3(-0.75, y, 1.9), Vector3(-0.85, y, -1.7)]:
			k.table(q, 0.3, 0.72)
			k.spritz(q + Vector3(0.1, 0.77, 0.05))
		# the little house over the stairs, where the guests come out
		var s := Vector3(STAIRS[0], y, STAIRS[1])
		k.box(s + Vector3(0.08, 0.95, 0), Vector3(1.0, 1.9, 1.05), "#f3dcae")
		k.box(s + Vector3(0.05, 1.95, 0), Vector3(1.24, 0.12, 1.25), "#c8643c")
		k.box(s + Vector3(-0.43, 0.8, 0), Vector3(0.04, 1.6, 0.78), WHITE)
		k.box(s + Vector3(-0.45, 0.76, 0), Vector3(0.04, 1.5, 0.62), "#3a2f3a")
		for x: float in [-1, 1]: for z: float in [-1, 1]: if x < 0 or z > 0: k.pot(Vector3(x * (w / 2 - 0.3), y, z * (d / 2 - 0.3)), 1.25, BLOOM if z > 0 else [], "#f4efe4")
		k.palm(Vector3(-1.75, y, 0.72), 2.0)
		k.palm(Vector3(-3.1, y, 0.1), 1.7))
	for q: Array in [[-w / 2 + 0.5, -0.75], [-0.1, w / 2 - 0.5]]: k.trough(Vector3(q[0], y + 0.24, d / 2 + 0.14), Vector3(q[1], y + 0.24, d / 2 + 0.14), BLOOM)
	k.trough(Vector3(w / 2 + 0.14, y + 0.24, d / 2 - 0.6), Vector3(w / 2 + 0.14, y + 0.24, -d / 2 + 0.6), BLOOM)
	# its roof of striped cloth, and the sign
	var c := Vector3(1.9, y + 2.25, 0)
	k.glow = -1.3
	k.wave(0.006, func():
		for i in 8:
			var x0 := -1.4 + i * 0.35
			var color := WHITE if i % 2 else "#e2733d"
			for s: float in [-1, 1]:
				k.cloth([c + Vector3(x0, 0.32, 0), c + Vector3(x0 + 0.35, 0.32, 0), c + Vector3(x0 + 0.35, 0, s * 1.4), c + Vector3(x0, 0, s * 1.4)], color)
				k.cloth([c + Vector3(x0, 0, s * 1.4), c + Vector3(x0 + 0.35, 0, s * 1.4), c + Vector3(x0 + 0.175, -0.24, s * 1.42)], color))
	k.glow = 0.0
	for x: float in [-0.7, 0.7]: k.beam(c + Vector3(x, 0.05, 1.3), c + Vector3(x, 0.8, 1.3), 0.03, "#3f4252")
	k.box(c + Vector3(0, 1.1, 1.27), Vector3(1.95, 0.86, 0.08), "#2b2f45")
	_word(k, "BAR", c + Vector3(0, 0.79, 1.35), 0.125, "#ff7ab0")
	k.mark(c + Vector3(0, 1.1, 1.5))
	# lights from post to post
	var posts := [Vector3(-w / 2, y, d / 2), Vector3(0.35, y, d / 2), Vector3(-w / 2, y, -d / 2), Vector3(0.35, y, -d / 2)]
	for p: Vector3 in posts: k.beam(p, p + Vector3.UP * 2.2, 0.035, "#3f4252")
	for q: Array in [[0, 1], [2, 3], [0, 3], [2, 1], [0, 2]]: k.string(posts[q[0]] + Vector3.UP * 2.18, posts[q[1]] + Vector3.UP * 2.18, 10, 0.3)
	var n := _stand(BAR, BAR_TURN)
	_put(k, n, "rooftop")
	# a barkeeper and those who are always there; the others are tourists (scripts/game/rooftop_bar.gd)
	var f := DecorKit.new(12)
	f.lit(EVENING, func():
		var b := Vector3(1.9, y, 0)
		f.person(b + Vector3(0.35, 0.3, 0.86), 0.2, "stand", true, "#f4f1ea")
		f.person(b + Vector3(-0.35, 0.06, 1.52), PI, "sit", false, "", 0.46)
		f.person(b + Vector3(0.3, 0.06, 1.52), PI - 0.3, "sit", false, "", 0.46)
		for q: Vector3 in [Vector3(-2.75, y, 1.75), Vector3(-2.75, y, -1.6)]:
			f.person(q + Vector3(0.22, 0, -0.55), 0.1, "sit", true)
			f.person(q + Vector3(-0.56, 0, 0.26), PI / 2, "sit", false))
	folk = _put(f, n, "rooftop", true)
	return [n]

func _pool() -> Array:
	var k := DecorKit.new(5)
	var w := 5.7
	var d := 4.55
	var up := 6.42
	_storey(k, w, d, POOL_EAVES, up, "#dd9d58", "#7a3b22")
	var y := up + 0.07
	_railing(k, w, d, y, 0.42)
	var c := Vector3(-0.75, y, 0.35)
	var a := Vector2(1.75, 1.3)                # half of the basin
	k.lit(EVENING, func():
		for s: float in [-1, 1]:
			k.box(c + Vector3(s * a.x, 0.19, 0), Vector3(0.24, 0.38, a.y * 2 + 0.24), WHITE)
			k.box(c + Vector3(0, 0.19, s * a.y), Vector3(a.x * 2, 0.38, 0.24), WHITE)
			for i in 9: k.box(c + Vector3(-1.6 + i * 0.4, 0.2, s * (a.y + 0.125)), Vector3(0.2, 0.2, 0.02), "#3a9fc4")
			for i in 7: k.box(c + Vector3(s * (a.x + 0.125), 0.2, -1.2 + i * 0.4), Vector3(0.02, 0.2, 0.2), "#3a9fc4"))
	k.lit(-1.9, func(): k.wave(-0.024, func():      # the water, in uneven triangles
		var at := func(i: int, j: int) -> Vector3:
			var free := i > 0 and i < 6 and j > 0 and j < 4
			return c + Vector3((i / 3.0 - 1) * a.x + (0.14 * sin(i * 7.1 + j * 3.3) if free else 0.0), 0.3, (j / 2.0 - 1) * a.y + (0.14 * cos(i * 2.7 + j * 5.9) if free else 0.0))
		for i in 6: for j in 4:
			k.face([at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1)], k.pick(["#3cc4de", "#53d2e8", "#2fb3d2"]), Vector3.UP)
			k.face([at.call(i, j), at.call(i + 1, j + 1), at.call(i, j + 1)], k.pick(["#3cc4de", "#6bdcec", "#2fb3d2"]), Vector3.UP)))
	k.lit(EVENING, func():
		_ring(k, c + Vector3(-0.85, 0.34, 0.55), 0.3, ["#ff6fa3", "#fff3e2"])
		_ring(k, c + Vector3(0.95, 0.34, -0.55), 0.3, ["#ffd24a", "#ff8a3a"])
		_flamingo(k, c + Vector3(0.75, 0.32, 0.45))
		k.inside(c + Vector3(-0.85, -0.12, 0.55), 0.8, func(): k.person(Vector3.ZERO, 0, "sit", true, "#e8b48c", 0.1))
		for q: Vector3 in [Vector3(-0.5, -0.45, -0.6), Vector3(0.05, -0.42, 0.1)]: k.person(c + q, q.x * 5, "stand", false, k.pick(DecorKit.SKIN))
		for x: float in [-0.13, 0.13]: k.beam(c + Vector3(1.5 + 0.0, 0.1, x - 0.7), c + Vector3(1.5, 0.75, x - 0.7), 0.025, "#dfe4e8")
		# deck chairs in the sun
		for i in 3: k.inside(Vector3(2.05, y, -1.3 + i * 1.1), -PI / 2, func():
			var col: String = ["#e0527a", "#2f8fae", "#ffb01f"][i]
			k.box(Vector3(0, 0.2, 0.25), Vector3(0.46, 0.07, 0.9), WHITE)
			for j in 3: k.box(Vector3(0, 0.245, 0.0 + j * 0.27), Vector3(0.42, 0.03, 0.14), col)
			k.beam(Vector3(0, 0.22, -0.18), Vector3(0, 0.5, -0.55), 0.2, WHITE)
			if i != 1: k.person(Vector3(0, 0, 0.05), 0, "lie", false, col))
		for i in 2: k.parasol(Vector3(2.45, y, -0.75 + i * 1.1), 0.62, 1.55, ["#e0527a", "#2f8fae"][i], WHITE)
		# a hut for the towels and a small bar at the back
		k.box(Vector3(-1.6, y + 0.4, -1.75), Vector3(1.9, 0.8, 0.5), "#f4efe4")
		for i in 5: k.box(Vector3(-2.36 + i * 0.38, y + 0.4, -1.49), Vector3(0.19, 0.7, 0.03), "#2f8fae")
		k.box(Vector3(-1.6, y + 0.83, -1.72), Vector3(2.05, 0.07, 0.66), WOOD)
		k.bottles(Vector3(-2.4, y + 0.87, -1.8), Vector3(-0.8, y + 0.87, -1.8), 8)
		k.person(Vector3(-0.35, y, -1.55), -PI / 2, "stand", true)
		k.palm(Vector3(0.55, y, -1.75), 1.9)
		k.palm(Vector3(2.5, y, 1.9), 1.7)
		k.pot(Vector3(-2.5, y, 2.0), 1.1, BLOOM))
	k.trough(Vector3(-w / 2 + 0.4, y + 0.16, d / 2 + 0.13), Vector3(w / 2 - 0.4, y + 0.16, d / 2 + 0.13), ["#d94fa0", "#e8476a", "#fff3e2"])
	k.string(Vector3(0.55, y + 1.85, -1.75), Vector3(2.6, y + 1.7, -2.0), 7, 0.15)
	k.string(Vector3(0.55, y + 1.85, -1.75), Vector3(-2.6, y + 1.7, -2.0), 9, 0.2)
	for x: float in [-2.6, 2.6]: k.beam(Vector3(x, y, -2.0), Vector3(x, y + 1.72, -2.0), 0.03, "#3f4252")
	var n := _stand(POOL, POOL_TURN)
	_put(k, n, "pool")
	return [n]

func _ring(k: DecorKit, p: Vector3, r: float, colors: Array) -> void:
	for i in 8: k.beam(p + Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8)) * r, p + Vector3(cos(TAU * (i + 1) / 8), 0, sin(TAU * (i + 1) / 8)) * r, 0.1, colors[i / 2 % 2], -1, 6)

func _flamingo(k: DecorKit, p: Vector3) -> void:
	var pink := "#ff7fae"
	_ring(k, p, 0.27, [pink, pink])
	var last := p + Vector3(0, 0.05, 0.3)
	for q: Vector3 in [Vector3(0, 0.3, 0.42), Vector3(0, 0.52, 0.34), Vector3(0, 0.6, 0.42)]:
		k.beam(last, p + q, 0.055, pink, 0.05, 5)
		last = p + q
	k.ball(last, Vector3(0.075, 0.075, 0.1), pink)
	k.beam(last + Vector3(0, 0, 0.06), last + Vector3(0, -0.09, 0.17), 0.04, "#3a2a20", 0.01)
	k.ball(p + Vector3(0, 0.12, -0.3), Vector3(0.12, 0.15, 0.16), pink)

# ---- on the river ----
## Four little bars of wood that hang from the wall over the water
func _riverbars() -> Array:
	var out := []
	var cloths := ["#c8452f", "#2f8a86", "#e0a024", "#d0578a"]
	for i in RIVER_BARS.size():
		var k := DecorKit.new(21 + i)
		_river_bar(k, cloths[i], i % 2 == 1)
		var n := Node3D.new()
		n.transform = _wall(RIVER_BARS[i])
		decor.add_child(n)
		_put(k, n, "riverbars")
		out.append(n)
	return out

func _river_bar(k: DecorKit, color: String, other: bool) -> void:
	var l := 4.7                               # along the wall
	var o := 1.95                              # out over the water
	var y := 0.1
	k.box(Vector3(o / 2 - 0.2, 0.05, 0), Vector3(o + 0.4, 0.1, l), "#7a5232")
	k.lit(EVENING, func(): k.pane(DecorKit.BOARDS, Vector3(o / 2 - 0.2, y + 0.01, 0), Vector3(0, 0, l / 2), Vector3(o / 2 + 0.2, 0, 0), "#c08a58", Vector3.UP))
	for z: float in [-l / 2 + 0.25, 0, l / 2 - 0.25]:      # what carries it
		k.beam(Vector3(0.02, -1.3, z), Vector3(o - 0.25, 0, z), 0.07, "#5d3f28")
		k.beam(Vector3(0.04, -1.45, z), Vector3(0.04, 0, z), 0.07, "#5d3f28")
	var s := -1.0 if other else 1.0
	var from := s * 0.1                        # the hut stands on one half, the tables on the other
	var to := s * (l / 2 - 0.1)
	var mid := (from + to) / 2
	k.lit(EVENING, func():
		# the hut, open towards the river
		k.box(Vector3(0.06, y + 0.85, mid), Vector3(0.1, 1.7, absf(to - from)), "#8a5a34")
		k.box(Vector3(0.85, y + 0.4, mid), Vector3(0.36, 0.8, absf(to - from)), color)
		for i in 5: k.box(Vector3(1.04, y + 0.4, lerpf(from, to, (i + 0.5) / 5)), Vector3(0.03, 0.62, 0.2), WHITE)
		k.box(Vector3(0.88, y + 0.83, mid), Vector3(0.56, 0.07, absf(to - from) + 0.1), "#e8c48f")
		for h: float in [0.95, 1.3]:
			k.box(Vector3(0.2, y + h, mid), Vector3(0.2, 0.04, absf(to - from) - 0.2), "#e8c48f")
			k.bottles(Vector3(0.2, y + h + 0.02, from + s * 0.15), Vector3(0.2, y + h + 0.02, to - s * 0.15), 8)
		k.person(Vector3(0.5, y, mid + 0.2), PI / 2, "stand", false, "#f4f1ea")
		for i in 3: k.spritz(Vector3(0.95, y + 0.87, lerpf(from, to, 0.2 + i * 0.3)))
		for i in 3: k.stool(Vector3(1.4, y, lerpf(from, to, 0.18 + i * 0.32)), 0.5, "#8a5a34")
		k.person(Vector3(1.4, y + 0.06, lerpf(from, to, 0.18)), -PI / 2 - 0.3, "sit", true, "", 0.46)
		if not other: k.person(Vector3(1.4, y + 0.06, lerpf(from, to, 0.5)), -PI / 2 + 0.4, "sit", false, "", 0.46)
		# two at a table over the water
		var t := Vector3(1.25, y, -s * 1.35)
		k.table(t, 0.32, 0.5)
		k.spritz(t + Vector3(0.1, 0.55, 0.1))
		k.spritz(t + Vector3(-0.08, 0.55, -0.12))
		for q: float in [-1, 1]:
			k.chair(t + Vector3(0, 0, q * 0.6), PI if q > 0 else 0.0, color)
			k.person(t + Vector3(0, 0, q * 0.56), PI if q > 0 else 0.0, "sit", q > 0))
	for p: Vector3 in [Vector3(0.12, y, from), Vector3(0.12, y, to), Vector3(1.75, y, from), Vector3(1.75, y, to)]: k.beam(p, p + Vector3.UP * (2.05 if p.x < 1 else 1.7), 0.04, "#5d3f28")
	k.wave(0.005, func():                      # striped cloth over the hut
		var n := 7
		for i in n:
			var a := lerpf(from - s * 0.12, to + s * 0.12, float(i) / n)
			var b := lerpf(from - s * 0.12, to + s * 0.12, float(i + 1) / n)
			var c := color if i % 2 == 0 else WHITE
			k.cloth([Vector3(0, y + 2.1, a), Vector3(0, y + 2.1, b), Vector3(1.95, y + 1.68, b), Vector3(1.95, y + 1.68, a)], c)
			k.cloth([Vector3(1.95, y + 1.68, a), Vector3(1.95, y + 1.68, b), Vector3(1.96, y + 1.52, b), Vector3(1.96, y + 1.43, (a + b) / 2), Vector3(1.96, y + 1.52, a)], c))
	# railing and flowers on the edge
	k.railing(Vector3(o - 0.05, y, -l / 2), Vector3(o - 0.05, y, l / 2), 0.5, "#e8c48f")
	for e: float in [-1, 1]: k.railing(Vector3(0.3, y, e * (l / 2 - 0.03)), Vector3(o - 0.05, y, e * (l / 2 - 0.03)), 0.5, "#e8c48f")
	k.trough(Vector3(o + 0.1, y + 0.02, -l / 2 + 0.3), Vector3(o + 0.1, y + 0.02, l / 2 - 0.3), BLOOM, "#8a5a34")
	# lights: over the table, and lanterns below that shine on the water
	var post := Vector3(o - 0.08, y, -s * (l / 2 - 0.1))
	k.beam(post, post + Vector3.UP * 1.9, 0.035, "#5d3f28")
	k.beam(Vector3(0.1, y, post.z), Vector3(0.1, y + 2.1, post.z), 0.035, "#5d3f28")
	k.string(post + Vector3.UP * 1.88, Vector3(1.75, y + 1.7, from), 7, 0.16)
	k.string(Vector3(0.1, y + 2.08, post.z), Vector3(0.12, y + 2.05, from), 7, 0.16)
	k.string(Vector3(0.1, y + 2.08, post.z), post + Vector3.UP * 1.88, 6, 0.1)
	for z: float in [-1.5, 0, 1.5]:
		k.beam(Vector3(o - 0.1, 0, z), Vector3(o - 0.1, -0.22, z), 0.012, "#3b3630", -1, 3)
		k.bulb(Vector3(o - 0.1, -0.34, z), 0.11, "#ffb84a")
		k.mark(Vector3(o - 0.1, -0.34, z))

## A screen on a raft, deck chairs on another, and two who came by boat
func _cinema() -> Array:
	var level: float = Game.data.extras.river.y
	var set_afloat := func(z: float, off: float, turn := 0.0) -> Node3D:
		var n := Node3D.new()
		n.transform = Transform3D(Basis(Vector3.UP, _lean(z) + turn), Vector3(_middle(z), level, z) + Basis(Vector3.UP, _lean(z)) * Vector3(off, 0, 0))
		n.set_meta("level", level)
		decor.add_child(n)
		floats.append(n)
		return n
	var all := []
	# the screen looks down the river, towards the camera
	var k := DecorKit.new(31)
	var w := 4.4
	_raft(k, w + 0.3, 1.5)
	for x: float in [-1, 1]:
		k.beam(Vector3(x * (w / 2 - 0.1), 0.2, -0.2), Vector3(x * (w / 2 - 0.1), 3.75, -0.2), 0.08, "#3f4252")
		k.beam(Vector3(x * (w / 2 - 0.1), 0.2, -0.68), Vector3(x * (w / 2 - 0.1), 2.6, -0.24), 0.05, "#3f4252")
		k.box(Vector3(x * (w / 2 - 0.2), 0.55, 0.35), Vector3(0.42, 0.7, 0.36), "#2b2f45")
		for h: float in [0.42, 0.7]: k.tube(Vector3(x * (w / 2 - 0.2), h - 0.02, 0.54), 0.1, 0.1, 0.02, "#7f8da6")
	k.box(Vector3(0, 2.3, -0.12), Vector3(w, 2.7, 0.1), "#2b2430")
	k.box(Vector3(0, 3.92, -0.1), Vector3(2.7, 0.62, 0.12), "#a82f3a")
	_word(k, "CINEMA", Vector3(0, 3.67, 0.0), 0.1, "#ffe2a0")
	for i in 11: k.bulb(Vector3(-w / 2 + i * w / 10, 3.68, 0.0), 0.05)
	for x: float in [-1.5, 0, 1.5]: k.mark(Vector3(x, 3.8, 0.1))
	var stage: Node3D = set_afloat.call(FILM - 4.6, -0.6)
	_put(k, stage, "cinema")
	all.append(stage)
	reel.clear()
	for i in 4:
		k = DecorKit.new(40 + i)
		_picture(k, i)
		var p := _put(k, stage, "cinema")
		p.position = Vector3(0, 2.3, 0.05)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		reel.append(p)
	# the seats
	k = DecorKit.new(32)
	var l := 4.6
	_raft(k, 3.5, l)
	for j in 3: for i in 4:
		if j == 2 and i > 1: continue
		var p := Vector3(-1.2 + i * 0.8, 0.22, -1.35 + j * 1.15)
		_deck_chair(k, p, ["#c8452f", "#2f8a86", "#e0a024"][(i + j) % 3])
		if (i * 3 + j * 5) % 7 != 1: k.inside(p + Vector3(0, -0.02, 0.05), PI, func(): k.person(Vector3.ZERO, 0, "sit", i == 2, "", 0.3))
	k.box(Vector3(0.95, 0.62, 1.35), Vector3(0.95, 0.8, 0.5), "#c8452f")      # popcorn
	for i in 3: k.box(Vector3(0.63 + i * 0.32, 0.62, 1.615), Vector3(0.16, 0.8, 0.02), WHITE)
	k.box(Vector3(0.95, 1.2, 1.3), Vector3(0.7, 0.36, 0.36), "#ffe9b0")
	k.canopy(Vector3(0.95, 2.05, 1.35), 0.75, 0.3, "#c8452f", WHITE)
	k.beam(Vector3(0.95, 1.0, 1.35), Vector3(0.95, 2.02, 1.35), 0.03, WHITE)
	k.person(Vector3(0.95, 0.2, 2.0), PI, "stand")
	var ends := [Vector3(-1.65, 0.2, -2.2), Vector3(1.65, 0.2, -2.2), Vector3(1.65, 0.2, 2.2), Vector3(-1.65, 0.2, 2.2)]
	for i in 4:
		k.beam(ends[i], ends[i] + Vector3.UP * 1.5, 0.035, "#5d3f28")
		if i: k.string(ends[i] + Vector3.UP * 1.48, ends[(i + 1) % 4] + Vector3.UP * 1.48, 8, 0.18)
	var seats: Node3D = set_afloat.call(FILM + 1.7, -0.9)
	_put(k, seats, "cinema")
	all.append(seats)
	# a small boat for two
	k = DecorKit.new(33)
	for s: float in [-1, 1]:
		k.face([Vector3(s * 0.55, 0.38, 0.9), Vector3(s * 0.55, 0.38, -0.7), Vector3(s * 0.38, -0.1, -0.7), Vector3(s * 0.38, -0.1, 0.9)], "#f4efe4", Vector3(s, 0, 0))
		k.face([Vector3(s * 0.55, 0.38, -0.7), Vector3(0, 0.48, -1.5), Vector3(0, -0.1, -1.3), Vector3(s * 0.38, -0.1, -0.7)], "#f4efe4", Vector3(s, 0, -1))
		k.beam(Vector3(s * 0.55, 0.4, 0.9), Vector3(s * 0.55, 0.4, -0.7), 0.05, "#c8452f")
		k.beam(Vector3(s * 0.55, 0.4, -0.7), Vector3(0, 0.5, -1.5), 0.05, "#c8452f")
	k.face([Vector3(-0.55, 0.38, 0.9), Vector3(0.55, 0.38, 0.9), Vector3(0.38, -0.1, 0.9), Vector3(-0.38, -0.1, 0.9)], "#f4efe4", Vector3.BACK)
	k.face([Vector3(-0.5, 0.16, 0.9), Vector3(0.5, 0.16, 0.9), Vector3(0.5, 0.16, -0.7), Vector3(0, 0.16, -1.35), Vector3(-0.5, 0.16, -0.7)], "#c79a63", Vector3.UP)
	k.box(Vector3(0, 0.3, 0.45), Vector3(1.0, 0.08, 0.34), WOOD)
	for x: float in [-0.24, 0.24]: k.person(Vector3(x, 0.02, 0.45), PI, "sit", x > 0, "", 0.28)
	var boat: Node3D = set_afloat.call(FILM + 6.4, 0.4, 0.15)
	_put(k, boat, "cinema")
	all.append(boat)
	return all

func _raft(k: DecorKit, w: float, l: float) -> void:
	k.box(Vector3(0, 0, 0), Vector3(w, 0.4, l), "#6a5a48")
	k.lit(EVENING, func(): k.pane(DecorKit.BOARDS, Vector3(0, 0.21, 0), Vector3(w / 2, 0, 0), Vector3(0, 0, l / 2), "#c08a58", Vector3.UP))
	for x: float in [-1, 1]: for z: float in [-1, 1]: k.ball(Vector3(x * w / 2, 0.02, z * (l / 2 - 0.3)), Vector3(0.12, 0.2, 0.2), "#c8452f")

func _deck_chair(k: DecorKit, p: Vector3, color: String) -> void:      # looks towards -z
	for x: float in [-0.24, 0.24]:
		k.beam(p + Vector3(x, 0, -0.35), p + Vector3(x, 0.78, 0.34), 0.025, WOOD)
		k.beam(p + Vector3(x, 0, 0.3), p + Vector3(x, 0.42, -0.25), 0.025, WOOD)
	k.cloth([p + Vector3(-0.22, 0.4, -0.25), p + Vector3(0.22, 0.4, -0.25), p + Vector3(0.22, 0.26, 0.05), p + Vector3(-0.22, 0.26, 0.05)], color)
	k.cloth([p + Vector3(-0.22, 0.26, 0.05), p + Vector3(0.22, 0.26, 0.05), p + Vector3(0.22, 0.78, 0.34), p + Vector3(-0.22, 0.78, 0.34)], color)

## The film: a drive by the sea, the arena at sunset, the moon over the sea, a heart
func _picture(k: DecorKit, i: int) -> void:
	var w := 2.05
	var h := 1.22
	var flat := func(pts: Array, z: float, color: String): k.face(pts.map(func(q): return Vector3(q.x, q.y, z)), color, Vector3.BACK)
	var plate := func(a: Vector2, b: Vector2, z: float, color: String): flat.call([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)], z, color)
	var disc := func(c: Vector2, r: float, z: float, color: String): flat.call(range(10).map(func(j): return c + Vector2.from_angle(TAU * j / 10) * r), z, color)
	k.glow = 0.25
	match i:
		0:
			plate.call(Vector2(-w, -h), Vector2(w, h), 0.0, "#8fd3e8")
			plate.call(Vector2(-w, -h), Vector2(w, -0.1), 0.004, "#3a8fb4")
			plate.call(Vector2(-w, -h), Vector2(w, -0.7), 0.008, "#e9cf98")
			disc.call(Vector2(-1.2, 0.65), 0.26, 0.008, "#fff3c0")
			for x: float in [-0.5, 0.5]:
				disc.call(Vector2(x, -0.62), 0.24, 0.016, "#2b2430")
				disc.call(Vector2(x, -0.62), 0.11, 0.02, "#dfe4e8")
			flat.call([Vector2(-0.75, -0.5), Vector2(0.3, -0.5), Vector2(0.1, -0.2), Vector2(-0.7, -0.15)], 0.018, "#c8302f")
			flat.call([Vector2(0.3, -0.55), Vector2(0.52, -0.5), Vector2(0.36, 0.2), Vector2(0.22, 0.15)], 0.018, "#c8302f")
			for q: Array in [[-0.45, "#f4f1ea", "#6b4226"], [-0.08, "#2f3a52", "#2a1c16"]]:
				flat.call([Vector2(q[0] - 0.16, -0.18), Vector2(q[0] + 0.18, -0.18), Vector2(q[0] + 0.16, 0.36), Vector2(q[0] - 0.1, 0.36)], 0.022, q[1])
				disc.call(Vector2(q[0] + 0.05, 0.54), 0.17, 0.024, "#e8b48c")
				flat.call([Vector2(q[0] - 0.16, 0.42), Vector2(q[0] + 0.0, 0.5), Vector2(q[0] + 0.2, 0.62), Vector2(q[0] + 0.05, 0.76), Vector2(q[0] - 0.14, 0.68)], 0.026, q[2])
		1:
			plate.call(Vector2(-w, -h), Vector2(w, h), 0.0, "#f2a052")
			plate.call(Vector2(-w, 0.35), Vector2(w, h), 0.004, "#e0705a")
			disc.call(Vector2(0.7, 0.15), 0.42, 0.006, "#ffe08a")
			plate.call(Vector2(-w, -h), Vector2(w, -0.72), 0.02, "#4a2a3a")
			flat.call([Vector2(-1.5, -0.8), Vector2(1.1, -0.8), Vector2(1.1, 0.1), Vector2(0.4, 0.1), Vector2(0.3, 0.55), Vector2(-1.5, 0.55)], 0.012, "#7a3b3a")
			for j in 3: for x in 6: if j < 2 or x < 4: plate.call(Vector2(-1.36 + x * 0.41, -0.7 + j * 0.42), Vector2(-1.14 + x * 0.41, -0.42 + j * 0.42), 0.016, "#f2a052")
		2:
			plate.call(Vector2(-w, -h), Vector2(w, h), 0.0, "#27406e")
			plate.call(Vector2(-w, -h), Vector2(w, -0.35), 0.004, "#1c2f55")
			disc.call(Vector2(0.9, 0.5), 0.34, 0.006, "#fff3c0")
			for j in 5: plate.call(Vector2(0.9 - 0.3 + j * 0.04, -0.5 - j * 0.14), Vector2(0.9 + 0.3 - j * 0.04, -0.45 - j * 0.14), 0.008, "#e8dca0")
			for j in 9: disc.call(Vector2(-1.8 + j * 0.42, 0.35 + 0.7 * absf(sin(j * 2.3))), 0.03, 0.006, "#fff8e0")
			flat.call([Vector2(-1.3, -0.4), Vector2(-1.1, -0.7), Vector2(-0.1, -0.7), Vector2(0.15, -0.35)], 0.012, "#0f1a30")
			flat.call([Vector2(-0.62, -0.4), Vector2(-0.56, -0.4), Vector2(-0.56, 0.75), Vector2(-0.62, 0.75)], 0.012, "#0f1a30")
			flat.call([Vector2(-0.52, -0.28), Vector2(0.1, -0.28), Vector2(-0.52, 0.72)], 0.012, "#e9e2d3")
		3:
			plate.call(Vector2(-w, -h), Vector2(w, h), 0.0, "#f6c9c4")
			for s: float in [-1, 1]: disc.call(Vector2(s * 0.36, 0.28), 0.43, 0.006, "#d8303f")
			flat.call([Vector2(-0.74, 0.08), Vector2(0, -0.82), Vector2(0.74, 0.08), Vector2(0.0, 0.4)], 0.008, "#d8303f")

# ---- in the streets ----
func _carousel() -> Array:
	var node := _stand(RIDE, Decor.SEEN)
	node.scale = Vector3.ONE * 0.9
	var k := DecorKit.new(51)
	k.tube(Vector3.ZERO, 2.12, 2.12, 0.16, "#cfc5b2", 16)
	k.tube(Vector3(0, 0.16, 0), 2.0, 2.0, 0.08, "#a82f3a", 16)
	_put(k, node, "carousel")
	wheel = Node3D.new()
	node.add_child(wheel)
	k = DecorKit.new(52)
	var n := 12
	var ring := func(i: float, r: float, y: float) -> Vector3: return Vector3(cos(TAU * i / n) * r, y, sin(TAU * i / n) * r)
	k.lit(EVENING, func():
		k.tube(Vector3(0, 0.24, 0), 1.92, 1.92, 0.08, "#e8c48f", 12)
		k.tube(Vector3(0, 0.3, 0), 0.62, 0.55, 2.0, WHITE, 8)
		for i in 8:                              # mirrors with gold around them
			var a := TAU * (i + 0.5) / 8
			k.inside(Vector3(cos(a) * 0.56, 1.3, sin(a) * 0.56), PI / 2 - a, func():
				k.box(Vector3(0, 0, 0), Vector3(0.36, 1.2, 0.03), GOLD)
				k.box(Vector3(0, 0, 0.02), Vector3(0.26, 1.06, 0.02), "#9fd4e0" if i % 2 else "#e0708a"))
		for i in 8: k.beam(Vector3(cos(TAU * i / 8) * 1.42, 0.3, sin(TAU * i / 8) * 1.42), Vector3(cos(TAU * i / 8) * 1.42, 2.4, sin(TAU * i / 8) * 1.42), 0.028, GOLD)
		for i in n:                              # its roof
			var c := "#c8302f" if i % 2 else WHITE
			var out: Vector3 = ring.call(i + 0.5, 1, 1.4)
			k.face([ring.call(i, 0.32, 3.42), ring.call(i + 1, 0.32, 3.42), ring.call(i + 1, 2.12, 2.62), ring.call(i, 2.12, 2.62)], c, out)
			k.face([ring.call(i, 2.12, 2.62), ring.call(i + 1, 2.12, 2.62), ring.call(i + 1, 2.0, 2.26), ring.call(i + 0.5, 2.04, 2.12), ring.call(i, 2.0, 2.26)], GOLD if i % 2 else "#2f6fa8", out * Vector3(1, 0, 1))
			k.face([ring.call(i, 1.98, 2.3), ring.call(i + 1, 1.98, 2.3), Vector3(0, 2.4, 0)], "#f3dcae", Vector3.DOWN)
		k.tube(Vector3(0, 3.4, 0), 0.34, 0.26, 0.22, "#2f6fa8", 8)
		k.tube(Vector3(0, 3.62, 0), 0.36, 0.0, 0.42, "#c8302f", 8))
	k.ball(Vector3(0, 4.1, 0), Vector3.ONE * 0.1, GOLD)
	for i in n: k.bulb(ring.call(i, 2.14, 2.64), 0.07)
	for i in 24: k.bulb(ring.call(i / 2.0, 2.05, 2.36), 0.035)
	_put(k, wheel, "carousel", true)
	for i in 6: glows.carousel.append([RIDE.x + cos(TAU * i / 6) * 2.1, 2.6, RIDE.z + sin(TAU * i / 6) * 2.1, 0.62, 0.27, 0.07, 1.6])
	k = DecorKit.new(53)
	_horse(k)
	horses = MultiMesh.new()
	horses.transform_format = MultiMesh.TRANSFORM_3D
	horses.use_colors = true                     # the simpler OpenGL mode reads a missing colour as black
	horses.use_custom_data = true
	horses.mesh = k.mesh()
	horses.instance_count = 8
	for i in 8:
		horses.set_instance_color(i, Color.WHITE)
		horses.set_instance_custom_data(i, Color(["#c8302f", "#2f6fa8", "#3f8a5c", "#e0a024"][i % 4]).srgb_to_linear())
	var m := MultiMeshInstance3D.new()
	m.multimesh = horses
	m.material_override = main.mat
	m.custom_aabb = AABB(Vector3(-2.2, 0, -2.2), Vector3(4.4, 2.6 + Ground.top, 4.4))
	Sunlight.moves(m)
	wheel.add_child(m)
	return [node]

## Gallops along z
func _horse(k: DecorKit) -> void:
	var c := "#f6efe2"
	k.lit(EVENING, func():
		k.ball(Vector3(0, 0.36, 0), Vector3(0.14, 0.15, 0.33), c, true)
		k.beam(Vector3(0, 0.4, 0.2), Vector3(0, 0.74, 0.38), 0.11, c, 0.075, 5)
		k.beam(Vector3(0, 0.78, 0.34), Vector3(0, 0.66, 0.58), 0.085, c, 0.05, 5)
		for x: float in [-0.05, 0.05]: k.beam(Vector3(x, 0.8, 0.34), Vector3(x, 0.92, 0.33), 0.03, c, 0.005)
		for q: Array in [[Vector3(0.08, 0.3, 0.22), Vector3(0.08, 0.16, 0.42), Vector3(0.08, 0.02, 0.36)], [Vector3(-0.08, 0.3, 0.22), Vector3(-0.08, 0.2, 0.44), Vector3(-0.08, 0.06, 0.46)],
				[Vector3(0.08, 0.3, -0.24), Vector3(0.08, 0.12, -0.3), Vector3(0.08, 0.02, -0.48)], [Vector3(-0.08, 0.3, -0.24), Vector3(-0.08, 0.14, -0.36), Vector3(-0.08, 0.08, -0.54)]]:
			k.beam(q[0], q[1], 0.055, c, 0.035)
			k.beam(q[1], q[2], 0.035, c, 0.03)
		for i in 4: k.ball(Vector3(0, 0.8 - i * 0.1, 0.27 - i * 0.05), Vector3(0.035, 0.075, 0.06), GOLD)
		k.beam(Vector3(0, 0.42, -0.3), Vector3(0, 0.24, -0.5), 0.04, GOLD, 0.06, 5)
		k.box(Vector3(0, 0.47, -0.02), Vector3(0.24, 0.1, 0.26), "#c8302f")
		k.box(Vector3(0, 0.4, -0.02), Vector3(0.31, 0.12, 0.2), GOLD))

## Flowers all along the parapets of the bridge, and three arches of them
func _bridge() -> Array:
	var k := DecorKit.new(61)
	for s: float in [-1, 1]:
		for i in 4: k.trough(Vector3(-3.7 + i * 1.9, CAP + 0.1, s * 3.38), Vector3(-2.0 + i * 1.9, CAP + 0.1, s * 3.38), BLOOM, "#b0603e", 0.3)
		for i in 26:                             # and hanging down outside, over the arches
			var x := -4.0 + i * 0.32
			k.bush(Vector3(x, CAP - 0.02 - 0.2 * absf(sin(i * 0.95)), s * 3.62), k.rng.randf_range(0.14, 0.2), BLOOM.slice(i % 3, i % 3 + 2), 3)
	for x: float in [-3.0, 0.0, 3.0]:
		var n := 14
		var p := func(t: float) -> Vector3: return Vector3(x, CAP + 0.1 + 3.4 * pow(sin(PI * t), 0.55), -3.38 * cos(PI * t))
		for i in n:
			k.beam(p.call(float(i) / n), p.call(float(i + 1) / n), 0.05, "#5d7a4a", -1, 4)
			for q in 2: k.bush(p.call((i + 0.25 + q * 0.5) / n) + Vector3(k.rng.randf_range(-0.08, 0.08), 0, 0), k.rng.randf_range(0.17, 0.25), BLOOM, 3)
		for i in 5:
			var q: Vector3 = p.call(0.22 + i * 0.14)
			k.beam(q, q - Vector3.UP * 0.35, 0.012, "#3b3630", -1, 3)
			k.bulb(q - Vector3.UP * 0.44, 0.09, "#ffd98a")
			if i % 2 == 0: k.mark(q - Vector3.UP * 0.44)
	var node := _stand(BRIDGE, BRIDGE_TURN)
	_put(k, node, "bridge")
	return [node]

## Strings of lights from the tip of the obelisk to posts around it, like a tent
func _lights() -> Array:
	var k := DecorKit.new(71)
	var n := 10
	var colors := ["#ffe2a0", "#ffe2a0", "#ff9a5a", "#ffe2a0", "#ffe2a0", "#ff7a8a"]
	var top := Vector3(0, TIP, 0)
	var foot := func(i: int) -> Vector3: return Vector3(cos(TAU * i / n) * 4.15, 0.1, sin(TAU * i / n) * 4.15)
	for i in n:
		var p: Vector3 = foot.call(i)
		k.tube(p, 0.17, 0.11, 0.16, "#cfc5b2", 6)
		k.beam(p, p + Vector3.UP * 2.6, 0.045, "#33413f", 0.035, 5)
		k.ball(p + Vector3.UP * 2.68, Vector3.ONE * 0.08, GOLD)
		k.string(p + Vector3.UP * 2.58, top, 12, 0.35, colors, 0.075)
		k.string(p + Vector3.UP * 2.55, foot.call(i + 1) + Vector3.UP * 2.55, 7, 0.2, colors, 0.065, 0)
		k.bush(p + Vector3.UP * 0.3, 0.2, BLOOM, 4)
		k.wave(0.02, func():                      # a pennant on every post
			var out := Vector3(p.x, 0, p.z).normalized()
			var side := Vector3(-out.z, 0, out.x)
			k.cloth([p + Vector3.UP * 2.45, p + Vector3.UP * 1.45, p + side * 0.2 + Vector3.UP * 1.6, p + side * 0.4 + Vector3.UP * 1.45, p + side * 0.4 + Vector3.UP * 2.45], "#9c1f33" if i % 2 else "#e3a21f"))
	k.mark(top)
	var node := _stand(ISLE, 0.0)
	_put(k, node, "lights")
	return [node]

## A roof of open umbrellas over the street
func _umbrellas() -> Array:
	var k := DecorKit.new(81)
	var colors := ["#e0404f", "#f28a2e", "#ffc83a", "#4fae5a", "#2f9fc4", "#5a6fd0", "#c45ab0", "#ff7fa8"]
	for j in LANE.size():
		var q: Array = LANE[j]
		var a := Vector3(q[0], 3.55, q[1])
		var b := Vector3(q[2], 4.35, q[3])
		var p := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3.UP * 0.9 * t * (1 - t)
		for i in 6: k.beam(p.call(i / 6.0), p.call((i + 1) / 6.0), 0.012, "#3b3630", -1, 3)
		var n := floori((a.distance_to(b) - 1.5) / 1.42)
		for i in n:
			var t := (1.25 + i * 1.42 + (0.5 if j % 2 else 0.0)) / a.distance_to(b)
			if t > 0.93 or p.call(t).x > 12.2: continue      # there the roofs begin
			var c: String = colors[(i * 3 + j) % colors.size()]
			var m: Vector3 = p.call(t) + Vector3.UP * 0.1
			k.wave(0.03, func():
				k.canopy(m, 0.68, 0.3, c, Color(c).lightened(0.18).to_html(false), 8, 0.0)
				k.beam(m - Vector3.UP * 0.62, m + Vector3.UP * 0.1, 0.018, "#5d3f28", -1, 3)
				k.beam(m - Vector3.UP * 0.62, m + Vector3(0.09, -0.66, 0), 0.02, "#5d3f28", -1, 3))
			if (i + j) % 3 == 0:
				k.bulb(m - Vector3.UP * 0.42, 0.07)
				k.mark(m - Vector3.UP * 0.42)
	var node := Node3D.new()                     # its places are those of the city
	decor.add_child(node)
	_put(k, node, "umbrellas")
	return [node]

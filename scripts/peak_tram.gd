class_name PeakTram extends Node3D
## The two cars of the Peak Tram: one goes up while the other comes down, they pass each other half way (extras.peak_tram, made by tools/peak_tram.py).

const SPEED := 4.2
const REST := 6.0          # at each end, in seconds
var ways: Array[PackedVector3Array] = []
var cars: Array[MeshInstance3D] = []
var clock := 0.0
var ride := 1.0            # how long one way takes

func setup(main: Node) -> void:
	for c in cars: c.queue_free()
	cars.clear()
	ways.clear()
	if not Game.data.extras.has("peak_tram") or not Game.has_res("peak_car"): return
	for w: Array in Game.data.extras.peak_tram:
		var pts := PackedVector3Array()
		for p: Array in w: pts.append(Vector3(p[0], p[1], p[2]))
		ways.append(pts)
		var car: MeshInstance3D = main.mesh("peak_car", self)
		Sunlight.moves(car)
		cars.append(car)
	ride = ways[0][0].distance_to(ways[0][-1]) / SPEED
	update(0, true)

func update(dt: float, here: bool) -> void:
	visible = here and not cars.is_empty()
	if not visible: return
	clock = fmod(clock + dt, 2 * (ride + REST))
	var t := clampf((clock if clock < ride + REST else clock - ride - REST) / ride, 0, 1)
	t = t * t * (3 - 2 * t) * 0.35 + t * 0.65      # it sets off and stops gently
	if clock >= ride + REST: t = 1 - t
	for i in 2:
		var pts := ways[i]
		var d := (t if i == 0 else 1 - t) * (pts.size() - 1.001)
		var k := int(d)
		var up := (pts[mini(k + 2, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
		cars[i].transform = Transform3D(Basis.looking_at(-up, Vector3.UP), pts[k].lerp(pts[k + 1], d - k))

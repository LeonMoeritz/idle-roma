class_name Rising extends RefCounted
## What a city project adds to the town does not simply stand there: the camera flies there first, then smoke puffs up at every spot and
## the new things grow out of the ground, the nearest first.

const WAIT := 0.8              # seconds: so long the camera is under way
const TAKES := 0.75
const WAVE := 0.022            # seconds later for each metre further away
const LATEST := 1.3
const SMOKE := ["#ffffff", "#efeae0", "#d9d4cb"]
const SPOTS := 16              # so many of them get smoke, those in the picture
const NEAR := 46.0

var parts: Array[Array] = []   # node, seconds until it begins
var puffs: Array[Array] = []   # spot, seconds until then
var fx: Fx

func start(nodes: Array, spots: Array, at: Vector3) -> void:
	for q: Node in nodes:
		var n := q as MeshInstance3D
		if n == null or n.mesh == null: continue
		var box := n.mesh.get_aabb()
		var far := Vector2(box.get_center().x - at.x, box.get_center().z - at.z).length() if box.size.x < 60 else 0.0
		n.scale = Vector3(1, 0.001, 1)
		parts.append([n, WAIT + 0.15 + minf(far * WAVE, LATEST)])
	var close := spots.filter(func(q): return Vector2(q.x - at.x, q.z - at.z).length() < NEAR)
	close.sort_custom(func(a, b): return a.distance_squared_to(at) < b.distance_squared_to(at))
	for q: Vector3 in close.slice(0, SPOTS): puffs.append([q, WAIT + minf(Vector2(q.x - at.x, q.z - at.z).length() * WAVE, LATEST)])

func busy() -> bool: return not parts.is_empty()

func update(dt: float) -> void:
	for p in parts:
		p[1] -= dt
		var u: float = clampf(-p[1] / TAKES, 0, 1)
		p[0].scale.y = maxf(0.001, up(u))
	for p in puffs:
		p[1] -= dt
		if p[1] > 0: continue
		fx.burst(p[0] + Vector3(0, 0.25, 0), 14, SMOKE, {"w": 1.6, "speed": 2.2, "life": 0.9, "size": 0.42, "g": -0.3, "drag": 1.5, "puff": true, "up": 0.5})
		fx.burst(p[0] + Vector3(0, 0.8, 0), 5, ["#ffc629", "#fff3bd"], {"w": 1.0, "speed": 3.0, "life": 1.0, "size": 0.13, "g": 4.0})
	puffs = puffs.filter(func(p): return p[1] > 0)
	parts = parts.filter(func(p): return p[1] > -TAKES)

## Quickly up, a little too high, and back.
static func up(u: float) -> float:
	var v := u - 1
	return 1 + 2.6 * v * v * v + 1.6 * v * v

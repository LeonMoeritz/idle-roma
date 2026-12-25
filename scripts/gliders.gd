class_name Gliders extends Node3D
## Paragliders over the ridge behind Hong Kong: each flies its circle, leans into it and rises and sinks a little (extras.gliders = x, y, z, radius; tools/ridge_walk.py). They land at dusk.

const SPEED := 3.4
var wings: Array[MeshInstance3D] = []
var rounds: Array = []
var clock := 0.0

func setup(main: Node) -> void:
	for w in wings: w.queue_free()
	wings.clear()
	rounds = Game.data.extras.get("gliders", [])
	for i in rounds.size():
		if not Game.has_res("glider%d" % i): break
		var w: MeshInstance3D = main.mesh("glider%d" % i, self)
		Sunlight.moves(w)
		wings.append(w)

func update(dt: float, here: bool) -> void:
	visible = here and not wings.is_empty()
	if not visible: return
	clock += dt
	for i in wings.size():
		var c: Array = rounds[i]
		var r: float = c[3] * (1 + 0.22 * sin(clock * 0.11 + i * 2.0))
		var a: float = clock * SPEED / float(c[3]) * (1 if i % 2 == 0 else -1) + i * 2.1
		var way := Vector3(-sin(a), 0, cos(a)) * (1 if i % 2 == 0 else -1)
		var turn := Basis.looking_at(-way, Vector3.UP) * Basis(Vector3.BACK, 0.32 * (1 if i % 2 == 0 else -1))
		wings[i].transform = Transform3D(turn, Vector3(c[0] + cos(a) * r, c[1] + sin(clock * 0.23 + i) * 1.6, c[2] + sin(a) * r))

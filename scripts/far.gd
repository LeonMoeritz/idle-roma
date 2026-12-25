class_name Far
## People, cars and trees are most of the triangles on the screen, and thrown shadows count them once more. From far away nobody can tell their fine shape:
## then they are drawn with coarser ones (tools/far_models.gd makes them): "_far" with half of the triangles, "_dot" with a seventh.
## Trees keep their outline and only have a "_dot"; at the finest quality they always stay as they are.

const FROM := [72.0, 138.0]       # how far away the camera is when the next coarser one takes over
const SLACK := 4.0                # it goes back a little later, so that it does not flip to and fro

static var kinds := []            # [MultiMesh, its three meshes, is it a tree?]
static var level := 0
static var fine := false

## path = of the finest mesh. Those without coarser ones stay as they are.
static func add(mm: MultiMesh, path: String, tree := false) -> void:
	var all: Array[Mesh] = [mm.mesh]
	for k: String in ["_far", "_dot"]:
		var p := path.replace(".res", k + ".res")
		all.append(load(p) if ResourceLoader.exists(p) else all.back())
	kinds.append([mm, all, tree])
	mm.mesh = all[0 if tree and fine else level]

static func update(dist: float) -> void:
	var want := level
	while want < 2 and dist > FROM[want] + SLACK: want += 1
	while want > 0 and dist < FROM[want - 1] - SLACK: want -= 1
	if want == level and fine == (Quality.step == 0): return
	level = want
	fine = Quality.step == 0
	for k: Array in kinds: k[0].mesh = k[1][0 if k[2] and fine else level]

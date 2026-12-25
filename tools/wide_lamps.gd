# The light of the street lamps for the whole town: models/<city>/lamps.res is that of the middle (tools/export.js), here the streets around it join on.
# `lamps.wide` in the data says where the wide one lies: x0, z0, and by how many points the middle is moved in it. scripts/night.gd takes it if it is there.
# cp tools/wide_lamps.gd models/_f.gd && godot --headless --path . --script res://models/_f.gd -- <city> ... ; rm models/_f.gd
extends SceneTree

const ROOM := 9.0      # past the last lamp, in metres
const DOORS := {      # what falls out of the houses at the edge onto the pavement: colours, how bright
	"hongkong": [["#ff5a7a", "#ffb54a", "#35dcff", "#ffd49a", "#ff7ad0", "#ffc070"], 0.85],
	"kyoto": [["#ffa858", "#ffbc70", "#ff9c50"], 0.8],
	"": [["#ffc27a", "#ffb060", "#ffd39a"], 0.95]}

func _init() -> void:
	for city in OS.get_cmdline_user_args(): _widen(city)
	quit()

func _widen(city: String) -> void:
	var file := "res://data/%s.json" % city
	var text := FileAccess.get_file_as_string(file)
	var data: Dictionary = JSON.parse_string(text)
	var L: Dictionary = data.lamps
	var step: float = L.S
	var core := Rect2(L.x0, L.z0, L.w * step, L.h * step)
	var all := core
	for h in data.halos: all = all.merge(Rect2(h[0], h[2], 0, 0).grow(ROOM))
	var move := Vector2i(((core.position - all.position) / step).ceil())
	var size := move + Vector2i(int(L.w), int(L.h)) + Vector2i(((all.end - core.end) / step).ceil())
	size = Vector2i(ceili(size.x / 4.0), ceili(size.y / 4.0)) * 4
	var from := core.position - Vector2(move) * step
	var middle := Rect2i(move, Vector2i(int(L.w), int(L.h)))
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBF)
	var old: Image = load("res://models/%s/lamps.res" % city).duplicate()
	old.convert(Image.FORMAT_RGBF)
	img.blit_rect(old, Rect2i(Vector2i.ZERO, old.get_size()), move)
	var lights: Array = data.halos.map(func(h: Array) -> Array:      # as `pour` in tools/export.js
		var wide: float = h[6] / 3.4
		return [Vector2(h[0], h[2]), 3.6 + 3.1 * wide, Color(h[3], h[4], h[5]) * 0.95 * minf(1.25, wide), true])
	lights.append_array(_doors(data, city))
	for q: Array in lights:
		var at: Vector2 = q[0]
		var r: float = q[1]
		var inside: bool = core.has_point(at) and q[3]      # the middle has it already
		if inside and core.grow(-r).has_point(at): continue
		var a := Vector2i(((at - Vector2(r, r) - from) / step).floor()).max(Vector2i.ONE)
		var b := Vector2i(((at + Vector2(r, r) - from) / step).ceil()).min(size - Vector2i(2, 2))
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				if inside and middle.has_point(Vector2i(x, y)): continue
				var e := 1 - (from + (Vector2(x, y) + Vector2(0.5, 0.5)) * step).distance_squared_to(at) / (r * r)
				if e <= 0: continue
				var c := img.get_pixel(x, y)
				img.set_pixel(x, y, c + q[2] * (e * e))
	for y in size.y:      # in steps nobody sees: a third of the download
		for x in size.x:
			if middle.has_point(Vector2i(x, y)): continue
			var c := img.get_pixel(x, y)
			if c.r + c.g + c.b > 0: img.set_pixel(x, y, Color(_step(c.r), _step(c.g), _step(c.b)))
	img.convert(Image.FORMAT_RGBE9995)
	ResourceSaver.save(img, "res://models/%s/lamps_wide.res" % city, ResourceSaver.FLAG_COMPRESS)
	var note := '"wide":[%s,%s,%d,%d]' % [String.num(from.x, 3), String.num(from.y, 3), move.x, move.y]
	var had := RegEx.create_from_string('("lamps":\\{[^{}]*?)(,"wide":\\[[^\\]]*\\])?\\}')
	var hit := had.search(text)
	text = text.substr(0, hit.get_start()) + hit.get_string(1) + "," + note + "}" + text.substr(hit.get_end())
	var out := FileAccess.open(file, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	print(city, " ", note, " ", size)

func _step(v: float) -> float: return pow(roundf(sqrt(v) * 28) / 28, 2)

## Shop windows and doors: the houses out there face +z, turned by the third number (scripts/main.gd builds them from the same list).
func _doors(data: Dictionary, city: String) -> Array:
	var out := []
	var look: Array = DOORS.get(city, DOORS[""])
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for name in data.around.houses:
		var q: Array = data.around.houses[name]
		for i in range(0, q.size(), 7):
			var front := Vector2(sin(q[i + 2]), cos(q[i + 2]))
			var bright := dice.randf_range(0.25, 1.0)
			var hue := Color(look[0][dice.randi() % look[0].size()]).srgb_to_linear()
			for side in [-1, 1]: out.append([Vector2(q[i], q[i + 1]) + front * (q[i + 4] / 2 + 1.0) + front.orthogonal() * side * q[i + 3] * 0.26, 4.6, hue * look[1] * bright, false])
	return out

# Turns the exported raw files into Godot meshes and light maps.
# tools/ is hidden from Godot, so copy this file to models/_b.gd first, then:
# godot --headless --path . --script res://models/_b.gd [city ...]
extends SceneTree

func _init() -> void:
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var only := OS.get_cmdline_user_args()
	var raw := ProjectSettings.globalize_path("res://tools/raw/")
	# what the world menu and the money of the other cities need, without loading whole cities
	var summary := {}
	for city: String in world.cities:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
		var c: Dictionary = d.city.duplicate()
		c.erase("goals")
		c.order = d.sites.keys()
		c.sites = {}
		for id in d.sites:
			c.sites[id] = {}
			for k in ["name", "the", "income", "time", "unlock", "hours"]:
				if d.sites[id].has(k): c.sites[id][k] = d.sites[id][k]
		summary[city] = c
	FileAccess.open("res://data/cities.json", FileAccess.WRITE).store_string(JSON.stringify(summary))
	if only.has("summary"):
		quit()
		return
	if only.is_empty() or only.has("shared"):
		for f in DirAccess.get_files_at(raw):
			if f.ends_with(".bin"): _model(raw + f, "res://models/" + f.get_basename() + ".res")
	for city: String in world.cities:
		if not only.is_empty() and not only.has(city): continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
		var from := raw + city + "/"
		var to := "res://models/%s/" % city
		around = Image.load_from_file(ProjectSettings.globalize_path("res://textures/%s_around.png" % city))   # made by tools/outskirts.py
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to))
		for f in DirAccess.get_files_at(from):
			if f.ends_with(".bin"): _model(from + f, to + f.get_basename() + ".res", around if f.begins_with("static") else null)
		_lamps(from + "lamps.f32", to + "lamps.res", int(data.lamps.w), int(data.lamps.h))
		_lamps(from + "lamps_cafes.f32", to + "lamps_cafes.res", int(data.cafes.patch[2]), int(data.cafes.patch[3]))
		for id in data.sites:
			for s in range(1, data.sites[id].stages.size()):
				var p: Array = data.sites[id].stages[s].patch
				_lamps(from + "lamps_%s_%d.f32" % [id, s], to + "lamps_%s_%d.res" % [id, s], int(p[2]), int(p[3]))
		for q in data.get("transit", []):
			for s in q.looks.size():
				var p: Array = q.looks[s].patch
				_lamps(from + "lamps_%s_%d.f32" % [q.id, s], to + "lamps_%s_%d.res" % [q.id, s], int(p[2]), int(p[3]))
		print(city, " built")
	print("models built")
	quit()

var around: Image
## Well past the border of the centre, where only the blurred city is seen?
func _beyond(x: float, z: float, a := 0.92) -> bool:
	var i := int((x + 400) / 800 * around.get_width()); var j := int((z + 400) / 800 * around.get_height())
	return i < 0 or j < 0 or i >= around.get_width() or j >= around.get_height() or around.get_pixel(i, j).a > a

func _model(from: String, to: String, cut: Image = null) -> void:
	var v := FileAccess.get_file_as_bytes(from).to_float32_array()
	if cut:   # farms and fields: nothing of them reaches into the centre, so half a hut at the border goes too
		var inside := false
		for i in range(1, v.size(), 9):
			if not _beyond(v[i], v[i + 2], 0.31): inside = true; break
		if not inside:
			ResourceSaver.save(ArrayMesh.new(), to, ResourceSaver.FLAG_COMPRESS)
			return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in int(v[0]) / 3:
		var o := 1 + t * 27
		if cut:
			var far := 0.52 if minf(v[o + 1], minf(v[o + 10], v[o + 19])) > 0.5 else 0.92   # what stands up has to go right behind the border
			if _beyond(v[o], v[o + 2], far) and _beyond(v[o + 9], v[o + 11], far) and _beyond(v[o + 18], v[o + 20], far): continue
		var a := Vector3(v[o], v[o + 1], v[o + 2])
		var n := (Vector3(v[o + 9], v[o + 10], v[o + 11]) - a).cross(Vector3(v[o + 18], v[o + 19], v[o + 20]) - a).normalized()
		for k in [0, 2, 1]:   # Godot's front faces run clockwise
			var q: int = o + k * 9
			st.set_normal(n)
			st.set_color(Color(v[q + 3], v[q + 4], v[q + 5]))
			st.set_uv(Vector2(v[q + 6], v[q + 7]))
			st.set_uv2(Vector2(v[q + 8], 0))
			st.add_vertex(Vector3(v[q], v[q + 1], v[q + 2]))
	st.index()
	var done := st.commit()
	if done.get_surface_count() == 0: done = ArrayMesh.new()   # all of it lay past the border
	ResourceSaver.save(done, to, ResourceSaver.FLAG_COMPRESS)

func _lamps(from: String, to: String, w: int, h: int) -> void:
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBF, FileAccess.get_file_as_bytes(from))
	img.convert(Image.FORMAT_RGBH)
	ResourceSaver.save(img, to, ResourceSaver.FLAG_COMPRESS)

class_name Ground extends RefCounted
## The hills of a town. Streets, people and cars all live on a flat map; the graphics card lifts what it draws (shaders/ground.gdshaderinc).
## Here is how high that is, for whatever has to know: the camera, a finger on the city, a label over somebody.

static var top := 0.0                # the highest spot
static var box := Rect2()
static var net := 1.0                # metres from knot to knot
static var wide := 0
static var high := PackedFloat32Array()

static func open(city: String) -> void:
	top = 0.0
	high = PackedFloat32Array()
	RenderingServer.global_shader_parameter_set("g_ground_box", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("g_floor_box", Vector4.ZERO)
	_floor("res://data/%s_floor.bin" % city)
	var at := "res://data/%s_hills.bin" % city
	if not FileAccess.file_exists(at): return
	var raw := FileAccess.get_file_as_bytes(at)
	var head := raw.slice(0, 20).to_float32_array()
	wide = int(head[0])
	net = head[4]
	var tall := int(head[1])
	var img := Image.create_from_data(wide, tall, false, Image.FORMAT_RGBAH, raw.slice(20))
	box = Rect2(head[2], head[3], (wide - 1) * net, (tall - 1) * net)
	high.resize(wide * tall)
	for i in high.size():
		high[i] = img.get_pixel(i % wide, i / wide).r
		top = maxf(top, high[i])
	RenderingServer.global_shader_parameter_set("g_ground", ImageTexture.create_from_image(img))
	lift(true)

## The picture of what lies on the ground (tools/floor.py)
static func _floor(path: String) -> void:
	if not FileAccess.file_exists(path): return
	var raw := FileAccess.get_file_as_bytes(path)
	var head := raw.slice(0, 16).to_float32_array()
	var img := Image.new()
	if img.load_webp_from_buffer(raw.slice(16)) != OK: return
	img.convert(Image.FORMAT_RG8)
	img.generate_mipmaps()
	RenderingServer.global_shader_parameter_set("g_floor", ImageTexture.create_from_image(img))
	RenderingServer.global_shader_parameter_set("g_floor_box", Vector4(head[0], head[1], 1.0 / head[2], 1.0 / head[3]))

## Off for the globe
static func lift(on: bool) -> void:
	RenderingServer.global_shader_parameter_set("g_ground_box", Vector4(box.position.x - net / 2, box.position.y - net / 2, 1.0 / (box.size.x + net), 1.0 / (box.size.y + net)) if on and not high.is_empty() else Vector4.ZERO)

static func at(x: float, z: float) -> float:
	if high.is_empty(): return 0.0
	var u := clampf((x - box.position.x) / net, 0, wide - 1.001)
	var v := clampf((z - box.position.y) / net, 0, high.size() / wide - 1.001)
	var i := int(v) * wide + int(u)
	return lerpf(lerpf(high[i], high[i + 1], u - int(u)), lerpf(high[i + wide], high[i + wide + 1], u - int(u)), v - int(v))

## The same spot, on the hills
static func on(p: Vector3) -> Vector3: return Vector3(p.x, p.y + at(p.x, p.z) + Relief.rise(p.x, p.z), p.z)

## Godot leaves out what is not in the picture, and knows nothing of the hills: how far up something may be.
static func room(b: AABB) -> AABB:
	if high.is_empty(): return b
	var most := 0.0
	for i in ceili(b.size.x / net) + 1: for k in ceili(b.size.z / net) + 1: most = maxf(most, at(b.position.x + i * net, b.position.z + k * net))
	return AABB(b.position, b.size + Vector3.UP * most)

static func tell(n: GeometryInstance3D) -> void:
	if top > 0 and n.custom_aabb.size == Vector3.ZERO: n.custom_aabb = room(n.get_aabb())

## Where a line of sight meets the ground
## (base = how high the mountain of scripts/relief.gd is there)
static func hit(from: Vector3, dir: Vector3, base := 0.0) -> Vector3:
	var y := 1.0 + base
	var p := from + dir * ((y - from.y) / dir.y)
	if top > 0:
		for i in 6:
			y = 1.0 + at(p.x, p.z)
			p = p.lerp(from + dir * ((y - from.y) / dir.y), 0.8)
	return p

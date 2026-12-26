class_name MapInput extends Node
## Touch, mouse and keys on the city and on the globe.
## Everything is measured on the city itself, not in screen pixels, so it feels the same on every screen:
## the spot under a finger stays under that finger.

var main: Main
var camera: CameraRig
var touches := {}      # finger -> where it is
var moved := 0.0       # how far the finger or the mouse has gone since it came down
var pinch := {}        # distance, angle and middle of two fingers at the last step
var twist := 0.0       # turning starts only after a clear twist, so zooming never turns the map by accident
var began := {}        # where two fingers came down, until it is clear what they are at
var leaning := false   # both slide up or down side by side: that tilts the camera
var last_touch := -9999
var down_at := Vector2.ZERO   # where the finger came down

## How far a finger may wobble and still count as a tap.
func _slop() -> float: return maxf(8.0, minf(camera.size().x, camera.size().y) * 0.025)

func _unhandled_input(e: InputEvent) -> void:
	if main.globe.on:
		_globe_input(e)
		return
	if e is InputEventScreenTouch:
		last_touch = Time.get_ticks_msec()
		if e.pressed:
			if touches.is_empty():
				moved = 0
				down_at = e.position
			touches[e.index] = e.position
		else:
			if touches.size() == 1 and moved < _slop() and not e.canceled: _tap(e.position)
			touches.erase(e.index)
		pinch = {}
		twist = 0
		leaning = false
		began = touches.duplicate() if touches.size() == 2 else {}
	elif e is InputEventScreenDrag:
		last_touch = Time.get_ticks_msec()
		if not touches.has(e.index): return
		var before: Vector2 = touches[e.index]
		touches[e.index] = e.position
		if touches.size() == 1:
			var was := moved
			moved += before.distance_to(e.position)
			if moved > _slop(): camera.pan_from(down_at if was <= _slop() else before, e.position)   # catch up with the wobble allowed for a tap
			return
		moved = 99
		var f: Array = touches.values()
		var a: Vector2 = f[0]
		var b: Vector2 = f[1]
		var now := {"d": a.distance_to(b), "an": (b - a).angle(), "c": (a + b) / 2}
		if touches.size() == 2 and not began.is_empty():
			var ids: Array = touches.keys()
			var u: Vector2 = a - began[ids[0]]
			var v: Vector2 = b - began[ids[1]]
			if maxf(u.length(), v.length()) < _slop() * 1.6: return      # too little to tell what is meant
			var side: Vector2 = began[ids[1]] - began[ids[0]]
			leaning = u.y * v.y > 0 and minf(absf(u.y), absf(v.y)) > _slop() * 0.4 and absf(u.x) + absf(v.x) < 0.7 * absf(u.y + v.y) and absf(side.x) > absf(side.y)
			began = {}
			pinch = {}
		if leaning:
			if not pinch.is_empty():
				camera.lean((now.c.y - pinch.c.y) / camera.size().y * 2.2)
				camera.snap()
		elif not pinch.is_empty():
			camera.aim.dist *= pinch.d / maxf(1.0, now.d)
			var q := angle_difference(pinch.an, now.an)
			twist += q
			if absf(twist) > 0.25: camera.aim.az += q
			camera.limit()
			camera.snap()
			camera.pan_from(pinch.c, now.c)
		pinch = now
	elif e is InputEventMouse and (e.device == InputEvent.DEVICE_ID_EMULATION or Time.get_ticks_msec() - last_touch < 1000): return   # a browser also sends a mouse copy of every touch
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: moved = 0
			elif moved < 7: _tap(e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: camera.aim.dist *= 0.87
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: camera.aim.dist *= 1.15
		camera.limit()
	elif e is InputEventMouseMotion:
		if e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			camera.aim.az -= e.relative.x * 0.008
			camera.lean(e.relative.y * 0.005)
		elif e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			moved += e.relative.length()
			if moved >= 7: camera.pan_from(e.position - e.relative, e.position)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE: main.ui.close()
		if e.keycode == KEY_Q: camera.aim.az += PI / 4
		if e.keycode == KEY_E: camera.aim.az -= PI / 4
		if e.keycode == KEY_R: camera.lean(0.15)
		if e.keycode == KEY_F: camera.lean(-0.15)
		if e.keycode >= KEY_1 and e.keycode <= KEY_7: main.ui.dock_key(e.keycode - KEY_1)

## W, A, S, D or the arrows move the map as long as they are held, over the globe they turn it.
func _process(dt: float) -> void:
	if not is_processing_unhandled_input() or main.ui.title or main.flying or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META): return
	var held := func(a: Key, b: Key) -> float: return float(Input.is_key_pressed(a) or Input.is_key_pressed(b))
	var way := Vector2(held.call(KEY_D, KEY_RIGHT) - held.call(KEY_A, KEY_LEFT), held.call(KEY_W, KEY_UP) - held.call(KEY_S, KEY_DOWN))
	if way == Vector2.ZERO: return
	way = way.normalized() * minf(dt, 0.1)
	if main.globe.on:
		main.globe.drag(Vector2(-way.x, way.y) * 500)
		return
	var az: float = camera.aim.az
	way *= camera.aim.dist * 0.9
	camera.aim.x += cos(az) * way.x - sin(az) * way.y
	camera.aim.z += -sin(az) * way.x - cos(az) * way.y
	camera.limit()

## Drag turns the globe, two fingers or the wheel bring it closer, a tap picks a city.
func _globe_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		last_touch = Time.get_ticks_msec()
		if e.pressed:
			if touches.is_empty(): moved = 0
			touches[e.index] = e.position
		else:
			if touches.size() == 1 and touches.has(e.index) and moved < _slop() and not e.canceled: main.ui.world.tap(e.position)
			touches.erase(e.index)
	elif e is InputEventScreenDrag:
		last_touch = Time.get_ticks_msec()
		if not touches.has(e.index): return
		var f: Array = touches.values()
		var was: float = f[0].distance_to(f[1]) if f.size() > 1 else 0.0
		touches[e.index] = e.position
		f = touches.values()
		moved += e.relative.length()
		if f.size() > 1:
			moved = 99
			main.globe.closer(f[0].distance_to(f[1]) / maxf(1.0, was))
		elif moved > _slop(): main.globe.drag(e.relative)
	elif e is InputEventMouse and (e.device == InputEvent.DEVICE_ID_EMULATION or Time.get_ticks_msec() - last_touch < 1000): return
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: moved = 0
			elif moved < 7: main.ui.world.tap(e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: main.globe.closer(1.12)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: main.globe.closer(1 / 1.12)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		moved += e.relative.length()
		if moved >= 7: main.globe.drag(e.relative)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: main.ui.world.close()

func _tap(p: Vector2) -> void:
	var from := camera.eye.project_ray_origin(p)
	var dir := camera.eye.project_ray_normal(p)
	var guest := main.people.vip
	if guest and guest.state != "gone" and camera.eye.unproject_position(Ground.on(guest.pos) + Vector3(0, 0.9, 0)).distance_to(p) < 46 * get_window().content_scale_factor:
		main.greet_vip()
		return
	var gate := main.transit.place_at(from, dir)
	if gate != "":
		main.ui.open_transit(gate)
		return
	if main.services.place_at(from, dir):
		main.ui.open_service()
		return
	var best := ""
	var near := INF
	for id in Game.sites:
		var v: Main.Site = main.sites[id]
		var inv := v.node.global_transform.translated(Vector3.UP * Ground.at(v.s.x, v.s.z)).affine_inverse()
		var hit = AABB(Vector3(-v.s.w / 2, 0, -v.s.d / 2), Vector3(v.s.w, 6, v.s.d)).intersects_ray(inv * from, inv.basis * dir)
		if hit == null and v.s.has("mount"):              # the slope on the mountain belongs to it as well
			for i in 6:
				hit = AABB(Vector3(-15, 1.0 + i * 6, -20.0 - i * 13), Vector3(30, 5, 13)).intersects_ray(inv * from, inv.basis * dir)
				if hit != null: break
		if hit == null and v.s.has("span"):               # so does the bridge between the peaks
			var h: Dictionary = v.s.span
			hit = AABB(Vector3(-h.a - 5, h.y - 4, h.z - 4), Vector3(2 * h.a + 10, 9, 8)).intersects_ray(inv * from, inv.basis * dir)
		if hit != null and (hit as Vector3).distance_to(inv * from) < near:
			near = (hit as Vector3).distance_to(inv * from)
			best = id
	if Hotel.exists() and main.hotel_at(from, dir) < near:
		main.ui.open_hotel()
		return
	var house := main.halls.place_at(from, dir)
	if house[1] < near:
		if house[0] == "hall": main.ui.open_hall()
		else: main.ui.open_lab()
		return
	if best == "": main.ui.close()
	else: main.ui.tap_site(best)

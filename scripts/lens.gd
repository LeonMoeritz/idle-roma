class_name Lens extends CanvasLayer
## The city as if seen through a lens: sharp in the middle, softer in front and behind, like a photo of a model railway ("tiny");
## with "film" lights shine beyond their edges as well and the picture bulges a little. Menus and speech bubbles lie above it and stay sharp.
## "tiny" only draws the two strips that are soft, less than half of the screen; "film" needs all of it.

const FOCUS := Vector4(0.52, 0.17, 0.36, 1.65)
var main: Node
var strips: Array[ColorRect] = []
var stuff := ShaderMaterial.new()
var set_for := []        # effect, size of the menus, height of the window

## Off unless the player wants it: it costs a phone battery, and not everybody likes a soft edge
static func kind() -> String: return Game.w.get("lens", "off")

func _init() -> void:
	layer = -1
	stuff.shader = preload("res://shaders/lens.gdshader")
	for i in 2:
		var r := ColorRect.new()
		r.material = stuff
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		strips.append(r)

func _process(_dt: float) -> void:
	var k := kind()
	visible = k != "off" and Quality.step != Quality.LOW and not main.quality.covered      # the globe is no model town
	if not visible: return
	var s := get_viewport().get_visible_rect().size
	var tall := get_window().size.y
	if set_for == [k, s, tall]: return
	set_for = [k, s, tall]
	var film := k == "film"
	stuff.set_shader_parameter("focus", Vector4(FOCUS.x, FOCUS.y, FOCUS.z, maxf(0.8, FOCUS.w + log(tall / 1080.0) / log(2.0))))      # the same on every screen, however fine it is
	stuff.set_shader_parameter("shine", 0.9 if film else 0.0)
	stuff.set_shader_parameter("bend", 0.02 if film else 0.0)      # signs and bubbles lie above and do not bulge with it: only a little
	var high := (FOCUS.x - FOCUS.y) * s.y
	var low := (FOCUS.x + FOCUS.y) * s.y
	var where := [Rect2(0, 0, s.x, s.y if film else high), Rect2(0, low, s.x, 0.0 if film else s.y - low)]
	for i in 2:
		strips[i].visible = where[i].size.y > 0
		strips[i].position = where[i].position
		strips[i].size = where[i].size

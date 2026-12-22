class_name Title extends Control
## The title screen: the living city, the name of the game and one button. Shown once when the game is opened, and after starting over.

signal play

var ui: GameUI
var box: VBoxContainer
var top: VBoxContainer
var gone := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ui.root.theme
	draw.connect(_shade)
	Game.lang_changed.connect(_build)
	resized.connect(_layout)
	_build()
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4).set_delay(0.5)     # after the loading screen

## Darker at the top and the bottom, so the words can be read over any city.
func _shade() -> void:
	var dark := Color(GameUI.INK, 0.72)
	var none := Color(GameUI.INK, 0.0)
	for q in [[0.0, size.y * 0.45, dark, none], [size.y * 0.5, size.y, none, dark]]:
		draw_polygon(PackedVector2Array([Vector2(0, q[0]), Vector2(size.x, q[0]), Vector2(size.x, q[1]), Vector2(0, q[1])]), PackedColorArray([q[2], q[2], q[3], q[3]]))

func _middle(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _build() -> void:
	for n in [top, box]: if n: n.queue_free()
	var logo := _middle(ui.label("Idle World", 72 if size.x > 420 else 60, Color.WHITE, ui.head))
	logo.add_theme_color_override("font_outline_color", GameUI.RED2)
	logo.add_theme_constant_override("outline_size", 18)
	var under := _middle(ui._wrap(Game.t("Restore the famous sights of the world"), 18, Color("#fff3d6")))
	under.add_theme_color_override("font_outline_color", Color(GameUI.INK, 0.6))
	under.add_theme_constant_override("outline_size", 6)
	top = ui.column(2, [logo, under])
	top.alignment = BoxContainer.ALIGNMENT_BEGIN      # the wrapped line is far too tall until it knows its width
	add_child(top)
	var back: bool = Game.w.seen
	var start := ui.press(_middle(ui.label(Game.t("Continue" if back else "Play"), 28, GameUI.BROWN, ui.head)), 66, GameUI.GOLD, GameUI.GOLD2, _start, 20)
	var kids: Array = [start]
	if back:
		var all := Game.stars()
		var line := ui.row(6, [ui.label(Game.city_name(), 17, Color.WHITE, ui.head), ui.icon("star", 20), ui.label(str(all), 17, Color.WHITE, ui.head), ui.icon("cash", 22), ui.label(Game.fmt(Game.coins), 17, Color.WHITE, ui.head)])
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		kids.push_front(line)
	kids.append(ui._segments([["en", "English"], ["de", "Deutsch"]], Game.lang, func(v):
		ui.sound("tap")
		Game.set_lang(v)))
	box = ui.column(12, kids)
	add_child(box)
	start.grab_focus()       # so Enter and the space bar work as well
	_layout()

func _layout() -> void:
	if not box: return
	var a := ui._inset()
	var low := maxf(0, size.y - a.end.y)
	var w := minf(size.x - 48, 320)
	top.size = Vector2(size.x - 40, 0)
	top.position = Vector2(20, maxf(a.position.y + 12, size.y * 0.12))
	box.size = Vector2(w, 0)
	box.position = Vector2((size.x - w) / 2, size.y - low - maxf(16, size.y * 0.07) - box.get_combined_minimum_size().y)

func _start() -> void:
	if gone: return
	gone = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.emit()
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.35)
	t.tween_callback(queue_free)

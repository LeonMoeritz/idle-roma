class_name Coach extends Control
## A card with words of advice over the city and the panels: what the tutorial (tutorial.gd) and the tips (tips.gd) share.

var ui: GameUI
var main: Main
var card: PanelContainer

## A new card with this in it, in place of the old one. It fades in.
func show_card(kids: Array) -> void:
	if card: card.queue_free()
	card = UiKit.panel(UiKit.PAPER, 20, 14, 10, [UiKit.column(6, kids)])
	var box: StyleBoxFlat = card.get_theme_stylebox("panel")
	box.border_color = Color.WHITE
	box.set_border_width_all(4)
	box.shadow_color = Color("#43202f3d")
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 5)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.modulate.a = 0
	add_child(card)
	card.create_tween().tween_property(card, "modulate:a", 1.0, 0.25).set_delay(0.05)

## A picture, and beside it the heading and the words.
func advice(pic: String, title: String, text: String) -> Control:
	return UiKit.row(12, [UiKit.icon(pic, 52), UiKit.wide(UiKit.column(1, [UiKit.paragraph(title, 21, UiKit.INK, UiKit.HEAD), UiKit.paragraph(text, 15, UiKit.INK)]))])

func plain_button(t: String, action: Callable) -> Button:
	var b := UiKit.press(UiKit.label(t, 14, UiKit.SOFT), 40, Color.TRANSPARENT, Color.TRANSPARENT, action, 10, 4)
	b.custom_minimum_size.x = _text_width(b) + 10
	return b

func gold_button(t: String, action: Callable) -> Button:
	var b := UiKit.press(UiKit.label(t, 18, UiKit.BROWN, UiKit.HEAD), 44, UiKit.GOLD, UiKit.GOLD2, action, 14, 16)
	b.custom_minimum_size.x = _text_width(b) + 36
	return b

func _text_width(b: Button) -> float: return b.get_child(0).get_child(0).get_minimum_size().x

## The card goes where it covers neither the light nor, if possible, the open panel and the bars.
## On a phone held sideways there is no such place: then only the light counts.
func place_card(light := Rect2()) -> void:
	var a := ui.safe_area()
	var left := maxf(10, a.position.x + 8)
	if ui.desktop() and not (ui.sheet and ui.in_middle()): left = ui.w.dock.get_rect().end.x + 12   # beside the rail of the menus
	var right := minf(size.x - 10, a.end.x - 8)
	var beside: bool = ui.sheet and size.x >= 900 and not ui.in_middle()      # the panel stands on the right
	if beside: right = minf(right, ui.sheet.position.x - 12)
	var w := minf(right - left, 440)
	card.custom_minimum_size.x = w
	card.reset_size()
	var x := (left + right - w) / 2
	var h := card.size.y
	var top: float = ui.w.top.position.y + ui.w.top.size.y + 14
	var low: float = (size.y if ui.desktop() else minf(ui.w.dock.position.y, size.y)) - h - 14
	var taken := [ui.sheet.get_rect() if ui.sheet else Rect2(), ui.w.top.get_rect(), ui.w.alarm.get_rect() if ui.w.alarm.visible else Rect2()]
	var best := INF
	var y := top
	var spots := [low, top, (size.y - h) / 2, a.position.y + 6, size.y - h - 6]
	if light.has_area(): spots += [light.position.y - h - 16, light.end.y + 16]
	if ui.sheet: spots.append(ui.sheet.position.y - h - 8)      # rather over the top bar than over the button that closes the panel
	for q: float in spots:
		if q < 6 or q + h > size.y - 6: continue
		var r := Rect2(x, q, w, h)
		var bad := r.intersection(light).get_area() * 50
		for o: Rect2 in taken: bad += r.intersection(o).get_area()
		bad += r.intersection(taken[0]).get_area()
		if bad < best - 1:
			best = bad
			y = q
	card.position = Vector2(x, y)

class_name Tutorial extends Control
## Walks a new player through the basics, one card at a time. Whatever a card is about is lit up; only that can be touched meanwhile.
## Game.w.tutorial holds the step (so it goes on after a break) and is -1 once it was finished or skipped.

## kind: "info" waits for the button on the card, "look" for a move of the map, "sight" for a tap on the first sight
## (at a fountain also for the coins to be collected),
## "upgrade" for an upgrade, "dock" for a tap on a button of the bottom bar.
## at: what is lit up. panel: what has to be open. part: which of the dots it belongs to.
const STEPS := [
	{"kind": "info", "part": 0, "go": "Let's go"},
	{"kind": "look", "part": 1},
	{"kind": "sight", "part": 2, "at": "sight"},
	{"kind": "upgrade", "part": 3, "at": "buy", "panel": "land"},
	{"kind": "info", "part": 3, "at": "stars", "panel": "land"},
	{"kind": "info", "part": 4, "at": "top"},
	{"kind": "dock", "part": 5, "at": "list"},
	{"kind": "info", "part": 5, "at": "sheet", "panel": "list"},
	{"kind": "dock", "part": 6, "at": "projects"},
	{"kind": "info", "part": 6, "at": "sheet", "panel": "projects"},
	{"kind": "dock", "part": 7, "at": "goals"},
	{"kind": "info", "part": 7, "at": "sheet", "panel": "goals"},
	{"kind": "info", "part": 8, "go": "Start playing"}]
const PARTS := 9
const FIRST_COINS := 10.0      # at least so much lies in the fountain for the first tap

var ui: GameUI
var main: Main
var id := ""                   # the sight it is about: the first one of the city
var n := 0
var card: PanelContainer
var next: Button
var dots: Container
var veil := ColorRect.new()
var hole := Rect2()
var dim := 0.0
var clock := 0.0
var was := {}                  # the camera a moment ago, in the "look" step
var looked := 0.0             # seconds the map has been at rest again
var moved := 0.0              # how far it was dragged
var gone := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ui.root.theme
	id = Game.sites[0]
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.material = ShaderMaterial.new()
	veil.material.shader = preload("res://shaders/spot.gdshader")
	add_child(veil)
	Game.upgraded.connect(func(_id): if _step().kind == "upgrade" and not gone: go(n + 1))
	Game.collected.connect(func(which: String, _c: float): if _step().kind == "sight" and which == id and not gone: go(n + 1))
	go(clampi(int(Game.w.tutorial), 0, STEPS.size() - 1))

func _step() -> Dictionary: return STEPS[n]

## Touches pass where the light is, everything else is held back. While looking around only the bars and labels are.
func _has_point(p: Vector2) -> bool:
	if gone: return false
	match _step().kind:
		"look":
			if ui.w.top.get_rect().has_point(p) or ui.w.dock.get_rect().has_point(p): return true
			for t in ui.tags.values() + ui.hubs.values(): if t.node.is_visible_in_tree() and t.node.get_rect().has_point(p): return true
			return false
		"info": return true
	return not hole.has_point(p)

## A tap on the city itself: only the sight in question answers.
func tap(p: Vector2) -> void:
	if not gone and _step().kind in ["sight", "upgrade"] and hole.has_point(p) and ui.mode != "land": ui.tap_site(id)

## The first sight is a fountain whose coins the player collects by hand.
func _coins_wait() -> bool: return Economy.is_fountain(id) and Economy.lv(id) > 0 and not Game.guides.has(id)

# ---- steps ----
func go(to: int) -> void:
	if to >= STEPS.size():
		end()
		return
	n = to
	Game.w.tutorial = n
	main.input.touches.clear()
	var s := _step()
	if s.has("panel"):
		if s.panel == "land":
			if ui.land != id: ui.open(id)
		elif ui.mode != s.panel: ui.show_panel(s.panel)
	elif ui.sheet: ui.close()
	match s.kind:
		"look":
			was = main.camera.aim.duplicate()
			looked = 0.0
			moved = 0.0
		"sight":
			main.camera.focus(id)
			if _coins_wait(): Game.s.pots[id] = maxf(Economy.pot(id), FIRST_COINS)
		"upgrade": if ui.buy != "1":
			ui.buy = "1"
			if ui.sheet: ui.render()
	_make_card()

func end() -> void:
	if gone: return
	gone = true
	Game.w.tutorial = -1
	Game.save()
	ui.close()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.process_mode = Node.PROCESS_MODE_DISABLED
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	t.tween_callback(queue_free)

## Heading and words of every step.
func words() -> Array:
	var name := Texts.site_name(id)
	match n:
		0: return [Game.t("Welcome to %s!") % Texts.city_name(), Game.t("The famous sights here have fallen into ruin. Restore them, and tourists will come from all over the world.")]
		1: return [Game.t("Look around"), Game.t("Drag to move the map, pinch to zoom." if DisplayServer.is_touchscreen_available() else "Drag to move the map, scroll to zoom.")]
		2:
			if _coins_wait(): return [Game.t("Collect your first coins"), Game.t("%s: visitors toss coins into the water. Tap it, then collect them with the button.") % name]
			return [Game.t("Visit a sight"), Game.t("Tap this sight to see how it is doing: %s.") % name]
		3: return [Game.t("Upgrade it"), Game.t("Put the money to work. With every level, each visitor pays more.")]
		4: return [Game.t("Reach for the stars"), Game.t("The first star comes at level %d, along with a new look. Every star brings more tourists to town.") % Economy.STAR_LEVELS[0]]
		5: return [Game.t("Your city at a glance"), Game.t("Money, hearts, gems, time of day, season and tourists in town. Tap any of them to learn more.")]
		6: return [Game.t("More sights"), Game.t("Tap here to see what else there is to restore.")]
		7:
			for k in Game.sites: if not Economy.lv(k): return [Game.t("More sights"), Game.t("Next: %s, for %s bank notes. Each new sight earns far more than the one before.") % [Texts.site_name(k), Texts.fmt(Game.site(k).unlock)]]
			return [Game.t("More sights"), Game.t("Every sight here is open. Tap one to go there.")]
		8: return [Game.t("Build up the city"), Game.t("Sights are not everything. Tap here to build.")]
		9: return [Game.t("Build up the city"), Game.t("Some projects serve your guests, others raise the income of every sight. Under Transport you bring more tourists into town.")]
		10: return [Game.t("Goals and gems"), Game.t("Tap here if you wonder what to do next.")]
		11: return [Game.t("Goals and gems"), Game.t("Goals earn you gems. Spend them on a Festa: a street party that doubles the income.")]
	return [Game.t("The city is yours"), Game.t("Your sights keep earning while you are away, and with enough stars you can travel to new cities on the globe. Have fun!")]

func _make_card() -> void:
	if card: card.queue_free()
	var s := _step()
	var t := words()
	var x := UiKit.press(UiKit.label(Game.t("Skip tutorial"), 14, UiKit.SOFT), 40, Color.TRANSPARENT, Color.TRANSPARENT, end, 10, 4)
	x.custom_minimum_size.x = _text_width(x) + 10
	dots = UiKit.row(3, [])
	for i in PARTS:
		var d := UiKit.panel(UiKit.GOLD2 if i <= s.part else Color("#dcc193"), 4, 4, 4, [])
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dots.add_child(d)
	next = UiKit.press(UiKit.label(Game.t(s.get("go", "Next")), 18, UiKit.BROWN, UiKit.HEAD), 44, UiKit.GOLD, UiKit.GOLD2, func():
		ui.sound("tap")
		go(n + 1), 14, 16)
	next.custom_minimum_size.x = _text_width(next) + 36
	var top := UiKit.row(12, [UiKit.icon("guide", 52), UiKit.wide(UiKit.column(1, [UiKit.paragraph(t[0], 21, UiKit.INK, UiKit.HEAD), UiKit.paragraph(t[1], 15, UiKit.INK)]))])
	var foot := UiKit.row(4, [x, UiKit.wide(Control.new()), dots, UiKit.wide(Control.new()), next])
	foot.custom_minimum_size.y = 44
	if s.part == PARTS - 1: x.visible = false
	card = UiKit.panel(UiKit.PAPER, 20, 14, 10, [UiKit.column(6, [top, foot])])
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

func _text_width(b: Button) -> float: return b.get_child(0).get_child(0).get_minimum_size().x

# ---- every frame ----
func update(dt: float) -> void:
	if gone: return
	clock += dt
	var s := _step()
	match s.kind:
		"look":
			var step := Vector2(main.camera.aim.x - was.x, main.camera.aim.z - was.z).length() + absf(main.camera.aim.dist - was.dist) + absf(main.camera.aim.az - was.az) * 20
			moved += step
			was = main.camera.aim.duplicate()
			looked = looked + dt if moved > 2 and step < 0.01 else 0.0     # once the map has come to rest again
			if looked > 0.7: go(n + 1)
		"sight": if ui.land == id and not _coins_wait(): go(n + 1)
		"dock": if ui.mode == s.at: go(n + 1)
	s = _step()
	next.visible = s.kind in ["info", "look"] or s.kind == "upgrade" and Game.coins < Economy.cost(id)
	hole = _spot(s.get("at", ""))
	dim = move_toward(dim, 0.0 if s.kind == "look" else 0.55, dt * 2.5)
	var m: ShaderMaterial = veil.material
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("hole", Vector4(hole.get_center().x, hole.get_center().y, hole.size.x / 2, hole.size.y / 2))
	m.set_shader_parameter("dim", dim)
	m.set_shader_parameter("beat", fmod(clock * 0.7, 1.0) if s.kind != "info" else 1.0)
	_place()

## Where the light falls.
func _spot(at: String) -> Rect2:
	match at:
		"": return Rect2()
		"top": return ui.w.top.get_rect().grow(4)
		"sheet": return ui.sheet.get_rect().grow(2) if ui.sheet else Rect2()
		"buy", "stars":
			if ui.mode != "land" or ui.land != id or not Economy.lv(id): return _sight()
			var c: Control = ui.current.w.buy if at == "buy" else ui.current.w.goal
			return _bring(c).grow(5)
		"sight": return _bring(ui.current.w.collect).grow(5) if ui.mode == "land" and ui.land == id and _coins_wait() else _sight()
	return ui.dock[at].button.get_global_rect().grow(2)

## The label of the sight and the ground below it.
func _sight() -> Rect2:
	var r: Rect2 = ui.tags[id].node.get_rect()
	var v: Dictionary = Game.site(id)
	var p: Vector2 = main.camera.eye.unproject_position(Ground.on(Vector3(v.x, 0.5, v.z)))
	return r.merge(Rect2(p, Vector2.ZERO).grow(46)).grow(6)

## Scroll something in the open panel into sight.
func _bring(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var box: Rect2 = ui.w.scroll.get_global_rect()
	var off := maxf(0, r.end.y + 8 - box.end.y) - maxf(0, box.position.y + 4 - r.position.y)
	if absf(off) > 1 and box.size.y > r.size.y + 12:
		ui.sheet_pos = clampf(ui.sheet_pos + off, 0, ui.sheet_max())
		ui.w.scroll.scroll_vertical = roundi(ui.sheet_pos)
	return r.intersection(box)

## The card goes where it covers neither the light nor, if possible, the open panel and the top bar.
## On a phone held sideways there is no such place: then only the light counts.
func _place() -> void:
	var a := ui.safe_area()
	var left := maxf(10, a.position.x + 8)
	if ui.desktop(): left = ui.w.dock.get_rect().end.x + 12   # beside the rail of the menus
	var right := minf(size.x - 10, a.end.x - 8)
	var beside: bool = ui.sheet and size.x >= 900      # the panel stands on the right
	if beside: right = minf(right, ui.sheet.position.x - 12)
	var w := minf(right - left, 440)
	card.custom_minimum_size.x = w
	dots.visible = w > 320
	card.reset_size()
	var x := (left + right - w) / 2
	var h := card.size.y
	var top: float = ui.w.top.position.y + ui.w.top.size.y + 14
	var low: float = (size.y if ui.desktop() else minf(ui.w.dock.position.y, size.y)) - h - 14
	var light := hole if _step().get("at", "") != "sheet" else Rect2()
	var taken := [ui.sheet.get_rect() if ui.sheet else Rect2(), ui.w.top.get_rect()]
	var best := INF
	var y := top
	var spots := [low, top, (size.y - h) / 2, a.position.y + 6, size.y - h - 6]
	if hole.has_area(): spots += [hole.position.y - h - 16, hole.end.y + 16]
	for q: float in spots:
		if q < 6 or q + h > size.y - 6: continue
		var r := Rect2(x, q, w, h)
		var bad := r.intersection(light).get_area() * 50
		for o: Rect2 in taken: bad += r.intersection(o).get_area()
		if bad < best - 1:
			best = bad
			y = q
	card.position = Vector2(x, y)

class_name Medal extends Control
## The round label over a place in the city: a simple symbol of it (icons/sign_*.svg, drawn in tools/sign_icons.js).
## Its colour is the grade, one for each star: bronze, silver, gold, emerald, diamond; dark before the first.
## The ring around it fills up with the visitors and is red when nobody else gets in.
## A small sign at its foot: a lock while the place is not open yet (golden: there is money enough), a moon while it is closed.
## At its shoulder an arrow with the number of levels there is money for, golden with a star when they are enough for the next star of a sight.

const SIZE := 44.0
const GRADES := [Color("#5a3446"), Color("#c8793a"), Color("#c3cedb"), Color("#ffc21f"), Color("#1fb978"), Color("#86e4ff")]
const INKS := [Color("#fff3df"), Color("#3f1a05"), Color("#2c3646"), Color("#6b2f05"), Color("#03382a"), Color("#0a3f73")]      # the symbol on them
const RIM := Color("#2a121d")
const LOCK := preload("res://icons/sign_lock.svg")
const MOON := preload("res://icons/sign_moon.svg")
const FULL := Color("#ff4438")
const UP := Color("#23924a")
const ARROW := Vector2(SIZE - 9, 0)      # where the arrow begins
const ARROW_HIGH := 20.0
const LETTERS := 14

var sign: Texture2D
var grade := 0            # 0 to 5
var share := -1.0         # how full, 0 to 1; below 0 there is no ring
var badge := ""           # "", "lock", "can" or "moon"
var steps := 0            # so many levels can be paid
var star := false         # ... and they bring the next star

func _init(n: String) -> void:
	sign = picture(n)
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static var _signs: Dictionary[String, String] = {}

static func picture(n: String) -> Texture2D:
	if not _signs.has(n):
		var file := "res://icons/sign_%s.svg" % n
		_signs[n] = file if ResourceLoader.exists(file) else "res://icons/sign_sight.svg"
	return UiKit.tex(_signs[n])

## Another place gets this sign.
func become(n: String) -> void:
	var to := picture(n)
	if to == sign: return
	sign = to
	queue_redraw()

## Drawn anew only if something about it has changed.
func display(to_grade: int, to_badge := "", to_share := -1.0) -> void:
	to_grade = clampi(to_grade, 0, GRADES.size() - 1)
	to_share = snappedf(to_share, 0.02)
	if grade == to_grade and badge == to_badge and share == to_share: return
	grade = to_grade
	badge = to_badge
	share = to_share
	queue_redraw()

## How many levels there is money for; 0 = no arrow. Only the signs over the city show it.
func offer(n: int, next_star := false) -> void:
	next_star = next_star and n > 0
	if steps == n and star == next_star: return
	steps = n
	star = next_star
	queue_redraw()

func _number() -> String: return str(steps) if steps < 100 else "99+"

func _arrow_wide() -> float:
	return 21 + UiKit.HEAD.get_string_size(_number(), HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x + (15 if star else 0)

## The sign with its arrow, for taps.
func touches(p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)).has_point(p) or steps > 0 and Rect2(ARROW, Vector2(_arrow_wide(), ARROW_HIGH)).grow(3).has_point(p)

func _draw() -> void:
	_draw_sign()
	if steps > 0: _draw_arrow()

func _draw_arrow() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = GRADES[3] if star else UP
	box.border_color = RIM
	box.set_border_width_all(2)
	box.set_corner_radius_all(int(ARROW_HIGH / 2))
	draw_style_box(box, Rect2(ARROW, Vector2(_arrow_wide(), ARROW_HIGH)))
	var ink: Color = INKS[3] if star else Color.WHITE
	var tip := ARROW + Vector2(10.5, 5)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(5, 5.5), tip + Vector2(1.7, 5.5), tip + Vector2(1.7, 10), tip + Vector2(-1.7, 10), tip + Vector2(-1.7, 5.5), tip + Vector2(-5, 5.5)]), ink)
	var foot := ARROW.y + (ARROW_HIGH + UiKit.HEAD.get_ascent(LETTERS) - UiKit.HEAD.get_descent(LETTERS)) / 2
	draw_string(UiKit.HEAD, Vector2(ARROW.x + 16.5, foot), _number(), HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS, ink)
	if not star: return
	var mid := ARROW + Vector2(_arrow_wide() - 11.5, ARROW_HIGH / 2 + 0.4)
	var points := PackedVector2Array()
	for i in 10: points.append(mid + Vector2.UP.rotated(i * PI / 5) * (3.1 if i % 2 else 6.6))
	draw_colored_polygon(points, ink)      # dark: a golden star would not show on gold

func _draw_sign() -> void:
	var c := Vector2(SIZE, SIZE) / 2
	var off := badge != ""      # locked or closed: it steps back
	var face: Color = GRADES[grade]
	var ink: Color = INKS[grade]
	if badge == "moon":
		face = face.lerp(Color("#2b2a52"), 0.55)
		ink = Color("#fff3df")
	draw_circle(c, 22, Color(RIM, 0.75 if off else 1.0), true, -1, true)
	if share > 0.01:
		if share > 0.99: draw_arc(c, 19.8, 0, TAU, 48, FULL, 2.6, true)
		else: draw_arc(c, 19.8, -PI / 2, -PI / 2 + TAU * share, 48, Color.WHITE, 2.6, true)
	draw_circle(c, 17.5, face, true, -1, true)
	if grade and not off: draw_arc(c, 16.6, PI * 1.08, PI * 1.92, 24, face.lerp(Color.WHITE, 0.6), 1.6, true)      # the light on the metal
	draw_texture_rect(sign, Rect2(c - Vector2(12.5, 12.5), Vector2(25, 25)), false, Color(ink, 0.6 if badge == "lock" else 1.0))
	if not off: return
	var at := Vector2(SIZE - 8, SIZE - 8)
	draw_circle(at, 9, RIM, true, -1, true)
	draw_circle(at, 7.6, GRADES[3] if badge == "can" else Color("#3d3b78") if badge == "moon" else Color("#8b7480"), true, -1, true)
	draw_texture_rect(MOON if badge == "moon" else LOCK, Rect2(at - Vector2(5, 5), Vector2(10, 10)), false, INKS[3] if badge == "can" else Color.WHITE)

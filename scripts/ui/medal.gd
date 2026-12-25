class_name Medal extends Control
## The round label over a place in the city: a simple symbol of it (icons/sign_*.svg, drawn in tools/sign_icons.js).
## Its colour is the grade, one for each star: bronze, silver, gold, emerald, diamond; dark before the first.
## The ring around it fills up with the visitors and is red when nobody else gets in.
## A small sign at its foot: a lock while the place is not open yet (golden: there is money enough), a moon while it is closed.

const SIZE := 44.0
const GRADES := [Color("#5a3446"), Color("#c8793a"), Color("#c3cedb"), Color("#ffc21f"), Color("#1fb978"), Color("#86e4ff")]
const INKS := [Color("#fff3df"), Color("#3f1a05"), Color("#2c3646"), Color("#6b2f05"), Color("#03382a"), Color("#0a3f73")]      # the symbol on them
const RIM := Color("#2a121d")
const LOCK := preload("res://icons/sign_lock.svg")
const MOON := preload("res://icons/sign_moon.svg")
const FULL := Color("#ff4438")

var sign: Texture2D
var grade := 0            # 0 to 5
var share := -1.0         # how full, 0 to 1; below 0 there is no ring
var badge := ""           # "", "lock", "can" or "moon"

func _init(n: String) -> void:
	sign = picture(n)
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func picture(n: String) -> Texture2D:
	var file := "res://icons/sign_%s.svg" % n
	return load(file if ResourceLoader.exists(file) else "res://icons/sign_sight.svg")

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

func _draw() -> void:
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

class_name ItemPanel extends UiPanel
## What the panels of the town hall and of the specialist have in common: items as tiles in the colour of their rarity, and below the
## tile that was tapped a card with everything about it (ui.item = its id).

const TILES := [Color("#d9d2c4"), Color("#bfe0b0"), Color("#b0d0f0"), Color("#d8bdf0"), Color("#ffe08a")]
const TONES := [Color("#75655a"), Color("#3a7a34"), Color("#1f5fae"), Color("#7a3fb0"), Color("#a86200")]

## What the tags of the sights in data/items.json are called.
const KINDS := {"water": "sights with water", "sacred": "sacred places", "ancient": "ancient sights", "view": "sights with a view", "art": "houses of art",
	"castle": "castles and palaces", "show": "sights with a show", "green": "green places", "street": "streets and squares"}

func changed(sound := "tap") -> void:
	ui.sound(sound)
	ui.render()

func rare_label(r: int, size := 13) -> Label: return label(Game.t(Items.RARE[r]), size, TONES[r], HEAD)

## One item. Not found yet: only its shadow. count = written in its corner, from = the city it stands in, if that is another one.
func tile(id: String, size := 60, count := 0, from := "", known := true, pick := true) -> Control:
	var q := Items.item(id)
	var pic := icon("item_" + id, size - 14)
	if not known: pic.modulate = Color(0.25, 0.16, 0.12, 0.25)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var color: Color = TILES[q.rare] if known else Color("#efe3cd")
	var b := press(pic, size, color, color.darkened(0.16), func():
		if not pick: return
		ui.item = "" if ui.item == id else id
		changed(), 13, 0)
	b.custom_minimum_size = Vector2(size, size)
	if ui.item == id and pick:
		var on := style(color, 13)
		on.border_color = RED
		on.set_border_width_all(3)
		for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, on)
	if count > 1: _corner(b, label(str(count), 13, Color.WHITE, HEAD), INK, Control.PRESET_TOP_RIGHT)
	if from: _corner(b, line_free(label(Texts.city_name(from).left(9), 10, Color.WHITE)), BROWN, Control.PRESET_CENTER_BOTTOM)
	return b

func line_free(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _corner(b: Control, what: Control, color: Color, where: Control.LayoutPreset) -> void:
	var p := panel(color, 7, 5, 0, [what])
	b.add_child(p)
	p.set_anchors_and_offsets_preset(where, Control.PRESET_MODE_MINSIZE, 2)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH if where == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN if where == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_END

## So wide is what is inside the panel. Whatever is wider makes the whole panel wider, and its tabs move.
func room() -> float: return minf(520.0 if ui.desktop() else 460.0, main.camera.size().x - 20) - 40

## Many tiles, and the card of the one that was tapped right below its row. each = {id, count, from, known}.
func tiles(list: Array, card: Callable) -> Control:
	var out := column(7, [])
	var across := int(room() / 66)
	for i in range(0, list.size(), across):
		var some := list.slice(i, i + across)
		var r := row(6, [])
		for q in some: r.add_child(tile(q.id, 60, q.get("count", 0), q.get("from", ""), q.get("known", true)))
		out.add_child(r)
		for q in some: if q.id == ui.item: out.add_child(card.call(q.id))
	return out

## What it does, better in green and worse in red. What does nothing in this city is pale.
func effects(q: Dictionary) -> Control:
	var brings: Array = []
	for k in q.gives:
		var x := float(q.gives[k])
		var what: Array = Items.EFFECTS[k]
		var text := ("%+d" % roundi(x)) if k in ["attract", "gems"] else percent(x)
		var f := fact(what[0], what[1], text, "", GREEN if Items.is_good(k, x) else RED2)
		if not Items.works(q, k): f.modulate.a = 0.4
		brings.append(f)
	return facts(brings)

## For which sights it is made, by name if there are some here.
func made_for(q: Dictionary) -> Control:
	if q.get("only", []).is_empty(): return null
	var here := Items.sights_with(q.on).map(func(id): return Texts.site_name(id))
	var where := Game.t(KINDS[q.on]) + " (%s)" % (", ".join(here) if here else Game.t("none here"))
	var what := "" if q.only.size() == q.gives.size() else ", ".join(q.only.map(func(k): return Game.t(Items.EFFECTS[k][1]))) + ": "
	return paragraph(what + Game.t("only at %s") % where, 13, INK if here else RED2)

## Everything about one item, and the buttons for what can be done with it here.
func item_card(id: String, buttons: Array = [], color := SAND) -> Control:
	var q := Items.item(id)
	var lines: Array = [row(6, [rare_label(q.rare), label(Game.t("Special person") if Items.is_person(id) else Texts.city_name(q.city), 13, SOFT)]), named(Items.name_of(id))]
	var body: Array = [row(10, [tile(id, 64, 0, "", true, false), middle(column(-1, lines))]), paragraph(Items.text_of(id), 13, SOFT), effects(q)]
	var on := made_for(q)
	if on: body.append(on)
	for s in Items.sets_of(id): body.append(paragraph(Game.t("Set: %s") % s.name[1 if Game.lang == "de" else 0] + "  %d/3" % s.items.filter(func(i): return i in Items.placed()).size(), 13, TONES[3]))
	if buttons: body.append(row(8, buttons))
	return panel(color, 14, 11, 10, [column(6, body)])

## A golden button as wide as its text needs.
func gold(t: String, action: Callable, off := false) -> Button:
	var l := label(t, 15, BROWN, HEAD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := press(l, 40, GOLD, GOLD2, action, 13, 10)
	b.disabled = off
	return wide(b)

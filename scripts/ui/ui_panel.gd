class_name UiPanel extends UiKit
## One panel of the game (Sights, Build, Goals ...). ui.gd draws the frame with title and scroll bar around it.
## A new panel: a file in scripts/ui/panels with title(), build() and, if its numbers change, refresh(); then one line in PANELS in ui.gd.
## A panel is built anew whenever something big changes, so it keeps nothing but its widgets. What has to last is in ui.gd.

var ui: GameUI
var main: Main
var w := {}                 # widgets that change, by name
var prices: Array = []      # [button, price, is it in gems?] of every price button

func title() -> String: return ""
## What is inside the panel.
func build() -> Control: return Control.new()
## Five times a second: bring the numbers up to date.
func refresh() -> void: pass

func refresh_prices() -> void:
	for q in prices:
		if not q[2]: q[0].disabled = Game.coins < q[1]
		elif q[1] > 0: q[0].disabled = Game.gems < q[1]      # (those that give some are goals, see goals_panel.gd)

func price_button(n: String, price: float, action: Callable, gems := false) -> Button:
	var b := press(cash(w, n, 16, BROWN) if not gems else row(5, [icon("gem", 24), label(n, 16, BROWN, HEAD)]), 42, GOLD, GOLD2, action, 13, 10)
	if not gems: w[n].text = Texts.fmt(price)
	b.custom_minimum_size.x = 104
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prices.append([b, price, gems])
	return b

## How many levels one tap on an upgrade button buys. The same choice counts in every panel.
func steps_choice() -> Control:
	var c := choice([["1", Game.t("x1")], ["10", Game.t("x10")], ["max", Game.t("Max")]], ui.buy, func(v):
		ui.buy = v
		ui.sound("tap")
		ui.render(), 28)
	c.custom_minimum_size.x = 126
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c

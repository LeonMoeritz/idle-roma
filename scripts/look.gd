class_name Look extends RefCounted
## The last touch of the picture (shaders/finish.gdshaderinc): mist over the ground with shafts of light in it, what water and wet
## streets mirror, and the colours. Every city has its own, and it follows the clock and the weather.

const TOWNS := {     # mist: how thick by day and in the morning, how high above the lowest ground (metres), its colour; dark and bright colours, contrast, saturation
	"rome": {"day": 0.0, "dawn": 0.040, "top": 6.0, "mist": "#f1ebe2", "low": [0.93, 0.96, 1.08], "high": [1.035, 1.0, 0.945], "contrast": 0.34, "colour": 1.05},
	"paris": {"day": 0.0, "dawn": 0.042, "top": 7.0, "mist": "#e6e9ef", "low": [0.95, 0.97, 1.04], "high": [1.045, 1.0, 0.945], "contrast": 0.32, "colour": 1.06},
	"cairo": {"day": 0.0, "dawn": 0.026, "top": 9.0, "mist": "#efdcbc", "low": [0.99, 0.95, 1.02], "high": [1.03, 1.0, 0.93], "contrast": 0.32, "colour": 1.02},
	"kyoto": {"day": 0.0, "dawn": 0.040, "top": 8.0, "mist": "#ebeaee", "low": [0.94, 0.97, 1.06], "high": [1.03, 0.995, 0.97], "contrast": 0.32, "colour": 1.04},
	"gastein": {"day": 0.0, "dawn": 0.050, "top": 9.0, "mist": "#dfeaf0", "low": [0.92, 0.98, 1.09], "high": [1.03, 1.0, 0.955], "contrast": 0.33, "colour": 1.05},
	"berlin": {"day": 0.0, "dawn": 0.046, "top": 8.0, "mist": "#dde1e4", "low": [0.94, 0.98, 1.05], "high": [1.01, 1.0, 0.98], "contrast": 0.35, "colour": 0.93},
	"shanghai": {"day": 0.0, "dawn": 0.046, "top": 10.0, "mist": "#dfe5ec", "low": [0.93, 0.96, 1.09], "high": [1.03, 0.995, 0.97], "contrast": 0.36, "colour": 1.08, "beams": 26.0}}
const VIGNETTE := 0.16
const MIRROR := 1.0          # how much water and wet streets mirror
static var on := true        # off to compare
static var force := -1.0     # for pictures: how thick the mist is

static var shafts := false      # is there any light in the air to be worked out (scripts/beams.gd)?

static func update(h: float, night: float, sun: DirectionalLight3D) -> void:
	var t: Dictionary = TOWNS.get(Game.city, TOWNS.rome)
	if not on:
		shafts = false
		RenderingServer.global_shader_parameter_set("g_air", Vector4(0, 6, 0, 0))
		RenderingServer.global_shader_parameter_set("g_rays", Vector4.ZERO)
		RenderingServer.global_shader_parameter_set("g_low", Vector3.ONE)
		RenderingServer.global_shader_parameter_set("g_high", Vector3.ONE)
		RenderingServer.global_shader_parameter_set("g_grade", Vector4(0, 1, 0, 0))
		return
	# thickest around sunrise, a little in the evening, and once more when a shower is over and the wet streets steam
	var dawn := smoothstep(4.2, 6.2, h) * (1 - smoothstep(7.8, 10.5, h))
	var dusk := 0.25 * smoothstep(17.0, 19.0, h) * (1 - smoothstep(20.5, 23.0, h))
	var steam := 0.45 * Weather.damp * (1 - Weather.rain) + 0.3 * Weather.rain
	var thick := maxf(lerpf(t.day, t.dawn, maxf(dawn, dusk)), t.dawn * steam)
	thick = maxf(0, thick - 0.003)      # so little that nobody sees it: then it is not worked out at all
	if force >= 0: thick = force
	var gold := smoothstep(4.6, 6.0, h) * (1 - smoothstep(7.5, 10.0, h)) + smoothstep(16.0, 18.5, h) * (1 - smoothstep(19.5, 21.0, h))      # the sun stands low
	gold *= 1 - Weather.gloom
	var sunny := sun.light_energy * PI / 3.3 * (1 - 0.6 * night)
	var mist := Color(t.mist).lerp(Color("#f4c9a0"), 0.1 * gold).lerp(Color("#a9b4bf"), 0.7 * Weather.gloom)
	mist *= lerpf(0.80, 0.24, night)
	if night > 0: mist = mist.lerp(Color("#26305c"), 0.75 * night)
	var ray := Color(t.mist).lerp(Color("#ffcf96"), 0.45 * gold)
	RenderingServer.global_shader_parameter_set("g_air", Vector4(thick, t.top, Game.data.get("low", 0.0), 1.0 if sunny > 0.05 else 0.0))
	RenderingServer.global_shader_parameter_set("g_air_color", Vector3(mist.r, mist.g, mist.b))
	RenderingServer.global_shader_parameter_set("g_air_sun", Vector3(ray.r, ray.g, ray.b) * 0.22 * clampf(sunny, 0, 1) * (1 + 0.5 * gold))
	# sunbeams: hardly any at noon, golden and strong when the sun stands low, and once more when it breaks through after rain. Only in the finer steps of the quality (g_lite)
	var beams := (0.16 + 0.5 * gold + 0.25 * Weather.damp) * clampf(sunny, 0, 1) * (1 - 0.8 * Weather.gloom) * (1 - night)
	var tone := Color("#fff2dc").lerp(Color("#ffc37a"), gold)
	RenderingServer.global_shader_parameter_set("g_rays", Vector4(tone.r * beams, tone.g * beams, tone.b * beams, t.get("beams", 16.0) if beams > 0.01 else 0.0))
	shafts = beams > 0.01 or thick > 0 and sunny > 0.05
	var low := Vector3(t.low[0], t.low[1], t.low[2]).lerp(Vector3(0.90, 0.95, 1.16), night)
	var high := Vector3(t.high[0], t.high[1], t.high[2]).lerp(Vector3(1.06, 1.0, 0.90), 0.6 * gold).lerp(Vector3(1.04, 1.0, 0.97), night)
	RenderingServer.global_shader_parameter_set("g_low", low)
	RenderingServer.global_shader_parameter_set("g_high", high)
	RenderingServer.global_shader_parameter_set("g_grade", Vector4(t.contrast * (1 - 0.5 * Weather.gloom), t.colour, VIGNETTE, MIRROR))

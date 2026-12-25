class_name Sounds extends AudioStreamPlayer
## All sounds of the game, worked out from a few notes when they are first needed.

## name -> [[frequency, start, length in seconds], ...]
const NOTES := {"coin": [[988, 0.0, 0.09], [1319, 0.06, 0.16]], "up": [[523, 0.0, 0.14], [659, 0.05, 0.14], [784, 0.1, 0.14]], "tap": [[620, 0.0, 0.06]],
	"stage": [[392, 0.0, 0.5], [523, 0.12, 0.5], [659, 0.24, 0.5], [784, 0.36, 0.5], [1047, 0.5, 0.5]],
	"fly": [[262, 0.0, 0.5], [330, 0.16, 0.5], [392, 0.32, 0.5], [494, 0.48, 0.5], [587, 0.64, 0.5], [740, 0.8, 0.5]],
	"vip": [[784, 0.0, 0.25], [988, 0.07, 0.25], [1175, 0.14, 0.25], [1568, 0.21, 0.25]]}

var waves := {}
## How loud: in decibels, by the choice in the settings.
const LOUD := {"quiet": -18.0, "medium": -9.0, "full": 0.0}
var loud := "full":
	set(v):
		loud = v if LOUD.has(v) else "full"
		volume_db = LOUD[loud]
var muted := false:
	set(v):
		muted = v
		if v and far: far.stop()
var far: AudioStreamPlayer   # thunder rolls on while other sounds are played

func play_note(n: String) -> void:
	if muted: return
	if n == "thunder": return _thunder()
	if not waves.has(n):
		var total := 0.0
		for q in NOTES[n]: total = maxf(total, q[1] + q[2])
		var data := PackedByteArray()
		data.resize(int(total * 22050) * 2)
		for i in data.size() / 2:
			var t := i / 22050.0
			var v := 0.0
			for q in NOTES[n]:
				var a: float = t - q[1]
				if a > 0 and a < q[2]: v += asin(sin(TAU * q[0] * a)) / (PI / 2) * minf(1, a * 100) * pow(0.001, a / q[2]) * 0.2
			data.encode_s16(i * 2, int(clampf(v, -1, 1) * 32767))
		var s := AudioStreamWAV.new()
		s.format = AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate = 22050
		s.data = data
		waves[n] = s
	stream = waves[n]
	play()

## A crack and a long rumble: noise with nearly all of its high tones taken away, a little different every time.
func _thunder() -> void:
	if not far:
		far = AudioStreamPlayer.new()
		far.stream = _rumble()
		add_child(far)
	far.pitch_scale = randf_range(0.8, 1.15)
	far.volume_db = randf_range(-9, -3) + volume_db
	far.play()

func _rumble() -> AudioStreamWAV:
	const RATE := 11025
	const LONG := 3.5
	var data := PackedByteArray()
	data.resize(int(LONG * RATE) * 2)
	var low := 0.0
	var deep := 0.0
	for i in data.size() / 2:
		var t := i / float(RATE)
		low += (randf_range(-1, 1) - low) * 0.12
		deep += (low - deep) * 0.06
		var roll := (0.65 + 0.35 * sin(t * 7.0 + 2.0 * sin(t * 2.3))) * minf(1, t * 12) * minf(1, (LONG - t) * 2) * exp(-t * 0.9)
		data.encode_s16(i * 2, int(clampf(low * 0.9 * minf(1, t * 200) * exp(-t * 7) + deep * 7.0 * roll, -1, 1) * 32767))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s

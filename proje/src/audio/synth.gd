class_name Synth
extends Node
## Ses: oyun içi efektler ve sakin müzik, tamamen kodla üretilir (dosya yok).

const RATE := 22050.0
var player: AudioStreamPlayer
var pb: AudioStreamGeneratorPlayback
var voices: Array = []
var clock = 0.0
var sfx_on = true
var music_on = true
var music_active = false
var night = false
var _next = 0.0
var _step = 0
const SC_DAY := [261.6, 293.7, 329.6, 392.0, 440.0, 523.3, 587.3]
const SC_NIGHT := [220.0, 261.6, 293.7, 329.6, 392.0, 440.0, 523.3]

func _ready() -> void:
	player = AudioStreamPlayer.new()
	var g = AudioStreamGenerator.new()
	g.mix_rate = RATE
	g.buffer_length = .15
	player.stream = g
	player.volume_db = -2
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(player)
	player.play()
	pb = player.get_stream_playback()

## Kısa efekt sesi (tarayıcı sürümündeki beep ile aynı parametreler).
func beep(d: Dictionary) -> void:
	if not sfx_on or voices.size() > 24:
		return
	voices.append({"f": d.f, "d": maxf(.02, d.d), "w": d.w, "v": d.v, "s": d.s, "t": 0.0, "ph": 0.0, "att": 0.0})

func note(f: float, delay: float, d: float, v: float, w: String) -> void:
	voices.append({"f": f, "d": d, "w": w, "v": v, "s": 0.0, "t": -delay, "ph": 0.0, "att": .06})

func _music() -> void:
	if not (music_on and music_active):
		_next = clock + .1
		return
	if _next < clock:
		_next = clock + .1
	while _next < clock + .35:
		var sc: Array = SC_NIGHT if night else SC_DAY
		var beat = .6
		var m = .5 if night else 1.0
		var st = _step
		_step += 1
		var dl = _next - clock
		if st % 8 == 0:
			note(sc[0] / 2, dl, beat * 8, .02, "sine")
		if st % 8 == 4:
			note(sc[2] / 2, dl, beat * 6, .012, "sine")
		if randf() < .5:
			note(sc[randi() % sc.size()] * m, dl, beat * 2.4, .016, "triangle")
		_next += beat

func _process(_dt: float) -> void:
	if pb == null:
		return
	var n = pb.get_frames_available()
	if n <= 0:
		return
	_music()
	var acc = PackedFloat32Array()
	acc.resize(n)
	var inv = 1.0 / RATE
	var keep = []
	for v in voices:
		var f: float = v.f
		var d: float = v.d
		var f2: float = maxf(30.0, f + v.s)
		var ratio: float = f2 / f if f > 0 else 1.0
		var amp: float = v.v
		var att: float = v.att
		var w: String = v.w
		var t: float = v.t
		var ph: float = v.ph
		for i in n:
			if t >= 0 and t < d:
				var k = t / d
				var fr = f * pow(ratio, k) if v.s != 0.0 else f
				ph += TAU * fr * inv
				var env = amp * pow(.0001 / amp, k)
				if att > 0 and t < att:
					env = amp * t / att
				var s: float
				match w:
					"square":
						s = 1.0 if sin(ph) >= 0 else -1.0
					"triangle":
						s = asin(sin(ph)) * .6366
					"sawtooth":
						s = fmod(ph / TAU, 1.0) * 2.0 - 1.0
					"noise":
						s = randf() * 2.0 - 1.0
					_:
						s = sin(ph)
				acc[i] += s * env
			t += inv
		v.t = t
		v.ph = fmod(ph, TAU * 1000.0)
		if t < d:
			keep.append(v)
	voices = keep
	var buf = PackedVector2Array()
	buf.resize(n)
	for i in n:
		var s = clampf(acc[i] * 1.6, -1, 1)
		buf[i] = Vector2(s, s)
	pb.push_buffer(buf)
	clock += n * inv

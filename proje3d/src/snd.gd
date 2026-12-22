class_name Snd
extends Node
## Ses çalar: kısa efektler için küçük havuz, arka planda döngülü ezgi.

var pool: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var cache := {}
var sfx_on := true
var music_on := true
var last := {}
var nxt := 0

func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music = AudioStreamPlayer.new()
	music.volume_db = -15.0
	add_child(music)

func _st(n: String) -> AudioStream:
	if not cache.has(n):
		var p := "res://assets/audio/" + n + ".ogg"
		cache[n] = load(p) if ResourceLoader.exists(p) else null
	return cache[n]

## far: oyuncuya uzaklık (m); uzaktaki ses kısılır
func play(n: String, db := 0.0, pitch := 1.0, far := 0.0) -> void:
	if not sfx_on or far > 30.0:
		return
	var now := Time.get_ticks_msec()
	if now - int(last.get(n, -999)) < 45:
		return
	last[n] = now
	var s := _st(n)
	if s == null:
		return
	var p := pool[nxt]
	nxt = (nxt + 1) % pool.size()
	p.stream = s
	p.volume_db = db - far * .55
	p.pitch_scale = pitch * randf_range(.95, 1.05)
	p.play()

func set_music(on: bool) -> void:
	music_on = on
	if on:
		if music.stream == null:
			var s := _st("music")
			if s is AudioStreamOggVorbis:
				s.loop = true
			music.stream = s
		if not music.playing:
			music.play()
	else:
		music.stop()

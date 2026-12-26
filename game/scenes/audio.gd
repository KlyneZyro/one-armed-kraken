extends Node
## Autoload "Audio". Pooled one-shots plus two music stems; the boss stem fades in on top.

var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _sounds := {}
var _music: AudioStreamPlayer
var _boss: AudioStreamPlayer
var muted := false


func _ready() -> void:
	for i in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for n: String in ["tick", "stop", "shove", "lever", "tilt", "chime", "mult", "times", "coin", "boom", "crack", "roar", "win", "lose", "click", "hover", "buy", "bubble", "riser", "splash"]:
		_sounds[n] = load("res://audio/%s.wav" % n)
	_music = _stem("res://audio/waltz.ogg", -9.0)
	_boss = _stem("res://audio/waltz_boss.ogg", -60.0)


func _stem(path: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load(path)
	s.loop = true
	p.stream = s
	p.volume_db = db
	add_child(p)
	return p


func start_music() -> void:
	if not _music.playing:
		_music.play()
		_boss.play()


func boss(on: bool) -> void:
	create_tween().tween_property(_boss, "volume_db", -10.0 if on else -60.0, 1.2 if on else 2.5)


func play(sound: String, pitch := 1.0, db := 0.0) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _sounds[sound]
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()


## Scoring climbs a D minor pentatonic so long chains sound like a tune, not a siren.
func note(step: int, sound := "chime", db := 0.0) -> void:
	const SCALE := [0, 3, 5, 7, 10]
	var semis: int = SCALE[step % 5] + 12 * mini(step / 5, 2) - 10
	play(sound, pow(2.0, semis / 12.0), db)


func toggle_mute() -> bool:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	return muted

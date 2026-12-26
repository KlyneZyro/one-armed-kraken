class_name FX
extends Node2D
## Particles and floating numbers. Everything is one flat array drawn in a single node.
## Particles are plain textured quads: drawing circles and arcs here cost 30 ms a frame on the web.

const MAX_BITS := 260
const BUBBLE := preload("res://art/bubble.png")

var _bits: Array = []
var _light := Node2D.new()
var _time := 0.0
var bubble_rush := 0.0
var _owed := 0.0


func _ready() -> void:
	_light.material = UI.additive()
	_light.draw.connect(_draw_light)
	add_child(_light)


func sparks(at: Vector2, color: Color, count := 14, power := 420.0) -> void:
	for i in count:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * power
		_bits.append({"k": "spark", "p": at, "v": v, "g": 500.0, "life": randf_range(0.3, 0.7), "age": 0.0, "c": color, "s": randf_range(10, 26)})


func ring(at: Vector2, color: Color, size := 180.0) -> void:
	_bits.append({"k": "ring", "p": at, "v": Vector2.ZERO, "g": 0.0, "life": 0.45, "age": 0.0, "c": color, "s": size})


func coins(from: Vector2, to: Vector2, count: int) -> void:
	for i in count:
		_bits.append({"k": "coin", "p": from, "from": from, "to": to, "mid": from.lerp(to, 0.4) + Vector2(randf_range(-160, 160), randf_range(-260, -60)), "v": Vector2.ZERO, "g": 0.0, "life": 0.55 + 0.05 * i, "age": -0.045 * i, "c": Color.WHITE, "s": 46.0})


func shower(count := 60) -> void:
	for i in count:
		_bits.append({"k": "drop", "p": Vector2(randf_range(480, 1320), randf_range(-500, -40)), "v": Vector2(randf_range(-60, 60), randf_range(200, 520)), "g": 620.0, "life": 3.0, "age": 0.0, "c": Color.WHITE, "s": randf_range(38, 64), "spin": randf_range(3, 9)})


func shards(at: Vector2, color: Color, count := 22) -> void:
	for i in count:
		_bits.append({"k": "shard", "p": at + Vector2(randf_range(-150, 150), randf_range(-35, 35)), "v": Vector2(randf_range(-420, 420), randf_range(-620, 80)), "g": 1500.0, "life": randf_range(0.7, 1.3), "age": 0.0, "c": color.darkened(randf() * 0.4), "s": randf_range(7, 22), "spin": randf_range(-12, 12)})


func bubbles(at: Vector2, count := 10, spread := 40.0) -> void:
	for i in mini(count, MAX_BITS - _bits.size()):
		_bits.append({"k": "bubble", "p": at + Vector2(randf_range(-spread, spread), randf_range(-spread, spread) * 0.4), "v": Vector2(randf_range(-30, 30), randf_range(-260, -90)), "g": -120.0, "life": randf_range(1.2, 3.2), "age": 0.0, "c": Color(0.75, 1, 0.97), "s": randf_range(4, 17)})


func popup(at: Vector2, text: String, color: Color, size := 40) -> void:
	var l := UI.label(text, size, color, UI.DISPLAY, 14)
	add_child(l)
	l.size = Vector2(360, 70)
	l.position = at - Vector2(180, 35)
	l.pivot_offset = Vector2(180, 35)
	l.rotation = randf_range(-0.09, 0.09)
	l.scale = Vector2(0.4, 0.4)
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2(1.18, 1.18), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "scale", Vector2.ONE, 0.08)
	t.set_parallel()
	t.tween_property(l, "position:y", l.position.y - 62, 0.55).set_delay(0.12).set_ease(Tween.EASE_IN)
	t.tween_property(l, "modulate:a", 0.0, 0.25).set_delay(0.42)
	t.chain().tween_callback(l.queue_free)


func _process(dt: float) -> void:
	_time += dt
	_owed += dt * (3.0 + bubble_rush * 130.0)
	while _owed >= 1.0:
		_owed -= 1.0
		if _bits.size() >= MAX_BITS: continue
		bubbles(Vector2(randf_range(0, 1920), 1110), 1)
		if bubble_rush > 0.1:
			var b: Dictionary = _bits[-1]
			b.v.y = randf_range(-1500, -700)
			b.s = randf_range(8, 30)
			b.life = 1.4
	var keep: Array = []
	for b: Dictionary in _bits:
		b.age += dt
		if b.age > b.life: continue
		if b.age > 0.0:
			if b.k == "coin":
				var t: float = ease(b.age / b.life, 1.6)
				b.p = (b.from as Vector2).lerp(b.mid, t).lerp((b.mid as Vector2).lerp(b.to, t), t)
			else:
				b.v.y += b.g * dt
				b.p += b.v * dt
				if b.k == "bubble": b.p.x += sin(_time * 4.0 + b.s) * 0.6
		keep.append(b)
	if keep.is_empty() and _bits.is_empty(): return
	_bits = keep
	queue_redraw()
	_light.queue_redraw()


func _draw() -> void:
	for b: Dictionary in _bits:
		if b.age < 0.0: continue
		var k: float = b.age / b.life
		match b.k:
			"bubble":
				draw_texture_rect(BUBBLE, Rect2(b.p - Vector2(b.s, b.s), Vector2(b.s, b.s) * 2.0), false, Color(1, 1, 1, 0.65 * (1.0 - k)))
			"shard":
				draw_set_transform(b.p, b.spin * b.age, Vector2.ONE)
				draw_colored_polygon(PackedVector2Array([Vector2(-b.s, -b.s * 0.5), Vector2(b.s * 0.8, -b.s * 0.3), Vector2(b.s * 0.2, b.s * 0.7)]), Color(b.c, 1.0 - k * k))
				draw_set_transform(Vector2.ZERO)
			"coin", "drop":
				var turn: float = absf(cos(_time * b.get("spin", 9.0) + b.s)) * 0.85 + 0.15
				draw_set_transform(b.p, 0.0, Vector2(turn, 1.0))
				draw_texture_rect(Reel.art("doubloon"), Rect2(Vector2(-b.s, -b.s) / 2, Vector2(b.s, b.s)), false)
				draw_set_transform(Vector2.ZERO)


func _draw_light() -> void:
	for b: Dictionary in _bits:
		var k: float = b.age / b.life
		if b.k == "spark":
			var s: float = b.s * (1.0 - k)
			_light.draw_texture_rect(UI.glow(), Rect2(b.p - Vector2(s, s), Vector2(s, s) * 2), false, Color(b.c, 1.0 - k))
		elif b.k == "ring":
			_light.draw_arc(b.p, b.s * ease(k, 0.35), 0, TAU, 40, Color(b.c, (1.0 - k) * 0.8), 10.0 * (1.0 - k) + 1.0)

class_name Reel
extends Node2D
## One drum. pos is the strip index sitting on the top row, as a float so it can roll.

signal landed(col: int)
signal dragged(col: int, dir: int)
const CELL := Vector2(150, 140)
const SPEED := 21.0

var col := 0
var strip: Array = []
var pos := 0.0
var velocity := 0.0
var spinning := false
var held := false                 ## the Grip has it
var bump := [0.0, 0.0, 0.0]       ## per-row hop, 1 decays to 0
var lit := [false, false, false]  ## part of a line right now
var ink := [0.0, 0.0, 0.0]        ## ink cover, 0..1
var dim := 0.0
var _tween: Tween
var _tick := 0
var _drawn: Array = []
var _grab := Vector2.INF
static var _art := {}
static var _blur := {}


static func art(id: String) -> Texture2D:
	if not _art.has(id): _art[id] = load("res://art/sym_%s.png" % id)
	return _art[id]


static func blurred(id: String) -> Texture2D:
	if not _blur.has(id): _blur[id] = load("res://art/sym_%s_blur.png" % id)
	return _blur[id]


func spin() -> void:
	spinning = true
	if _tween: _tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "velocity", -4.0, 0.10)
	_tween.tween_property(self, "velocity", SPEED, 0.18)


## Lands with the given strip index on the top row.
func stop(index: int) -> void:
	velocity = 0.0
	if _tween: _tween.kill()
	var n := strip.size()
	var goal := floorf(pos) - 2.0
	while posmod(int(goal), n) != index: goal -= 1.0
	var time := (pos - goal) / SPEED
	_tween = create_tween()
	_tween.tween_property(self, "pos", goal, time)
	_tween.tween_callback(func() -> void:
		spinning = false
		pos = index
		Audio.play("stop", 0.92 + 0.05 * col)
		landed.emit(col))
	_tween.tween_method(func(v: float) -> void: pos = index - 0.16 * sin(v * PI) * (1.0 - v), 0.0, 1.0, 0.28)


func shove(dir: int) -> void:
	if _tween: _tween.kill()
	var from := pos
	var to := roundf(pos) - dir
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void: pos = lerpf(from, to, v), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hop(row: int, amount := 1.0) -> void:
	bump[row] = amount


func center(row: int) -> Vector2:
	return position + Vector2(CELL.x / 2, CELL.y * (row + 0.5))


func _process(dt: float) -> void:
	if spinning:
		pos -= velocity * dt
		var t := int(floorf(pos))
		if t != _tick:
			_tick = t
			if col % 2 == 0: Audio.play("tick", randf_range(0.9, 1.1), -10.0)
	for r in 3: bump[r] = move_toward(bump[r], 0.0, dt * 3.2)
	# a reel at rest is already on screen; only redraw it when something about it changed
	var now := [pos, bump.duplicate(), lit.duplicate(), ink.duplicate(), dim, strip.hash()]
	if now != _drawn or spinning:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	if strip.is_empty(): return
	var n := strip.size()
	var first := int(floorf(pos)) - 1
	var fast := spinning and absf(velocity) > 9.0 or (spinning and _tween and velocity == 0.0)
	for k in range(first, first + 6):
		var s: Dictionary = strip[posmod(k, n)]
		var y := (k - pos) * CELL.y
		var c := Vector2(CELL.x / 2, y + CELL.y / 2)
		var row := k - int(roundf(pos))
		var b: float = bump[row] if row >= 0 and row < 3 and not spinning else 0.0
		if fast:
			draw_texture_rect(blurred(s.id), Rect2(c - Vector2(68, 119), Vector2(136, 238)), false)
			continue
		var on: bool = row >= 0 and row < 3 and lit[row]
		var size := 134.0 * (1.0 + 0.32 * sin(b * PI) + (0.05 if on else 0.0))
		var tint := Color.WHITE.darkened(0.0 if on else dim)
		tint.a = 1.0 if on else 1.0 - dim * 0.55
		draw_set_transform(c + Vector2(0, -16.0 * sin(b * PI)), 0.16 * sin(b * TAU), Vector2.ONE)
		draw_texture_rect(art(s.id), Rect2(Vector2(-size / 2 + 5, -size / 2 + 9), Vector2(size, size)), false, Color(0.16, 0.05, 0.02, 0.30 * tint.a))
		draw_texture_rect(art(s.id), Rect2(Vector2(-size / 2, -size / 2), Vector2(size, size)), false, tint)
		if s.bonus > 0 and row >= 0 and row < 3:
			draw_string_outline(UI.DISPLAY, Vector2(20, 60), "+%d" % s.bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, UI.INK)
			draw_string(UI.DISPLAY, Vector2(20, 60), "+%d" % s.bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UI.GOLD)
		draw_set_transform(Vector2.ZERO)
	for r in 3:
		if ink[r] > 0.01 and not spinning: _draw_ink(Vector2(CELL.x / 2, CELL.y * (r + 0.5)), ink[r], r)


func _draw_ink(c: Vector2, amount: float, row: int) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var wob := 1.0 + 0.16 * sin(a * 3.0 + col * 2.0 + row) + 0.10 * sin(a * 7.0 + row * 3.0)
		pts.append(c + Vector2(cos(a) * 66.0, sin(a) * 62.0) * wob * amount)
	draw_colored_polygon(pts, Color("150a24"))
	draw_circle(c + Vector2(-20, -24) * amount, 11.0 * amount, Color(0.45, 0.35, 0.65, 0.55))
	draw_circle(c + Vector2(2, -34) * amount, 5.0 * amount, Color(0.45, 0.35, 0.65, 0.45))


## Grab a reel and drag it a notch, or use the wheel.
func handle_input(e: InputEvent, local: Vector2) -> void:
	var over := Rect2(Vector2(0, -60), Vector2(CELL.x, 540)).has_point(local)
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT: _grab = local if e.pressed and over else Vector2.INF
		elif e.pressed and over and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: dragged.emit(col, 1)
		elif e.pressed and over and e.button_index == MOUSE_BUTTON_WHEEL_UP: dragged.emit(col, -1)
	elif e is InputEventMouseMotion and _grab != Vector2.INF and absf(local.y - _grab.y) > 46.0:
		dragged.emit(col, 1 if local.y > _grab.y else -1)
		_grab = Vector2.INF

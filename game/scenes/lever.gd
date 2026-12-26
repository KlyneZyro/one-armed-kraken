class_name Lever
extends Node2D
## The one arm. Drag the knob down, click it, or press Space.

signal pulled
const SOCKET := Vector2(1390, 640)
const REST := Vector2(1450, 372)
const DOWN := Vector2(1456, 800)

var enabled := false
var amount := 0.0      ## 0 rest, 1 fully pulled
var _dragging := false
var _tween: Tween
var _time := 0.0
var _arm := Tentacle.new()
var _knob := Sprite2D.new()
var _hot := 0.0


func _ready() -> void:
	var s := Sprite2D.new()
	s.texture = preload("res://art/socket.png")
	s.position = SOCKET
	_arm.width = 92
	add_child(_arm)
	add_child(s)
	_knob.texture = preload("res://art/knob.png")
	add_child(_knob)
	move_child(_knob, 0)


func hand() -> Vector2:
	var p := REST.lerp(DOWN, amount)
	p.x += 46.0 * sin(amount * PI) + 4.0 * sin(_time * 1.4)
	p.y += 6.0 * sin(_time * 1.9) * (1.0 - amount)
	return p


func _process(dt: float) -> void:
	_time += dt
	var over := enabled and get_global_mouse_position().distance_to(hand()) < 70.0
	_hot = move_toward(_hot, 1.0 if over or _dragging else 0.0, dt * 6.0)
	if over or _dragging: Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	elif _hot > 0.0: Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	var h := hand()
	_knob.position = h
	var idle := (0.05 * sin(_time * 5.0)) if enabled and not _dragging else 0.0
	_knob.scale = Vector2.ONE * (1.0 + 0.16 * _hot + idle)
	# arm from the socket to the knob, then one tight coil around it
	var pts := PackedVector2Array()
	var side := Vector2(150.0 - 40.0 * amount, 0)
	var a := SOCKET.lerp(SOCKET + side, 0.4)
	for i in 23:
		var t := i / 22.0
		pts.append(SOCKET.bezier_interpolate(a + Vector2(20, 0), h + Vector2(84, 60.0 - 120.0 * amount), h + Vector2(34, 12), t))
	var flip := 1.0 - 2.0 * smoothstep(0.35, 0.65, amount)
	for i in 15:
		var ang := 0.3 * flip - flip * i / 14.0 * 5.0
		pts.append(h + Vector2.from_angle(ang) * lerpf(37.0, 30.0, i / 14.0))
	_arm.pose(pts)


func _unhandled_input(e: InputEvent) -> void:
	if not enabled: return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed and get_global_mouse_position().distance_to(hand()) < 70.0:
			_dragging = true
			if _tween: _tween.kill()
			get_viewport().set_input_as_handled()
		elif not e.pressed and _dragging:
			_dragging = false
			pull()
	elif e is InputEventMouseMotion and _dragging:
		amount = clampf((get_global_mouse_position().y - REST.y) / (DOWN.y - REST.y), 0.0, 1.0)
		if amount > 0.85:
			_dragging = false
			pull()


func pull() -> void:
	if not enabled: return
	enabled = false
	Audio.play("lever")
	if _tween: _tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "amount", 1.0, 0.16 * (1.0 - amount) + 0.02).set_ease(Tween.EASE_IN)
	_tween.tween_callback(pulled.emit)
	_tween.tween_property(self, "amount", 0.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

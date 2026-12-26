class_name BrassButton
extends Control
## Enamel button in a brass bezel. Squashes when pressed, lifts on hover.

signal pressed
const TEX := {"red": preload("res://art/btn_red.png"), "teal": preload("res://art/btn_teal.png")}

var enabled := true: set = set_enabled
var plate: NinePatchRect
var caption: Label
var note: Label
var _tween: Tween


static func make(text: String, kind := "red", font_size := 34, sub := "") -> BrassButton:
	var b := BrassButton.new()
	b.plate = UI.patch(TEX[kind], 46)
	b.plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(b.plate)
	b.caption = UI.label(text, font_size, Color.WHITE, UI.DISPLAY, 8)
	b.add_child(b.caption)
	b.note = UI.label(sub, 20, UI.CREAM, UI.BOLD, 5)
	b.add_child(b.note)
	return b


func _ready() -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	resized.connect(_layout)
	_layout()
	mouse_entered.connect(func() -> void:
		if enabled:
			Audio.play("hover")
			_to(Vector2(1.05, 1.05)))
	mouse_exited.connect(func() -> void: _to(Vector2.ONE))


func _layout() -> void:
	pivot_offset = size / 2
	plate.size = size
	caption.size = size
	caption.position = Vector2(0, -minf(12.0, size.y * 0.14) if note.text else 0.0)
	note.size = Vector2(size.x, 24)
	note.position = Vector2(0, size.y - (40 if size.y > 100 else 38))


func set_text(text: String, sub := "") -> void:
	caption.text = text
	note.text = sub
	_layout()


func set_enabled(v: bool) -> void:
	enabled = v
	modulate = Color.WHITE if v else Color(0.55, 0.6, 0.62, 0.9)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if v else CURSOR_ARROW


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and enabled:
		accept_event()
		press()


func press() -> void:
	Audio.play("click")
	scale = Vector2(0.94, 0.88)
	_to(Vector2.ONE)
	pressed.emit()


func _to(v: Vector2) -> void:
	if _tween: _tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", v, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

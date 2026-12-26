class_name RuleBoard
extends Control
## The House Rules, screwed to the wall. Breaking one snaps the plate and shows what is painted underneath.

signal chosen(rule: String)
signal hovered(rule: String)
const PLATE := preload("res://art/plate.png")
const SIZE := Vector2(352, 98)
const CRACK := [0.0, 0.62, 0.12, 0.44, 0.24, 0.66, 0.38, 0.36, 0.52, 0.60, 0.66, 0.30, 0.80, 0.55, 1.0, 0.28]

var offers: Array = []
var _slots := {}


class Plate extends Control:
	var fall := -1.0
	var hot := 0.0
	var offered := false
	var nailed := 0.0
	var seed_ := 0.0
	var gone := false
	var _was: Array = [0.0, false, 0.0]

	func _process(dt: float) -> void:
		var busy: bool = offered or (fall >= 0.0 and fall < 1.7) or hot != _was[0] or gone != _was[1] or nailed != _was[2]
		_was = [hot, gone, nailed]
		if fall >= 0.0: fall += dt
		if busy: queue_redraw()

	func _draw() -> void:
		var wob := (0.018 * sin(Time.get_ticks_msec() * 0.013 + seed_) + 0.0) if offered else 0.0
		if not gone:
			draw_set_transform(size / 2, wob, Vector2.ONE * (1.0 + 0.05 * hot))
			draw_texture_rect(RuleBoard.PLATE, Rect2(-size / 2, size), false, Color.WHITE.lerp(Color(1.25, 0.75, 0.6), maxf(hot * 0.5, nailed)))
			if nailed > 0.0:
				for q: Vector2 in [Vector2(-150, 0), Vector2(150, 0), Vector2(0, -36), Vector2(0, 36)]: draw_circle(q, 7.0, Color("7d1712"))
			return
		var jag := PackedVector2Array()
		for i in range(0, RuleBoard.CRACK.size(), 2): jag.append(Vector2(RuleBoard.CRACK[i], RuleBoard.CRACK[i + 1]))
		var top := PackedVector2Array([Vector2(0, 0), Vector2(1, 0)])
		var low := PackedVector2Array([Vector2(1, 1), Vector2(0, 1)])
		for i in jag.size():
			top.append(jag[jag.size() - 1 - i])
			low.append(jag[i])
		if fall >= 0.0 and fall < 1.6:
			var f := fall
			_piece(top, Vector2(26 * f, -120 * f + 900 * f * f), -0.9 * f)
			_piece(low, Vector2(-34 * f, 1100 * f * f), 1.4 * f)
		# one corner stays on its screw
		draw_set_transform(Vector2(0, 2), 0.05, Vector2.ONE)
		var bit := PackedVector2Array([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.09, 0.3), Vector2(0.12, 0.42), Vector2(0, 0.6)])
		_poly(bit)
		draw_set_transform(Vector2(0, -2), -0.04, Vector2.ONE)
		_poly(PackedVector2Array([Vector2(1, 0.55), Vector2(0.93, 0.6), Vector2(0.88, 0.8), Vector2(0.90, 1), Vector2(1, 1)]))

	func _piece(uv: PackedVector2Array, off: Vector2, rot: float) -> void:
		draw_set_transform(size / 2 + off - (size / 2).rotated(rot), rot, Vector2.ONE)
		_poly(uv)

	func _poly(uv: PackedVector2Array) -> void:
		var pts := PackedVector2Array()
		for p in uv: pts.append(p * size)
		draw_colored_polygon(pts, Color.WHITE, uv, RuleBoard.PLATE)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := UI.patch(preload("res://art/panel.png"), 48)
	back.self_modulate = Color(1.0, 0.95, 0.95)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.put(self, back, Rect2(0, 0, 402, 752))
	UI.put(self, UI.label("HOUSE RULES", 36, UI.GOLD), Rect2(0, 22, 402, 56))
	for i in Rules.ORDER.size():
		var id: String = Rules.ORDER[i]
		var r := Rect2(Vector2(25, 86 + 106 * i), SIZE)
		var under := UI.label(Rules.DATA[id].broken, 27, UI.TEAL)
		under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		under.visible = false
		UI.put(self, under, r.grow_individual(-46, 0, -46, 0))
		var p := Plate.new()
		p.seed_ = i * 1.7
		UI.put(self, p, r)
		p.mouse_entered.connect(func() -> void:
			hovered.emit(id)
			if id in offers:
				p.hot = 1.0
				Audio.play("hover"))
		p.mouse_exited.connect(func() -> void:
			p.hot = 0.0
			hovered.emit(""))
		p.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and id in offers: chosen.emit(id))
		var text := UI.label(Rules.DATA[id].rule, 26, Color("54180f"))
		text.add_theme_constant_override("line_spacing", -14)
		under.add_theme_constant_override("line_spacing", -14)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI.put(self, text, r.grow_individual(-40, 0, -40, 0))
		_slots[id] = {"plate": p, "text": text, "under": under, "rect": r}


func offer(rules: Array) -> void:
	offers = rules
	for id: String in _slots:
		var p: Plate = _slots[id].plate
		p.offered = id in rules
		p.queue_redraw()
		p.hot = 0.0
		p.mouse_default_cursor_shape = CURSOR_POINTING_HAND if p.offered else CURSOR_ARROW
		var off := not rules.is_empty() and not p.offered
		p.modulate = Color(0.4, 0.4, 0.45) if off else Color.WHITE
		_slots[id].text.modulate = p.modulate


func break_rule(id: String) -> void:
	var s: Dictionary = _slots[id]
	s.plate.gone = true
	s.plate.fall = 0.0
	s.plate.nailed = 0.0
	s.text.visible = false
	s.under.visible = true
	_settle(id)
	UI.pop(s.under, 1.5, 0.5)


func mend_rule(id: String, on: bool) -> void:
	var s: Dictionary = _slots[id]
	s.plate.gone = not on
	s.plate.fall = -1.0
	s.plate.nailed = 0.6 if on else 0.0
	s.text.visible = on
	s.under.visible = not on
	_settle(id)
	if on: UI.pop(s.plate, 1.3, 0.3)


## Hidden wrapped labels are never laid out, so give them their box back once they show.
func _settle(id: String) -> void:
	await get_tree().process_frame
	var r: Rect2 = _slots[id].rect
	for l: Label in [_slots[id].text, _slots[id].under]:
		l.size = Vector2(r.size.x - 86, r.size.y)
		l.position = r.position + Vector2(43, 0)


func reset() -> void:
	for id: String in _slots:
		mend_rule(id, true)
		_slots[id].plate.nailed = 0.0
	offer([])


func center_of(id: String) -> Vector2: return global_position + (_slots[id].rect as Rect2).get_center()

class_name Machine
extends Node2D
## The cabinet: reels, eye, bulbs, gauges, berths. It is hinged at its feet so shoves really rock it.

signal shove_requested(col: int, dir: int)
signal berth_clicked(slot: int)
signal berth_hovered(slot: int)
const HINGE := Vector2(900, 1050)
const WINDOW := Rect2(525, 270, 750, 540)

var reels: Array[Reel] = []
var berths: Array[Control] = []
var arrows: Array[TextureButton] = []
var eye: KrakenEye
var lines: Array = []           ## lines to light: arrays of Vector2i
var line_heat := 0.0
var bulb_mode := "idle"         ## idle, spin, win, tilt, hope
var spins_left := 0
var risk := 0.0
var can_shove := false
var nudge_hint := -1            ## arrow to pulse while teaching
var lean := 0.0
var _lean_v := 0.0
var _shake := 0.0
var _needle := -2.2
var _bulbs: Array = []
var _space := Node2D.new()
var _line_layer := Node2D.new()
var _bulb_layer := Node2D.new()
var _gauge_layer := Node2D.new()
var _grip: Tentacle
var _grip_amount := 0.0
var _time := 0.0
var _redraw := 0.0


func _ready() -> void:
	position = HINGE
	_space.position = -HINGE
	add_child(_space)
	var drum := Node2D.new()
	drum.draw.connect(func() -> void:
		drum.draw_rect(WINDOW.grow(20), Color("ecd3a0"))
		for c in 5: drum.draw_rect(Rect2(525 + 150 * c + 8, 250, 134, 580), Color("f6e4bb")))
	_space.add_child(drum)
	for c in 5:
		var r := Reel.new()
		r.col = c
		r.position = Vector2(525 + 150 * c, 330)
		r.dragged.connect(func(col: int, dir: int) -> void: shove_requested.emit(col, dir))
		_space.add_child(r)
		reels.append(r)
	_line_layer.draw.connect(_draw_lines)
	_space.add_child(_line_layer)
	_space.add_child(_shade())
	eye = KrakenEye.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/eye.gdshader")
	eye.material = m
	eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.put(_space, eye, Rect2(795, 25, 210, 210))
	_grip = Tentacle.new()
	_grip.width = 96
	_space.add_child(_grip)
	var cab := Sprite2D.new()
	cab.texture = preload("res://art/cabinet.png")
	cab.position = Vector2(900, 530)
	_space.add_child(cab)
	for b: Array in JSON.parse_string(FileAccess.get_file_as_string("res://art/bulbs.json")): _bulbs.append(Vector2(b[0] + 360, b[1]))
	_bulb_layer.material = UI.additive()
	_bulb_layer.draw.connect(_draw_bulbs)
	_space.add_child(_bulb_layer)
	_gauge_layer.draw.connect(_draw_gauges)
	_space.add_child(_gauge_layer)
	for c in 5:
		for q in 2:
			var a := TextureButton.new()
			a.texture_normal = preload("res://art/arrow.png")
			a.ignore_texture_size = true
			a.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			UI.put(_space, a, Rect2(600 + 150 * c - 62 + 64 * q, 804, 60, 60))
			a.pivot_offset = Vector2(30, 30)
			a.flip_v = q == 1
			a.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			a.pressed.connect(func() -> void: shove_requested.emit(c, -1 if q == 0 else 1))
			arrows.append(a)
	for i in 5:
		var well := Panel.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color("0b1216")
		st.set_corner_radius_all(12)
		well.add_theme_stylebox_override("panel", st)
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.put(_space, well, Rect2(900 + 142 * (i - 2) - 53, 932 - 48, 106, 96))
		var b := UI.picture(null)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UI.put(_space, b, Rect2(900 + 142 * (i - 2) - 58, 932 - 58, 116, 116))
		b.pivot_offset = Vector2(58, 58)
		b.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: berth_clicked.emit(i))
		b.mouse_entered.connect(func() -> void: berth_hovered.emit(i))
		b.mouse_exited.connect(func() -> void: berth_hovered.emit(-1))
		berths.append(b)


## Curved-drum shading: dark at the top and bottom edges, a soft sheen across the middle.
func _shade() -> Node2D:
	var n := Node2D.new()
	n.draw.connect(func() -> void:
		var dark := Color(0.13, 0.03, 0.05, 1)
		var clear := Color(dark, 0.0)
		for part: Array in [[260, 372, 0.92, 0.0], [708, 822, 0.0, 0.92]]:
			n.draw_polygon(PackedVector2Array([Vector2(520, part[0]), Vector2(1280, part[0]), Vector2(1280, part[1]), Vector2(520, part[1])]), PackedColorArray([Color(dark, part[2]), Color(dark, part[2]), Color(dark, part[3]), Color(dark, part[3])]))
		for c in 6:
			var x := 525.0 + 150 * c
			for q: float in [-1.0, 1.0]:
				n.draw_polygon(PackedVector2Array([Vector2(x, 260), Vector2(x + 20 * q, 260), Vector2(x + 20 * q, 822), Vector2(x, 822)]), PackedColorArray([Color(dark, 0.55), clear, clear, Color(dark, 0.55)]))
		n.draw_polygon(PackedVector2Array([Vector2(560, 270), Vector2(760, 270), Vector2(610, 810), Vector2(525, 810), Vector2(525, 400)]), PackedColorArray([Color(1, 1, 1, 0.13), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.10)])))
	return n


func set_trinkets(ids: Array) -> void:
	for i in 5: berths[i].texture = load("res://art/tr_%s.png" % ids[i]) if i < ids.size() else null


func hop_berth(slot: int) -> void:
	var b := berths[slot]
	var t := b.create_tween()
	b.scale = Vector2(1.45, 1.45)
	b.rotation = 0.22 if slot % 2 else -0.22
	t.set_parallel()
	t.tween_property(b, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func kick(amount: float) -> void: _lean_v += amount
func shake(amount: float) -> void: _shake = maxf(_shake, amount)
func to_screen(p: Vector2) -> Vector2: return _space.to_global(p)
func cell_screen(cell: Vector2i) -> Vector2: return to_screen(reels[cell.x].center(cell.y))
func berth_screen(slot: int) -> Vector2: return to_screen(berths[slot].position + Vector2(58, 58))


func grip(on: bool) -> void:
	create_tween().tween_property(self, "_grip_amount", 1.0 if on else 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	reels[2].held = on


func _unhandled_input(e: InputEvent) -> void:
	if can_shove and e is InputEventMouse:
		for r in reels: r.handle_input(e, r.get_global_transform_with_canvas().affine_inverse() * e.position)


func _process(dt: float) -> void:
	_time += dt
	# damped spring around the feet
	var left := minf(dt, 0.1)
	while left > 0.0:  # small fixed steps, so a slow frame can't blow the spring up
		var h := minf(left, 0.008)
		_lean_v += (-lean * 260.0 - _lean_v * 9.0) * h
		lean = clampf(lean + _lean_v * h, -0.12, 0.12)
		left -= h
	rotation = lean
	_shake = lerpf(_shake, 0.0, 1.0 - exp(-dt * 7.0))
	position = HINGE + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	_needle = lerpf(_needle, -2.2 + 4.4 * risk + 0.03 * sin(_time * 9.0) * risk * 2.0, 1.0 - exp(-dt * 9.0))
	for i in arrows.size():
		var on := can_shove and not reels[i / 2].held
		arrows[i].disabled = not on
		arrows[i].modulate = Color.WHITE if on else Color(0.42, 0.42, 0.45)
		var s := 1.14 if on and arrows[i].is_hovered() else 1.0
		if on and i == nudge_hint: s = 1.22 + 0.18 * sin(_time * 8.0)
		arrows[i].scale = arrows[i].scale.lerp(Vector2(s, s), 1.0 - exp(-dt * 18.0))
	_grip.visible = _grip_amount > 0.02
	if _grip.visible: _pose_grip()
	# bulbs, gauges and lines read fine at 30 a second
	_redraw += dt
	if _redraw > 0.032:
		_redraw = 0.0
		_line_layer.queue_redraw()
		_bulb_layer.queue_redraw()
		_gauge_layer.queue_redraw()


func _pose_grip() -> void:
	# up the left rail of reel 3, over the top, and hooked back down the right rail
	var path := Curve2D.new()
	var w := sin(_time * 1.3) * 5.0
	path.add_point(Vector2(880, 900), Vector2.ZERO, Vector2(-40, -40))
	path.add_point(Vector2(826 + w, 800), Vector2(-6, 110), Vector2(4, -130))
	path.add_point(Vector2(822 - w, 420), Vector2(6, 130), Vector2(0, -90))
	path.add_point(Vector2(900, 292 + w), Vector2(-62, 4), Vector2(62, 0))
	path.add_point(Vector2(975 + w, 420), Vector2(4, -80), Vector2(-4, 80))
	path.add_point(Vector2(962, 590 + w), Vector2(14, -60), Vector2.ZERO)
	var pts := PackedVector2Array()
	var total := path.get_baked_length() * _grip_amount
	for i in 41: pts.append(path.sample_baked(total * i / 40.0, true))
	_grip.pose(pts)


func _draw_lines() -> void:
	if lines.is_empty(): return
	var pulse := 0.75 + 0.25 * sin(_time * 7.0)
	for cells: Array in lines:
		var pts := PackedVector2Array()
		for c: Vector2i in cells: pts.append(reels[c.x].center(c.y))
		pts.insert(0, pts[0] + Vector2(-56, 0))
		pts.append(pts[-1] + Vector2(56, 0))
		var a := pulse * (0.55 + 0.45 * line_heat)
		_line_layer.draw_polyline(pts, Color(1.0, 0.35, 0.12, 0.22 * a), 30.0 + 12.0 * line_heat, true)
		_line_layer.draw_polyline(pts, Color(0.93, 0.18, 0.10, 0.85 * a), 9.0 + 5.0 * line_heat, true)
		_line_layer.draw_polyline(pts, Color(1.0, 0.90, 0.60, a), 3.5 + 2.0 * line_heat, true)
		for p: Vector2 in [pts[0], pts[-1]]: _line_layer.draw_circle(p, 8.0 + 4.0 * line_heat, Color(1.0, 0.85, 0.45, a))


func _draw_bulbs() -> void:
	var g := UI.glow()
	if nudge_hint >= 0 and can_shove:
		var at := arrows[nudge_hint].position + Vector2(30, 30)
		var h := 130.0 + 40.0 * sin(_time * 8.0)
		_bulb_layer.draw_texture_rect(g, Rect2(at - Vector2(h, h) / 2, Vector2(h, h)), false, Color(1.0, 0.75, 0.3, 0.8))
	for i in _bulbs.size():
		var v := 0.0
		match bulb_mode:
			"idle": v = 0.35 + 0.55 * maxf(0.0, sin(_time * 1.6 - i * 0.42))
			"spin": v = 1.0 if int(_time * 16.0 + i) % 3 == 0 else 0.15
			"hope": v = 0.55 + 0.45 * sin(_time * 12.0 + i * PI)
			"win": v = 1.0 if int(_time * 11.0 + i) % 2 == 0 else 0.35
			"tilt": v = 0.9 if randf() > 0.94 else 0.0
		var col := Color(1.0, 0.62, 0.22) if bulb_mode != "tilt" else Color(1.0, 0.15, 0.1)
		var s := 26.0 + 44.0 * v
		_bulb_layer.draw_texture_rect(g, Rect2(_bulbs[i] - Vector2(s, s) / 2, Vector2(s, s)), false, Color(col, v))


func _draw_gauges() -> void:
	var g := _gauge_layer
	var a := Vector2(595, 170)
	for z: Array in [[0.0, 0.2, Color("3f9d86")], [0.2, 0.5, Color("e0a02e")], [0.5, 1.0, Color("cf3527")]]:
		g.draw_arc(a, 40.0, -PI / 2 - 2.2 + 4.4 * z[0], -PI / 2 - 2.2 + 4.4 * z[1], 24, z[2], 9.0, true)
	var d := Vector2.from_angle(-PI / 2 + _needle)
	g.draw_colored_polygon(PackedVector2Array([a + d * 38, a + d.orthogonal() * 4.5 - d * 8, a - d.orthogonal() * 4.5 - d * 8]), UI.INK)
	g.draw_circle(a, 6.5, Color("a8671c"))
	_centered(g, a + Vector2(0, 36), "%d%%" % roundi(risk * 100), 17, Color("cf3527") if risk > 0.3 else UI.INK)
	var b := Vector2(1205, 170)
	_centered(g, b + Vector2(0, 14), str(spins_left), 44, UI.INK if spins_left > 1 else Color("cf3527"))
	_centered(g, b + Vector2(0, 33), "SPINS" if spins_left != 1 else "SPIN", 15, Color("8a4a1c"))
	_centered(g, a + Vector2(0, 21), "TILT", 12, Color("8a4a1c"))


func _centered(n: CanvasItem, p: Vector2, text: String, size: int, color: Color) -> void:
	n.draw_string(UI.DISPLAY, p - Vector2(60, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 120, size, color)

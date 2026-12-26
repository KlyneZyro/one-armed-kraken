class_name Coach
extends Control
## The guided first dive, and the How to play page. A card explains one thing at a time and a
## pulsing frame shows where to look. Cards either wait for GOT IT or for the player to do the thing.

signal acknowledged
signal skipped

var active := false
var waiting := false        ## a GOT IT card is up, so the game holds still
var _card: PanelContainer
var _title: Label
var _text: Label
var _ok: BrassButton
var _skip: BrassButton
var _frame := Node2D.new()
var _spot := Rect2()
var _time := 0.0
var _page: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	_frame.draw.connect(_draw_frame)
	add_child(_frame)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", _style())
	add_child(_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_card.add_child(v)
	_title = UI.label("", 30, Color("a92519"))
	_text = UI.label("", 27, Color("3d1c10"), UI.BOLD)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 420
	for l: Label in [_title, _text]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(l)
	var row := HBoxContainer.new()
	v.add_child(row)
	_ok = BrassButton.make("GOT IT", "red", 24)
	_ok.custom_minimum_size = Vector2(210, 74)
	_ok.pressed.connect(func() -> void:
		waiting = false
		acknowledged.emit())
	row.add_child(_ok)
	_skip = BrassButton.make("SKIP TUTORIAL", "teal", 17)
	_skip.custom_minimum_size = Vector2(200, 74)
	_skip.pressed.connect(func() -> void:
		active = false
		hide_card()
		if waiting:
			waiting = false
			acknowledged.emit()
		skipped.emit())
	row.add_child(_skip)
	_card.visible = false


func _style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color("f8e7c0")
	st.border_color = Color("a92519")
	st.set_border_width_all(6)
	st.set_corner_radius_all(20)
	st.set_content_margin_all(22)
	st.shadow_color = Color(0, 0, 0, 0.6)
	st.shadow_size = 18
	return st


## Shows a card at `at` and frames `spot`. Returns at once; await acknowledged if ask is true.
func show_card(title: String, text: String, at: Vector2, spot: Rect2, ask := false) -> void:
	if not active: return
	_title.text = title
	_text.text = text
	_text.size = Vector2(420, 0)
	_ok.visible = ask
	waiting = ask
	_spot = spot
	_card.visible = true
	_card.reset_size()
	_card.position = at
	Audio.play("bubble", 0.9)
	await get_tree().process_frame
	_card.reset_size()
	_card.position.y = minf(at.y, 1060.0 - _card.size.y)
	UI.pop(_card, 0.85, 0.25)


func hide_card() -> void:
	_card.visible = false
	_spot = Rect2()
	_frame.queue_redraw()


func _process(dt: float) -> void:
	if _spot.has_area():
		_time += dt
		_frame.queue_redraw()


func _draw_frame() -> void:
	if not _spot.has_area(): return
	var r := _spot.grow(8.0 + 6.0 * sin(_time * 6.0))
	_frame.draw_rect(r.grow(5), Color(0.1, 0.0, 0.0, 0.55), false, 16.0)
	_frame.draw_rect(r, Color("ffd34d"), false, 8.0)


# ---------------------------------------------------------------- How to play page

func toggle_page() -> void:
	if _page:
		_page.queue_free()
		_page = null
		return
	_page = Control.new()
	UI.put(self, _page, Rect2(0, 0, 1920, 1080))
	_page.mouse_filter = Control.MOUSE_FILTER_STOP
	var dark := ColorRect.new()
	dark.color = Color(0.0, 0.03, 0.05, 0.86)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.put(_page, dark, Rect2(0, 0, 1920, 1080))
	UI.put(_page, UI.label("HOW TO PLAY", 76, UI.GOLD, UI.DISPLAY, 16), Rect2(0, 40, 1920, 100))
	var steps := [
		["1. SPIN", "Reach the goal score before you run out of spins. You get 4 spins per dive.", ["herring", "herring", "herring"]],
		["2. MATCH", "3 or more of the same symbol in a row pays. The row has to start on the left reel.", ["starfish", "starfish", "starfish"]],
		["3. SHOVE", "Nearly a match? Move a reel up or down one step. The first shove is free. More shoves risk a TILT, and a tilt loses the spin.", []],
		["4. UPGRADE", "Clear the goal to break a House Rule and visit the shop. The next goal is higher. Clear 9 dives to win.", []]]
	for i in steps.size():
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", _style())
		UI.put(_page, p, Rect2(90 + 440 * i, 180, 420, 500))
		UI.put(p, UI.label(steps[i][0], 36, Color("a92519")), Rect2(20, 20, 380, 60))
		var icons: Array = steps[i][2]
		for k in icons.size(): UI.put(p, UI.picture(Reel.art(icons[k])), Rect2(30 + 122 * k, 96, 116, 116))
		if i == 2:
			for q in 2:
				var a := UI.picture(preload("res://art/arrow.png"))
				a.flip_v = q == 1
				UI.put(p, a, Rect2(90 + 124 * q, 100, 110, 110))
		if i == 3:
			for q: Array in [["crown", 30], ["bell", 152], ["roger", 274]]: UI.put(p, UI.picture(load("res://art/tr_%s.png" % q[0])), Rect2(q[1], 96, 116, 116))
		var l: Label = UI.put(p, UI.label(steps[i][1], 27, Color("3d1c10"), UI.BOLD), Rect2(28, 226, 364, 250))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.set_deferred("size", Vector2(364, 250))
	var m: Label = UI.put(_page, UI.label("Your score for a spin = POINTS x MULT. Symbols give points, longer lines give mult, and charms from the shop add to both.\nThe Kraken's eye opens wider the closer a spin is to the goal.   Space = spin / score.   Drag a reel or press 1 to 5 to shove it.", 29, UI.CREAM, UI.BOLD, 8), Rect2(120, 710, 1680, 100))
	m.set_deferred("size", Vector2(1680, 100))
	var b := BrassButton.make("GOT IT", "red", 44)
	UI.put(_page, b, Rect2(780, 860, 360, 130))
	b.pressed.connect(toggle_page)

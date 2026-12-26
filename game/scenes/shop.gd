class_name Shop
extends Control
## Between dives. Three charms, two crates, your five reels laid out so you can see what you're changing.

signal closed
signal bought(at: Vector2)
signal refused(why: String)

var run: RunState
var _offers := {}
var _cards := Control.new()
var _strips := Node2D.new()
var _reroll: BrassButton
var _hover_from := ""
var _hover_to := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := UI.patch(preload("res://art/panel.png"), 48)
	UI.put(self, back, Rect2(0, 0, 900, 812))
	UI.put(self, UI.label("FLOTSAM & JETSAM", 44, UI.GOLD), Rect2(0, 26, 900, 60))
	add_child(_cards)
	_strips.position = Vector2(48, 594)
	_strips.draw.connect(_draw_strips)
	add_child(_strips)
	UI.put(self, UI.label("YOUR FIVE REELS", 20, UI.CREAM, UI.BOLD), Rect2(48, 562, 300, 26)).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_reroll = BrassButton.make("REROLL", "teal", 28)
	UI.put(self, _reroll, Rect2(420, 590, 430, 82))
	_reroll.pressed.connect(func() -> void:
		if run.coins < run.reroll_cost: return
		run.coins -= run.reroll_cost
		run.reroll_cost += 1
		_restock())
	var go := BrassButton.make("DIVE", "red", 40)
	UI.put(self, go, Rect2(420, 680, 430, 100))
	go.pressed.connect(closed.emit)


func open(r: RunState) -> void:
	run = r
	_restock()


func _restock() -> void:
	_offers = run.shop_offers()
	_hover_from = ""
	refresh()


func refresh() -> void:
	for c in _cards.get_children(): c.queue_free()
	_reroll.set_text("REROLL  (%d)" % run.reroll_cost)
	_reroll.enabled = run.coins >= run.reroll_cost
	for i in _offers.trinkets.size():
		var id: String = _offers.trinkets[i]
		if id == "": continue
		var d: Dictionary = Trinkets.DATA[id]
		var card := _card(Rect2(44 + 276 * i, 100, 260, 288), d.price)
		UI.put(card, UI.picture(load("res://art/tr_%s.png" % id)), Rect2(62, 12, 136, 136))
		UI.put(card, UI.label(d.name.to_upper(), 20, Color("54180f")), Rect2(8, 146, 244, 34))
		_text(card, d.text, Rect2(18, 180, 224, 62))
		card.gui_input.connect(_on_card.bind(func() -> bool:
			if run.trinkets.size() >= Trinkets.BERTHS:
				refused.emit("Your five berths are full. Click a charm below to sell it.")
				return false
			if not run.buy_trinket(id): return false
			_offers.trinkets[i] = ""
			return true, card))
	for i in _offers.crates.size():
		var c: Dictionary = _offers.crates[i]
		if c.is_empty(): continue
		var card := _card(Rect2(44 + 414 * i, 402, 398, 150), c.price)
		UI.put(card, UI.picture(Reel.art(c.from)), Rect2(12, 14, 70, 70)).modulate = Color(1, 1, 1, 0.75)
		UI.put(card, UI.label(">", 34, UI.RED), Rect2(82, 24, 34, 50))
		UI.put(card, UI.picture(Reel.art(c.to)), Rect2(114, 4, 92, 92))
		UI.put(card, UI.label(Symbols.DATA[c.to].name.to_upper(), 23, Color("54180f")), Rect2(208, 12, 182, 30))
		_text(card, Symbols.DATA[c.to].text, Rect2(210, 40, 180, 66))
		_text(card, "Swap one %s on every reel" % Symbols.DATA[c.from].name, Rect2(12, 104, 280, 30), 19)
		card.mouse_entered.connect(func() -> void: _hover(c.from, c.to))
		card.mouse_exited.connect(func() -> void: _hover("", ""))
		card.gui_input.connect(_on_card.bind(func() -> bool:
			if not run.buy_crate(c): return false
			_offers.crates[i] = {}
			_hover("", "")
			return true, card))
	_strips.queue_redraw()


func _hover(from: String, to: String) -> void:
	_hover_from = from
	_hover_to = to
	_strips.queue_redraw()


func _card(r: Rect2, price: int) -> Control:
	var p := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color("f0d8a4")
	st.border_color = Color("b97b2c")
	st.set_border_width_all(4)
	st.border_width_bottom = 9
	st.set_corner_radius_all(16)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 8
	st.shadow_offset = Vector2(0, 5)
	p.add_theme_stylebox_override("panel", st)
	UI.put(_cards, p, r)
	p.pivot_offset = r.size / 2
	var afford := run.coins >= price
	UI.put(p, UI.picture(Reel.art("doubloon")), Rect2(r.size.x - 92, r.size.y - 52, 40, 40))
	UI.put(p, UI.label(str(price), 28, Color("54180f") if afford else UI.RED), Rect2(r.size.x - 54, r.size.y - 54, 42, 44))
	p.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	if not afford: p.modulate = Color(0.72, 0.72, 0.75)
	p.mouse_entered.connect(func() -> void:
		Audio.play("hover")
		var t := p.create_tween()
		t.tween_property(p, "scale", Vector2(1.05, 1.05), 0.12)
		t.parallel().tween_property(p, "rotation", 0.015, 0.12))
	p.mouse_exited.connect(func() -> void:
		var t := p.create_tween()
		t.tween_property(p, "scale", Vector2.ONE, 0.12)
		t.parallel().tween_property(p, "rotation", 0.0, 0.12))
	return p


func _text(card: Control, text: String, r: Rect2, size := 21) -> void:
	var l: Label = UI.put(card, UI.label(text, size, Color("5a3318"), UI.BODY), r)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -3)
	l.size = r.size


func _on_card(e: InputEvent, buy: Callable, card: Control) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	if buy.call():
		bought.emit(card.global_position + card.size / 2)
		refresh()
	else:
		Audio.play("shove", 1.4, -8.0)
		var t := card.create_tween()
		for q: float in [-9.0, 9.0, -5.0, 0.0]: t.tween_property(card, "rotation", q * 0.004, 0.05)


func _draw_strips() -> void:
	if run == null: return
	var row := 0
	for strip: Array in run.strips:
		var y := row * 37.0
		_strips.draw_rect(Rect2(0, y, 8 * 41 + 8, 34), Color("ecd3a0"))
		var marked := false
		for i in strip.size():
			var hit: bool = not marked and strip[i].id == _hover_from
			marked = marked or hit
			var c := Vector2(24 + i * 41, y + 17)
			if hit: _strips.draw_circle(c, 20, UI.RED)
			_strips.draw_texture_rect(Reel.art(_hover_to if hit else strip[i].id), Rect2(c - Vector2(16, 16), Vector2(32, 32)), false)
		row += 1

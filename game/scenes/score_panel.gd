class_name ScorePanel
extends Control
## Left panel: where you are, what the House wants, and the running catch x mult.

const WATER := Rect2(30, 254, 332, 74)
var _title: Label
var _dive: Label
var _target: Label
var _banked: Label
var _catch: Label
var _mult: Label
var _coins: Label
var _boss: Label
var _boss_text: Label
var _pips := Node2D.new()
var _fill := 0.0
var _fill_to := 0.0
var _shown := 0.0
var _bank := 0.0
var _goal := 0
var _dive_n := 0
var _time := 0.0
var _redraw := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := UI.patch(preload("res://art/panel.png"), 48)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.put(self, back, Rect2(0, 0, 392, 752))
	_title = UI.put(self, UI.label("", 31, UI.GOLD), Rect2(0, 24, 392, 44))
	_dive = UI.put(self, UI.label("", 21, UI.CREAM, UI.BOLD), Rect2(0, 98, 392, 28))
	UI.put(self, UI.label("SCORE GOAL", 21, UI.CREAM, UI.BOLD), Rect2(0, 138, 392, 28))
	_target = UI.put(self, UI.label("", 66), Rect2(0, 162, 392, 84))
	var tube := Node2D.new()
	tube.draw.connect(_draw_tube.bind(tube))
	add_child(tube)
	_pips.draw.connect(_draw_pips)
	add_child(_pips)
	_banked = UI.put(self, UI.label("0", 34, Color.WHITE, UI.DISPLAY, 10), WATER)
	UI.put(self, UI.label("POINTS", 20, UI.CREAM, UI.BOLD), Rect2(30, 350, 150, 26))
	UI.put(self, UI.label("MULT", 20, UI.CREAM, UI.BOLD), Rect2(212, 350, 150, 26))
	for q: Array in [[30, Color("15766f")], [212, Color("a92519")]]:
		var box := Panel.new()
		var st := StyleBoxFlat.new()
		st.bg_color = q[1]
		st.set_corner_radius_all(14)
		st.border_color = (q[1] as Color).lightened(0.25)
		st.border_width_top = 4
		st.shadow_color = Color(0, 0, 0, 0.5)
		st.shadow_size = 6
		box.add_theme_stylebox_override("panel", st)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.put(self, box, Rect2(q[0], 380, 150, 88))
	_catch = UI.put(self, UI.label("0", 42), Rect2(30, 380, 150, 88))
	_mult = UI.put(self, UI.label("1", 42), Rect2(212, 380, 150, 88))
	UI.put(self, UI.label("x", 30, UI.GOLD), Rect2(180, 396, 32, 50))
	UI.put(self, UI.picture(Reel.art("doubloon")), Rect2(96, 492, 74, 74))
	_coins = UI.put(self, UI.label("0", 48, UI.GOLD), Rect2(176, 492, 110, 74))
	_boss = UI.put(self, UI.label("", 27, UI.RED), Rect2(20, 590, 352, 36))
	_boss_text = UI.put(self, UI.label("", 23, UI.CREAM, UI.BODY), Rect2(36, 626, 320, 96))
	_boss_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func set_dive(run: RunState) -> void:
	_dive_n = run.dive
	_title.text = RunState.DEPTH_NAMES[run.depth()]
	_dive.text = "DIVE %d OF %d" % [run.dive + 1, RunState.DIVES]
	_target.text = UI.number(run.target())
	UI.pop(_target, 1.4, 0.4)
	_bank = 0.0
	_shown = 0.0
	_goal = run.target()
	_fill_to = 0.0
	var b := run.boss()
	_boss.text = Rules.BOSSES[b].name if b else "NEXT: " + Rules.BOSSES[RunState.BOSS_ORDER[run.depth()]].name
	_boss.add_theme_color_override("font_color", UI.RED if b else Color("7f9a98"))
	_boss_text.text = Rules.BOSSES[b].text if b else "Dive %d. %s" % [run.depth() * 3 + 3, Rules.BOSSES[RunState.BOSS_ORDER[run.depth()]].text]
	_boss_text.modulate = Color.WHITE if b else Color(1, 1, 1, 0.6)


func set_coins(n: int) -> void:
	if _coins.text != str(n):
		_coins.text = str(n)
		UI.pop(_coins)


func set_score(c: float, m: float, quiet := false) -> void:
	var ct := UI.number(c)
	var mt := UI.mult(m)
	for p: Array in [[_catch, ct], [_mult, mt]]:
		if p[0].text == p[1]: continue
		p[0].text = p[1]
		p[0].add_theme_font_size_override("font_size", 42 if p[1].length() < 5 else 32)
		if not quiet: UI.pop(p[0], 1.35, 0.2)


func ghost(on: bool) -> void:
	for l: Label in [_catch, _mult]: l.modulate.a = 0.45 if on else 1.0


func set_banked(n: int, target: int) -> void:
	_bank = n
	_fill_to = clampf(float(n) / target, 0.0, 1.0)
	UI.pop(_banked, 1.5, 0.4)


func coin_spot() -> Vector2: return global_position + Vector2(133, 529)
func bank_spot() -> Vector2: return global_position + WATER.get_center()
func mult_spot() -> Vector2: return global_position + Vector2(196, 424)


func _process(dt: float) -> void:
	_time += dt
	_fill = lerpf(_fill, _fill_to, 1.0 - exp(-dt * 5.0))
	_shown = lerpf(_shown, _bank, 1.0 - exp(-dt * 9.0))
	if absf(_shown - _bank) < 1.0: _shown = _bank
	var t := "%s / %s" % [UI.number(_shown), UI.number(_goal)]
	if t != _banked.text:
		_banked.text = t
		_banked.add_theme_font_size_override("font_size", 32 if t.length() < 12 else 25)
	_redraw += dt
	if _redraw > 0.032:
		_redraw = 0.0
		get_child(_banked.get_index() - 2).queue_redraw()
		_pips.queue_redraw()


func _draw_pips() -> void:
	for i in RunState.DIVES:
		var p := Vector2(196 + (i - 4) * 34, 84)
		var boss := i % 3 == 2
		var r := 9.0 if boss else 6.0
		var c := UI.GOLD if i < _dive_n else (UI.RED if boss else Color("4a6b6b"))
		if i == _dive_n: _pips.draw_circle(p, r + 5.0 + sin(_time * 5.0), Color(1, 1, 1, 0.25))
		_pips.draw_circle(p, r, Color.WHITE if i == _dive_n else c)


func _draw_tube(n: Node2D) -> void:
	var r := WATER
	n.draw_rect(r, Color("03090c"))
	var w := r.size.x * _fill
	if w > 2.0:
		var full := _fill > 0.985
		var a := Color("ffab2e") if full else Color("1b8f8a")
		var pts := PackedVector2Array([r.position])
		for i in 13:
			var y := r.size.y * i / 12.0
			pts.append(r.position + Vector2(clampf(w + sin(y * 0.12 + _time * 5.0) * 4.0, 0, r.size.x), y))
		pts.append(r.position + Vector2(0, r.size.y))
		n.draw_colored_polygon(pts, a)
		n.draw_rect(Rect2(r.position, Vector2(w, 14)), Color(1, 1, 1, 0.16))
		for i in 7:
			var q := fposmod(_time * (0.2 + 0.05 * i) + i * 0.37, 1.0)
			n.draw_circle(r.position + Vector2(w * fposmod(i * 0.618, 1.0), r.size.y * (1.0 - q)), 2.0 + i % 3, Color(1, 1, 1, 0.3 * (1.0 - q)))
	n.draw_rect(r, Color("c08a34"), false, 4.0)

extends Node2D
## Runs the game: title, spin, shove, score, break a rule, shop, dive again.
## All rules live in core/. This file only decides what happens when, and makes it feel good.

enum { TITLE, READY, SPINNING, SHOVE, SCORING, RULE, SHOP, END }

var run: RunState
var state := TITLE
var speed := 1.0
var show_maths := false
var _result := {}
var _note := 0
var _pace := 1.0
var _picked := ""
var _menu_slot := -1
var _taught := {}
var _water: ShaderMaterial

var _action: BrassButton
var _hint: Label
var _tip: PanelContainer
var _tip_title: Label
var _tip_text: Label
var _bubble: PanelContainer
var _bubble_text: Label
var _menu: HBoxContainer
var _title: Control
var _end: Control
var _shade: ColorRect
var _bubble_tween: Tween
var coach: Coach
var _drawn_slow := 0.0

@onready var machine: Machine = $Machine
@onready var lever: Lever = $Lever
@onready var panel: ScorePanel = $ScorePanel
@onready var board: RuleBoard = $RuleBoard
@onready var shop: Shop = $Shop
@onready var overlay: Control = $Overlay
@onready var fx: FX = $FX


func _ready() -> void:
	_water = $Backdrop.material
	_build_overlay()
	lever.pulled.connect(_spin)
	machine.shove_requested.connect(_shove)
	machine.berth_clicked.connect(_open_menu)
	machine.berth_hovered.connect(_berth_tip)
	board.chosen.connect(_break_rule)
	board.hovered.connect(_rule_tip)
	shop.closed.connect(_leave_shop)
	shop.bought.connect(_on_bought)
	shop.refused.connect(func(why: String) -> void: say(why))
	shop.visible = false
	run = RunState.new()
	_sync_strips()
	_enter_title()
	var args := OS.get_cmdline_user_args()
	var tools := {"--demo": "res://tools/demo.gd", "--test": "res://tools/input_test.gd"}
	if args and tools.has(args[0]):
		var d: Node = load(tools[args[0]]).new()
		d.main = self
		add_child(d)


# ---------------------------------------------------------------- building the overlay

func _build_overlay() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0.0, 0.02, 0.04, 0.72)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.put(self, _shade, Rect2(0, 0, 1920, 1080))
	move_child(_shade, board.get_index())
	_shade.modulate.a = 0.0

	_action = BrassButton.make("SPIN", "red", 46, "SPACE")
	UI.put(overlay, _action, Rect2(1516, 800, 384, 136))
	_action.pressed.connect(_on_action)
	_hint = UI.put(overlay, UI.label("", 22, UI.CREAM, UI.BOLD, 8), Rect2(1506, 938, 402, 60))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var x := 22.0
	var y := 786.0
	for q: Array in [["HOW TO PLAY", _help, ""], ["SOUND", _toggle_mute, "ON"], ["SPEED", _toggle_speed, "x1"], ["PREVIEW", _toggle_maths, "OFF"]]:
		var b := BrassButton.make(q[0], "teal", 17, q[2])
		UI.put(overlay, b, Rect2(x, y, 186, 74))
		b.plate.modulate = Color(0.75, 0.85, 0.85)
		b.pressed.connect((q[1] as Callable).bind(b))
		x += 192.0
		if x > 300.0:
			x = 22.0
			y += 82.0

	var tip := _box(Color("0a1c22f2"), UI.GOLD)
	_tip = tip[0]
	_tip_title = UI.label("", 24, UI.GOLD)
	_tip_text = UI.label("", 23, UI.CREAM, UI.BODY)
	for l: Label in [_tip_title, _tip_text]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tip[1].add_child(l)
	_tip.visible = false

	var talk := _box(Color("f6e2b8"), Color("54180f"))
	_bubble = talk[0]
	_bubble_text = UI.label("", 25, Color("54180f"), UI.BOLD)
	talk[1].add_child(_bubble_text)
	_bubble.visible = false

	_menu = HBoxContainer.new()
	overlay.add_child(_menu)
	for q: Array in [["<", 74.0], ["SELL", 170.0], [">", 74.0]]:
		var b := BrassButton.make(q[0], "red" if q[0] == "SELL" else "teal", 24)
		b.custom_minimum_size = Vector2(q[1], 74)
		b.pressed.connect(_menu_pick.bind(q[0]))
		_menu.add_child(b)
	_menu.visible = false
	coach = Coach.new()
	add_child(coach)


func _help(_b: BrassButton) -> void: coach.toggle_page()


func _box(bg: Color, border: Color) -> Array:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(4)
	st.set_corner_radius_all(16)
	st.set_content_margin_all(14)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 10
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(p)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	return [p, v]


func _toggle_mute(b: BrassButton) -> void: b.set_text("SOUND", "OFF" if Audio.toggle_mute() else "ON")


func _toggle_speed(b: BrassButton) -> void:
	speed = 1.0 if speed > 1.5 else 2.0
	b.set_text("SPEED", "x%d" % int(speed))


func _toggle_maths(b: BrassButton) -> void:
	show_maths = not show_maths
	b.set_text("PREVIEW", "ON" if show_maths else "OFF")
	if state == SHOVE: _read_reels()


# ---------------------------------------------------------------- title

func _enter_title() -> void:
	state = TITLE
	for n: CanvasItem in [panel, board, _action, _hint, lever]: n.visible = false
	for i in overlay.get_child_count():
		if overlay.get_child(i) is BrassButton: overlay.get_child(i).visible = false
	machine.visible = false
	machine.eye.asleep = true
	# on the title the arms reach in from off screen; later they hide behind the cabinet
	var poses := [[Vector2(-60, 1010), -0.35, -1.5, 860.0], [Vector2(-50, 420), -0.1, -1.9, 560.0], [Vector2(1980, 1010), PI + 0.35, 1.5, 860.0], [Vector2(1970, 330), PI + 0.1, 1.9, 600.0]]
	for i in 4:
		var limb: Tentacle = $Limbs.get_child(i)
		limb.set_meta("home", [limb.position, limb.angle, limb.curl, limb.length])
		limb.position = poses[i][0]
		limb.angle = poses[i][1]
		limb.curl = poses[i][2]
		limb.length = poses[i][3]
	_title = Control.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_title)
	var logo := UI.picture(preload("res://art/logo.png"))
	UI.put(_title, logo, Rect2(430, 70, 1060, 480))
	logo.pivot_offset = Vector2(530, 240)
	var t := logo.create_tween().set_loops()
	t.tween_property(logo, "rotation", 0.014, 2.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(logo, "rotation", -0.014, 2.2).set_trans(Tween.TRANS_SINE)
	UI.put(_title, UI.label("A slot machine with six rules. Break them.", 40, UI.CREAM, UI.BOLD, 12), Rect2(460, 556, 1000, 60))
	var b := BrassButton.make("DIVE IN", "red", 56)
	UI.put(_title, b, Rect2(740, 660, 440, 150))
	b.pressed.connect(_begin)
	var h := BrassButton.make("HOW TO PLAY", "teal", 26)
	UI.put(_title, h, Rect2(810, 822, 300, 84))
	h.pressed.connect(coach.toggle_page)
	_warm_up()
	UI.put(_title, UI.label("No real money, ever. Just a grumpy cephalopod.", 24, Color(1, 1, 1, 0.75), UI.BODY, 8), Rect2(560, 920, 800, 40))


func _begin() -> void:
	if state != TITLE: return
	Audio.start_music()
	Audio.play("roar", 1.1, -4.0)
	var old := _title
	var t := create_tween()
	t.tween_property(old, "position:y", -1100.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(old.queue_free)
	fx.bubble_rush = 1.0
	await _wait(0.55)
	machine.visible = true
	lever.visible = true
	for limb: Tentacle in $Limbs.get_children():
		var h: Array = limb.get_meta("home")
		var lt := limb.create_tween()
		lt.tween_property(limb, "length", 20.0, 0.3)
		lt.tween_callback(func() -> void:
			limb.position = h[0]
			limb.angle = h[1]
			limb.curl = h[2])
		lt.tween_interval(0.6)
		lt.tween_property(limb, "length", h[3], 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for n: Node2D in [machine, lever]:
		n.modulate.a = 1.0
	var from := Vector2(0, 1150)
	machine._space.position += from
	lever.position = from
	var up := create_tween().set_parallel()
	up.tween_property(machine._space, "position", -Machine.HINGE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(lever, "position", Vector2.ZERO, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(0.7)
	fx.bubble_rush = 0.0
	machine.shake(16.0)
	Audio.play("stop", 0.7)
	_slide_in(panel, Vector2(-460, 0))
	_slide_in(board, Vector2(460, 0))
	for i in overlay.get_child_count():
		if overlay.get_child(i) is BrassButton: overlay.get_child(i).visible = true
	_hint.visible = true
	machine.eye.asleep = false
	_new_run()


func _slide_in(c: Control, from: Vector2) -> void:
	c.visible = true
	var home := c.position
	c.position = home + from
	create_tween().tween_property(c, "position", home, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _new_run(run_seed := 0) -> void:
	run = RunState.new(run_seed)
	coach.active = not _taught.has("done")
	run.teaching = coach.active
	board.reset()
	machine.set_trinkets(run.trinkets)
	_water.set_shader_parameter("depth", 0.0)
	_water.set_shader_parameter("gloom", 0.0)
	_sync_strips()
	_start_dive()


func _sync_strips() -> void:
	for c in 5:
		machine.reels[c].strip = run.strips[c]
		machine.reels[c].pos = run.stops[c]


# ---------------------------------------------------------------- a dive

func _start_dive() -> void:
	run.start_dive()
	state = SPINNING
	panel.set_dive(run)
	panel.set_coins(run.coins)
	panel.set_score(0, 1, true)
	panel.set_banked(0, run.target())
	machine.spins_left = run.spins
	machine.risk = 0.0
	machine.lines = []
	create_tween().tween_method(func(v: float) -> void: _water.set_shader_parameter("depth", v), _water.get_shader_parameter("depth") if _water.get_shader_parameter("depth") != null else 0.0, float(run.depth()), 1.5)
	var boss := run.boss()
	Audio.boss(boss != "")
	if boss:
		_banner(Rules.BOSSES[boss].name, "The House adds a rule", UI.RED)
		Audio.play("roar")
		machine.eye.enrage(3.0)
		machine.shake(18.0)
		_agitate(1.5)
		if boss == "grip": machine.grip(true)
		if boss == "mend" and run.mended:
			await _wait(0.9)
			board.mend_rule(run.mended, true)
			Audio.play("boom", 1.3)
			machine.shake(12.0)
			say("I fixed that. You're welcome.")
	else:
		_banner("DIVE %d" % (run.dive + 1), "Catch %s in %d spins" % [UI.number(run.target()), run.spins], UI.GOLD)
	await _wait(1.1)
	if coach.active and run.dive == 0:
		coach.show_card("YOUR GOAL", "Score %d or more. You have %d spins to get there." % [run.target(), run.spins], Vector2(430, 200), Rect2(24, 158, 372, 190), true)
		await coach.acknowledged
	_ready_to_spin()
	if coach.active and run.dive == 0:
		coach.show_card("SPIN THE REELS", "Click SPIN, press Space, or drag the red ball down.", Vector2(1290, 470), Rect2(1524, 806, 368, 122))


func _ready_to_spin() -> void:
	state = READY
	lever.enabled = true
	machine.can_shove = false
	machine.bulb_mode = "idle"
	machine.eye.set_hope(0.0)
	_action.enabled = true
	_action.set_text("SPIN", "SPACE")
	_hint.text = "Pull the arm"


## After the first spin: what a line is, and the shove that makes one.
func _coach_shove() -> void:
	if not coach.active or not _teach("shove"): return
	var m := run.best_shove()
	var arrow := Rect2(568 + 150 * m[0] - 30 + (64 if m[1] > 0 else 0), 804, 60, 60)
	coach.show_card("ALMOST A LINE", "3 of the same in a row pays, starting from the left reel. Click the glowing arrow to move this reel one step.", Vector2(1290 if m[0] < 4 else 40, 470), arrow)


func _coach_score() -> void:
	if not coach.active or not _teach("score"): return
	if _result.total > 0:
		coach.show_card("THAT'S A LINE", "Press SCORE to bank it. You could shove again, but the needle at the top left shows the risk: if the machine tilts, you lose this spin.", Vector2(1290, 440), Rect2(1524, 806, 368, 122))
	else:
		coach.show_card("NO LINE YET", "Shove again if you like, but now it can tilt and lose the spin. Or press SCORE to move on.", Vector2(1290, 440), Rect2(1524, 806, 368, 122))


## Draws the machine and every big letter once behind the loading screen, so the first dive
## doesn't stop to compile shaders and build glyphs.
func _warm_up() -> void:
	machine.visible = true
	machine.modulate.a = 0.02
	var ink := Node2D.new()
	ink.modulate.a = 0.02
	add_child(ink)
	for q: Array in [[120, 30], [64, 18], [78, 24], [44, 14], [64, 14], [38, 14], [34, 14], [66, 0], [42, 0], [32, 10], [27, 0]]:
		var l := UI.label("ABCDEFGHIKLMNOPRSTUVWY 0123456789+x!,./", q[0], Color.WHITE, UI.DISPLAY, q[1])
		ink.add_child(l)
	fx.ring(Vector2(960, 500), Color(1, 1, 1, 0.02), 10.0)
	fx.sparks(Vector2(-300, -300), Color.WHITE, 2)
	for i in 4: await get_tree().process_frame
	ink.queue_free()
	if state == TITLE: machine.visible = false
	machine.modulate.a = 1.0


## If the browser can't keep up (no graphics acceleration, old laptop), drop the costly water.
func _process(dt: float) -> void:
	if Time.get_ticks_msec() < 4000 or _drawn_slow < 0.0: return
	_drawn_slow = _drawn_slow + dt if Engine.get_frames_per_second() < 42.0 else 0.0
	if _drawn_slow > 2.5:
		_drawn_slow = -1.0
		_water.set_shader_parameter("simple", true)


func _on_action() -> void:
	if state == READY: lever.pull()
	elif state == SHOVE: _score()


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo or coach.waiting: return
	if e.keycode == KEY_SPACE or e.keycode == KEY_ENTER:
		if state == TITLE: _begin()
		elif _action.enabled and _action.visible: _on_action()
	elif state == SHOVE and e.keycode >= KEY_1 and e.keycode <= KEY_5:
		_shove(e.keycode - KEY_1, -1 if e.shift_pressed else 1)


func _spin() -> void:
	if state != READY: return
	state = SPINNING
	coach.hide_card()
	_close_menu()
	_action.enabled = false
	_hint.text = ""
	run.spin()
	machine.spins_left = run.spins
	machine.risk = 0.0
	machine.lines = []
	machine.bulb_mode = "spin"
	machine.kick(0.10)
	panel.set_score(0, 1, true)
	panel.ghost(false)
	for c in 5:
		var r := machine.reels[c]
		r.dim = 0.0
		r.lit = [false, false, false]
		r.ink = [0.0, 0.0, 0.0]
		r.spin()
	await _wait(0.55)
	for c in 5:
		# slow the last reels down only when a line is really building
		if c >= 3 and _building(c):
			machine.bulb_mode = "hope"
			machine.eye.set_hope(0.5 + 0.2 * (c - 2))
			Audio.play("riser", 1.0 + 0.15 * (c - 3), -6.0)
			await _wait(0.75)
			machine.bulb_mode = "spin"
		machine.reels[c].stop(run.stops[c])
		await machine.reels[c].landed
		machine.kick(0.05 if c % 2 else -0.05)
		machine.shake(3.0)
		for v in run.inked:
			if v.x == c:
				_ink(v, 1.0)
				Audio.play("splash", 1.2)
	await _wait(0.12)
	state = SHOVE
	machine.can_shove = true
	_action.enabled = true
	_action.set_text("SCORE", "SPACE")
	_read_reels()
	_coach_shove()


## True if any payable line is still alive after the first `stopped` reels.
func _building(stopped: int) -> bool:
	for l: Dictionary in Scorer.find_lines(run.grid(), run.broken):
		if l.cells[0].x + stopped <= 5 and l.cells.size() >= stopped and l.cells[0].x == 0: return true
	return false


func _ink(v: Vector2i, to: float) -> void:
	var r := machine.reels[v.x]
	create_tween().tween_method(func(q: float) -> void: r.ink[v.y] = q, r.ink[v.y], to, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Shows what the reels say right now: lit lines, the risk needle, and how wide the eye opens.
func _read_reels() -> void:
	_result = run.evaluate()
	var visible_lines := []
	for c in 5: machine.reels[c].lit = [false, false, false]
	for l: Dictionary in _result.lines:
		if l.cells.any(func(v: Vector2i) -> bool: return run.inked.has(v)): continue
		visible_lines.append(l.cells)
		for v: Vector2i in l.cells: machine.reels[v.x].lit[v.y] = true
	machine.lines = visible_lines
	machine.line_heat = 0.0
	for r in machine.reels: r.dim = 0.35 if visible_lines else 0.0
	machine.risk = run.risk()
	var need := float(maxi(1, run.target() - run.banked))
	machine.eye.set_hope(_result.total / need)
	machine.bulb_mode = "hope" if _result.total >= need else "idle"
	machine.nudge_hint = -1
	if run.dive == 0 and run.shoves == 0:
		var m := run.best_shove()
		if m: machine.nudge_hint = m[0] * 2 + (0 if m[1] < 0 else 1)
	panel.ghost(true)
	if show_maths: panel.set_score(_result.catch, _result.mult, true)
	else: panel.set_score(0, 1, true)
	if run.tilted: _hint.text = "TILTED"
	elif _result.total >= need: _hint.text = "Enough to clear the dive! Press SCORE."
	elif run.risk() > 0.0: _hint.text = "Next shove: %d%% chance to tilt" % roundi(run.risk() * 100)
	else: _hint.text = "Move a reel with the arrows (first one is free), or press SCORE."


func _shove(col: int, dir: int) -> void:
	if state != SHOVE or not run.can_shove(col): return
	var tilt := run.shove(col, dir)
	machine.reels[col].shove(dir)
	Audio.play("shove", 1.0 + 0.08 * run.shoves)
	machine.kick(0.55 * (1.0 if col > 2 else -1.0) * (1.0 + 0.2 * run.shoves))
	machine.shake(5.0 + 3.0 * run.shoves)
	fx.bubbles(Vector2(600 + 150 * col, 800), 6)
	machine.eye.blink()
	if tilt:
		coach.hide_card()
		await _tilt()
		return
	_read_reels()
	_coach_score()


func _tilt() -> void:
	state = SCORING
	_action.enabled = false
	machine.can_shove = false
	machine.risk = 1.0
	Audio.play("tilt")
	Audio.play("roar", 1.25, -3.0)
	machine.bulb_mode = "tilt"
	machine.kick(1.9)
	machine.shake(26.0)
	machine.eye.enrage(2.0)
	_agitate(1.4)
	var pays := run.broken.has("tilt")
	_banner("TILT!", "It pays double now" if pays else "The spin is lost", UI.GOLD if pays else UI.RED)
	if not pays:
		create_tween().tween_method(func(v: float) -> void: _water.set_shader_parameter("gloom", v), 0.8, 0.0, 1.3)
		machine.lines = []
		say(["Hands OFF.", "Every time. Every single time.", "I felt that in my gills."].pick_random())
	await _wait(1.0)
	_score()


# ---------------------------------------------------------------- scoring playback

func _score() -> void:
	state = SCORING
	coach.hide_card()
	_action.enabled = false
	machine.can_shove = false
	_hint.text = ""
	_result = run.evaluate()
	panel.ghost(false)
	panel.set_score(0, 1, true)
	for r in machine.reels:
		r.lit = [false, false, false]
		r.dim = 0.45 if _result.total > 0 else 0.0
	machine.lines = []
	_note = 0
	_pace = 1.0
	if _result.total == 0:
		machine.eye.set_hope(0.0)
		if not run.tilted:
			fx.popup(Vector2(900, 540), "NOTHING", Color("9db7b5"), 64)
			Audio.play("stop", 0.6)
			await _wait(0.55)
	else:
		machine.bulb_mode = "win"
		for v in run.inked:
			_ink(v, 0.0)
			fx.sparks(machine.cell_screen(v), Color(0.5, 0.3, 0.9), 6, 200.0)
		for e: Dictionary in _result.events: await _play_event(e)
		await _slam()
	run.bank(_result)
	panel.set_banked(run.banked, run.target())
	panel.set_coins(run.coins)
	machine.lines = []
	for r in machine.reels:
		r.lit = [false, false, false]
		r.dim = 0.0
	await _wait(0.45)
	if run.cleared(): _cleared()
	elif run.spins <= 0: _lost()
	else: _ready_to_spin()


func _play_event(e: Dictionary) -> void:
	var beat := 0.20 * _pace
	match e.t:
		"line":
			machine.lines = [e.cells]
			machine.line_heat = 1.0
			for r in machine.reels: r.lit = [false, false, false]
			for v: Vector2i in e.cells: machine.reels[v.x].lit[v.y] = true
			if e.slot >= 0:
				machine.hop_berth(e.slot)
				fx.popup(machine.berth_screen(e.slot) - Vector2(0, 80), "AGAIN!", UI.GOLD, 38)
			Audio.note(_note, "chime", -4.0)
			beat *= 0.7
		"coin":
			fx.coins(machine.cell_screen(e.cells[0]), panel.coin_spot(), 1)
			Audio.play("coin")
			beat *= 0.4
		"boom":
			var at := machine.cell_screen(e.cells[0])
			Audio.play("boom")
			fx.shards(at, Color("6d736a"), 14)
			fx.ring(at, Color(1, 0.5, 0.2))
			machine.shake(14.0)
		"catch", "mult", "times":
			var at := Vector2(900, 540)
			if e.slot >= 0:
				machine.hop_berth(e.slot)
				at = machine.berth_screen(e.slot) - Vector2(0, 84)
			elif e.cells.size() == 1:
				at = machine.cell_screen(e.cells[0]) - Vector2(0, 30)
				machine.reels[e.cells[0].x].hop(e.cells[0].y)
			elif e.cells.size() > 1:
				at = machine.cell_screen(e.cells[e.cells.size() / 2]) - Vector2(0, 58)
				for v: Vector2i in e.cells: machine.reels[v.x].hop(v.y, 0.6)
			var big: bool = e.t == "times"
			var text: String = "x" + UI.mult(e.amount) if big else "+%d" % e.amount
			var tone := UI.TEAL.lightened(0.35) if e.t == "catch" else Color("ff6a4d")
			if e.label: fx.popup(at - Vector2(0, 52), e.label, UI.GOLD, 34 + 8 * mini(e.cells.size(), 5))
			fx.popup(at, text, tone, 64 if big else 44)
			fx.sparks(at, tone, 26 if big else 8, 620.0 if big else 320.0)
			if big:
				Audio.play("times", minf(1.6, 0.9 + 0.05 * _note))
				machine.shake(12.0)
				machine.kick(0.35)
				beat *= 1.5
			else:
				Audio.note(_note, "mult" if e.t == "mult" else "chime")
				machine.shake(2.0 + _note * 0.3)
			_note += 1
			panel.set_score(e.catch, e.mult)
	_pace = maxf(0.34, _pace * 0.955)
	await _wait(beat)


## Catch and mult crash together and fly into the tube.
func _slam() -> void:
	await _wait(0.22)
	var share: float = _result.total / float(run.target())
	var from := panel.mult_spot()
	var l := UI.label(UI.number(_result.total), 64, Color.WHITE, UI.DISPLAY, 18)
	UI.put(overlay, l, Rect2(from - Vector2(260, 60), Vector2(520, 120)))
	l.pivot_offset = Vector2(260, 60)
	var grow := clampf(1.0 + share, 1.0, 2.1)
	Audio.play("times", clampf(1.1 - share * 0.25, 0.7, 1.1))
	fx.ring(from, UI.GOLD, 160.0 + 160.0 * minf(share, 2.0))
	fx.sparks(from, UI.GOLD, 24 + int(30 * minf(share, 2.0)), 700.0)
	machine.shake(6.0 + 20.0 * minf(share, 1.0))
	var center := Vector2(900, 540)
	var t := l.create_tween()
	l.scale = Vector2(0.4, 0.4)
	if share >= 0.5:
		# big ones earn the middle of the screen
		t.tween_property(l, "position", center - Vector2(260, 60), 0.22 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(l, "scale", Vector2.ONE * grow * 1.3, 0.22 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		create_tween().tween_method(func(v: float) -> void: _water.set_shader_parameter("surge", v), minf(share, 1.0), 0.0, 1.4)
	else:
		t.tween_property(l, "scale", Vector2.ONE, 0.16 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval((0.5 if share >= 0.5 else 0.2) / speed)
	t.tween_property(l, "position", panel.bank_spot() - Vector2(260, 60), 0.24 / speed).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(l, "scale", Vector2(0.45, 0.45), 0.24 / speed)
	await t.finished
	l.queue_free()
	fx.sparks(panel.bank_spot(), UI.GOLD, 20)
	Audio.play("splash")
	if share >= 1.0: say(["That was an accident.", "Beginner's luck.", "Put that back.", "Who taught you that?"].pick_random())


# ---------------------------------------------------------------- between dives

func _cleared() -> void:
	state = SCORING
	Audio.play("win")
	Audio.boss(false)
	fx.shower(70 if run.boss() else 34)
	machine.bulb_mode = "win"
	machine.eye.enrage(1.0)
	machine.grip(false)
	create_tween().tween_method(func(v: float) -> void: _water.set_shader_parameter("surge", v), 1.0, 0.0, 2.2)
	var p := run.payout()
	var parts := "+%d for the dive" % p.dive
	if p.spins: parts += "   +%d unused spins" % p.spins
	if p.interest: parts += "   +%d interest" % p.interest
	_banner("CLEARED", parts, UI.GOLD, 1.0)
	fx.coins(Vector2(900, 480), panel.coin_spot(), mini(12, p.dive + p.spins + p.interest))
	var mended := run.mended
	var pick := run.breaks_rule_after()
	run.finish_dive()
	if mended: board.mend_rule(mended, false)
	for i in 3: get_tree().create_timer((0.5 + 0.12 * i) / speed).timeout.connect(func() -> void: Audio.play("coin", 1.0 + 0.1 * i))
	await _wait(1.6)
	panel.set_coins(run.coins)
	machine.bulb_mode = "idle"
	if run.is_won():
		_finish(true)
		return
	if pick and run.rule_offers():
		await _offer_rules()
	_open_shop()


func _offer_rules() -> void:
	state = RULE
	_picked = ""
	_action.visible = false
	_hint.text = ""
	board.offer(run.rule_offers())
	create_tween().tween_property(_shade, "modulate:a", 1.0, 0.4)
	var head := UI.label("BREAK A RULE", 78, UI.GOLD, UI.DISPLAY, 24)
	UI.put(overlay, head, Rect2(350, 380, 1000, 120))
	UI.pop(head, 0.4, 0.5)
	var sub := UI.label("Pick a plate on the wall. It stays broken all run.", 32, UI.CREAM, UI.BOLD, 10)
	UI.put(overlay, sub, Rect2(350, 496, 1000, 50))
	say("Don't you dare.")
	if coach.active and _teach("rule"):
		coach.show_card("BREAK A RULE", "These rules hold you back. Point at a bright plate to see what you get, then click one to break it for good.", Vector2(560, 600), Rect2(1524, 104, 368, 646))
	machine.eye.target_override = board.global_position + Vector2(200, 380)
	while _picked == "": await get_tree().process_frame
	head.queue_free()
	sub.queue_free()
	_tip.visible = false
	create_tween().tween_property(_shade, "modulate:a", 0.0, 0.6)
	await _wait(1.3)
	machine.eye.target_override = Vector2.INF
	_action.visible = true


func _break_rule(id: String) -> void:
	if state != RULE or _picked != "": return
	_picked = id
	coach.hide_card()
	run.broken[id] = true
	board.offer([])
	board.break_rule(id)
	var at := board.center_of(id)
	Audio.play("crack")
	Audio.play("roar", 0.95)
	fx.shards(at, Color("d9c79a"), 40)
	fx.ring(at, UI.TEAL, 300.0)
	fx.sparks(at, UI.TEAL, 40, 800.0)
	machine.shake(24.0)
	machine.kick(0.9)
	machine.eye.enrage(2.2)
	_agitate(1.6)
	say({"left": "Left to right! It's how READING works!", "three": "Two?! Two is just... two!", "straight": "Lines are STRAIGHT. That's what lines ARE.", "barnacle": "Those are my barnacles.", "once": "You can't be paid twice! ...Can you?", "tilt": "No. No no no. Tilting is BAD."}[id], 3.0)


func _open_shop() -> void:
	state = SHOP
	_action.enabled = false
	_hint.text = "Click a charm to move or sell it"
	shop.open(run)
	_bubble.visible = false
	shop.visible = true
	var home := Vector2(450, 30)
	shop.position = home - Vector2(0, 950)
	create_tween().tween_property(shop, "position", home, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.play("bubble", 0.8)
	if coach.active and _teach("shop"):
		await _wait(0.7)
		coach.show_card("THE SHOP", "Spend your coins here. The top cards are charms: they sit on the machine and boost every spin. The lower cards swap a weak symbol for a better one on all five reels.", Vector2(1370, 420), Rect2(486, 122, 828, 462), true)
		await coach.acknowledged
		coach.show_card("THEN DIVE", "Press DIVE when you're ready. The next goal is higher. Every third dive has a boss.", Vector2(1370, 560), Rect2(872, 712, 426, 96))


func _on_bought(at: Vector2) -> void:
	Audio.play("buy")
	fx.sparks(at, UI.GOLD, 20)
	fx.bubbles(at, 12)
	panel.set_coins(run.coins)
	machine.set_trinkets(run.trinkets)
	if run.trinkets: machine.hop_berth(run.trinkets.size() - 1)
	_sync_strips()


func _leave_shop() -> void:
	if state != SHOP or coach.waiting: return
	state = SPINNING
	coach.hide_card()
	coach.active = false
	_taught["done"] = true
	_close_menu()
	_hint.text = ""
	panel.set_coins(run.coins)
	var t := create_tween()
	t.tween_property(shop, "position:y", -950.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: shop.visible = false)
	fx.bubble_rush = 1.0
	Audio.play("splash", 0.7)
	await _wait(0.8)
	fx.bubble_rush = 0.0
	_start_dive()


# ---------------------------------------------------------------- endings

func _lost() -> void:
	coach.hide_card()
	state = SCORING
	machine.eye.enrage(0.0)
	Audio.play("lose")
	Audio.boss(false)
	machine.grip(false)
	create_tween().tween_method(func(v: float) -> void: _water.set_shader_parameter("gloom", v), 0.0, 1.0, 1.2)
	say("The House always swims.")
	await _wait(1.3)
	_finish(false)


func _finish(won: bool) -> void:
	state = END
	_action.visible = false
	_end = Control.new()
	UI.put(overlay, _end, Rect2(0, 0, 1920, 1080))
	var back := UI.patch(preload("res://art/panel.png"), 48)
	UI.put(_end, back, Rect2(500, 210, 800, 600))
	UI.put(_end, UI.label("YOU BROKE THE HOUSE" if won else "SUNK", 54 if won else 90, UI.GOLD if won else UI.RED), Rect2(500, 246, 800, 110))
	var rows := [["Dives cleared", "%d of %d" % [run.dive, RunState.DIVES]], ["Best spin", UI.number(run.best_spin)], ["Rules broken", "%d of 6" % run.broken.size()]]
	if not won: rows.insert(1, ["Short by", UI.number(run.target() - run.banked)])
	for i in rows.size():
		UI.put(_end, UI.label(rows[i][0], 32, UI.CREAM, UI.BODY), Rect2(580, 380 + 58 * i, 320, 50)).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		UI.put(_end, UI.label(rows[i][1], 38, Color.WHITE), Rect2(880, 380 + 58 * i, 340, 50)).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var b := BrassButton.make("DIVE AGAIN", "red", 42)
	UI.put(_end, b, Rect2(700, 650, 400, 120))
	b.pressed.connect(func() -> void:
		_end.queue_free()
		_action.visible = true
		_new_run())
	_end.position.y = -900
	create_tween().tween_property(_end, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if won:
		fx.shower(140)
		Audio.play("win", 0.9)
		say("Fine. FINE. Take the lot.", 6.0)


# ---------------------------------------------------------------- small talk, tips, menus

func say(text: String, time := 2.6) -> void:
	if _bubble_tween: _bubble_tween.kill()
	_bubble_text.text = text
	var wide := UI.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	_bubble_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > 380.0 else TextServer.AUTOWRAP_OFF
	_bubble_text.custom_minimum_size.x = minf(wide + 4.0, 380.0)
	_bubble_text.size = Vector2(_bubble_text.custom_minimum_size.x, 0)
	_bubble.visible = true
	_bubble.reset_size()
	_bubble.reset_size.call_deferred()
	_bubble.position = Vector2(1032, 34)
	_bubble.pivot_offset = Vector2(0, 40)
	_bubble.modulate.a = 1.0
	_bubble.scale = Vector2(0.3, 0.3)
	Audio.play("bubble", randf_range(0.6, 0.8), -4.0)
	_bubble_tween = create_tween()
	_bubble_tween.tween_property(_bubble, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bubble_tween.tween_interval(time)
	_bubble_tween.tween_property(_bubble, "modulate:a", 0.0, 0.3)
	_bubble_tween.tween_callback(func() -> void: _bubble.visible = false)


func _teach(key: String) -> bool:
	if _taught.has(key): return false
	_taught[key] = true
	return true


func _banner(text: String, sub: String, color: Color, hold := 0.9) -> void:
	var c := Control.new()
	UI.put(overlay, c, Rect2(400, 430, 1000, 200))
	UI.put(c, UI.label(text, 120, color, UI.DISPLAY, 30), Rect2(0, 0, 1000, 140))
	UI.put(c, UI.label(sub, 38, UI.CREAM, UI.BOLD, 14), Rect2(0, 136, 1000, 50))
	c.pivot_offset = Vector2(500, 100)
	c.scale = Vector2(2.2, 2.2)
	c.modulate.a = 0.0
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(c, "modulate:a", 1.0, 0.12)
	t.tween_interval(hold / speed)
	t.tween_property(c, "position:y", 330.0, 0.25).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(c, "modulate:a", 0.0, 0.25)
	t.tween_callback(c.queue_free)


func _show_tip(title: String, text: String, at: Vector2) -> void:
	_tip_title.text = title
	_tip_text.text = text
	_tip.visible = true
	_tip.reset_size()
	_tip.position = Vector2(clampf(at.x - _tip.size.x / 2, 10, 1910 - _tip.size.x), at.y - _tip.size.y)


func _berth_tip(slot: int) -> void:
	_tip.visible = slot >= 0 and slot < run.trinkets.size()
	if _tip.visible:
		var d: Dictionary = Trinkets.DATA[run.trinkets[slot]]
		_show_tip(d.name, d.text, machine.berth_screen(slot) - Vector2(0, 150 if _menu.visible else 68))


func _rule_tip(id: String) -> void:
	_tip.visible = id != "" and (id in board.offers or run.broken.has(id))
	if _tip.visible:
		var at := board.center_of(id)
		_show_tip(Rules.DATA[id].broken, Rules.DATA[id].tip, Vector2(at.x, at.y - 52))
		if id in board.offers: _tip.position = Vector2(1490 - _tip.size.x, at.y - _tip.size.y / 2)


func _open_menu(slot: int) -> void:
	if slot >= run.trinkets.size() or state not in [SHOP, READY]: return
	_menu_slot = slot
	(_menu.get_child(1) as BrassButton).set_text("SELL %d" % Trinkets.sell_price(run.trinkets[slot]))
	_menu.visible = true
	_menu.reset_size()
	_menu.position = machine.berth_screen(slot) - Vector2(_menu.size.x / 2, 142)
	Audio.play("click")


func _close_menu() -> void:
	_menu.visible = false
	_menu_slot = -1
	_tip.visible = false


func _menu_pick(what: String) -> void:
	var s := _menu_slot
	if s < 0: return
	if what == "SELL":
		run.sell(s)
		Audio.play("coin")
		fx.coins(machine.berth_screen(s), panel.coin_spot(), 2)
		_close_menu()
	else:
		var to := s + (-1 if what == "<" else 1)
		if to < 0 or to >= run.trinkets.size(): return
		var x: String = run.trinkets[s]
		run.trinkets[s] = run.trinkets[to]
		run.trinkets[to] = x
		_open_menu(to)
	machine.set_trinkets(run.trinkets)
	panel.set_coins(run.coins)
	if shop.visible: shop.refresh()


func _agitate(v: float) -> void:
	for t: Tentacle in $Limbs.get_children(): t.agitation = v


func _wait(t: float) -> Signal:
	return get_tree().create_timer(t / speed).timeout

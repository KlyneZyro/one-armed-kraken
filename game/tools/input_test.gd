extends Node
## Plays the opening with real mouse and key events and checks each screen reacts.
##   godot --path . -- --test

var main: Node2D
var _failed := 0


func _ready() -> void: _run()
func _w(t: float) -> Signal: return get_tree().create_timer(t).timeout


func _check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: _failed += 1


## `-- --test shots` also saves what each step looks like.
func _shot(what: String) -> void:
	if not OS.get_cmdline_user_args().has("shots"): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % what)


func _move(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	get_viewport().push_input(m, true)


func _button(p: Vector2, down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = down
	b.position = p
	b.global_position = p
	get_viewport().push_input(b, true)


func _click(p: Vector2) -> void:
	_move(p)
	await get_tree().process_frame
	_button(p, true)
	await get_tree().process_frame
	_button(p, false)


func _until(state: int, limit := 12.0) -> bool:
	while main.state != state and limit > 0.0:
		await _w(0.1)
		limit -= 0.1
	return main.state == state


## Waits for a tutorial card with a GOT IT button and clicks it.
func _got_it() -> void:
	for i in 60:
		if main.coach.waiting: break
		await _w(0.1)
	await _w(0.4)
	await _click(main.coach._ok.get_global_rect().get_center())
	await _w(0.1)


func _run() -> void:
	await _w(0.5)
	await _click(Vector2(960, 864))
	_check("HOW TO PLAY opens from the title", main.coach._page != null)
	await _shot("page")
	await _click(Vector2(960, 925))
	_check("GOT IT closes it", main.coach._page == null)
	await _click(Vector2(960, 765))
	await _got_it()
	_check("DIVE IN starts a run", await _until(1))
	await _w(0.4)
	await _shot("spin")
	await _click(Vector2(1700, 865))
	_check("SPIN button reaches the shove phase", await _until(3))
	var hint: int = main.machine.nudge_hint
	_check("the first spin needs exactly one shove", hint >= 0 and main.run.evaluate().total == 0)
	await _w(0.6)
	await _shot("shove")
	var stops: Array = main.run.stops.duplicate()
	if hint >= 0: await _click(Vector2(568 + 150 * (hint / 2) + 64 * (hint % 2), 834))
	_check("arrow shoves its reel", hint < 0 or (main.run.stops != stops and main.run.shoves == 1))
	_check("that shove makes the line", main.run.evaluate().total > 0)
	await _w(0.6)
	await _shot("score")
	main.run.rng.seed = 3
	var before: int = main.run.stops[4]
	_button(Vector2(1200, 480), true)
	_move(Vector2(1200, 560))
	_button(Vector2(1200, 560), false)
	_check("dragging shoves a reel", main.run.stops[4] != before)
	main.run.banked = 5000
	await _w(0.3)
	if main.state == 3: await _click(Vector2(1700, 865))
	_check("clearing opens the rule break", await _until(5, 25.0))
	await _w(0.6)
	await _shot("rule")
	var id: String = main.board.offers[1]
	await _click(main.board.center_of(id))
	_check("clicking a plate breaks that rule", main.run.broken.has(id))
	_check("shop opens after", await _until(6))
	await _got_it()
	await _w(0.5)
	await _shot("shop")
	main.run.coins = 40
	main.shop.refresh()
	await _w(0.1)
	await _click(Vector2(620, 260))
	_check("charm card sells a charm", main.run.trinkets.size() == 1)
	await _w(0.2)
	await _click(Vector2(900, 260))
	await _w(0.2)
	var first: String = main.run.trinkets[0]
	await _click(Vector2(700, 500))
	await _w(0.2)
	_check("crate card swaps symbols", main.shop._offers.crates[0].is_empty())
	await _click(main.machine.berth_screen(0))
	await _w(0.2)
	_check("clicking a berth opens its menu", main._menu.visible)
	await _click(main._menu.get_child(2).global_position + Vector2(37, 37))
	await _w(0.1)
	_check("charms can be reordered", main.run.trinkets[1] == first)
	await _click(main._menu.get_child(1).global_position + Vector2(80, 37))
	await _w(0.1)
	_check("charms can be sold", main.run.trinkets.size() == 1)
	await _click(Vector2(1085, 760))
	_check("DIVE leaves the shop", await _until(1))
	_check("dive 2 is loaded", main.run.dive == 1)
	main.run.spins = 1
	main.lever.pull()
	await _until(3)
	main.run.stops.assign([0, 0, 0, 0, 0])
	main.run.tilted = true
	main.run.broken.clear()
	main._score()
	_check("running out of spins ends the run", await _until(7))
	await _w(0.9)
	await _click(Vector2(900, 710))
	_check("DIVE AGAIN starts over", await _until(1) and main.run.dive == 0 and main.run.broken.is_empty())
	print("failed: %d" % _failed)
	get_tree().quit(_failed)

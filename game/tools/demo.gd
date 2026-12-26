extends Node
## Autopilot used to record footage and to smoke-test the real UI:
##   godot --path . -- --demo [seed] [dives]
## It clicks nothing itself; it calls the same handlers the player's input does.

var main: Node2D
var pointer := Sprite2D.new()
var _to := Vector2(960, 760)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_ := int(args[1]) if args.size() > 1 else 7
	var dives := int(args[2]) if args.size() > 2 else 9
	seed(seed_)
	_play(seed_, dives)


func _w(t: float) -> Signal: return get_tree().create_timer(t).timeout


func _play(seed_: int, dives: int) -> void:
	await _w(1.6)
	main._taught["done"] = true   # no tutorial cards on autopilot
	main._begin()
	while main.state == 0 or main.state == 2: await _w(0.1)
	main.run.rng.seed = seed_
	while true:
		await _w(0.1)
		match main.state:
			1:
				await _w(0.35)
				main.lever.pull()
				await _w(0.3)
			3: await _shoves()
			5:
				await _w(1.2)
				var o: Array = main.board.offers
				if o:
					main.board.hovered.emit(o[0])
					await _w(0.9)
					main._break_rule(o[0])
				await _w(0.5)
			6:
				await _w(1.0)
				for i in 3:
					var id: String = main.shop._offers.trinkets[i]
					if id and main.run.buy_trinket(id):
						main.shop._offers.trinkets[i] = ""
						main._on_bought(Vector2(620 + 276 * i, 260))
						main.shop.refresh()
						await _w(0.6)
				for i in main.shop._offers.crates.size():
					var c: Dictionary = main.shop._offers.crates[i]
					main.shop._hover(c.from, c.to)
					await _w(0.5)
					if main.run.buy_crate(c):
						main.shop._offers.crates[i] = {}
						main._on_bought(Vector2(700 + 414 * i, 510))
						main.shop.refresh()
						await _w(0.5)
				await _w(0.4)
				if main.run.dive >= dives: get_tree().quit()
				main._leave_shop()
				await _w(0.3)
			7:
				await _w(2.5)
				print("demo ended: dives cleared %d, best spin %d" % [main.run.dive, main.run.best_spin])
				get_tree().quit()
				return


func _shoves() -> void:
	await _w(0.45)
	for step in 3:
		var run: RunState = main.run
		if main.state != 3: return
		var p := run.risk()
		if p > 0.36 and not run.broken.has("tilt"): break
		var best: float = run.evaluate().total
		if best + run.banked >= run.target(): break
		var move := []
		for c in 5:
			if not run.can_shove(c): continue
			for d in [-1, 1]:
				var at := run.stops.duplicate()
				at[c] = posmod(at[c] - d, run.strips[c].size())
				var v: float = run.evaluate(at, {"shoves": run.shoves + 1, "tilted": false}).total * (1.0 - p)
				if v > best:
					best = v
					move = [c, d]
		if move.is_empty(): break
		main._shove(move[0], move[1])
		await _w(0.6)
	if main.state == 3: main._score()
	await _w(0.2)

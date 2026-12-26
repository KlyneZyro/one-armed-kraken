extends SceneTree
## Balance bot. Plays whole runs with the real rules and prints where they end.
##   godot --headless -s tools/sim.gd -- 1000
## It shoves greedily (one or two moves ahead, weighing tilt risk) and shops at random, so read the
## results as "a careful player with no plan". Add the word casual for a player who only ever uses
## the free shove and misses half of the good ones:
##   godot --headless -s tools/sim.gd -- 1000 casual

var casual := false


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args else 400
	casual = "casual" in args
	var ends := []
	ends.resize(RunState.DIVES + 1)
	ends.fill(0)
	var seen := {}
	var hits := 0
	var spins := 0
	var tilts := 0
	var totals := []
	for i in RunState.DIVES: totals.append([])
	for i in runs:
		var run := RunState.new(i + 1)
		while not run.is_won():
			run.start_dive()
			var d := run.dive
			while run.spins > 0 and not run.cleared():
				run.spin()
				_shove_greedily(run)
				var r := run.evaluate()
				spins += 1
				if r.total > 0: hits += 1
				if run.tilted: tilts += 1
				run.bank(r)
				totals[d].append(r.total)
			if not run.cleared(): break
			var pick := run.breaks_rule_after()
			run.finish_dive()
			if pick:
				var o := run.rule_offers()
				if o: run.broken[o[0]] = true
			if not run.is_won(): _shop(run)
		ends[run.dive] += 1
		for k in run.trinkets + run.broken.keys():
			if not seen.has(k): seen[k] = [0, 0]
			seen[k][0] += run.dive
			seen[k][1] += 1
	print("runs %d   spins that paid %d%%   spins tilted %d%%" % [runs, 100 * hits / spins, 100 * tilts / spins])
	var alive := runs
	for d in RunState.DIVES:
		totals[d].sort()
		var t: Array = totals[d]
		if t: print("dive %d  target %6d  reached %4d  cleared %3d%%  median spin %6d  top 10%% spin %7d" % [d + 1, RunState.TARGETS[d], alive, 100 * (alive - ends[d]) / maxi(1, alive), t[t.size() / 2], t[t.size() * 9 / 10]])
		alive -= ends[d]
	print("full wins %.1f%%" % (100.0 * alive / runs))
	var rows := []
	for k in seen: rows.append([float(seen[k][0]) / seen[k][1], k, seen[k][1]])
	rows.sort()
	print("average dives cleared when a run ended holding each charm or broken rule:")
	for r in rows: print("  %-12s %.2f  (%d runs)" % [r[1], r[0], r[2]])
	quit()


func _shove_greedily(run: RunState) -> void:
	for step in 5:
		if run.tilted or (casual and run.risk() > 0.0): return
		var p := run.risk()
		var now: int = run.evaluate().total
		if now + run.banked >= run.target(): return
		var best := float(now)
		var move := []
		var safe_two := p == 0.0
		for c in 5:
			if not run.can_shove(c): continue
			for dir in [-1, 1]:
				if casual and run.rng.randf() < 0.5: continue
				var at := run.stops.duplicate()
				at[c] = posmod(at[c] - dir, run.strips[c].size())
				var v := _expected(run, at, 1, p)
				if v > best + 0.01:
					best = v
					move = [c, dir]
				if not casual and safe_two and step == 0 and now == 0:
					for c2 in range(c + 1, 5):
						if not run.can_shove(c2): continue
						for d2 in [-1, 1]:
							var at2 := at.duplicate()
							at2[c2] = posmod(at2[c2] - d2, run.strips[c2].size())
							var v2 := _expected(run, at2, 2, 0.15)
							if v2 > best + 0.01:
								best = v2
								move = [c, dir]
		if move.is_empty(): return
		run.shove(move[0], move[1])


func _expected(run: RunState, at: Array, extra: int, p: float) -> float:
	var typed: Array[int] = []
	typed.assign(at)
	var ok: int = run.evaluate(typed, {"shoves": run.shoves + extra, "tilted": false}).total
	var bad: int = run.evaluate(typed, {"shoves": run.shoves + extra, "tilted": true}).total if p > 0 and run.broken.has("tilt") else 0
	return ok * (1.0 - p) + bad * p


func _shop(run: RunState) -> void:
	for round_ in 2:
		var o := run.shop_offers()
		for t in o.trinkets: run.buy_trinket(t)
		for c in o.crates:
			if c.from in ["barnacle", "herring"] or c.to in ["pearl", "eye"]: run.buy_crate(c)
		if run.coins < 6: return
		run.coins -= run.reroll_cost

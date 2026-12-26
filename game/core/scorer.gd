class_name Scorer
## Pure scoring. Takes a grid and the run's modifiers, returns the total plus an ordered list of
## events. The game plays those events back as animation; the balance bot only reads the total.

const ROWS := [[0, 0, 0, 0, 0], [1, 1, 1, 1, 1], [2, 2, 2, 2, 2]]
const CROOKED := [[0, 1, 2, 1, 0], [2, 1, 0, 1, 2], [0, 0, 1, 2, 2], [2, 2, 1, 0, 0]]
const LINE_MULT := {2: 1, 3: 2, 4: 5, 5: 10}


## grid[col][row] = symbol dictionary.
static func find_lines(grid: Array, broken: Dictionary) -> Array:
	var paths: Array = ROWS + CROOKED if broken.has("straight") else ROWS
	var need := 2 if broken.has("three") else 3
	var lines := []
	var seen := {}
	for path: Array in paths:
		var c := 0
		while c < 5:
			var run := _run_from(grid, path, c, broken)
			var length: int = run.length
			if length >= need:
				var cells := []
				for i in length:
					cells.append(Vector2i(c + i, path[c + i]))
				var key := str(cells)
				if not seen.has(key):
					seen[key] = true
					lines.append({"cells": cells, "id": run.id})
			if not broken.has("left"):
				break
			c += maxi(1, length)
	return lines


static func _run_from(grid: Array, path: Array, start: int, broken: Dictionary) -> Dictionary:
	var id := ""
	var n := 0
	for c in range(start, 5):
		var s: String = grid[c][path[c]].id
		var wild := s == "eye" or (s == "barnacle" and broken.has("barnacle"))
		if s == "barnacle" and not wild:
			break
		if not wild:
			if id == "":
				id = s
			elif id != s:
				break
		n += 1
	return {"id": id if id != "" else "eye", "length": n}


## mods: {broken, trinkets, shoves, last_spin, coins, tilted}
static func score(grid: Array, mods: Dictionary) -> Dictionary:
	var broken: Dictionary = mods.broken
	var charms := _resolve(mods.trinkets)
	var ev := []
	var st := {"catch": 0.0, "mult": 1.0, "coins": 0}
	var lines := find_lines(grid, broken)
	var paid := {}
	var grown := []
	var cleared := {}

	if lines.is_empty() or (mods.tilted and not broken.has("tilt")):
		return {"total": 0, "events": ev, "lines": lines, "coins": 0, "grown": grown, "cleared": cleared, "catch": 0, "mult": 1}

	var plays := []
	for i in lines.size():
		plays.append(lines[i])
		if i == 0:
			for t in charms:
				if t.id == "bell":
					plays.append(lines[0].merged({"echo": t.slot}))
	for p in plays.size():
		var line: Dictionary = plays[p]
		var n: int = line.cells.size()
		var echo: bool = line.has("echo")
		ev.append({"t": "line", "cells": line.cells, "id": line.id, "slot": line.get("echo", -1)})
		for cell: Vector2i in line.cells:
			if paid.has(cell) and not broken.has("once") and not echo:
				continue
			paid[cell] = true
			_score_cell(grid, cell, broken, charms, st, ev, grown, cleared)
		_add(ev, st, "mult", LINE_MULT[n], {"cells": line.cells, "label": "%d IN A ROW" % n if n > 2 else "PAIR"})
		for t in charms:
			match t.id:
				"hook": if line.id == "herring": _add(ev, st, "mult", 5, t)
				"crown": if n >= 4: _times(ev, st, 2.0, t)
				"shipbottle": if p > 0: _add(ev, st, "mult", 6, t)

	for t in charms:
		match t.id:
			"pump":
				var b := 0
				for c in 5:
					for r in 3:
						if grid[c][r].id == "barnacle": b += 1
				if b: _add(ev, st, "catch", 15 * b, t)
			"sealegs": if mods.shoves > 0: _add(ev, st, "mult", 3 * mods.shoves, t)
			"compass": if mods.shoves == 0: _times(ev, st, 2.0, t)
			"bottle": if mods.last_spin: _times(ev, st, 3.0, t)
			"map": if mods.coins >= 2: _add(ev, st, "mult", int(mods.coins / 2.0), t)
			"roger": if broken.size() > 0: _times(ev, st, 1.0 + 0.5 * broken.size(), t)
	if mods.tilted:
		_times(ev, st, 2.0, {"label": "TILT PAYS DOUBLE"})
	return {"total": int(round(st.catch * st.mult)), "events": ev, "lines": lines, "coins": st.coins, "grown": grown, "cleared": cleared, "catch": st.catch, "mult": st.mult}


static func _score_cell(grid: Array, cell: Vector2i, broken: Dictionary, charms: Array, st: Dictionary, ev: Array, grown: Array, cleared: Dictionary) -> void:
	var s: Dictionary = grid[cell.x][cell.y]
	var v: int = Symbols.DATA[s.id].value + s.bonus
	if s.id == "barnacle" and broken.has("barnacle"): v = 5
	if s.id == "anchor" and cell.y == 2: v *= 2
	var at := {"cells": [cell]}
	_add(ev, st, "catch", v, at)
	match s.id:
		"starfish": _add(ev, st, "mult", 1, at)
		"lantern": if cell.y == 1: _add(ev, st, "mult", 2, at)
		"nautilus": grown.append(s)
		"doubloon":
			st.coins += 1
			ev.append({"t": "coin", "cells": [cell]})
		"mine":
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var q := cell + Vector2i(dx, dy)
					if q.x < 0 or q.x > 4 or q.y < 0 or q.y > 2 or cleared.has(q): continue
					if grid[q.x][q.y].id == "barnacle":
						cleared[q] = grid[q.x][q.y]
						ev.append({"t": "boom", "cells": [q]})
						_add(ev, st, "catch", 25, {"cells": [q]})
	for t in charms:
		match t.id:
			"ring": if s.id == "pearl": _times(ev, st, 1.4, t)
			"lighthouse": if s.id == "lantern": _add(ev, st, "mult", 4, t)
			"cannonballs": if s.id == "anchor": _add(ev, st, "catch", 20, t)


## Turns the berths into effects. An Inkpot becomes whatever sits to its right.
static func _resolve(trinkets: Array) -> Array:
	var out := []
	for i in trinkets.size():
		var j := i
		while j < trinkets.size() and trinkets[j] == "inkpot":
			j += 1
		if j < trinkets.size():
			out.append({"id": trinkets[j], "slot": i})
	return out


static func _add(ev: Array, st: Dictionary, key: String, amount: int, src: Dictionary) -> void:
	st[key] += amount
	ev.append({"t": key, "amount": amount, "cells": src.get("cells", []), "slot": src.get("slot", -1), "label": src.get("label", ""), "catch": st.catch, "mult": st.mult})


static func _times(ev: Array, st: Dictionary, factor: float, src: Dictionary) -> void:
	st.mult *= factor
	ev.append({"t": "times", "amount": factor, "cells": src.get("cells", []), "slot": src.get("slot", -1), "label": src.get("label", ""), "catch": st.catch, "mult": st.mult})

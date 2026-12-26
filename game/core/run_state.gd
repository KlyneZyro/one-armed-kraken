class_name RunState
## One run from the surface to the bottom. No nodes in here, so tools/sim.gd can play thousands.

const TARGETS := [130, 350, 800, 2000, 4200, 8000, 15000, 28000, 45000]
const DIVES := 9
const RISK := [0.0, 0.15, 0.35, 0.6, 0.85]
const DEPTH_NAMES := ["THE SHALLOWS", "THE TWILIGHT", "THE BOTTOM"]
const BOSS_ORDER := ["grip", "ink", "mend"]

var rng := RandomNumberGenerator.new()
var strips: Array = []          ## five arrays of symbol dictionaries
var stops: Array[int] = [0, 0, 0, 0, 0]  ## strip index on the top row
var broken := {}
var mended := ""                ## rule the last boss nailed back up
var trinkets: Array = []
var coins := 4
var dive := 0
var banked := 0
var spins := 0
var shoves := 0
var tilted := false
var best_spin := 0
var inked: Array = []
var reroll_cost := 1
var teaching := false           ## first spin must need exactly the shove the tutorial explains


func _init(run_seed := 0) -> void:
	if run_seed: rng.seed = run_seed
	else: rng.randomize()
	for c in 5:
		var strip := []
		for id in Symbols.STARTING_STRIP: strip.append(Symbols.make(id))
		strips.append(strip)
		stops[c] = rng.randi() % strip.size()


func target() -> int: return TARGETS[dive]
func depth() -> int: return dive / 3
func boss() -> String: return BOSS_ORDER[depth()] if dive % 3 == 2 else ""
func breaks_rule_after() -> bool: return dive % 3 != 1 and dive < DIVES - 1
func is_won() -> bool: return dive >= DIVES


func start_dive() -> void:
	banked = 0
	spins = 4 + effective("helmet")
	shoves = 0
	tilted = false
	inked.clear()
	if boss() == "mend" and broken.size() > 0:
		var keys := broken.keys()
		mended = keys[rng.randi() % keys.size()]
		broken.erase(mended)


## Counts a passive charm, including Inkpot copies.
func effective(id: String) -> int:
	var n := 0
	for t in Scorer._resolve(trinkets):
		if t.id == id: n += 1
	return n


func spin() -> void:
	spins -= 1
	shoves = 0
	tilted = false
	for c in 5: stops[c] = rng.randi() % strips[c].size()
	# The first dive teaches shoving, so every spin there has a line at most one shove away.
	if dive == 0:
		while (best_shove().is_empty() and find_total() == 0) or (teaching and (find_total() > 0 or best_shove().is_empty())):
			for c in 5: stops[c] = rng.randi() % strips[c].size()
	teaching = false
	inked.clear()
	if boss() == "ink":
		while inked.size() < 4:
			var v := Vector2i(rng.randi() % 5, rng.randi() % 3)
			if not inked.has(v): inked.append(v)


func risk() -> float:
	var i := shoves - effective("bolts")
	return RISK[clampi(i, 0, RISK.size() - 1)]


func can_shove(col: int) -> bool:
	return not tilted and not (boss() == "grip" and col == 2)


## dir +1 moves the reel's symbols down one row. Returns true if the machine tilts.
func shove(col: int, dir: int) -> bool:
	var p := risk()
	stops[col] = posmod(stops[col] - dir, strips[col].size())
	shoves += 1
	tilted = rng.randf() < p
	return tilted


func find_total() -> int: return evaluate().total


## The single shove that adds the most, ignoring risk. Empty if none helps.
func best_shove() -> Array:
	var best: int = find_total()
	var move := []
	for c in 5:
		if not can_shove(c): continue
		for dir in [-1, 1]:
			var at := stops.duplicate()
			at[c] = posmod(at[c] - dir, strips[c].size())
			var v: int = evaluate(at, {"shoves": shoves + 1, "tilted": false}).total
			if v > best:
				best = v
				move = [c, dir]
	return move


func grid(at: Array[int] = stops) -> Array:
	var g := []
	for c in 5:
		var s: Array = strips[c]
		g.append([s[at[c] % s.size()], s[(at[c] + 1) % s.size()], s[(at[c] + 2) % s.size()]])
	return g


func evaluate(at: Array[int] = stops, assume := {}) -> Dictionary:
	return Scorer.score(grid(at), {"broken": broken, "trinkets": trinkets, "shoves": assume.get("shoves", shoves), "last_spin": spins == 0, "coins": coins, "tilted": assume.get("tilted", tilted)})


## Applies the lasting results of a scored spin.
func bank(result: Dictionary) -> void:
	banked += result.total
	best_spin = maxi(best_spin, result.total)
	coins += result.coins
	for s: Dictionary in result.grown: s.bonus += 4
	for q: Vector2i in result.cleared:
		var strip: Array = strips[q.x]
		strip[(stops[q.x] + q.y) % strip.size()] = Symbols.make("herring")


func cleared() -> bool: return banked >= target()


func payout() -> Dictionary:
	return {"dive": 4 + (2 if boss() else 0), "spins": spins, "interest": mini(3, coins / 5)}


func finish_dive() -> void:
	var p := payout()
	coins += p.dive + p.spins + p.interest
	if mended:
		broken[mended] = true
		mended = ""
	dive += 1
	reroll_cost = 1


func rule_offers() -> Array:
	var left := Rules.ORDER.filter(func(r: String) -> bool: return not broken.has(r))
	_shuffle(left)
	return left.slice(0, 3)


func shop_offers() -> Dictionary:
	var pool := Trinkets.DATA.keys().filter(func(t: String) -> bool: return not trinkets.has(t))
	_shuffle(pool)
	var crates := []
	var kinds := Symbols.CRATES.duplicate()
	_shuffle(kinds)
	for k: String in kinds:
		var from := _crate_source(k)
		if from: crates.append({"to": k, "from": from, "price": Symbols.CRATE_PRICE[k]})
		if crates.size() == 2: break
	return {"trinkets": pool.slice(0, 3), "crates": crates}


## A crate swaps one symbol on every reel that has it, weakest kinds first.
func _crate_source(to: String) -> String:
	var options := []
	for id: String in ["barnacle", "herring", "starfish", "anchor", "lantern"]:
		if id != to and strips.any(func(s: Array) -> bool: return s.any(func(x: Dictionary) -> bool: return x.id == id)): options.append(id)
	return options[rng.randi() % mini(3, options.size())] if options else ""


func buy_trinket(id: String) -> bool:
	if coins < Trinkets.DATA[id].price or trinkets.size() >= Trinkets.BERTHS: return false
	coins -= Trinkets.DATA[id].price
	trinkets.append(id)
	return true


func buy_crate(crate: Dictionary) -> bool:
	if coins < crate.price: return false
	coins -= crate.price
	for strip: Array in strips:
		for i in strip.size():
			if strip[i].id == crate.from:
				strip[i] = Symbols.make(crate.to)
				break
	return true


func sell(slot: int) -> void:
	coins += Trinkets.sell_price(trinkets[slot])
	trinkets.remove_at(slot)


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x: Variant = a[i]
		a[i] = a[j]
		a[j] = x

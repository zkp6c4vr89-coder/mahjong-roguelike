extends RefCounted
## Shop between levels. Stock is generated from a seed. Rules: buy needs coins and a free slot,
## no duplicates of an owned mod, reroll costs 2 and rises by 1 each time within a visit.

const ModScript := preload("res://scripts/run/modifiers.gd")
const RunScript := preload("res://scripts/run/run_state.gd")

const STOCK_MODS := 3
const REROLL_BASE := 2

var run
var seed_value: int
var stock: Array = []
var rerolls := 0


func _init(p_run, p_seed: int) -> void:
	run = p_run
	seed_value = p_seed
	_roll()


func reroll_price() -> int:
	return REROLL_BASE + rerolls


func _roll() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 131 + rerolls * 17
	var owned := {}
	for m in run.mods:
		owned[m.get("id", "")] = true
	var pool: Array = []
	for m in ModScript.catalogue():
		if not owned.has(m["id"]):
			pool.append(m)
	stock.clear()
	while stock.size() < STOCK_MODS and not pool.is_empty():
		stock.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))


func reroll() -> bool:
	var price := reroll_price()
	if run.coins < price:
		return false
	run.coins -= price
	rerolls += 1
	_roll()
	return true


## Buys stock[index]. Returns true on success.
func buy(index: int) -> bool:
	if index < 0 or index >= stock.size():
		return false
	var m: Dictionary = stock[index]
	if run.coins < int(m["cost"]) or not run.can_add_mod():
		return false
	run.coins -= int(m["cost"])
	run.add_mod(m)
	stock.remove_at(index)
	return true


## Sells the owned mod at index for half its price.
func sell(index: int) -> bool:
	if index < 0 or index >= run.mods.size():
		return false
	run.coins += RunScript.sell_price(run.mods[index])
	run.mods.remove_at(index)
	return true

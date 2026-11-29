extends RefCounted
## One table (Balatro "blind"): a score target, 4 hands, 4 discards, a 10-tile hand from an 84-tile wall.
## Play up to 5 tiles as one hand; only the tiles forming the hand type score. Reaching the target ends it.

const HandScript := preload("res://scripts/core/hand_eval.gd")
const TileScript := preload("res://scripts/core/tile.gd")

const HAND_SIZE := 10
const HANDS := 4
const DISCARDS := 4
const MAX_PLAY := 5

enum Phase { PLAYING, WON, FAILED }

var seed_value: int
var target: int
var levels: Dictionary
var charms: Array
var rule: Dictionary = {}   ## boss rule (empty on normal tables)
var rng := RandomNumberGenerator.new()
var wall: Array = []
var hand: Array = []
var hands_left := HANDS
var discards_left := DISCARDS
var total := 0
var phase := Phase.PLAYING
var played: Array = []     ## results of each hand played (for stats and the scoring sequence)
var sort_mode := 0         ## 0 = by suit then rank, 1 = by rank then suit (display order only)
var hands_unused := 0      ## set when the table is won, for the cash-out


## The starter wall: Circles 1-9, Bamboo 1-9 and the 3 Dragons, 4 copies each (84 tiles).
static func starter_wall() -> Array:
	var w: Array = []
	for k in range(9, 27):
		for c in 4:
			w.append(k)
	for k in [31, 32, 33]:
		for c in 4:
			w.append(k)
	return w


func _init(p_target: int, p_seed: int, p_levels: Dictionary = {}, p_charms: Array = [], p_wall: Array = [], p_rule: Dictionary = {}) -> void:
	target = p_target
	seed_value = p_seed
	levels = p_levels.duplicate(true)
	charms = p_charms.duplicate(true)
	rule = p_rule.duplicate(true)
	hands_left = maxi(HANDS + int(rule.get("hands_delta", 0)), 2)   # never fewer than 2 hands
	discards_left = maxi(DISCARDS + int(rule.get("discards_delta", 0)), 0)
	rng.seed = p_seed
	wall = (p_wall if not p_wall.is_empty() else starter_wall()).duplicate()
	for i in range(wall.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = wall[i]
		wall[i] = wall[j]
		wall[j] = tmp
	_refill()


func is_over() -> bool:
	return phase != Phase.PLAYING


func _refill() -> void:
	while hand.size() < HAND_SIZE and not wall.is_empty():
		hand.append(wall.pop_back())
	_sort()


func _sort() -> void:
	if sort_mode == 1:
		hand.sort_custom(func(a, b):
			var ra: int = TileScript.rank(a) if a < 27 else 10 + a
			var rb: int = TileScript.rank(b) if b < 27 else 10 + b
			return ra < rb or (ra == rb and a < b))
	else:
		hand.sort()


func set_sort(mode: int) -> void:
	sort_mode = mode
	_sort()


func _valid(indices: Array) -> bool:
	if indices.is_empty() or indices.size() > MAX_PLAY:
		return false
	var seen := {}
	for i in indices:
		if typeof(i) != TYPE_INT or i < 0 or i >= hand.size() or seen.has(i):
			return false
		seen[i] = true
	return true


func _take(indices: Array) -> Array:
	var idx: Array = indices.duplicate()
	idx.sort()
	idx.reverse()
	var out: Array = []
	for i in idx:
		out.append(hand[i])
		hand.remove_at(i)
	return out


## What playing these hand indices would score right now (does not change anything).
func preview(indices: Array) -> Dictionary:
	if not _valid(indices):
		return {}
	var tiles: Array = []
	for i in indices:
		tiles.append(hand[i])
	return HandScript.evaluate(tiles, levels, charms, rule)


## Plays the tiles at these hand indices (1 to 5). Returns the score result, {} if not allowed.
func play(indices: Array) -> Dictionary:
	if is_over() or hands_left <= 0 or not _valid(indices):
		return {}
	var tiles := _take(indices)
	var res: Dictionary = HandScript.evaluate(tiles, levels, charms, rule)
	hands_left -= 1
	total += int(res["total"])
	played.append(res)
	if total >= target:
		phase = Phase.WON
		hands_unused = hands_left
	elif hands_left == 0:
		phase = Phase.FAILED
	_refill()
	_check_stuck()
	return res


## A table with no tiles to play (hand and wall both empty) can never score again: it fails instead of hanging.
func _check_stuck() -> void:
	if phase == Phase.PLAYING and hand.is_empty() and wall.is_empty():
		phase = Phase.FAILED


## Discards 1 to 5 tiles and draws replacements. Returns true if it happened.
func discard(indices: Array) -> bool:
	if is_over() or discards_left <= 0 or not _valid(indices):
		return false
	_take(indices)
	discards_left -= 1
	_refill()
	_check_stuck()
	return true

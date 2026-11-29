extends RefCounted
## One level: a score target, 3 scoring attempts, a turn budget per attempt.
## Attempt flow: deal 13 -> [draw 3 (16 tiles) -> discard 3 (13)] x N. Score any time (ends the attempt).
## The last turn ends on the draw and auto-scores, so a full hand can still be completed.

const WallScript := preload("res://scripts/core/wall.gd")
const ScoringScript := preload("res://scripts/core/scoring.gd")
const RunScript := preload("res://scripts/run/run_state.gd")

const HAND_SIZE := 13
const ATTEMPTS := 3
const BASE_TURNS := 5
const DRAW_COUNT := 3   ## tiles drawn per turn; the player then discards back down to HAND_SIZE
const MIN_TURNS := 3
const BASE_TARGET := 70.0
const TARGET_GROWTH := 1.35        ## per level up to LATE_FROM - 1
const LATE_GROWTH := 1.42          ## per level from LATE_FROM on (shop power scales, targets slow down)
const LATE_FROM := 7

enum Phase { PLAYING, WON, FAILED }

var level: int
var seed_value: int
var karma: Dictionary
var mods: Array
var target: int
var attempts_left := ATTEMPTS
var turns_budget: int
var turns_left := 0
var total := 0
var hand: Array = []
var wall
var phase := Phase.PLAYING
var coins_earned := 0
var attempt_scores: Array = []
var attempt_results: Array = []  ## full score result per attempt (patterns, seven_pairs flag) for sims and result screens


static func target_for(p_level: int, karma_cond: Dictionary = {}) -> int:
	var early_steps: int = mini(p_level, LATE_FROM - 1) - 1
	var late_steps: int = maxi(p_level - LATE_FROM + 1, 0)
	var base: float = BASE_TARGET * pow(TARGET_GROWTH, early_steps) * pow(LATE_GROWTH, late_steps)
	var pct: float = float(karma_cond.get("target_pct", 0))
	return int(round(base * (1.0 + pct / 100.0)))


func _init(p_level: int, p_seed: int, p_karma: Dictionary = {}, p_mods: Array = []) -> void:
	level = p_level
	seed_value = p_seed
	karma = p_karma.duplicate(true)  # copies, so later edits by callers cannot change a live level
	mods = p_mods.duplicate(true)
	for m in mods:  # growers: fill mult_add from how many levels were cleared before this one
		if m.has("mult_per_3_levels"):
			m["mult_add"] = int(m["mult_per_3_levels"]) * ((level - 1) / 3)
	target = target_for(level, karma)
	var turns: int = BASE_TURNS + int(karma.get("turns_delta", 0))
	for m in mods:
		turns += int(m.get("extra_turns", 0))
	turns_budget = maxi(turns, MIN_TURNS)
	_start_attempt()


func _start_attempt() -> void:
	# Seed depends on run seed, level and attempt, so levels never share deals.
	# A retry must be given a new seed by the caller to get fresh deals.
	wall = WallScript.new(seed_value * 1009 + level * 7919 + (ATTEMPTS - attempts_left))
	hand = wall.draw(HAND_SIZE)
	hand.sort()
	turns_left = turns_budget


func is_over() -> bool:
	return phase != Phase.PLAYING


func preview() -> Dictionary:
	return ScoringScript.best(hand, mods, karma)


## Draws DRAW_COUNT tiles (needs a 13-tile hand). On the last turn this auto-scores the attempt.
## Returns the score result if the attempt ended, else {}.
func draw() -> Dictionary:
	if is_over() or hand.size() != HAND_SIZE or turns_left <= 0:
		return {}
	var drawn: Array = wall.draw(DRAW_COUNT)
	if drawn.is_empty():
		return score_attempt()  # wall exhausted: the attempt ends and scores as it stands
	hand.append_array(drawn)
	hand.sort()
	turns_left -= 1
	if turns_left == 0:
		return score_attempt()
	return {}


## Discards the tile at index while the hand holds more than HAND_SIZE tiles.
func discard(index: int) -> bool:
	if is_over() or hand.size() <= HAND_SIZE or index < 0 or index >= hand.size():
		return false
	hand.remove_at(index)
	return true


## Scores the current hand, ends the attempt, and moves on (win, fail or next attempt).
func score_attempt() -> Dictionary:
	if is_over():
		return {}
	var result := ScoringScript.best(hand, mods, karma)
	total += result["total"]
	attempt_scores.append(result["total"])
	attempt_results.append(result)
	attempts_left -= 1
	if total >= target:
		phase = Phase.WON
		coins_earned = RunScript.payout(attempts_left, int(karma.get("coin_bonus", 0)))
	elif attempts_left == 0:
		phase = Phase.FAILED
	else:
		_start_attempt()
	return result

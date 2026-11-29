class_name Board
extends RefCounted
## 4x4 grid of crystals (element + hp, hp 0 = empty cell). Resolves one played hand.

const CardScript := preload("res://scripts/core/card.gd")
const HandEvalScript := preload("res://scripts/core/hand_eval.gd")

const SIZE := 4

var elements: Array = []  ## flat SIZE*SIZE, element per cell
var hp: Array = []        ## flat SIZE*SIZE, hit points per cell (0 = empty/destroyed)


## layout: flat SIZE*SIZE element values, row-major. hp_layout optional (default: all 1 HP).
func _init(layout: Array, hp_layout: Array = []) -> void:
	assert(layout.size() == SIZE * SIZE)
	elements = layout.duplicate()
	if hp_layout.is_empty():
		hp.resize(SIZE * SIZE)
		hp.fill(1)
	else:
		assert(hp_layout.size() == SIZE * SIZE)
		hp = hp_layout.duplicate()


func clone():
	return get_script().new(elements, hp)


func alive_count() -> int:
	var n := 0
	for h in hp:
		if h > 0:
			n += 1
	return n


func is_cleared() -> bool:
	return alive_count() == 0


func neighbours(cell: int) -> Array:
	var out: Array = []
	var x := cell % SIZE
	var y := cell / SIZE
	if x > 0: out.append(cell - 1)
	if x < SIZE - 1: out.append(cell + 1)
	if y > 0: out.append(cell - SIZE)
	if y < SIZE - 1: out.append(cell + SIZE)
	return out


## Whether this card may target this cell (cell alive and same element).
func can_hit(card, cell: int) -> bool:
	return cell >= 0 and cell < SIZE * SIZE and hp[cell] > 0 and elements[cell] == card.element


## Indexes (into cards) that score for this play: the hand's own cards plus any
## extra non-scoring cards that jokers allow. The UI asks for one target per index.
func scoring_for(cards: Array, jokers: Array = []) -> Array:
	var hand_type: int = HandEvalScript.evaluate(cards)
	var scoring: Array = HandEvalScript.scoring_indexes(cards)
	var extra := 0
	for j in jokers:
		if j.hand_type == -1 or j.hand_type == hand_type:
			extra += j.extra_scoring
	for i in cards.size():
		if extra <= 0:
			break
		if not scoring.has(i):
			scoring.append(i)
			extra -= 1
	scoring.sort()
	return scoring


## Damage one scoring card deals: hand-type damage plus joker bonuses (minimum 1).
func card_damage(card, hand_type: int, jokers: Array = []) -> int:
	var d: int = HandEvalScript.damage(hand_type)
	for j in jokers:
		if j.hand_type == -1 or j.hand_type == hand_type:
			d += j.hand_damage
		if j.element == -1 or j.element == card.element:
			d += j.bonus_damage
	return maxi(d, 1)


## Resolves a play. targets has one entry per played card; only scoring cards need a real
## target (others are ignored, pass -1). Each scoring card hits one live crystal of its own
## element. Steam: if a Fire and a Water scoring card both hit, every orthogonal neighbour of
## the hit Fire/Water crystals takes 1 (+ joker bonus) damage. Invalid plays change nothing.
func resolve(cards: Array, targets: Array, jokers: Array = []) -> Dictionary:
	var result := {"valid": false, "hand_type": HandEvalScript.HandType.HIGH_CARD,
			"destroyed": 0, "steam": false, "scoring": [], "damage": 0}
	if cards.size() == 0 or cards.size() != targets.size():
		return result
	var hand_type: int = HandEvalScript.evaluate(cards)
	var scoring: Array = scoring_for(cards, jokers)

	# Validate everything first.
	var seen := {}
	for i in scoring:
		var t = targets[i]
		if typeof(t) != TYPE_INT or seen.has(t):
			return result  # non-int or duplicate target: each card needs its own crystal
		seen[t] = true
		if not can_hit(cards[i], t):
			return result

	var before := alive_count()
	var fire_cells: Array = []
	var water_cells: Array = []
	for i in scoring:
		var cell: int = targets[i]
		hp[cell] -= card_damage(cards[i], hand_type, jokers)
		if cards[i].element == CardScript.Element.FIRE:
			fire_cells.append(cell)
		elif cards[i].element == CardScript.Element.WATER:
			water_cells.append(cell)

	var steam := not fire_cells.is_empty() and not water_cells.is_empty()
	if steam:
		var splash_damage := 1
		for j in jokers:
			splash_damage += j.steam_bonus
		var splash := {}
		for cell in fire_cells + water_cells:
			for nb in neighbours(cell):
				splash[nb] = true
		for nb in splash:
			if hp[nb] > 0:
				hp[nb] -= splash_damage

	result["valid"] = true
	result["hand_type"] = hand_type
	result["steam"] = steam
	result["scoring"] = scoring
	result["damage"] = HandEvalScript.damage(hand_type)
	result["destroyed"] = before - alive_count()
	return result

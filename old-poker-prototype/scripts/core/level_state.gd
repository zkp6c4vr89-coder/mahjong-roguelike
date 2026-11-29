class_name LevelState
extends RefCounted
## One level attempt: 3 plays and 3 discards for the WHOLE level, hand of 5.

const DeckScript := preload("res://scripts/core/deck.gd")
const BoardScript := preload("res://scripts/grid/board.gd")

const HAND_SIZE := 5
const MAX_PLAYS := 3
const MAX_DISCARDS := 3

var deck
var board
var hand: Array = []
var plays_left := MAX_PLAYS
var discards_left := MAX_DISCARDS
var jokers: Array = []


func _init(layout: Array, seed_value: int, hp_layout: Array = [], p_jokers: Array = []) -> void:
	deck = DeckScript.new(seed_value)
	board = BoardScript.new(layout, hp_layout)
	jokers = p_jokers
	hand = deck.draw(HAND_SIZE)


func is_won() -> bool:
	return board.is_cleared()


func is_lost() -> bool:
	if board.is_cleared():
		return false
	if plays_left == 0:
		return true
	# Stuck: no discards left and no card in hand can legally hit anything.
	return discards_left == 0 and not has_legal_play()


## True if at least one card in hand can hit some live crystal.
func has_legal_play() -> bool:
	for card in hand:
		for cell in board.hp.size():
			if board.can_hit(card, cell):
				return true
	return false


func is_over() -> bool:
	return is_won() or is_lost()


## Discards the cards at the given hand indexes (0-5 of them) and draws replacements.
## Returns false if not allowed.
func discard(indexes: Array) -> bool:
	if is_over() or discards_left <= 0 or indexes.is_empty():
		return false
	var seen := {}
	for i in indexes:
		if i < 0 or i >= hand.size() or seen.has(i):
			return false
		seen[i] = true
	var thrown: Array = []
	var kept: Array = []
	for i in hand.size():
		if seen.has(i):
			thrown.append(hand[i])
		else:
			kept.append(hand[i])
	deck.discard(thrown)
	hand = kept + deck.draw(thrown.size())
	discards_left -= 1
	return true


## Plays the cards at the given hand indexes onto targets (cell per card).
func play(indexes: Array, targets: Array) -> Dictionary:
	if is_over() or plays_left <= 0 or indexes.is_empty() or indexes.size() > HAND_SIZE:
		return {"valid": false}
	var seen := {}
	var cards: Array = []
	for i in indexes:
		if i < 0 or i >= hand.size() or seen.has(i):
			return {"valid": false}
		seen[i] = true
		cards.append(hand[i])
	var result: Dictionary = board.resolve(cards, targets, jokers)
	if not result["valid"]:
		return result
	plays_left -= 1
	var kept: Array = []
	for i in hand.size():
		if not seen.has(i):
			kept.append(hand[i])
	deck.discard(cards)
	hand = kept + deck.draw(cards.size())
	return result

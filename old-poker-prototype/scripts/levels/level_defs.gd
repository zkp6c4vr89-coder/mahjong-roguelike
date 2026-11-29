class_name LevelDefs
extends RefCounted
## Fixed level layouts. Elements: 0 fire, 1 water, 2 earth, 3 air. HP 0 = empty cell.

## Test board: 16 crystals, 1 HP each (default HP). Used by unit tests.
const FULL_TEST := [
	0, 1, 0, 1,
	1, 0, 1, 0,
	2, 3, 2, 3,
	3, 2, 3, 2,
]

const JokerDefsScript := preload("res://scripts/meta/joker_defs.gd")

## The player starts every campaign with Wide Net (one extra crystal hit per play).
static var LEVEL_1_JOKERS: Array = [JokerDefsScript.wide_net()]

## Level 1: 4 crystals (fire, water, water, fire), one of them 2 HP. A gentle first level.
const LEVEL_1_ELEMENTS := [
	0, 1, 2, 2,
	1, 0, 2, 2,
	2, 2, 2, 2,
	2, 2, 2, 2,
]
const LEVEL_1_HP := [
	1, 1, 0, 0,
	1, 2, 0, 0,
	0, 0, 0, 0,
	0, 0, 0, 0,
]

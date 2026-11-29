extends RefCounted
## The Spirit's typing follows the same global speed setting as the scoring show (tests run it faster).
const TuneScript := preload("res://scripts/ui/juice_tuning.gd")


static func speed() -> float:
	return TuneScript.speed

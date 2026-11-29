extends RefCounted
## Animation timing taken from the MEASURED sounds (assets/audio/sfx_measurements.json, written by make_sfx.py):
## duration, attack (time to the loudest moment), brightness (spectral centroid), shape and hit times.
## An animation lasts as long as its sound (at least 0.15 s), its big moment lands on the attack, multi-hit sounds
## get a hit per hit, brightness picks the motion style, and the level in sfx_levels.gd picks the size.

const LevelsScript := preload("res://scripts/audio/sfx_levels.gd")
const PATH := "res://assets/audio/sfx_measurements.json"
const MIN_LENGTH := 0.15

static var _data: Dictionary = {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed


## The measurement for a file name; a family name ("coin") uses its first variant ("coin1").
static func info(sound: String) -> Dictionary:
	_load()
	if _data.has(sound):
		return _data[sound]
	for suffix in ["1", "2", "3"]:
		if _data.has(sound + suffix):
			return _data[sound + suffix]
	return {}


static func duration(sound: String) -> float:
	return maxf(float(info(sound).get("duration", MIN_LENGTH)), MIN_LENGTH)


static func attack(sound: String) -> float:
	return float(info(sound).get("attack", 0.0))


static func hits(sound: String) -> Array:
	var h: Array = info(sound).get("hits", [])
	return h if not h.is_empty() else [attack(sound)]


## "sharp" (bright, centroid over ~6000 Hz), "heavy" (dark, under ~1500 Hz) or "bouncy" (middle).
static func style(sound: String) -> String:
	match str(info(sound).get("brightness", "middle")):
		"bright":
			return "sharp"
		"dark":
			return "heavy"
	return "bouncy"


## Louder sounds get bigger animations: 0.7 at -18 dB up to 1.3 at -4 dB (levels from sfx_levels.gd).
static func size(sound: String) -> float:
	var db: float = float(LevelsScript.LEVELS.get(sound, LevelsScript.LEVELS.get(_family(sound), -8.0)))
	return clampf(remap(db, -18.0, -4.0, 0.7, 1.3), 0.7, 1.3)


static func _family(n: String) -> String:
	var i := n.length()
	while i > 0 and n[i - 1] >= "0" and n[i - 1] <= "9":
		i -= 1
	return n.substr(0, i) if i > 0 else n


## Motion curve for the style: sharp = quick ease-out, bouncy = a little overshoot, heavy = slow with a big settle.
static func trans(sound: String) -> Tween.TransitionType:
	match style(sound):
		"sharp":
			return Tween.TRANS_EXPO
		"heavy":
			return Tween.TRANS_BOUNCE
	return Tween.TRANS_BACK


## Seconds to wait before STARTING the sound so its loudest moment lands `peak_in` seconds from now.
static func lead(sound: String, peak_in: float) -> float:
	return maxf(peak_in - attack(sound), 0.0)


## How far into the animation the sound's peak is, scaled to a given animation length.
static func peak_fraction(sound: String) -> float:
	return clampf(attack(sound) / duration(sound), 0.0, 1.0)


## How loud the sound is at time t (0..1), from its rising-build shape: used for the explosion build-up shake.
static func build_curve(sound: String, t: float) -> float:
	var d := duration(sound)
	var x := clampf(t / maxf(d, 0.01), 0.0, 1.0)
	return x * x   # the synthesised build-ups rise as t squared (make_sfx.py: np.linspace(0, 1) ** 2)

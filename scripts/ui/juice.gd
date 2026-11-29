extends Node
## One place for feel: screen shake (trauma model), flash, procedural tones with pitch, hitstop.
## Gameplay never decides outcomes here; this only shows what was already computed.

const TuningScript := preload("res://scripts/ui/juice_tuning.gd")

var target: Control            ## the node that shakes
var trauma := 0.0
var rest_pos := Vector2.ZERO
var flash_rect: ColorRect
var _noise := FastNoiseLite.new()
var _time := 0.0
var _streams := {}
var _players: Array = []
var _warned := {}


func setup(p_target: Control, p_flash_parent: Control) -> void:
	target = p_target
	rest_pos = target.position
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 0.96, 0.85, 0)       # warm off-white, never full white
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p_flash_parent.add_child(flash_rect)
	_noise.frequency = 2.0
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func _process(delta: float) -> void:
	_time += delta
	if target == null or not is_instance_valid(target):
		return
	if trauma > 0.0:
		trauma = maxf(trauma - TuningScript.SHAKE_DECAY * delta, 0.0)
		var amt: float = trauma * trauma * TuningScript.SHAKE_MAX_PX * TuningScript.shake_scale
		if TuningScript.reduced_motion:
			amt = 0.0
		target.position = rest_pos + Vector2(_noise.get_noise_2d(_time * 60.0, 0.0), _noise.get_noise_2d(0.0, _time * 60.0 + 99.0)) * amt
		if trauma == 0.0:
			target.position = rest_pos


func shake(amount: float) -> void:
	if TuningScript.reduced_motion:
		return
	trauma = clampf(trauma + amount, 0.0, 1.0)


func flash(strength: float = 1.0, color: Color = Color(1, 0.96, 0.85)) -> void:
	if TuningScript.reduced_motion or flash_rect == null:
		return
	flash_rect.color = Color(color.r, color.g, color.b, 0.0)
	var tw := flash_rect.create_tween()
	tw.tween_property(flash_rect, "color:a", TuningScript.FLASH_ALPHA * clampf(strength, 0.2, 1.5), TuningScript.t(TuningScript.FLASH_TIME) * 0.4)
	tw.tween_property(flash_rect, "color:a", 0.0, TuningScript.t(TuningScript.FLASH_TIME))


## Short pause that leaves input and audio running (tweens elsewhere are not paused: only the caller waits).
func hitstop(seconds: float) -> void:
	if TuningScript.reduced_motion:
		return
	await get_tree().create_timer(TuningScript.t(seconds)).timeout


# ------------------------------------------------------------------ tones (no audio files needed)

## name -> [frequency Hz, length s, decay, wave]. wave: 0 sine, 1 square-ish, 2 noise burst.
const TONES := {
	"chips_add": [660.0, 0.07, 28.0, 0],
	"mult_add": [330.0, 0.14, 14.0, 1],
	"xmult": [440.0, 0.3, 7.0, 1],
	"slam": [90.0, 0.35, 8.0, 2],
	"total_tick": [1200.0, 0.025, 90.0, 0],
	"target_cross": [523.0, 0.5, 4.5, 0],
	"tile_clack": [180.0, 0.05, 60.0, 2],
}


func _stream_for(sound: String) -> AudioStreamWAV:
	if _streams.has(sound):
		return _streams[sound]
	var spec: Array = TONES[sound]
	var rate := 22050
	var n: int = int(float(spec[1]) * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in n:
		var tt: float = float(i) / rate
		var env: float = exp(-float(spec[2]) * tt)
		var v: float
		match int(spec[3]):
			0: v = sin(TAU * float(spec[0]) * tt)
			1: v = signf(sin(TAU * float(spec[0]) * tt)) * 0.45 + sin(TAU * float(spec[0]) * 0.5 * tt) * 0.4
			_: v = rng.randf_range(-1.0, 1.0) * (0.6 + 0.4 * sin(TAU * float(spec[0]) * tt))
		data.encode_s16(i * 2, int(clampf(v * env, -1.0, 1.0) * 14000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	_streams[sound] = w
	return w


func sfx(sound: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if TuningScript.muted:
		return
	if not TONES.has(sound):
		if not _warned.has(sound):
			_warned[sound] = true
			print("Juice: no sound named ", sound)
		return
	for p in _players:
		if not p.playing:
			p.stream = _stream_for(sound)
			p.pitch_scale = pitch
			p.volume_db = volume_db
			p.play()
			return


## Compact form of a number: 1,234 above a thousand, 1.2M above a million.
static func fmt(n: int) -> String:
	if n >= 1000000:
		return "%.1fM" % (float(n) / 1000000.0)
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

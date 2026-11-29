extends Control
## The main background: ink dropped in water (assets/shaders/ink.gdshader). The shader samples on a coarse grid
## (about 1/4 resolution), so it reads soft and slightly pixelated and stays cheap.
## set_state() blends the colours over 1 s; pulse() swings it toward a colour (the slam) and eases back over 1 s;
## surge() makes it churn faster for a moment (big hands). Reduced motion slows it to a quarter speed.

const TuneScript := preload("res://scripts/ui/juice_tuning.gd")
const SHADER := preload("res://assets/shaders/ink.gdshader")

## state -> [base, swirl, accent], all dark so the UI on top stays readable.
const PALETTES := {
	"title": [Color("3a0c12"), Color("0b2a22"), Color("6a1a22")],
	"select": [Color("0b2f31"), Color("070f12"), Color("124a4a")],
	"table": [Color("15382e"), Color("08130f"), Color("1f5a46")],
	"boss": [Color("1a0a0a"), Color("050505"), Color("5a1a1a")],
	"shop": [Color("4a3510"), Color("2e0a0a"), Color("7a5a18")],
	"scroll": [Color("5a5238"), Color("3a0f10"), Color("8a2a2a")],
	"charm": [Color("4a0f10"), Color("3a2a08"), Color("8a6a1a")],
	"fortune": [Color("0e3a2c"), Color("060d0c"), Color("1f6a4a")],
	"over": [Color("2b2b2b"), Color("101010"), Color("444444")],
}

var rect: ColorRect
var mat: ShaderMaterial
var t := 0.0
var speed := 1.0
var surge_speed := 0.0          ## extra speed that decays back to 0
var blend := 1.0
var from_cols: Array = PALETTES["table"].duplicate()
var to_cols: Array = PALETTES["table"].duplicate()
var cur_cols: Array = PALETTES["table"].duplicate()
var pulse_amount := 0.0
var pulse_target := 0.0
var pulse_color := Color.WHITE
var pulse_tween: Tween
var state_name := "table"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect = ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	rect.material = mat
	add_child(rect)
	_push()


## Colours for a state; `accent` replaces the accent colour (the boss table uses the boss's colour).
func set_state(name: String, accent = null) -> void:
	var p: Array = PALETTES.get(name, PALETTES["table"]).duplicate()
	if accent is Color:
		p[2] = accent
		p[0] = (accent as Color).darkened(0.8)
	if name == state_name and accent == null and blend >= 1.0 and cur_cols == p:
		return
	state_name = name
	from_cols = cur_cols.duplicate()
	to_cols = p
	blend = 0.0


## The slam: swing toward `color`, then ease back over `seconds`.
func pulse(color: Color, seconds: float = 1.0, strength: float = 1.0) -> void:
	pulse_color = color
	if pulse_tween != null:
		pulse_tween.kill()
	pulse_amount = clampf(strength, 0.0, 1.0)
	pulse_tween = create_tween()
	pulse_tween.tween_property(self, "pulse_amount", 0.0, TuneScript.t(seconds)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Churn faster for a moment, then calm (bigger hands surge more).
func surge(extra: float, seconds: float = 1.5) -> void:
	surge_speed = extra
	var tw := create_tween()
	tw.tween_property(self, "surge_speed", 0.0, TuneScript.t(seconds))


func _process(delta: float) -> void:
	var slow: float = 0.25 if TuneScript.reduced_motion else 1.0
	t += delta * (speed + surge_speed) * slow * maxf(TuneScript.speed, 0.1)
	if blend < 1.0:
		blend = minf(blend + delta / 1.0, 1.0)
	for i in 3:
		cur_cols[i] = (from_cols[i] as Color).lerp(to_cols[i], smoothstep(0.0, 1.0, blend))
	_push()


func _push() -> void:
	if mat == null:
		return
	mat.set_shader_parameter("col_a", cur_cols[0])
	mat.set_shader_parameter("col_b", cur_cols[1])
	mat.set_shader_parameter("col_c", cur_cols[2])
	mat.set_shader_parameter("pulse", pulse_amount)
	mat.set_shader_parameter("pulse_col", pulse_color)
	mat.set_shader_parameter("t", t)

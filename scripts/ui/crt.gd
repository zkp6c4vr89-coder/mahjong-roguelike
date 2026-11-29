extends CanvasLayer
## The CRT finish: one post-process shader over every screen (menus, shop, modals). boost() makes the scanlines
## stronger for a moment (big hits). If the shader ever fails on a platform, set `fallback = true`: static
## scanline + vignette overlays always work.

const TuneScript := preload("res://scripts/ui/juice_tuning.gd")
const SHADER := preload("res://assets/shaders/crt.gdshader")

var rect: ColorRect
var mat: ShaderMaterial
var base_scan := 0.15
var scan_extra := 0.0
var enabled := true


func _ready() -> void:
	layer = 100
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	rect.material = mat
	add_child(rect)
	_apply()


func set_enabled(on: bool) -> void:
	enabled = on
	if rect != null:
		rect.visible = on


## Scanlines get stronger for `seconds` (0.2 s on the slam).
func boost(amount: float = 0.15, seconds: float = 0.2) -> void:
	if TuneScript.reduced_motion:
		return
	scan_extra = amount
	var tw := create_tween()
	tw.tween_property(self, "scan_extra", 0.0, TuneScript.t(seconds))


func _process(_delta: float) -> void:
	_apply()


func _apply() -> void:
	if mat == null:
		return
	mat.set_shader_parameter("scan_strength", base_scan + scan_extra)
	mat.set_shader_parameter("animate", 0.0 if TuneScript.reduced_motion else 1.0)
	mat.set_shader_parameter("res", Vector2(1280.0, 720.0))

extends RefCounted
## Small helpers on top of spring.gd: springy cards, dissolve, pop-in text.

const SpringScript := preload("res://scripts/ui/spring.gd")
const DissolveShader := preload("res://assets/shaders/dissolve.gdshader")
const TuneScript := preload("res://scripts/ui/juice_tuning.gd")


## A plain Control of `size` that holds a card and gives it springs, idle sway, hover lift and the 3D tilt.
static func card_holder(size: Vector2, child: Control = null) -> Control:
	var h := Control.new()
	h.custom_minimum_size = size
	h.size = size
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if child != null:
		h.add_child(child)
	return h


## Burns `node` away (progress 0 to 1) with a glowing edge, then frees it. Returns the tween.
static func dissolve(node: CanvasItem, color: Color, seconds: float = 0.6, free_after: bool = true) -> Tween:
	var m := ShaderMaterial.new()
	m.shader = DissolveShader
	m.set_shader_parameter("edge_color", color)
	m.set_shader_parameter("seed", randf() * 10.0)
	m.set_shader_parameter("progress", 0.0)
	node.material = m
	var tw := node.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("progress", v), 0.0, 1.0, TuneScript.t(seconds))
	if free_after:
		tw.tween_callback(node.queue_free)
	return tw


## The same shader run backwards: the object burns into view.
static func burn_in(node: CanvasItem, color: Color, seconds: float = 0.6) -> Tween:
	var m := ShaderMaterial.new()
	m.shader = DissolveShader
	m.set_shader_parameter("edge_color", color)
	m.set_shader_parameter("seed", randf() * 10.0)
	m.set_shader_parameter("progress", 1.0)
	node.material = m
	var tw := node.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("progress", v), 1.0, 0.0, TuneScript.t(seconds))
	tw.tween_callback(func(): node.material = null)
	return tw


## Living text: a RichTextLabel that waves and pops in letter by letter (0.02 s apart).
static func living_label(text: String, size: int, color: Color, wave := true) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", size)
	l.add_theme_color_override("default_color", color)
	l.add_theme_constant_override("outline_size", maxi(size / 8, 3))
	l.add_theme_color_override("font_outline_color", Color("14100e"))
	l.text = "[center][wave amp=14 freq=4]%s[/wave][/center]" % text if wave and not TuneScript.reduced_motion else "[center]%s[/center]" % text
	l.visible_characters = 0
	var n := text.length()
	var tw := l.create_tween()
	tw.tween_method(func(v: float): l.visible_characters = int(v), 0.0, float(n + 12), TuneScript.t(0.02 * n))
	return l


## Rolling numbers: every character that is a digit scrolls like a slot-machine reel and settles on its new value,
## the rightmost first and each next one 0.05 s later, with a small overshoot pop. set_now() skips to the end.
static func roll(label: Label, text: String, seconds: float = 0.2) -> void:
	if label.text == text:
		return
	if TuneScript.reduced_motion or not label.is_inside_tree():
		set_now(label, text)
		return
	var old = (label.get_meta("roll_tween") if label.has_meta("roll_tween") else null)
	if old is Tween and old.is_valid():
		old.kill()
	var n := text.length()
	var total: float = maxf(seconds, 0.12) + 0.05 * float(n)
	var tw := label.create_tween()
	label.set_meta("roll_tween", tw)
	tw.tween_method(func(t: float):
		var out := ""
		for i in n:
			var from_right: int = n - 1 - i                       # 0 = the rightmost digit
			var settle: float = 0.12 + 0.05 * float(from_right)   # the rightmost settles first, each next one 0.05 s later
			var ch: String = text[i]
			if ch >= "0" and ch <= "9" and t < settle:
				ch = str((int(t * 45.0) + i * 7 + from_right * 3) % 10)
			out += ch
		label.text = out, 0.0, total, TuneScript.t(total))
	tw.tween_callback(func(): label.text = text)
	label.pivot_offset = label.size / 2.0
	label.scale = Vector2.ONE * 1.15
	label.create_tween().tween_property(label, "scale", Vector2.ONE, TuneScript.t(0.22)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func set_now(label: Label, text: String) -> void:
	var old = (label.get_meta("roll_tween") if label.has_meta("roll_tween") else null)
	if old is Tween and old.is_valid():
		old.kill()
	label.text = text


## A short trail of small sparks from one control to another (tile to the Chips box, Charm to the Mult box).
static func trail(parent: Node, from: Vector2, to: Vector2, color: Color, count: int = 6) -> void:
	if TuneScript.reduced_motion:
		return
	for k in count:
		var dot := ColorRect.new()
		dot.color = color.lightened(0.25)
		var sz := randf_range(5.0, 8.0)
		dot.size = Vector2(sz, sz)
		dot.pivot_offset = dot.size / 2.0
		dot.rotation = randf() * TAU
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(dot)
		dot.global_position = from + Vector2(randf_range(-10, 10), randf_range(-10, 10))
		var mid: Vector2 = (from + to) / 2.0 + Vector2(randf_range(-40, 40), randf_range(-60, 20))
		var tw := dot.create_tween()
		tw.tween_interval(TuneScript.t(0.02 * k))
		var tw_par := tw.set_parallel(true)
		tw_par.tween_property(dot, "global_position", mid, TuneScript.t(0.12)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_par.tween_property(dot, "rotation", dot.rotation + randf_range(-2.0, 2.0), TuneScript.t(0.26))
		tw.chain().set_parallel(true)
		tw.tween_property(dot, "global_position", to, TuneScript.t(0.14)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(dot, "scale", Vector2(0.2, 0.2), TuneScript.t(0.14))
		tw.tween_property(dot, "modulate:a", 0.0, TuneScript.t(0.14))
		tw.chain().tween_callback(dot.queue_free)

extends RefCounted
## Shared colours and small UI factories so every screen looks consistent.

const FELT := Color("17382f")
const FELT_DARK := Color("0b1f1a")
const PANEL := Color("21493d")
const PANEL_EDGE := Color("38806a")
const GOLD := Color("f4c542")
const TEXT := Color("f4eedc")
const MUTED := Color("a8c4b7")
const GOOD := Color("8fe388")
const BAD := Color("ff8f7e")
const INK := Color("1b2530")
const IVORY := Color("f7f0dd")
const IVORY_EDGE := Color("cfc4a6")
const SUIT := [Color("c43a2d"), Color("2a63b8"), Color("2e8b57"), Color("33485c"), Color("8e44ad")]


static func box(bg: Color, edge: Color = Color(0, 0, 0, 0), radius: int = 12, border: int = 0, pad: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


static var _body_font: Font
static var _title_font: Font


## Lilita One (chunky, rounded) is the game's font. Long sentences use Nunito Bold because they read better small.
static func title_font() -> Font:
	if _title_font == null:
		_title_font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	return _title_font


static func body_font() -> Font:
	if _body_font == null:
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/Nunito.ttf")
		f.variation_opentype = {"wght": 700}
		_body_font = f
	return _body_font


static func label(text: String, size: int = 20, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


## A label that wraps to the width its container gives it (use for paragraphs).
static func para(text: String, size: int = 20, color: Color = TEXT) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", body_font())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(120, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func _tex_box(path: String, margin: int, pad: int, mod: Color = Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.set_texture_margin_all(margin)
	sb.set_content_margin_all(pad)
	sb.modulate_color = mod
	return sb


## Generated black-and-gold panel (assets/art/ui/panel9.png, 56 px with a fixed 16 px corner). The colour
## arguments are kept for old call sites; the art decides the look. Ivory bubbles still use a plain box.
static func panel(bg: Color = PANEL, edge: Color = PANEL_EDGE, radius: int = 14, pad: int = 14) -> PanelContainer:
	var p := PanelContainer.new()
	if bg == IVORY:
		p.add_theme_stylebox_override("panel", box(bg, edge, radius, 2, pad))
	else:
		p.add_theme_stylebox_override("panel", _tex_box("res://assets/art/ui/panel9.png", 16, maxi(pad, 18)))
	return p


## A panel from one of the generated colour variants: "black", "blue", "red", "orange".
static func panel_kind(kind: String, pad: int = 14) -> PanelContainer:
	var file := {"black": "panel9", "blue": "panel_blue", "red": "panel_red", "orange": "panel_orange"}.get(kind, "panel9") as String
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _tex_box("res://assets/art/ui/%s.png" % file, 16, maxi(pad, 8)))
	return p


## Big numbers and titles: a thick dark outline so they read on any background.
static func big(text: String, size: int = 40, color: Color = TEXT) -> Label:
	var l := label(text, size, color)
	l.add_theme_constant_override("outline_size", maxi(size / 8, 3))
	l.add_theme_color_override("font_outline_color", Color("14100e"))
	return l


static func _btn_art(base: Color) -> String:
	if base == Color("8aa39a"):
		return "grey"
	if base == Color("5cb86a") or base == Color("59b36b"):
		return "green"
	if base == Color("d9695a"):
		return "red"
	if base == Color("4a8fe0"):
		return "blue"
	return "gold"


## Pill button from generated art: fixed round caps (16 px) and a stretched middle.
static func button(text: String, min_size: Vector2, font: int = 22, base: Color = Color("e0a526")) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func():
		var sx = b.get_node_or_null("/root/Sfx")
		if sx != null and not b.has_meta("silent"):
			sx.play("button" if min_size.y >= 44.0 else "generic1"))
	var path := "res://assets/art/ui/btn_%s.png" % _btn_art(base)
	b.add_theme_stylebox_override("normal", _tex_box(path, 16, 8))
	b.add_theme_stylebox_override("hover", _tex_box(path, 16, 8, Color(1.12, 1.12, 1.12)))
	b.add_theme_stylebox_override("pressed", _tex_box(path, 16, 8, Color(0.8, 0.8, 0.8)))
	b.add_theme_stylebox_override("disabled", _tex_box("res://assets/art/ui/btn_dead.png", 16, 8))
	b.add_theme_stylebox_override("focus", _tex_box(path, 16, 8, Color(1.25, 1.25, 1.25)))
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", Color("7f8f89"))
	return b


static func felt_background() -> TextureRect:
	var g := Gradient.new()
	g.colors = PackedColorArray([FELT.lightened(0.08), FELT, FELT_DARK])
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.45)
	t.fill_to = Vector2(1.0, 1.0)
	t.width = 512
	t.height = 512
	var r := TextureRect.new()
	r.texture = t
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

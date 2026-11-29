extends Control
## A Charm card built from generated art: the red-lacquer frame image, the Charm's icon image in the art window,
## and the name / effect as real text on top (text is never baked into images). Fixed size, like Balatro's cards.

const LookScript := preload("res://scripts/ui/look.gd")

const CARD_W := 132.0
const CARD_H := 184.0
## Measured from assets/art/ui/card_charm.png (580 x 840) by flood fill; see card_charm_layout.json.
const FRAME_SIZE := Vector2(580, 840)
const WINDOW := Rect2(110, 76, 360, 384)
const EFFECT := Rect2(86, 505, 408, 255)

static var _frame: Texture2D
static var _icons := {}

var charm: Dictionary = {}


static func frame_texture() -> Texture2D:
	if _frame == null and ResourceLoader.exists("res://assets/art/ui/card_charm.png"):
		_frame = load("res://assets/art/ui/card_charm.png")
	return _frame


static func icon_texture(id: String) -> Texture2D:
	if _icons.has(id):
		return _icons[id]
	var path := "res://assets/art/charms/%s.png" % _icon_name(id)
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_icons[id] = t
	return t


## Charm ids in the code differ from icon file names in a few places.
static func _icon_name(id: String) -> String:
	match id:
		"chip_charm":
			return "jade_coin"
		"mult_charm":
			return "red_lantern"
		"x_charm":
			return "dragon_seal"
		"pair_charm":
			return "twin_charm"
		"run_charm":
			return "runner_charm"
		"dragon_scroll":
			return "dragon_pearl"
	return id


func _init() -> void:
	custom_minimum_size = Vector2(CARD_W, CARD_H)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_charm: Dictionary) -> void:
	charm = p_charm
	queue_redraw()


func _draw() -> void:
	var f := frame_texture()
	var sx: float = CARD_W / FRAME_SIZE.x
	var sy: float = CARD_H / FRAME_SIZE.y
	if f != null:
		draw_texture_rect(f, Rect2(0, 0, CARD_W, CARD_H), false)
	else:
		draw_style_box(LookScript.box(Color("8c1c13"), Color("e0b84a"), 10, 3, 0), Rect2(0, 0, CARD_W, CARD_H))
	var win := Rect2(WINDOW.position.x * sx, WINDOW.position.y * sy, WINDOW.size.x * sx, WINDOW.size.y * sy)
	var font: Font = LookScript.title_font()      # names and numbers: Lilita One
	var body: Font = LookScript.body_font()       # the small effect text: Nunito Bold, easier to read at 10-12 px
	# The name gets its own strip at the top of the dark window, and the icon uses the space below it.
	var name_h := 17.0
	draw_rect(Rect2(win.position.x, win.position.y, win.size.x, name_h), Color(0, 0, 0, 0.55))
	draw_string(font, Vector2(win.position.x, win.position.y + 13.0), str(charm.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, win.size.x, 12, Color("f4d77a"))
	var area := Rect2(win.position.x, win.position.y + name_h, win.size.x, win.size.y - name_h)
	var icon := icon_texture(str(charm.get("id", "")))
	if icon != null:
		var ts: Vector2 = icon.get_size()
		var k: float = minf(area.size.x / ts.x, area.size.y / ts.y) * 1.12   # icons are padded in their files, so let them fill more
		var dst := Vector2(ts.x * k, ts.y * k)
		draw_texture_rect(icon, Rect2(area.position + (area.size - dst) / 2.0, dst), false)
	var eff := Rect2(EFFECT.position.x * sx, EFFECT.position.y * sy, EFFECT.size.x * sx, EFFECT.size.y * sy)
	var size := 12
	var lines := _wrap(str(charm.get("desc", "")), body, size, eff.size.x - 6.0)
	if lines.size() > 4:
		size = 10
		lines = _wrap(str(charm.get("desc", "")), body, size, eff.size.x - 6.0)
	var line_h: float = float(size) + 2.0
	var block: float = line_h * lines.size()
	var y: float = eff.position.y + (eff.size.y - block) / 2.0 + float(size) - 1.0   # centred in the ivory box
	for ln in lines:
		draw_string(body, Vector2(eff.position.x + 3.0, y), ln, HORIZONTAL_ALIGNMENT_CENTER, eff.size.x - 6.0, size, Color("1b1412"))
		y += line_h


static func _wrap(text: String, font: Font, size: int, width: float) -> Array:
	var out: Array = []
	var line := ""
	for word in text.split(" "):
		var trial: String = word if line == "" else line + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
			out.append(line)
			line = word
		else:
			line = trial
	if line != "":
		out.append(line)
	return out

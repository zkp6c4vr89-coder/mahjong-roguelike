extends Control
## A generic card built from generated art: a frame image, an icon image in the art window, a name, and effect text.
## Kinds: "fortune", "boss", "scroll". (Charms use charm_card.gd.) Text is always real text, never baked into images.

const LookScript := preload("res://scripts/ui/look.gd")

const CARD_W := 132.0
const CARD_H := 184.0

## Measured and checked by drawing the boxes on the frames: assets/art/ui/card_layouts.json (frame pixels).
const LAYOUT := {
	"fortune": {"frame": "card_fortune", "size": Vector2(678, 912), "window": Rect2(96, 89, 486, 388), "box": Rect2(87, 537, 503, 287), "text": Color("1b1412"), "name": Color("f4d77a")},
	"boss": {"frame": "card_boss", "size": Vector2(548, 774), "window": Rect2(48, 36, 452, 394), "box": Rect2(48, 465, 452, 274), "text": Color("f4eedc"), "name": Color("f4d77a")},
	"scroll": {"frame": "card_scroll", "size": Vector2(594, 777), "window": Rect2(102, 277, 389, 218), "box": Rect2(102, 502, 389, 139), "title": Rect2(99, 221, 396, 52), "text": Color("1b1412"), "name": Color("8c1c13")},
}

static var _tex := {}

var kind := "fortune"
var title := ""
var effect := ""
var icon: Texture2D
var badge := ""        ## small text in the corner, e.g. "Lv 2"


static func tex(path: String) -> Texture2D:
	if _tex.has(path):
		return _tex[path]
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_tex[path] = t
	return t


func _init() -> void:
	custom_minimum_size = Vector2(CARD_W, CARD_H)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_kind: String, p_title: String, p_effect: String, p_icon: Texture2D, p_badge: String = "") -> void:
	kind = p_kind
	title = p_title
	effect = p_effect
	icon = p_icon
	badge = p_badge
	queue_redraw()


func _draw() -> void:
	var L: Dictionary = LAYOUT[kind]
	var frame := tex("res://assets/art/ui/%s.png" % L["frame"])
	var fs: Vector2 = L["size"]
	var sx: float = CARD_W / fs.x
	var sy: float = CARD_H / fs.y
	if frame != null:
		draw_texture_rect(frame, Rect2(0, 0, CARD_W, CARD_H), false)
	else:
		draw_style_box(LookScript.box(Color("21493d"), Color("e0b84a"), 10, 3, 0), Rect2(0, 0, CARD_W, CARD_H))
	var win := Rect2(L["window"].position.x * sx, L["window"].position.y * sy, L["window"].size.x * sx, L["window"].size.y * sy)
	var box := Rect2(L["box"].position.x * sx, L["box"].position.y * sy, L["box"].size.x * sx, L["box"].size.y * sy)
	var font: Font = LookScript.title_font()      # names and numbers: Lilita One
	var body: Font = LookScript.body_font()       # the small effect text: Nunito Bold, easier to read at 10-12 px
	var name_h := 0.0
	if kind == "fortune" or kind == "boss":
		name_h = 17.0
		draw_rect(Rect2(win.position.x, win.position.y, win.size.x, name_h), Color(0, 0, 0, 0.55))
		draw_string(font, Vector2(win.position.x, win.position.y + 13.0), title, HORIZONTAL_ALIGNMENT_CENTER, win.size.x, 12, L["name"])
	var area := Rect2(win.position.x, win.position.y + name_h, win.size.x, win.size.y - name_h)
	if icon != null:
		var ts: Vector2 = icon.get_size()
		var k: float = minf(area.size.x / ts.x, area.size.y / ts.y) * 1.08
		var dst := Vector2(ts.x * k, ts.y * k)
		draw_texture_rect(icon, Rect2(area.position + (area.size - dst) / 2.0, dst), false)
	if kind == "scroll":
		# Name under the bow, tiles in the middle, a short effect under the tiles (all clear of the rollers).
		var tr: Rect2 = L["title"]
		var tb := Rect2(tr.position.x * sx, tr.position.y * sy, tr.size.x * sx, tr.size.y * sy)
		draw_string(font, Vector2(tb.position.x, tb.position.y + tb.size.y * 0.95), title, HORIZONTAL_ALIGNMENT_CENTER, tb.size.x, 13, L["name"])
		draw_string(font, Vector2(box.position.x, box.position.y + box.size.y * 0.62), effect, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 22, Color("1b1412"))
	else:
		_draw_wrapped(effect, body, box.position, box.size.x, 12, L["text"], 0, box.size.y)
	if badge != "":
		var bw := 30.0
		draw_circle(Vector2(CARD_W - 18.0, CARD_H - 18.0), 13.0, Color("8c1c13"))
		draw_arc(Vector2(CARD_W - 18.0, CARD_H - 18.0), 13.0, 0.0, TAU, 24, Color("e0b84a"), 2.0)
		draw_string(font, Vector2(CARD_W - 18.0 - bw / 2.0, CARD_H - 14.0), badge, HORIZONTAL_ALIGNMENT_CENTER, bw, 10, Color("f4d77a"))


func _draw_wrapped(text: String, font: Font, origin: Vector2, width: float, size: int, col: Color, extra_top: int, height: float = 0.0) -> void:
	var s := size
	var lines := _wrap(text, font, s, width - 6.0)
	if height > 0.0 and lines.size() > 4:
		s = 10
		lines = _wrap(text, font, s, width - 6.0)
	var line_h: float = float(s) + 2.0
	var y: float = origin.y + float(s) - 1.0
	if height > 0.0:
		y = origin.y + (height - line_h * lines.size()) / 2.0 + float(s) - 1.0   # centred in the box
	for ln in lines:
		draw_string(font, Vector2(origin.x + 3.0, y), ln, HORIZONTAL_ALIGNMENT_CENTER, width - 6.0, s, col)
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

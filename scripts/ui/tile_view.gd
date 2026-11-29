extends Control
## One Mahjong tile drawn entirely in code. Suits differ by SHAPE (numerals, dots, sticks) as
## well as colour, so colour is never the only cue.

signal clicked(view)

const TileScript := preload("res://scripts/core/tile.gd")
const LookScript := preload("res://scripts/ui/look.gd")

const W := 56.0
const H := 80.0
const LIFT := 14.0

var tile_w := W
var tile_h := H
var tile_lift := LIFT

## Generated tile-face images (assets/art/tiles). Loaded once and shared. Falls back to the old drawn tile
## if an image is missing, so a missing file never breaks the game.
static var _cache := {}


static func face_texture(id: int) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var path := ""
	if id >= 9 and id < 18:
		path = "res://assets/art/tiles/circle_%d.png" % (id - 8)
	elif id >= 18 and id < 27:
		path = "res://assets/art/tiles/bamboo_%d.png" % (id - 17)
	elif id >= 31:
		path = "res://assets/art/tiles/dragon_%s.png" % ["red", "green", "white"][id - 31]
	var tex: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		tex = load(path)
	_cache[id] = tex
	return tex

## Rows of glyphs used to lay out 1-9 dots / sticks.
const LAYOUTS := {
	1: [1], 2: [1, 1], 3: [1, 1, 1], 4: [2, 2], 5: [2, 1, 2],
	6: [2, 2, 2], 7: [1, 2, 2, 2], 8: [2, 2, 2, 2], 9: [3, 3, 3],
}

var tile_id := 0
var index := -1
var counted := false
var selected := false
var clickable := false
var hovered := false
var flip := 1.0              ## -1 = back showing, 0 = edge-on, 1 = face showing (the deal flips tiles over)
var glow := false            ## soft gold halo (the coach hint)


func _init() -> void:
	custom_minimum_size = Vector2(W, H + LIFT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	mouse_entered.connect(func(): _set_hover(true))
	mouse_exited.connect(func(): _set_hover(false))


func set_tile_size(p_w: float, p_h: float, p_lift: float) -> void:
	tile_w = p_w
	tile_h = p_h
	tile_lift = p_lift
	custom_minimum_size = Vector2(tile_w, tile_h + tile_lift)
	size = custom_minimum_size
	queue_redraw()


func setup(id: int, idx: int, p_counted: bool, p_selected: bool, p_clickable: bool) -> void:
	tile_id = id
	index = idx
	counted = p_counted
	selected = p_selected
	clickable = p_clickable
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW
	queue_redraw()


func _set_hover(v: bool) -> void:
	hovered = v
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if clickable and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)


func _draw() -> void:
	if absf(flip - 1.0) > 0.001:
		var w: float = maxf(absf(flip), 0.03)
		draw_set_transform(Vector2(tile_w * (1.0 - w) / 2.0, 0), 0.0, Vector2(w, 1.0))
		if flip < 0.0:
			var back: Texture2D = load("res://assets/art/ui/tile_back.png") if ResourceLoader.exists("res://assets/art/ui/tile_back.png") else null
			if back != null:
				draw_texture_rect(back, Rect2(0, tile_lift, tile_w, tile_h), false)
			return
	var y0 := tile_lift
	if selected:
		y0 = 0.0
	elif hovered and clickable:
		y0 = tile_lift * 0.55
	var r := Rect2(0, y0, tile_w, tile_h)
	if glow:
		draw_style_box(LookScript.box(Color(1.0, 0.85, 0.3, 0.35), Color(1.0, 0.85, 0.3, 0.0), 14, 0, 0), Rect2(-5, y0 - 5, tile_w + 10, tile_h + 10))
	# Shadow
	draw_style_box(LookScript.box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 9, 0, 0), Rect2(2, y0 + 4, tile_w, tile_h))
	# Face
	var edge := LookScript.IVORY_EDGE
	var border := 3
	if selected:
		edge = Color.WHITE
		border = 5
	elif counted:
		edge = LookScript.GOLD
		border = 5
	var tex := face_texture(tile_id)
	if tex != null:
		# The generated image is the whole tile (face and carved edge). Selection and scoring show as an outline.
		draw_texture_rect(tex, r, false)
		if selected or counted:
			draw_style_box(LookScript.box(Color(0, 0, 0, 0), edge, 9, border, 0), r)
		return
	var face := LookScript.box(LookScript.IVORY, edge, 9, border, 0)
	draw_style_box(face, r)
	# Bottom edge strip gives the tile some thickness
	draw_style_box(LookScript.box(Color("2f9e7a"), Color(0, 0, 0, 0), 4, 0, 0), Rect2(6, y0 + tile_h - 9, tile_w - 12, 5))
	_draw_glyph(r)


func _draw_glyph(r: Rect2) -> void:
	var id := tile_id
	var font: Font = ThemeDB.fallback_font
	var suit := TileScript.suit(id)
	var col: Color = LookScript.SUIT[suit]
	var c := r.position + Vector2(tile_w / 2.0, (tile_h - 9.0) / 2.0)
	if id < 27:
		var rank := TileScript.rank(id)
		draw_string(font, r.position + Vector2(5, 18), str(rank), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
		if suit == 0:
			draw_string(font, Vector2(r.position.x, c.y + 12), str(rank), HORIZONTAL_ALIGNMENT_CENTER, tile_w, 40, col)
			draw_string(font, Vector2(r.position.x, r.position.y + tile_h - 16), "CHAR", HORIZONTAL_ALIGNMENT_CENTER, tile_w, 11, col)
		elif suit == 1:
			_draw_grid(c + Vector2(0, 2), rank, col, true)
		else:
			_draw_grid(c + Vector2(0, 2), rank, col, false)
	elif id < 31:
		var letters := ["E", "S", "W", "N"]
		draw_string(font, Vector2(r.position.x, c.y + 14), letters[id - 27], HORIZONTAL_ALIGNMENT_CENTER, tile_w, 44, col)
		draw_string(font, Vector2(r.position.x, r.position.y + tile_h - 16), "WIND", HORIZONTAL_ALIGNMENT_CENTER, tile_w, 11, col)
	else:
		var which := id - 31
		var box_rect := Rect2(c - Vector2(14, 22), Vector2(28, 40))
		if which == 0:
			draw_style_box(LookScript.box(Color("c43a2d"), Color("8e2418"), 7, 2, 0), box_rect)
		elif which == 1:
			draw_style_box(LookScript.box(Color("2e8b57"), Color("1c5c38"), 7, 2, 0), box_rect)
		else:
			draw_style_box(LookScript.box(Color(1, 1, 1, 0), Color("2a63b8"), 7, 4, 0), box_rect)
		var names := ["RED", "GREEN", "WHITE"]
		draw_string(font, Vector2(r.position.x, r.position.y + tile_h - 16), names[which], HORIZONTAL_ALIGNMENT_CENTER, tile_w, 11, col)


## Draws rank dots (circle suit) or sticks (bamboo suit) in rows.
func _draw_grid(center: Vector2, rank: int, col: Color, dots: bool) -> void:
	var rows: Array = LAYOUTS[rank]
	var row_h := 12.0 if rows.size() > 3 else 16.0
	var top := center.y - row_h * (rows.size() - 1) / 2.0
	for ri in rows.size():
		var n: int = rows[ri]
		for k in n:
			var x := center.x + (float(k) - (n - 1) / 2.0) * 14.0
			var y := top + ri * row_h
			if dots:
				draw_circle(Vector2(x, y), 5.0, col)
				draw_circle(Vector2(x, y), 2.0, LookScript.IVORY)
			else:
				draw_style_box(LookScript.box(col, col.darkened(0.4), 3, 1, 0), Rect2(x - 3.0, y - 6.0, 6.0, 12.0))

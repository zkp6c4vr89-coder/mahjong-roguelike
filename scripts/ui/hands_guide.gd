extends Control
## Hand guide: every hand type with example tiles, what it needs and base chips x mult.
## Tile ids: 9-17 circles 1-9, 18-26 bamboo 1-9, 31-33 dragons.

signal closed

const LookScript := preload("res://scripts/ui/look.gd")
const TileViewScript := preload("res://scripts/ui/tile_view.gd")
const HandScript := preload("res://scripts/core/hand_eval.gd")
const T := HandScript.T

const INFO := {
	T.HIGH_TILE: ["One tile.", [[31]]],
	T.PAIR: ["Two identical tiles.", [[14, 14]]],
	T.RUN: ["Three in a row from one suit (3-4-5 of Circles). Never with Dragons.", [[11, 12, 13]]],
	T.TWO_PAIRS: ["Two different pairs.", [[11, 11], [20, 20]]],
	T.SET_EYES: ["A run plus a pair (the shape of a Mahjong hand).", [[18, 19, 20], [31, 31]]],
	T.PURE_HAND: ["A run plus a pair, all five tiles from ONE suit.", [[9, 10, 11], [16, 16]]],
	T.TRIPLET: ["Three identical tiles.", [[20, 20, 20]]],
	T.FULL_HOUSE: ["A triplet plus a pair.", [[31, 31, 31], [20, 20]]],
	T.PURE_STRAIGHT: ["Five in a row, all one suit.", [[18, 19, 20, 21, 22]]],
	T.PURE_HOUSE: ["A triplet plus a pair, all one suit.", [[11, 11, 11], [15, 15]]],
	T.KONG: ["Four identical tiles.", [[20, 20, 20, 20]]],
}


## One line for the shop: "Pair: two identical tiles. 10 x 2."
static func short_for(hand_name: String) -> String:
	for t in INFO:
		if HandScript.NAMES[t] == hand_name:
			return "%s %d x %d." % [INFO[t][0], HandScript.BASE[t][0], HandScript.BASE[t][1]]
	return ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := LookScript.panel(LookScript.PANEL, LookScript.GOLD, 18, 16)
	card.custom_minimum_size = Vector2(1040, 620)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(LookScript.label("HANDS", 30, LookScript.GOLD))
	v.add_child(LookScript.para("Play up to 5 tiles. The best hand inside them scores: its CHIPS (plus the number on each tile that forms it) x its MULT. Scrolls in the shop level a hand up.", 15, LookScript.MUTED))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for t in range(HandScript.NAMES.size() - 1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		list.add_child(row)
		var text := VBoxContainer.new()
		text.custom_minimum_size = Vector2(440, 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.clip_contents = true
		row.add_child(text)
		text.add_child(LookScript.label("%s    %d x %d" % [HandScript.NAMES[t], HandScript.BASE[t][0], HandScript.BASE[t][1]], 18, LookScript.GOLD))
		text.add_child(LookScript.para("Each level: +%d chips, +%d mult" % [HandScript.PER_LEVEL[t][0], HandScript.PER_LEVEL[t][1]], 13, LookScript.MUTED))
		text.add_child(LookScript.para(INFO[t][0], 14, LookScript.TEXT))
		var tiles := HBoxContainer.new()
		tiles.add_theme_constant_override("separation", 10)
		for g in INFO[t][1]:
			var box := HBoxContainer.new()
			box.add_theme_constant_override("separation", 2)
			for id in g:
				var tv: Control = TileViewScript.new()
				box.add_child(tv)
				tv.setup(id, -1, true, false, false)
			tiles.add_child(box)
		row.add_child(tiles)
	var b := LookScript.button("Got it", Vector2(240, 46), 22)
	b.pressed.connect(close)
	v.add_child(b)


func close() -> void:
	closed.emit()
	queue_free()

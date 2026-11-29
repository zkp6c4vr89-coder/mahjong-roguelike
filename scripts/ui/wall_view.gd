extends Control
## Wall viewer: how many copies of each tile kind are still in the wall.

signal closed

const LookScript := preload("res://scripts/ui/look.gd")
const TileViewScript := preload("res://scripts/ui/tile_view.gd")

var wall: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var counts := {}
	for t in wall:
		counts[t] = int(counts.get(t, 0)) + 1
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := LookScript.panel(LookScript.PANEL, LookScript.GOLD, 18, 18)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	v.add_child(LookScript.label("THE WALL  (%d tiles left)" % wall.size(), 28, LookScript.GOLD))
	v.add_child(LookScript.para("Tiles still in the wall, not in your hand. Counting what is left tells you if a draw is worth chasing.", 15, LookScript.MUTED))
	for group in [[0, 9, "CHARACTERS"], [9, 18, "CIRCLES"], [18, 27, "BAMBOO"], [27, 31, "WINDS"], [31, 34, "DRAGONS"]]:
		var present := false
		for kk in range(group[0], group[1]):
			if counts.has(kk):
				present = true
		if not present and group[2] != "CIRCLES" and group[2] != "BAMBOO" and group[2] != "DRAGONS":
			continue
		v.add_child(LookScript.label(group[2], 14, LookScript.MUTED))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		v.add_child(row)
		for k in range(group[0], group[1]):
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 2)
			row.add_child(col)
			var tv: Control = TileViewScript.new()
			col.add_child(tv)
			tv.setup(k, -1, int(counts.get(k, 0)) > 0, false, false)
			var n: int = int(counts.get(k, 0))
			var l := LookScript.label("x%d" % n, 18, LookScript.GOOD if n >= 3 else (LookScript.TEXT if n > 0 else LookScript.BAD))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(l)
	var b := LookScript.button("Close", Vector2(220, 46), 22)
	b.pressed.connect(close)
	v.add_child(b)


func close() -> void:
	closed.emit()
	queue_free()

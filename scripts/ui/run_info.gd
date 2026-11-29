extends Control
## Run info: every hand type with its current level, chips x mult (with Scrolls applied) and times played.
## Also lists Charms in order and the wall size. Opened from the Info button on any screen.

signal closed

const LookScript := preload("res://scripts/ui/look.gd")
const HandScript := preload("res://scripts/core/hand_eval.gd")

var run


## Chips and mult of a hand type at the run's current Scroll level.
static func hand_numbers(type: int, levels: Dictionary) -> Array:
	var lv: int = int(levels.get(HandScript.NAMES[type], 0))
	return [HandScript.BASE[type][0] + HandScript.PER_LEVEL[type][0] * lv, HandScript.BASE[type][1] + HandScript.PER_LEVEL[type][1] * lv, lv]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := LookScript.panel(LookScript.PANEL, LookScript.GOLD, 18, 16)
	card.custom_minimum_size = Vector2(900, 600)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(LookScript.label("RUN INFO", 30, LookScript.GOLD))
	var shown := {"Five Identical": true}
	var header := HBoxContainer.new()
	v.add_child(header)
	for h in [["HAND", 250], ["LEVEL", 90], ["CHIPS", 110], ["MULT", 90], ["PLAYED", 100]]:
		var l := LookScript.label(h[0], 15, LookScript.MUTED)
		l.custom_minimum_size = Vector2(h[1], 0)
		header.add_child(l)
	for t in range(HandScript.NAMES.size()):
		var name: String = HandScript.NAMES[t]
		var played: int = int(run.plays.get(name, 0))
		if t == HandScript.T.FIVE_IDENTICAL and played == 0:
			continue   # secret hands stay hidden until first played
		var nm := hand_numbers(t, run.levels)
		var row := HBoxContainer.new()
		v.add_child(row)
		var cells := [[name, 250, LookScript.TEXT], ["Lv %d" % nm[2], 90, LookScript.GOLD if nm[2] > 0 else LookScript.MUTED],
				[str(nm[0]), 110, Color("5aa9ff")], [str(nm[1]), 90, Color("ff6b6b")], [str(played), 100, LookScript.TEXT]]
		for cell in cells:
			var l := LookScript.label(str(cell[0]), 18, cell[2])
			l.custom_minimum_size = Vector2(cell[1], 0)
			row.add_child(l)
	v.add_child(LookScript.label("CHARMS, in the order they apply:", 15, LookScript.MUTED))
	var parts: Array = []
	for i in run.charms.size():
		parts.append("%d. %s (%s)" % [i + 1, run.charms[i]["name"], run.charms[i]["desc"]])
	v.add_child(LookScript.para("none" if parts.is_empty() else "   ".join(parts), 14, Color("e8d9a0")))
	v.add_child(LookScript.label("Wall: %d tiles    Tables cleared: %d    Money: $%d" % [run.deck.size(), run.tables_won, run.money], 16, LookScript.TEXT))
	var b := LookScript.button("Close", Vector2(220, 46), 22)
	b.pressed.connect(close)
	v.add_child(b)


func close() -> void:
	closed.emit()
	queue_free()

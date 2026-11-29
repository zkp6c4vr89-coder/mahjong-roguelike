extends Control
## Pattern Guide overlay: every pattern with example tiles, what it needs and what it pays.
## Tile ids: 0-8 characters, 9-17 circles, 18-26 bamboo, 27-30 winds, 31-33 dragons.

signal closed

const LookScript := preload("res://scripts/ui/look.gd")
const TileViewScript := preload("res://scripts/ui/tile_view.gd")

## "group" matches the shop scroll names (run_state.LEVELLABLE) where a pattern can be levelled.
const PATTERNS := [
	{"name": "Complete Hand", "pays": "+30 chips, +1 mult",
		"short": "4 sets and a pair",
		"desc": "Use all your tiles: 4 sets (runs or triplets) plus 1 pair. This is what real Mahjong calls a winning hand. (Example shows 2 of the 4 sets and the pair.)",
		"examples": [[0, 1, 2], [13, 13, 13], [29, 29]]},
	{"name": "Run Master", "group": "Run Master", "pays": "+2 mult",
		"short": "3 or more runs",
		"desc": "A run is 3 tiles in a row from the same suit. Have three or more runs in your hand.",
		"examples": [[0, 1, 2], [11, 12, 13], [20, 21, 22]]},
	{"name": "Triplet Trio", "group": "Triplet Trio", "pays": "+2 mult",
		"short": "3 or more triplets",
		"desc": "A triplet is 3 identical tiles. Have three or more triplets in your hand. All 4 triplets is called All Triplets and pays +3 more.",
		"examples": [[4, 4, 4], [13, 13, 13], [22, 22, 22]]},
	{"name": "Dragon Set", "group": "Dragon Set", "pays": "+2 mult per dragon triplet",
		"short": "a triplet of dragons",
		"desc": "The three dragon tiles (green, white and red) are honors. A triplet of any dragon pays extra mult.",
		"examples": [[31, 31, 31], [32, 32, 32]]},
	{"name": "Flush", "group": "Flush", "pays": "+3 mult (Pure) or +2 mult (Half)",
		"short": "one suit only",
		"desc": "Pure Flush: 3 or more sets that are all from ONE suit and no honors. Half Flush: one suit plus honor tiles (winds or dragons).",
		"examples": [[18, 19, 20], [21, 22, 23], [24, 24, 24]]},
	{"name": "Seven Pairs", "group": "Seven Pairs", "pays": "+3 mult, +30 chips",
		"short": "7 different pairs",
		"desc": "A different way to win: instead of sets, hold 7 different pairs (14 tiles). Rare, but worth a lot. (Example shows 4 of the 7 pairs.)",
		"examples": [[0, 0], [9, 9], [24, 24], [31, 31]]},
]

var close_btn: Button


## Short text for a scroll card in the shop.
static func short_for(group: String) -> String:
	for p in PATTERNS:
		if p.get("group", "") == group:
			return "%s. Pays %s." % [p["short"], p["pays"]]
	return ""


static func tile_row(groups: Array, size_hint: float = 0.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for g in groups:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		for id in g:
			var tv: Control = TileViewScript.new()
			box.add_child(tv)
			tv.setup(id, -1, true, false, false)
		row.add_child(box)
	return row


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
	var card := LookScript.panel(LookScript.PANEL, LookScript.GOLD, 18, 18)
	card.custom_minimum_size = Vector2(1000, 620)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	v.add_child(LookScript.label("PATTERN GUIDE", 30, LookScript.GOLD))
	v.add_child(LookScript.para("Patterns add to your MULT. Your score is chips x mult. Gold outlines in the game mark the tiles that count. Pattern Scrolls in the shop level a pattern up.", 16, LookScript.MUTED))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for p in PATTERNS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		list.add_child(row)
		var text := VBoxContainer.new()
		text.custom_minimum_size = Vector2(380, 0)
		row.add_child(text)
		text.add_child(LookScript.label("%s   %s" % [p["name"], p["pays"]], 20, LookScript.GOLD))
		text.add_child(LookScript.para(p["desc"], 15, LookScript.TEXT))
		row.add_child(tile_row(p["examples"]))
	close_btn = LookScript.button("Got it", Vector2(240, 48), 22)
	close_btn.pressed.connect(close)
	v.add_child(close_btn)


func close() -> void:
	closed.emit()
	queue_free()

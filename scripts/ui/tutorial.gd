extends Control
## How-to-play overlay: five short pages with drawn examples. Opens on first launch and from
## the "?" button. Emits `closed` when the player finishes or skips.

signal closed

const LookScript := preload("res://scripts/ui/look.gd")
const TileViewScript := preload("res://scripts/ui/tile_view.gd")

## Tile ids: 11,12,13 = circles 3-4-5; 24 x3 = bamboo 7s; 7 x2 = character 8s; 31 = red dragon.
const PAGES := [
	{
		"title": "Reach the target score",
		"body": "Every level has a target score. You get 3 ATTEMPTS to reach it together: your attempt scores add up. As soon as the total reaches the target, you win the level.\n\nBuild Mahjong-style hands to score. You don't need to know Mahjong: this guide shows everything.",
		"tiles": [],
		"labels": [],
	},
	{
		"title": "Sets: runs, triplets and a pair",
		"body": "A RUN is three tiles in a row from the same suit (3-4-5 of circles). A TRIPLET is three identical tiles. A PAIR is two identical tiles. Every pair scores a few chips by itself.\n\nA full hand is 4 sets plus 1 pair. Runs only work in the number suits (characters, circles, bamboo), never with winds or dragons.",
		"groups": [
			{"name": "RUN", "tiles": [11, 12, 13]},
			{"name": "TRIPLET", "tiles": [24, 24, 24]},
			{"name": "PAIR", "tiles": [7, 7]},
			{"name": "NOT A RUN", "tiles": [31, 27, 28]},
		],
	},
	{
		"title": "Your turn: draw three, discard three",
		"body": "You start each attempt with 13 tiles. Press DRAW to take 3 tiles (now you hold 16), then click 3 tiles to select them and press DISCARD to throw them away (back to 13).\n\nEach attempt gives you 5 turns. Keep tiles that are part of a set, or close to one, and throw away stray tiles.",
		"groups": [
			{"name": "KEEP: nearly a run", "tiles": [11, 12]},
			{"name": "KEEP: a pair", "tiles": [24, 24]},
			{"name": "THROW AWAY", "tiles": [32]},
		],
	},
	{
		"title": "Scoring: chips x mult",
		"body": "Each set gives CHIPS. Patterns and bonuses add to a MULTIPLIER. Your score is chips x mult. The preview under your hand always shows what you would score right now, and gold outlines mark the tiles that count.\n\nPress SCORE THIS HAND any time to bank it. That ends the attempt and deals a fresh hand. If your turns run out, the hand scores automatically.",
		"groups": [],
	},
	{
		"title": "Karma and the Dice Spirit",
		"body": "Before each level the Dice Spirit rolls two Karma cards. Pick one: each changes the rules for that level, with a trade-off, and shows its target, your turns and the coin reward.\n\nThe tiles under the cards are your first hand, so use them to choose. Lose a level and you lose a life. Three lives per run. Good luck.",
		"groups": [],
	},
]

var page := 0
var title_label: Label
var body_label: Label
var example_box: HBoxContainer
var back_btn: Button
var next_btn: Button
var page_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := LookScript.panel(LookScript.PANEL, LookScript.GOLD, 18, 24)
	card.custom_minimum_size = Vector2(900, 0)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	page_label = LookScript.label("", 16, LookScript.MUTED)
	v.add_child(page_label)
	title_label = LookScript.label("", 34, LookScript.GOLD)
	v.add_child(title_label)
	body_label = LookScript.para("", 21, LookScript.TEXT)
	v.add_child(body_label)
	example_box = HBoxContainer.new()
	example_box.alignment = BoxContainer.ALIGNMENT_CENTER
	example_box.add_theme_constant_override("separation", 28)
	example_box.custom_minimum_size = Vector2(0, 130)
	v.add_child(example_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var skip := LookScript.button("Skip", Vector2(120, 50), 20, Color("8aa39a"))
	skip.pressed.connect(close)
	row.add_child(skip)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	back_btn = LookScript.button("Back", Vector2(130, 50), 20, Color("8aa39a"))
	back_btn.pressed.connect(func(): show_page(page - 1))
	row.add_child(back_btn)
	next_btn = LookScript.button("Next", Vector2(160, 50), 22)
	next_btn.pressed.connect(func(): show_page(page + 1))
	row.add_child(next_btn)
	show_page(0)


func show_page(p: int) -> void:
	if p >= PAGES.size():
		close()
		return
	page = clampi(p, 0, PAGES.size() - 1)
	var d: Dictionary = PAGES[page]
	page_label.text = "How to play  %d / %d" % [page + 1, PAGES.size()]
	title_label.text = d["title"]
	body_label.text = d["body"]
	back_btn.disabled = page == 0
	next_btn.text = "Let's play!" if page == PAGES.size() - 1 else "Next"
	for c in example_box.get_children():
		example_box.remove_child(c)
		c.queue_free()
	for g in d.get("groups", []):
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		var cap := LookScript.label(g["name"], 15, LookScript.GOLD)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(cap)
		var tiles := HBoxContainer.new()
		tiles.add_theme_constant_override("separation", 3)
		col.add_child(tiles)
		for id in g["tiles"]:
			var tv: Control = TileViewScript.new()
			tiles.add_child(tv)
			tv.setup(id, -1, false, false, false)
		example_box.add_child(col)


func close() -> void:
	closed.emit()
	queue_free()

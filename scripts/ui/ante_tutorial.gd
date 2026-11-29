extends Control
## How-to-play for the Balatro-style loop: five short pages with drawn examples. Opens on first launch and from
## the "?" button. Emits `closed` when the player finishes or skips.

signal closed

const LookScript := preload("res://scripts/ui/look.gd")
const TileViewScript := preload("res://scripts/ui/tile_view.gd")
const SpiritScript := preload("res://scripts/ui/spirit.gd")

## The Spirit only speaks at the end of a run and here, in the tutorial. One short line per page.
const SPIRIT_LINES := [
	"Three tables. One life. No pressure.",
	"Pick tiles. I will not tell you which. Okay, the strip above your hand will.",
	"Pairs are weak. Triplets are not. Neither are my opinions.",
	"Chips times mult. Make both big. Then make them bigger.",
	"Money talks. Charms shout. Buy a few.",
]
var spirit_rect: TextureRect
var spirit_label: Label
var type_token := 0

## Tile ids: 9-17 Circles 1-9, 18-26 Bamboo 1-9, 31-33 Dragons.
const PAGES := [
	{
		"title": "Beat each table's score",
		"body": "You play tables. Each one has a SCORE to reach using 4 hands. Beat all three tables of an ante (Small, Big, Boss) to move on. You have ONE life: miss a target and the run is over (ante 1 gives you one free retry).\n\nYou don't need to know Mahjong. The game names every hand for you.",
		"groups": [],
	},
	{
		"title": "Select tiles, then PLAY",
		"body": "You hold 10 tiles. Click up to 5 to select them. The left panel shows the hand they make with its Chips and Mult. PLAY HAND scores it. DISCARD throws the selected tiles away and draws new ones (you get 4 discards).\n\nOnly the tiles that FORM the hand score. Leftover selected tiles are worth nothing.",
		"groups": [
			{"name": "SELECT THESE 3", "tiles": [20, 20, 20]},
			{"name": "= TRIPLET", "tiles": []},
		],
	},
	{
		"title": "The hands, from weak to strong",
		"body": "PAIR: two identical tiles. RUN: three in a row of one suit. TRIPLET: three identical. A RUN plus a PAIR is Set and Eyes (Pure Hand if all one suit). A TRIPLET plus a PAIR is a Full House. Five in a row of one suit is a Pure Straight.\n\nBigger shapes score far more. Open HANDS any time for the full list.",
		"groups": [
			{"name": "PAIR", "tiles": [14, 14]},
			{"name": "RUN", "tiles": [11, 12, 13]},
			{"name": "TRIPLET", "tiles": [20, 20, 20]},
		],
	},
	{
		"title": "Chips x mult, and the coach",
		"body": "Each hand has CHIPS (blue) and a MULT (red). Score = chips x mult. The tiles that form the hand add their number to the chips.\n\nThe strip above your hand tells you your best hand and which ONE tile would upgrade it, with how many are left. Click the wall pile (bottom right) to see every tile still in the wall.",
		"groups": [],
	},
	{
		"title": "Money, Charms and Scrolls",
		"body": "Win a table to get money: a reward, $1 per unused hand, and interest ($1 per $5 you hold, up to $5). Spend it in the shop:\n\nCHARMS (5 slots) add chips, mult or x mult and work left to right. SCROLLS level a hand up for good. FORTUNES change the tiles in your wall.",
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
	var talk := HBoxContainer.new()
	talk.add_theme_constant_override("separation", 12)
	v.add_child(talk)
	spirit_rect = TextureRect.new()
	spirit_rect.custom_minimum_size = Vector2(80, 80)
	spirit_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spirit_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	talk.add_child(spirit_rect)
	var bub := LookScript.panel(Color("f7f0dd"), Color("cfc4a6"), 12, 10)
	bub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talk.add_child(bub)
	spirit_label = LookScript.para("", 18, LookScript.INK)
	bub.add_child(spirit_label)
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
	spirit_rect.texture = SpiritScript.mood_texture(SpiritScript.Mood.SMUG if page % 2 == 0 else SpiritScript.Mood.HAPPY)
	_say(SPIRIT_LINES[page])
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


func _say(text: String) -> void:
	type_token += 1
	var tok := type_token
	spirit_label.text = text
	spirit_label.visible_characters = 0
	var sx = get_node_or_null("/root/Sfx")
	var count := 0
	for i in text.length():
		if tok != type_token or not is_inside_tree():
			return
		spirit_label.visible_characters = i + 1
		if text[i] != " ":
			count += 1
			if count % 2 == 0 and sx != null:
				sx.play("voice", randf_range(0.9, 1.1), 0.0, false)
		await get_tree().create_timer(1.0 / 40.0 / maxf(load("res://scripts/ui/juice_tuning.gd").speed, 0.1)).timeout
	if tok == type_token:
		spirit_label.visible_characters = -1


func close() -> void:
	type_token += 1
	closed.emit()
	queue_free()

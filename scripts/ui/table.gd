extends Control
## The table: Karma choice -> play a level (draw / discard / score) -> result -> next attempt,
## level end, retry or game over. The Dice Spirit is always on the left. UI is built in code.

const TileScript := preload("res://scripts/core/tile.gd")
const ScoringScript := preload("res://scripts/core/scoring.gd")
const LevelScript := preload("res://scripts/run/level_state.gd")
const KarmaScript := preload("res://scripts/run/karma.gd")
const ModScript := preload("res://scripts/run/modifiers.gd")
const LookScript := preload("res://scripts/ui/look.gd")
const TileViewScript := preload("res://scripts/ui/tile_view.gd")
const PipScript := preload("res://scripts/ui/pip_row.gd")
const SpiritScript := preload("res://scripts/ui/spirit.gd")
const TutorialScript := preload("res://scripts/ui/tutorial.gd")
const RunScript := preload("res://scripts/run/run_state.gd")
const ShopScript := preload("res://scripts/run/shop.gd")
const BossScript := preload("res://scripts/run/boss.gd")
const GuideScript := preload("res://scripts/ui/pattern_guide.gd")
const JuiceScript := preload("res://scripts/ui/juice.gd")
const TuneScript := preload("res://scripts/ui/juice_tuning.gd")

const CHIPS_COLOR := Color("5aa9ff")   ## chips are always this blue, mult always this red
const MULT_COLOR := Color("ff6b6b")

const MAX_LIVES := 3
const SaveScript := preload("res://scripts/platform/save.gd")

var run_seed := -1
var seed_counter := 0
var run = RunScript.new()   ## level, lives, coins, mods and pattern levels live here
var level_num: int:
	get: return run.level
	set(v): run.level = v
var lives: int:
	get: return run.lives
	set(v): run.lives = v
var coins: int:
	get: return run.coins
	set(v): run.coins = v
var mods: Array:
	get: return run.mods
	set(v): run.mods = v
var best_level := 1
var shop
var guide_open := false
var juice
var seq_token := 0           ## bumped to cancel a running scoring sequence
var seq_running := false
var r_res: Dictionary = {}   ## the result being shown (the animation only displays it)
var r := {}                  ## nodes of the result card
var r_crossed := false
var karma: Dictionary = {}
var karma_choices: Array = []
var lvl
var state := ""          ## "karma", "play", "result", "end", "over"
var message := ""
var karma_hand: Array = []   ## first 13 tiles, shown on the Karma screen (same whichever card is picked)
var picked: Array = []       ## hand indices selected for discard (you must pick exactly as many as you are over 13)
var selected: int:
	get: return picked[0] if not picked.is_empty() else -1
var auto_scored := false
var skip_tutorial := false   ## tests set this
var tutorial_open := false

var spirit
var content: VBoxContainer
var overlay: Control
var score_label: Label
var target_label: Label
var progress: ProgressBar
var attempts_pips
var turns_pips
var lives_pips
var turns_text: Label
var wall_label: Label
var coach_label: Label
var sets_label: Label
var hand_row: HBoxContainer
var draw_btn: Button
var discard_btn: Button
var score_btn: Button
var preview_label: Label
var patterns_label: Label
var message_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(LookScript.felt_background())
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	margin.add_child(row)
	spirit = SpiritScript.new()
	spirit.custom_minimum_size = Vector2(250, 0)
	row.add_child(spirit)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	var help := LookScript.button("?", Vector2(52, 52), 28, Color("8aa39a"))
	help.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	help.offset_left = -72
	help.offset_right = -20
	help.offset_top = 16
	help.offset_bottom = 68
	help.pressed.connect(open_tutorial)
	add_child(help)
	var pat_btn := LookScript.button("Patterns", Vector2(130, 52), 20, Color("8aa39a"))
	pat_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pat_btn.offset_left = -214
	pat_btn.offset_right = -84
	pat_btn.offset_top = 16
	pat_btn.offset_bottom = 68
	pat_btn.pressed.connect(open_guide)
	add_child(pat_btn)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	if run_seed < 0:
		run_seed = int(Time.get_unix_time_from_system()) % 100000
	juice = JuiceScript.new()
	add_child(juice)
	juice.setup(self, self)
	start_run()
	if not skip_tutorial and not _tutorial_seen():
		open_tutorial()


# ----------------------------------------------------------------- tutorial / settings

func _tutorial_seen() -> bool:
	var cf := ConfigFile.new()
	if SaveScript.load_cfg(cf) == OK:
		return bool(cf.get_value("tutorial", "seen", false))
	return false


func _mark_tutorial_seen() -> void:
	var cf := ConfigFile.new()
	SaveScript.load_cfg(cf)
	cf.set_value("tutorial", "seen", true)
	SaveScript.save_cfg(cf)


func open_tutorial() -> void:
	if tutorial_open:
		return
	tutorial_open = true
	var t = TutorialScript.new()
	t.closed.connect(func():
		tutorial_open = false
		if not skip_tutorial:
			_mark_tutorial_seen())
	add_child(t)


func open_guide() -> void:
	if guide_open:
		return
	guide_open = true
	var g = GuideScript.new()
	g.closed.connect(func(): guide_open = false)
	add_child(g)


# ------------------------------------------------------------------------- run flow

func start_run() -> void:
	run = RunScript.new()
	run.add_mod(ModScript.runners_charm())
	show_karma()


func _clear() -> void:
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()


func _label(text: String, size: int = 20, color: Color = LookScript.TEXT) -> Label:
	return LookScript.label(text, size, color)


func _para(text: String, size: int = 20, color: Color = LookScript.TEXT) -> Label:
	return LookScript.para(text, size, color)


# ---------------------------------------------------------------- Karma choice

func show_karma() -> void:
	state = "karma"
	_clear()
	seed_counter += 1
	karma_choices = KarmaScript.roll_two(run_seed * 131 + seed_counter)
	var boss: Dictionary = BossScript.for_level(level_num)
	if not boss.is_empty():
		karma_choices = [boss]   # a boss replaces the choice with one forced rule
	spirit.say("boss" if not boss.is_empty() else "karma", SpiritScript.Mood.SMUG)
	var top := HBoxContainer.new()
	content.add_child(top)
	top.add_child(_label("LEVEL %d" % level_num, 40, LookScript.GOLD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_label("Lives %d    Coins %d    Best level %d    " % [lives, coins, best_level], 18, LookScript.MUTED))
	var spacer_for_help := Control.new()
	spacer_for_help.custom_minimum_size = Vector2(210, 0)
	top.add_child(spacer_for_help)
	if not boss.is_empty():
		content.add_child(_para("BOSS LEVEL. No choice this time: the boss sets the rule.", 22, LookScript.BAD))
	else:
		content.add_child(_para("Choose one Karma card. It changes the rules for this level.", 22))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	content.add_child(row)
	for c in karma_choices:
		row.add_child(_karma_card(c))
	# The deal does not depend on Karma, so show the first hand and let the choice be informed.
	var peek = LevelScript.new(level_num, run_seed * 977 + seed_counter, {}, run.effective_mods())
	karma_hand = peek.hand.duplicate()
	content.add_child(_label("Your first 13 tiles (the same whichever card you choose):", 18, LookScript.MUTED))
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 3)
	content.add_child(tiles)
	for i in karma_hand.size():
		var tv: Control = TileViewScript.new()
		tiles.add_child(tv)
		tv.setup(karma_hand[i], i, false, false, false)


func _karma_card(c: Dictionary) -> Control:
	var target: int = LevelScript.target_for(level_num, c)
	var base: int = LevelScript.target_for(level_num)
	var turns: int = maxi(LevelScript.BASE_TURNS + int(c.get("turns_delta", 0)), LevelScript.MIN_TURNS)
	var card := LookScript.panel(LookScript.PANEL, LookScript.PANEL_EDGE, 16, 16)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	v.add_child(_label(c["name"], 28, LookScript.GOLD))
	v.add_child(_para(c["desc"], 19, LookScript.TEXT))
	var tcol: Color = LookScript.BAD if target > base else (LookScript.GOOD if target < base else LookScript.MUTED)
	v.add_child(_label("Target: %d  (normal %d)" % [target, base], 18, tcol))
	var ncol: Color = LookScript.BAD if turns < LevelScript.BASE_TURNS else (LookScript.GOOD if turns > LevelScript.BASE_TURNS else LookScript.MUTED)
	v.add_child(_label("Turns per attempt: %d  (normal %d)" % [turns, LevelScript.BASE_TURNS], 18, ncol))
	v.add_child(_label("Reward: +%d coins" % int(c.get("coin_bonus", 0)), 18, LookScript.GOLD))
	var b := LookScript.button("Face the boss" if c.get("boss", false) else "Choose this", Vector2(0, 48), 22)
	b.pressed.connect(pick_karma.bind(c))
	v.add_child(b)
	return card


func pick_karma(c: Dictionary) -> void:
	karma = c
	lvl = LevelScript.new(level_num, run_seed * 977 + seed_counter, karma, run.effective_mods())
	picked.clear()
	message = ""
	spirit.say("picked", SpiritScript.Mood.SMUG)
	show_play()


# ----------------------------------------------------------------------- Play

func _stat_row(caption: String, pips: Control, extra: Control = null) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	r.add_child(_label(caption, 15, LookScript.MUTED))
	r.add_child(pips)
	if extra != null:
		r.add_child(extra)
	return r


func show_play() -> void:
	state = "play"
	_clear()
	# Top bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	content.add_child(top)
	top.add_child(_label("LEVEL %d" % level_num, 34, LookScript.GOLD))
	top.add_child(_label("Karma: %s" % karma["name"], 20, Color("f0b6ff")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	lives_pips = PipScript.new()
	top.add_child(_stat_row("LIVES", lives_pips))
	top.add_child(_label("Coins %d" % coins, 18, LookScript.GOLD))
	var spacer_for_help := Control.new()
	spacer_for_help.custom_minimum_size = Vector2(210, 0)
	top.add_child(spacer_for_help)
	# Score panel
	var score_panel := LookScript.panel(LookScript.PANEL, LookScript.PANEL_EDGE, 16, 12)
	content.add_child(score_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	score_panel.add_child(sv)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	sv.add_child(line)
	line.add_child(_label("TOTAL", 18, LookScript.MUTED))
	score_label = _label("0", 44, LookScript.GOLD)
	line.add_child(score_label)
	target_label = _label("/ 0 target", 26, LookScript.TEXT)
	target_label.size_flags_vertical = Control.SIZE_SHRINK_END
	line.add_child(target_label)
	progress = ProgressBar.new()
	progress.custom_minimum_size = Vector2(0, 22)
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background", LookScript.box(LookScript.FELT_DARK, LookScript.PANEL_EDGE, 10, 2, 0))
	progress.add_theme_stylebox_override("fill", LookScript.box(LookScript.GOLD, LookScript.GOLD.darkened(0.3), 10, 0, 0))
	sv.add_child(progress)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 28)
	sv.add_child(stats)
	attempts_pips = PipScript.new()
	stats.add_child(_stat_row("ATTEMPTS LEFT", attempts_pips))
	turns_pips = PipScript.new()
	turns_text = _label("", 16, LookScript.TEXT)
	stats.add_child(_stat_row("TURNS LEFT", turns_pips, turns_text))
	wall_label = _label("", 16, LookScript.MUTED)
	stats.add_child(wall_label)
	# Modifiers + Karma
	var parts: Array = []
	for m in mods:
		parts.append("%s: %s" % [m["name"], m["desc"]])
	for g in run.pattern_levels:
		parts.append("%s Lv %d" % [g, run.pattern_levels[g]])
	content.add_child(_para("MODIFIERS  " + "   |   ".join(parts), 15, Color("e8d9a0")))
	content.add_child(_para("KARMA  %s: %s" % [karma["name"], karma["desc"]], 15, Color("f0b6ff")))
	# Coach
	var coach := LookScript.panel(Color("2a3d33"), LookScript.GOLD, 12, 10)
	content.add_child(coach)
	coach_label = _para("", 21, LookScript.TEXT)
	coach.add_child(coach_label)
	# Hand
	var hand_header := HBoxContainer.new()
	content.add_child(hand_header)
	hand_header.add_child(_label("YOUR HAND", 16, LookScript.MUTED))
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_header.add_child(hsp)
	sets_label = _label("", 17, LookScript.TEXT)
	hand_header.add_child(sets_label)
	hand_row = HBoxContainer.new()
	hand_row.add_theme_constant_override("separation", 14)
	hand_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	content.add_child(hand_row)
	# Buttons
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	content.add_child(buttons)
	draw_btn = LookScript.button("DRAW %d TILES" % LevelScript.DRAW_COUNT, Vector2(230, 52), 22)
	draw_btn.pressed.connect(on_draw)
	buttons.add_child(draw_btn)
	discard_btn = LookScript.button("DISCARD", Vector2(200, 52), 22, Color("d9695a"))
	discard_btn.pressed.connect(on_discard_selected)
	buttons.add_child(discard_btn)
	score_btn = LookScript.button("SCORE THIS HAND", Vector2(280, 52), 22, Color("59b36b"))
	score_btn.pressed.connect(on_score)
	buttons.add_child(score_btn)
	# Preview
	var pv := LookScript.panel(LookScript.FELT_DARK, LookScript.PANEL_EDGE, 12, 10)
	content.add_child(pv)
	var pvv := VBoxContainer.new()
	pvv.add_theme_constant_override("separation", 2)
	pv.add_child(pvv)
	preview_label = _label("", 24, Color("fff2b0"))
	pvv.add_child(preview_label)
	patterns_label = _para("", 16, LookScript.MUTED)
	pvv.add_child(patterns_label)
	message_label = _para("", 17, LookScript.MUTED)
	content.add_child(message_label)
	refresh()


## The hand split into display groups using the best-scoring split: runs, triplets, pair, spare.
func _groups(res: Dictionary) -> Array:
	var groups: Array = []
	var used := {}
	for m in res["melds"]:
		if m[0] != 0:
			continue
		var ids: Array = [m[1], m[1] + 1, m[1] + 2]
		groups.append({"name": "RUN", "ids": ids, "counted": true})
	for m in res["melds"]:
		if m[0] != 1:
			continue
		groups.append({"name": "TRIPLET", "ids": [m[1], m[1], m[1]], "counted": true})
	if res["pair"] >= 0:
		groups.append({"name": "PAIR", "ids": [res["pair"], res["pair"]], "counted": true})
	for ep in res["extra_pairs"]:
		groups.append({"name": "PAIR", "ids": [ep, ep], "counted": true})
	return groups


func _take(remaining: Array, id: int) -> int:
	for k in remaining.size():
		if lvl.hand[remaining[k]] == id:
			var idx: int = remaining[k]
			remaining.remove_at(k)
			return idx
	return -1


func _group_column(caption: String, tile_views: Array, counted: bool) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.add_child(_label(caption, 13, LookScript.GOLD if counted else LookScript.MUTED))
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 3)
	col.add_child(tiles)
	for tv in tile_views:
		tiles.add_child(tv)
	return col


func refresh() -> void:
	var attempt: int = LevelScript.ATTEMPTS - lvl.attempts_left + 1
	score_label.text = str(lvl.total)
	target_label.text = "/ %d target" % lvl.target
	progress.max_value = lvl.target
	progress.value = mini(lvl.total, lvl.target)
	attempts_pips.configure(LevelScript.ATTEMPTS, lvl.attempts_left, LookScript.GOLD, 10.0)
	turns_pips.configure(lvl.turns_budget, lvl.turns_left, Color("7fd6c2"), 7.0)
	lives_pips.configure(MAX_LIVES, lives, Color("ff8f7e"), 9.0)
	turns_text.text = "%d" % lvl.turns_left
	wall_label.text = "Wall: %d tiles   |   Attempt %d of 3" % [lvl.wall.remaining(), attempt]
	var res: Dictionary = lvl.preview()
	for c in hand_row.get_children():
		hand_row.remove_child(c)
		c.queue_free()
	var must_discard: int = lvl.hand.size() - LevelScript.HAND_SIZE   # tiles still to throw away
	var can_discard: bool = must_discard > 0
	var remaining: Array = range(lvl.hand.size())
	for g in _groups(res):
		var views: Array = []
		for id in g["ids"]:
			var idx := _take(remaining, id)
			var tv: Control = TileViewScript.new()
			tv.setup(id, idx, true, picked.has(idx), can_discard)
			tv.clicked.connect(_on_tile_clicked)
			views.append(tv)
		hand_row.add_child(_group_column(g["name"], views, true))
	if not remaining.is_empty():
		var spare_views: Array = []
		for idx in remaining:
			var tv: Control = TileViewScript.new()
			tv.setup(lvl.hand[idx], idx, false, picked.has(idx), can_discard)
			tv.clicked.connect(_on_tile_clicked)
			spare_views.append(tv)
		hand_row.add_child(_group_column("SPARE", spare_views, false))
	draw_btn.disabled = lvl.hand.size() != LevelScript.HAND_SIZE
	discard_btn.disabled = not (can_discard and picked.size() == must_discard)
	discard_btn.text = "DISCARD %d" % must_discard if can_discard else "DISCARD"
	var pairs: int = (1 if res["pair"] >= 0 else 0) + res["extra_pairs"].size()
	sets_label.text = "Sets %d / 4     Pairs %d     Spare tiles %d" % [
			res["melds"].size(), pairs, remaining.size()]
	preview_label.text = preview_text(res)
	patterns_label.text = patterns_text(res)
	coach_label.text = coach_text(res)
	message_label.text = message


func coach_text(res: Dictionary) -> String:
	if res["complete"]:
		return "COMPLETE HAND: 4 sets and a pair! Press SCORE THIS HAND to bank it."
	if lvl.hand.size() == LevelScript.HAND_SIZE:
		if lvl.turns_left == 1:
			return "FINAL TURN: press DRAW. The attempt scores automatically after this draw."
		return "Press DRAW to take %d tiles. Gold tiles are counting toward your score." % LevelScript.DRAW_COUNT
	var need: int = lvl.hand.size() - LevelScript.HAND_SIZE
	if picked.size() == need:
		return "Press DISCARD to throw the %d selected tiles away." % need
	return "Select %d tiles to throw away (%d picked). Keep the gold ones, discard SPARE tiles." % [need, picked.size()]


func _tile_summary(id: int) -> String:
	return TileScript.tile_name(id)


func preview_text(res: Dictionary) -> String:
	if res["total"] == 0:
		return "Score now: 0"
	return "Score now: %d chips x %d mult = %d" % [res["chips"], res["mult"], res["total"]]


func patterns_text(res: Dictionary) -> String:
	if res["total"] == 0:
		return "Make runs (3 in a row, same suit) or triplets (3 identical tiles) to start scoring."
	var pattern_sum := 0
	var parts: Array = ["base x1"]
	for p in res["patterns"]:
		pattern_sum += int(p["mult"])
		parts.append("%s +%d" % [p["name"], p["mult"]])
	var extra: int = int(res["mult"]) - 1 - pattern_sum  # modifier and Karma mult
	if extra != 0:
		parts.append("modifiers/Karma %+d" % extra)
	return "Mult: " + ", ".join(parts)


func _on_tile_clicked(view) -> void:
	on_select(view.index)


func on_draw() -> void:
	if state != "play":
		return
	picked.clear()
	var before: Array = lvl.hand.duplicate()
	var last_turn: bool = lvl.turns_left == 1
	var res: Dictionary = lvl.draw()
	if not res.is_empty():
		_after_score(res, true)
		return
	var drawn := -1
	var counts := {}
	for t in before:
		counts[t] = int(counts.get(t, 0)) + 1
	for t in lvl.hand:
		if int(counts.get(t, 0)) > 0:
			counts[t] = int(counts[t]) - 1
		else:
			drawn = t
	message = "You drew: %s." % TileScript.tile_name(drawn) if drawn >= 0 else ""
	if ScoringScript.best(lvl.hand, lvl.mods, lvl.karma)["complete"]:
		spirit.say("complete", SpiritScript.Mood.SHOCKED)
	elif lvl.turns_left == 1:
		spirit.say("last_turn", SpiritScript.Mood.SMUG)
	else:
		spirit.say("draw", SpiritScript.Mood.IDLE)
	refresh()


## Clicking a tile selects it (click again to unselect); the DISCARD button throws it away.
func on_select(index: int) -> void:
	if state != "play":
		return
	var need: int = lvl.hand.size() - LevelScript.HAND_SIZE
	if need <= 0:
		return
	if picked.has(index):
		picked.erase(index)
	elif picked.size() < need:
		picked.append(index)
	else:
		picked.pop_front()   # picking one more than allowed swaps out the oldest pick
		picked.append(index)
	refresh()


func on_discard_selected() -> void:
	var need: int = lvl.hand.size() - LevelScript.HAND_SIZE
	if state != "play" or need <= 0 or picked.size() != need:
		return
	var idxs: Array = picked.duplicate()
	picked.clear()
	idxs.sort()
	idxs.reverse()   # remove from the back so earlier indices stay valid
	var names: Array = []
	for i in idxs:
		names.append(TileScript.tile_name(lvl.hand[i]))
		lvl.discard(i)
	message = "Discarded %s." % ", ".join(names)
	spirit.say("discard", SpiritScript.Mood.SMUG)
	refresh()


func on_score() -> void:
	if state != "play":
		return
	picked.clear()
	var res: Dictionary = lvl.score_attempt()
	if not res.is_empty():
		_after_score(res, false)


func _after_score(res: Dictionary, auto: bool) -> void:
	auto_scored = auto
	picked.clear()
	var share: float = float(lvl.target) / float(LevelScript.ATTEMPTS)
	if res["total"] >= share:
		spirit.say("good_attempt", SpiritScript.Mood.HAPPY)
	else:
		spirit.say("weak_attempt", SpiritScript.Mood.SMUG)
	show_result(res, auto)


# ------------------------------------------------------------------ Attempt result

func _stat_box(caption: String, color: Color) -> Dictionary:
	var box := LookScript.panel(Color("14292a"), color, 14, 10)
	box.custom_minimum_size = Vector2(190, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	box.add_child(v)
	var cap := _label(caption, 16, color)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	var val := _label("0", 54, color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	return {"box": box, "val": val}


func show_result(res: Dictionary, auto: bool) -> void:
	state = "result"
	for c in overlay.get_children():
		c.queue_free()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := LookScript.panel(LookScript.PANEL, LookScript.GOLD, 20, 24)
	card.custom_minimum_size = Vector2(900, 0)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var n: int = lvl.attempt_scores.size()
	var heading := "ATTEMPT %d SCORED" % n
	if auto:
		heading += "  (out of turns, scored automatically)"
	v.add_child(_label(heading, 22, LookScript.MUTED))
	# Counted tiles, one box per group so the sequence can light each one up.
	var group_boxes: Array = []
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for g in _groups(res):
		var tiles := HBoxContainer.new()
		tiles.add_theme_constant_override("separation", 2)
		for id in g["ids"]:
			var tv: Control = TileViewScript.new()
			tiles.add_child(tv)
			tv.setup(id, -1, true, false, false)
		row.add_child(tiles)
		var sorted_ids: Array = g["ids"].duplicate()
		sorted_ids.sort()
		group_boxes.append({"ids": sorted_ids, "box": tiles, "used": false})
	if res["melds"].is_empty() and res["pair"] < 0:
		v.add_child(_label("No complete sets or pair this time.", 20, LookScript.BAD))
	# Chips x Mult
	var calc := HBoxContainer.new()
	calc.alignment = BoxContainer.ALIGNMENT_CENTER
	calc.add_theme_constant_override("separation", 16)
	v.add_child(calc)
	var cb := _stat_box("CHIPS", CHIPS_COLOR)
	var mb := _stat_box("MULT", MULT_COLOR)
	calc.add_child(cb["box"])
	calc.add_child(_label("x", 44, LookScript.TEXT))
	calc.add_child(mb["box"])
	var banner := _label(" ", 24, LookScript.GOLD)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(banner)
	var prev_total: int = lvl.total - int(res["total"])
	var big := _label("", 72, LookScript.GOLD)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big)
	var total_line := _label("", 24, LookScript.TEXT)
	total_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(total_line)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	bar.max_value = lvl.target
	bar.value = mini(prev_total, lvl.target)
	v.add_child(bar)
	var stamp := _label("", 56, LookScript.GOOD)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stamp)
	var won: bool = lvl.phase == LevelScript.Phase.WON
	var btn_text := "Next attempt"
	if lvl.is_over():
		btn_text = "Level cleared! Continue" if won else "See result"
	var b := LookScript.button(btn_text, Vector2(0, 56), 24)
	b.pressed.connect(on_result_continue)
	b.disabled = true            # keeps its space so the card never jumps; shown when the sequence ends
	b.modulate.a = 0.0
	v.add_child(b)
	var hint := _label("Click to skip", 14, LookScript.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	r = {"chips": cb, "mult": mb, "banner": banner, "big": big, "total_line": total_line, "bar": bar,
			"stamp": stamp, "button": b, "hint": hint, "groups": group_boxes, "prev": prev_total}
	r_res = res
	r_crossed = false
	seq_token += 1
	seq_running = true
	var remaining: int = maxi(lvl.target - prev_total, 1)
	var intensity: float = clampf(float(res["total"]) / float(remaining), 0.0, TuneScript.INTENSITY_MAX)
	_play_sequence(res, seq_token, intensity)


func _input(event: InputEvent) -> void:
	if state == "result" and seq_running:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo):
			skip_result()


## Waits, in slices so a skip or a new screen cancels it. Returns false if cancelled.
func _w(seconds: float, tok: int) -> bool:
	var left: float = TuneScript.t(seconds)
	while left > 0.0:
		await get_tree().process_frame
		if tok != seq_token:
			return false
		left -= get_process_delta_time()
	return tok == seq_token


func _pop(node: Control, scale_to: float) -> void:
	if not is_instance_valid(node):
		return
	node.pivot_offset = node.size / 2.0
	node.scale = Vector2.ONE * scale_to
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2.ONE, TuneScript.t(TuneScript.POP_TIME)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _popup(text: String, near: Control, color: Color) -> void:
	if not is_instance_valid(near):
		return
	var l := _label(text, 26, color)
	overlay.add_child(l)
	l.global_position = near.global_position + Vector2(near.size.x / 2.0 - 40.0, -6.0)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - TuneScript.POPUP_RISE_PX, TuneScript.t(TuneScript.POPUP_TIME))
	tw.tween_property(l, "modulate:a", 0.0, TuneScript.t(TuneScript.POPUP_TIME))
	tw.chain().tween_callback(l.queue_free)


func _light_group(tiles: Array) -> void:
	var sorted_tiles: Array = tiles.duplicate()
	sorted_tiles.sort()
	for g in r["groups"]:
		if not g["used"] and g["ids"] == sorted_tiles:
			g["used"] = true
			var i := 0
			for tv in g["box"].get_children():
				var t: Control = tv
				var delay: float = TuneScript.t(0.06) * i
				var tw := t.create_tween()
				tw.tween_interval(delay)
				tw.tween_callback(func():
					if is_instance_valid(t):
						t.pivot_offset = t.size / 2.0
						t.scale = Vector2.ONE * 1.2
						juice.sfx("tile_clack", randf_range(0.95, 1.05)))
				tw.tween_property(t, "scale", Vector2.ONE, TuneScript.t(0.15)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				i += 1
			return


func _play_sequence(res: Dictionary, tok: int, intensity: float) -> void:
	var chips := 0
	var mult := 1
	var pitch := 1.0
	var gap: float = TuneScript.FIRST_GAP
	r["chips"]["val"].text = "0"
	r["mult"]["val"].text = "1"
	for st in res["steps"]:
		if not await _w(gap, tok):
			return
		gap = maxf(gap * TuneScript.GAP_SHRINK, TuneScript.MIN_GAP)
		if st["kind"] == "chips":
			chips += int(st["chips"])
			r["chips"]["val"].text = JuiceScript.fmt(chips)
			_pop(r["chips"]["box"], TuneScript.POP_SET)
			_popup("+%d chips" % int(st["chips"]), r["chips"]["box"], CHIPS_COLOR)
			_light_group(st.get("tiles", []))
			juice.sfx("chips_add", pitch)
			r["banner"].text = "%s   +%d chips" % [st["label"], int(st["chips"])]
		else:
			mult += int(st["mult"])
			r["mult"]["val"].text = str(mult)
			_pop(r["mult"]["box"], TuneScript.POP_MULT)
			_popup("%+d mult" % int(st["mult"]), r["mult"]["box"], MULT_COLOR)
			juice.sfx("mult_add", pitch)
			r["banner"].text = "%s   %+d mult" % [st["label"], int(st["mult"])]
		pitch = minf(pitch * TuneScript.PITCH_STEP, TuneScript.PITCH_CAP)
	# The slam: chips x mult becomes one big number.
	if not await _w(TuneScript.SLAM_PAUSE, tok):
		return
	r["banner"].text = " "
	var big: Label = r["big"]
	big.text = JuiceScript.fmt(int(res["total"]))
	big.pivot_offset = big.size / 2.0
	big.scale = Vector2.ONE * TuneScript.SLAM_SCALE
	var tw := big.create_tween()
	tw.tween_property(big, "scale", Vector2.ONE, TuneScript.t(TuneScript.SLAM_SETTLE)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	juice.shake(TuneScript.SHAKE_BASE + TuneScript.SHAKE_PER_INTENSITY * intensity)
	juice.flash(0.5 + intensity * 0.5)
	juice.sfx("slam", lerpf(0.9, 1.3, clampf(intensity / TuneScript.INTENSITY_MAX, 0.0, 1.0)))
	if int(res["total"]) * 2 > maxi(lvl.target - r["prev"], 1):
		_burst(big, 8 + int(intensity * 24.0))
	if not await _w(TuneScript.SLAM_SETTLE, tok):
		return
	# Into the total.
	var prev: int = r["prev"]
	var dur: float = lerpf(TuneScript.TOTAL_COUNT_MIN, TuneScript.TOTAL_COUNT_MAX, clampf(float(res["total"]) / maxf(float(lvl.target), 1.0), 0.0, 1.0))
	var last_tick := [0.0]
	var counter := big.create_tween()
	counter.tween_method(func(x: float):
		if tok != seq_token or not is_instance_valid(r.get("total_line")):
			return
		var shown := prev + int(x)
		r["total_line"].text = "Total so far: %s / %s" % [JuiceScript.fmt(shown), JuiceScript.fmt(lvl.target)]
		r["bar"].value = mini(shown, lvl.target)
		last_tick[0] += 1.0
		if int(last_tick[0]) % 3 == 0:
			juice.sfx("total_tick", 1.0, -6.0)
		if shown >= lvl.target and not r_crossed:
			_fire_cross(), 0.0, float(res["total"]), TuneScript.t(dur))
	if not await _w(dur, tok):
		return
	if not r_crossed and lvl.total >= lvl.target:
		_fire_cross()
	if r_crossed:
		await juice.hitstop(TuneScript.CROSS_HITSTOP)
		if tok != seq_token:
			return
	_snap_final()


func _fire_cross() -> void:
	r_crossed = true
	r["stamp"].text = "CLEARED!"
	r["stamp"].pivot_offset = r["stamp"].size / 2.0
	r["stamp"].scale = Vector2.ONE * 1.8
	var tw: Tween = r["stamp"].create_tween()
	tw.tween_property(r["stamp"], "scale", Vector2.ONE, TuneScript.t(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	r["bar"].modulate = Color(1.6, 1.4, 0.6)
	juice.flash(0.9, Color(1, 0.85, 0.35))
	juice.shake(0.5)
	juice.sfx("target_cross")


func _burst(near: Control, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = clampi(amount, 8, 60)
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 140.0
	p.initial_velocity_max = 320.0
	p.gravity = Vector2(0, 420)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = Color("f4c542")
	overlay.add_child(p)
	p.global_position = near.global_position + near.size / 2.0
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


## Jumps to the exact final state (what watching the whole sequence ends on).
func _snap_final() -> void:
	if not seq_running:
		return
	seq_running = false
	if r.is_empty() or not is_instance_valid(r.get("button")):
		return
	var res := r_res
	r["chips"]["val"].text = JuiceScript.fmt(int(res["chips"]))
	r["mult"]["val"].text = str(int(res["mult"]))
	r["banner"].text = " "
	r["big"].text = JuiceScript.fmt(int(res["total"]))
	r["big"].scale = Vector2.ONE
	r["total_line"].text = "Total so far: %s / %s" % [JuiceScript.fmt(lvl.total), JuiceScript.fmt(lvl.target)]
	r["bar"].value = mini(lvl.total, lvl.target)
	if lvl.total >= lvl.target:
		if not r_crossed:
			_fire_cross()
		r["stamp"].text = "CLEARED!"
		r["stamp"].scale = Vector2.ONE
	r["button"].disabled = false
	r["button"].modulate.a = 1.0
	r["hint"].text = " "


## A click during the sequence: stop animating and show the final state at once.
func skip_result() -> void:
	if not seq_running:
		return
	seq_token += 1
	_snap_final()


func on_result_continue() -> void:
	if state != "result":
		return
	seq_token += 1
	seq_running = false
	for c in overlay.get_children():
		c.queue_free()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if lvl.is_over():
		show_end()
	else:
		state = "play"
		message = "Fresh 13 tiles dealt. Attempt %d of 3." % (LevelScript.ATTEMPTS - lvl.attempts_left + 1)
		refresh()


# ------------------------------------------------------------------- End screens

func _end_panel() -> VBoxContainer:
	var card := LookScript.panel(LookScript.PANEL, LookScript.GOLD, 20, 28)
	content.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	return v


func show_end() -> void:
	_clear()
	var scores: Array = []
	for s in lvl.attempt_scores:
		scores.append(str(s))
	var summary := "Attempts: %s     Total %d / %d" % [", ".join(scores), lvl.total, lvl.target]
	if auto_scored:
		summary += "\n(The last attempt was scored automatically when its turns ran out.)"
	if lvl.phase == LevelScript.Phase.WON:
		state = "end"
		var interest: int = RunScript.interest(run.coins)
		var gained: int = run.collect_win(lvl.attempts_left, int(karma.get("coin_bonus", 0)))
		best_level = maxi(best_level, level_num + 1)
		spirit.say("win", SpiritScript.Mood.SHOCKED)
		var v := _end_panel()
		v.add_child(_label("LEVEL %d CLEARED!" % level_num, 46, LookScript.GOOD))
		v.add_child(_para(summary, 24))
		v.add_child(_label("Coins: +%d reward, +%d interest  (you now have %d)" % [gained - interest, interest, coins], 24, LookScript.GOLD))
		v.add_child(_label("A level ends as soon as your total reaches the target.", 18, LookScript.MUTED))
		if level_num == RunScript.WIN_LEVEL:
			spirit.say("victory", SpiritScript.Mood.SHOCKED)
			v.add_child(_label("YOU BEAT THE RUN! Level %d cleared." % RunScript.WIN_LEVEL, 34, LookScript.GOLD))
			var more := LookScript.button("Continue to endless", Vector2(320, 64), 26)
			more.pressed.connect(on_end_continue)
			v.add_child(more)
			var again := LookScript.button("New run", Vector2(320, 56), 22, Color("8aa39a"))
			again.pressed.connect(start_run)
			v.add_child(again)
			return
		var b := LookScript.button("Visit the shop", Vector2(320, 64), 26)
		b.pressed.connect(on_end_continue)
		v.add_child(b)
		return
	lives -= 1
	if lives > 0:
		state = "end"
		spirit.say("fail", SpiritScript.Mood.SMUG)
		var v := _end_panel()
		v.add_child(_label("TARGET MISSED", 46, LookScript.BAD))
		v.add_child(_para(summary, 24))
		v.add_child(_para("You lose a life. Lives left: %d. You retry with fresh deals and a new Karma roll." % lives, 22))
		var r := LookScript.button("Retry level %d" % level_num, Vector2(320, 64), 26)
		r.pressed.connect(on_end_continue)
		v.add_child(r)
	else:
		state = "over"
		spirit.say("over", SpiritScript.Mood.SMUG)
		var v := _end_panel()
		v.add_child(_label("RUN OVER", 50, LookScript.BAD))
		v.add_child(_para(summary, 24))
		v.add_child(_label("You reached level %d." % level_num, 30, LookScript.GOLD))
		var n := LookScript.button("New run", Vector2(320, 64), 26)
		n.pressed.connect(on_end_continue)
		v.add_child(n)


func on_end_continue() -> void:
	if state == "over":
		start_run()
	elif state == "end":
		if lvl.phase == LevelScript.Phase.WON:
			if level_num == RunScript.WIN_LEVEL:
				level_num += 1   # "Continue to endless" skips the shop once, then the loop carries on
				show_karma()
			else:
				shop = ShopScript.new(run, run_seed * 31 + level_num)
				spirit.say("shop", SpiritScript.Mood.SMUG)
				_render_shop()
		else:
			show_karma()


# -------------------------------------------------------------------------------- Shop

func leave_shop() -> void:
	if state != "shop":
		return
	level_num += 1
	show_karma()


func _shop_card(title: String, desc: String, btn_text: String, enabled: bool, cb: Callable) -> Control:
	var card := LookScript.panel(LookScript.PANEL, LookScript.PANEL_EDGE, 12, 10)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	v.add_child(_label(title, 19, LookScript.GOLD))
	v.add_child(_para(desc, 15, LookScript.TEXT))
	var b := LookScript.button(btn_text, Vector2(0, 38), 17)
	b.disabled = not enabled
	b.pressed.connect(cb)
	v.add_child(b)
	return card


func _render_shop() -> void:
	state = "shop"
	_clear()
	var top := HBoxContainer.new()
	content.add_child(top)
	top.add_child(_label("SHOP   (level %d cleared)" % level_num, 34, LookScript.GOLD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_label("Coins %d    Interest on your next win: +%d    " % [coins, RunScript.interest(coins)], 20, LookScript.GOLD))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(210, 0)
	top.add_child(pad)
	content.add_child(_para("Coins you keep earn interest: +1 per 5 coins, up to +3. Spending now or banking for later is the choice.", 16, LookScript.MUTED))

	content.add_child(_label("YOUR MODIFIERS  (%d of %d slots)" % [mods.size(), RunScript.MAX_MODS], 16, LookScript.MUTED))
	var owned := HBoxContainer.new()
	owned.add_theme_constant_override("separation", 8)
	content.add_child(owned)
	if mods.is_empty():
		owned.add_child(_label("None yet.", 16, LookScript.MUTED))
	for i in mods.size():
		var m: Dictionary = mods[i]
		var refund: int = RunScript.sell_price(m)
		owned.add_child(_shop_card(m["name"], m["desc"], "Sell  +%d" % refund, true, func():
			if shop.sell(i):
				_render_shop()))

	content.add_child(_label("FOR SALE", 16, LookScript.MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	content.add_child(row)
	if shop.stock.is_empty():
		row.add_child(_label("Sold out.", 16, LookScript.MUTED))
	for i in shop.stock.size():
		var m: Dictionary = shop.stock[i]
		var cost: int = int(m["cost"])
		var ok: bool = coins >= cost and run.can_add_mod()
		var label := "Buy  %d coins" % cost
		if not run.can_add_mod():
			label = "Slots full: sell one"
		elif coins < cost:
			label = "Need %d coins" % cost
		row.add_child(_shop_card(m["name"], m["desc"], label, ok, func():
			if shop.buy(i):
				spirit.say("buy", SpiritScript.Mood.HAPPY)
				_render_shop()))

	content.add_child(_label("PATTERN SCROLLS   %d coins each: +1 mult and +8 chips every time that pattern scores" % RunScript.SCROLL_COST, 16, LookScript.MUTED))
	var scrolls := HBoxContainer.new()
	scrolls.add_theme_constant_override("separation", 8)
	content.add_child(scrolls)
	for g in RunScript.LEVELLABLE:
		var group: String = g
		var lv: int = int(run.pattern_levels.get(group, 0))
		var blurb: String = GuideScript.short_for(group)
		scrolls.add_child(_shop_card(group, "Level %d\n%s" % [lv, blurb], "Level up", coins >= RunScript.SCROLL_COST, func():
			if run.level_up(group):
				spirit.say("buy", SpiritScript.Mood.HAPPY)
				_render_shop()))

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	content.add_child(foot)
	var rr := LookScript.button("Reroll  %d coins" % shop.reroll_price(), Vector2(260, 52), 20, Color("8aa39a"))
	rr.disabled = coins < shop.reroll_price()
	rr.pressed.connect(func():
		if shop.reroll():
			_render_shop())
	foot.add_child(rr)
	var pg := LookScript.button("Pattern guide", Vector2(220, 52), 20, Color("8aa39a"))
	pg.pressed.connect(open_guide)
	foot.add_child(pg)
	var go := LookScript.button("Next level  >", Vector2(320, 52), 22)
	go.pressed.connect(leave_shop)
	foot.add_child(go)

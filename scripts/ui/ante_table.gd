extends Control
## The Balatro-style game screen: table select -> play (10 tiles, select up to 5, PLAY or DISCARD)
## -> scoring sequence -> cash-out -> shop -> next table. One life.

const TileScript := preload("res://scripts/core/tile.gd")
const HandScript := preload("res://scripts/core/hand_eval.gd")   # used by tests via the scene
const TableScript := preload("res://scripts/run/table_state.gd")
const RunScript := preload("res://scripts/run/ante_run.gd")
const ShopScript := preload("res://scripts/run/ante_shop.gd")
const LookScript := preload("res://scripts/ui/look.gd")
const TileViewScript := preload("res://scripts/ui/tile_view.gd")
const SpiritScript := preload("res://scripts/ui/spirit.gd")
const GuideScript := preload("res://scripts/ui/hands_guide.gd")
const BossScript := preload("res://scripts/run/ante_boss.gd")
const TutorialScript := preload("res://scripts/ui/ante_tutorial.gd")
const FortuneScript := preload("res://scripts/run/fortunes.gd")
const SaveScript := preload("res://scripts/platform/save.gd")
const ReelsScript := preload("res://scripts/run/reels.gd")
const CharmCardScript := preload("res://scripts/ui/charm_card.gd")
const ArtCardScript := preload("res://scripts/ui/art_card.gd")
const RunInfoScript := preload("res://scripts/ui/run_info.gd")
const WallViewScript := preload("res://scripts/ui/wall_view.gd")
const CoachScript := preload("res://scripts/core/coach.gd")
const JuiceScript := preload("res://scripts/ui/juice.gd")
const TuneScript := preload("res://scripts/ui/juice_tuning.gd")
const TimingScript := preload("res://scripts/audio/sfx_timing.gd")
const SpringScript := preload("res://scripts/ui/spring.gd")
const MotionScript := preload("res://scripts/ui/motion.gd")
const InkScript := preload("res://scripts/ui/ink_background.gd")
const CrtScript := preload("res://scripts/ui/crt.gd")

const CHIPS_COLOR := Color("5aa9ff")
const MULT_COLOR := Color("ff6b6b")

var run_seed := -1
var skip_tutorial := false   ## tests and shots set this to true
var tutorial_open := false
var fortune_slot := -1       ## Fortune waiting for a target tile kind
var run = RunScript.new()
var table                    ## TableState
var reels                    ## ReelsScript for the current table, or null
var reel_hold := -1          ## reel the player wants to hold on the next spin
var reels_enabled := true    ## the Reels screen sits between table select and the deal
var shop
var state := ""              ## "select", "reels", "play", "result", "cashout", "shop", "retry", "over"
var picked: Array = []
var message := ""
var table_counter := 0
var run_counter := 0        ## bumped on every new run so each run deals different tables and shop stock
var sort_pref := 0          ## the sort mode the player picked; kept across tables
var last_cash: Dictionary = {}
var guide_open := false
var wall_open := false
var info_open := false
var mute_btn: Button
var focus_lost := false

var spirit
var juice
var content: VBoxContainer
var overlay: Control
var hand_row: Control          ## holds ONLY the hand's tile views (fanned by _refan)
var play_btn: Button
var discard_btn: Button
var coach_label: Label         ## the one short hint line above the hand
var wall_count_label: Label
var hand_count_label: Label
var message_label: Label       ## kept for old tests; messages show in the coach strip

# left panel
var ink                         ## the ink-swirl background
var crt                         ## the CRT finish
var left_panel: Control
var banner_panel: PanelContainer
var banner_label: Label
var boss_row: HBoxContainer
var boss_icon_rect: TextureRect
var boss_rule_label: Label
var target_label: Label
var reward_label: Label
var round_label: Label
var hand_name_label: Label
var chips_label: Label
var mult_label: Label
var chips_box: Control
var mult_box: Control
var hands_label: Label
var discards_label: Label
var money_label: Label
var ante_label: Label
var round_no_label: Label
var portrait := false          ## the window is taller than wide: top-bar layout, 720 x 1280 base
var main_box: BoxContainer     ## left panel + content (landscape) or top bar + content (portrait)
var margin_box: MarginContainer
var left_v: VBoxContainer      ## the landscape left panel's column
var top_bar: PanelContainer    ## the portrait top bar
var top_row1: HBoxContainer
var top_row2: HBoxContainer
var top_row3: HBoxContainer
var top_row4: HBoxContainer
var left_parts: Array = []     ## the left-panel blocks in their landscape order (reparented in portrait)
var tb_node: Control
var rs_node: Control
var cm_node: Control
var bt_node: Control
var ct_node: Control
var info_node: Control
var money_node: Control
var ar_node: Control
var grow_node: Control
var reel_status := ""
var press_pos := Vector2.ZERO
var press_id := 0
var tip_panel: PanelContainer
var play_only: Array = []      ## left-panel blocks that only show while a table is on screen

# play area
var played_area: Control
var wall_pile: Control
var charm_slot_nodes := {}     ## charm name -> slot control (score badges appear above it)
var charm_slot_list: Array = []   ## the 5 Charm slots in order
var charm_springs := {}           ## charm name -> its Spring (juice_up when it triggers)
var fortune_slot_list: Array = [] ## the 2 Fortune slots in order
var played_views: Array = []
var score_views: Array = []
var reel_busy := false           ## the free-spin animation is running
var reel_windows: Array = [null, null, null]
var hide_ids: Array = []       ## tile ids still "in the air" (drawn later, flown in from the wall)
var fly_ids: Array = []
var seq_drawn: Array = []
var seq_big: Label

# options
var options_panel: Control
var hints_btn: Button
var hints_on := true

var seq_token := 0
var seq_running := false
var r_res: Dictionary = {}
var r := {}
var r_crossed := false

const TABLE_KIND := ["blue", "orange", "red"]
const BOSS_ACCENT := {"honorless": Color("8a5a1a"), "short_hand": Color("1a4a8a"), "circle_ban": Color("1a5a8a"), "thrifty": Color("8a4a1a"), "plain": Color("6a6a6a")}
## Each hand type has a colour the background pulses toward on the slam.
const HAND_COLOR := {"High Tile": Color("8a8a8a"), "Pair": Color("4a8fe0"), "Run": Color("4ac06a"), "Two Pairs": Color("4ab0c0"), "Set and Eyes": Color("a8c04a"), "Pure Hand": Color("2ec09a"), "Triplet": Color("e0524a"), "Full House": Color("e08a3a"), "Pure Straight": Color("3ad0c0"), "Pure House": Color("e0c03a"), "Kong": Color("f4c542"), "Five Identical": Color("e04ae0")}
const TARGET_RED := Color("ff5a4a")
const SLOT_W_LAND := 76.0
const SLOT_W_PORT := 92.0


func slot_w() -> float:
	return SLOT_W_PORT if portrait else SLOT_W_LAND


func slot_h() -> float:
	return slot_w() * 106.0 / 76.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	ink = InkScript.new()
	add_child(ink)
	var margin := MarginContainer.new()
	margin_box = margin
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)
	var row := BoxContainer.new()
	main_box = row
	row.add_theme_constant_override("separation", 14)
	margin.add_child(row)
	spirit = SpiritScript.new()
	left_panel = _build_left()
	row.add_child(left_panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 14 if portrait else 6)
	if portrait:
		content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	_build_options()
	TuneScript.muted = _load_muted()
	hints_on = _load_hints()
	_refresh_mute()
	_refresh_hints()
	if run_seed < 0:
		run_seed = int(Time.get_unix_time_from_system()) % 100000
	juice = JuiceScript.new()
	add_child(juice)
	juice.setup(self, self)
	crt = CrtScript.new()
	add_child(crt)
	_build_top_bar()
	get_window().size_changed.connect(_check_orientation)
	_check_orientation()
	start_run()
	_tell_platform_loaded.call_deferred()
	if not skip_tutorial and not _tutorial_seen():
		open_tutorial()


# ------------------------------------------------------------------ left panel and options

## Every sound goes through the Sfx autoload. This is the only place the scene names it, so a missing
## autoload (a test that builds the scene without it) is silent instead of a crash.
var anim_log: Array = []   ## [sound, time_ms] at each animation's big moment (tests compare it with the sound's play time)
var sfx_log: Array = []    ## [sound, time_ms] at each sound start


func _sfx(sound: String, pitch: float = 1.0, db: float = 0.0, jitter: bool = true) -> void:
	sfx_log.append([sound, Time.get_ticks_usec()])
	if sfx_log.size() > 200:
		sfx_log.pop_front()
	if TuneScript.muted:
		return
	var sx = get_node_or_null("/root/Sfx")
	if sx != null:
		sx.play(sound, pitch, db, jitter)


## Starts `sound` so its LOUDEST moment lands `peak_in` seconds from now (most sounds peak within 5 ms, a few much later).
func _sfx_peak_in(sound: String, peak_in: float, pitch: float = 1.0) -> void:
	var lead: float = TimingScript.lead(sound, peak_in)
	if lead <= 0.001:
		_sfx(sound, pitch)
	else:
		get_tree().create_timer(TuneScript.t(lead)).timeout.connect(func(): _sfx(sound, pitch))


func _mark(sound: String) -> void:
	anim_log.append([sound, Time.get_ticks_usec()])
	if anim_log.size() > 200:
		anim_log.pop_front()


func _fire_level(hand_pts: int) -> int:
	if table == null or table.target <= 0 or hand_pts < table.target:
		return 0
	var ratio: float = float(hand_pts) / float(table.target)
	return 3 if ratio >= 4.0 else (2 if ratio >= 2.0 else 1)


var _last_hover := 0.0


func _hover_tick() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_hover < 0.1:
		return
	_last_hover = now
	_sfx("paper1")


## The ONE table area: everything right of the left panel. Its centre is the centre of every middle-of-screen element
## (hint bar, played row, hand, count, button row). Returned in global x.
func table_cx() -> float:
	return content.global_position.x + content.size.x / 2.0


## Centre x of n items of width w and spacing s, as a group centred on cx: item i's centre.
static func group_centre_x(cx: float, n: int, i: int, w: float, sp: float) -> float:
	var total: float = n * w + (n - 1) * sp
	return cx - total / 2.0 + w / 2.0 + i * (w + sp)


func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _stat_box_left(caption: String, kind: String, val_size: int) -> Dictionary:
	var box := LookScript.panel_kind(kind, 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	box.add_child(v)
	if caption != "":
		v.add_child(_center(_label(caption, 12, Color("e8e8e8"))))
	var val := _center(LookScript.big("0", val_size, Color.WHITE))
	v.add_child(val)
	return {"box": box, "val": val}


func _build_left() -> Control:
	var panel := LookScript.panel_kind("black", 8)
	panel.custom_minimum_size = Vector2(262, 0)
	var v := VBoxContainer.new()
	left_v = v
	v.add_theme_constant_override("separation", 5)
	panel.add_child(v)
	banner_panel = LookScript.panel_kind("blue", 6)
	banner_label = _center(LookScript.big("", 24, Color.WHITE))
	banner_panel.add_child(banner_label)
	v.add_child(banner_panel)
	boss_row = HBoxContainer.new()
	boss_row.add_theme_constant_override("separation", 6)
	boss_icon_rect = TextureRect.new()
	boss_icon_rect.custom_minimum_size = Vector2(44, 44)
	boss_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boss_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	boss_row.add_child(boss_icon_rect)
	boss_rule_label = _para("", 13, Color("ffb0a0"))
	boss_row.add_child(boss_rule_label)
	boss_row.visible = false
	v.add_child(boss_row)
	var tb := LookScript.panel_kind("black", 5)
	tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tbv := VBoxContainer.new()
	tbv.add_theme_constant_override("separation", -2)
	tb.add_child(tbv)
	tbv.add_child(_center(_label("Score at least", 14, LookScript.MUTED)))
	target_label = _center(LookScript.big("", 34, TARGET_RED))
	tbv.add_child(target_label)
	reward_label = _center(LookScript.big("", 16, LookScript.GOLD))
	tbv.add_child(reward_label)
	v.add_child(tb)
	tb_node = tb

	var rs := LookScript.panel_kind("black", 5)
	rs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", -3)
	rs.add_child(rv)
	rv.add_child(_center(_label("Round score", 14, LookScript.MUTED)))
	round_label = _center(LookScript.big("0", 32, Color.WHITE))
	rv.add_child(round_label)
	v.add_child(rs)
	rs_node = rs

	hand_name_label = _center(LookScript.big("", 18, LookScript.TEXT))
	hand_name_label.custom_minimum_size = Vector2(0, 32)
	v.add_child(hand_name_label)

	var cm := HBoxContainer.new()
	cm.add_theme_constant_override("separation", 6)
	var cb := _stat_box_left("Chips", "blue", 32)
	var mb := _stat_box_left("Mult", "red", 32)
	chips_box = cb["box"]
	mult_box = mb["box"]
	chips_label = cb["val"]
	mult_label = mb["val"]
	cm.add_child(chips_box)
	cm.add_child(_center(LookScript.big("x", 26, Color.WHITE)))
	cm.add_child(mult_box)
	v.add_child(cm)
	cm_node = cm

	play_only = [tb, rs, hand_name_label, cm]

	var bt := HBoxContainer.new()
	bt.add_theme_constant_override("separation", 6)
	var ri := LookScript.button("Run Info", Vector2(100, 48), 16, Color("d9695a"))
	ri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ri.pressed.connect(open_info)
	bt.add_child(ri)
	var op := LookScript.button("Options", Vector2(100, 48), 16)
	op.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	op.pressed.connect(open_options)
	bt.add_child(op)
	v.add_child(bt)
	bt_node = bt

	var ct := HBoxContainer.new()
	ct.add_theme_constant_override("separation", 4)
	var hb := _stat_box_left("Hands", "blue", 32)
	var db := _stat_box_left("Discards", "red", 32)
	hands_label = hb["val"]
	discards_label = db["val"]
	ct.add_child(hb["box"])
	ct.add_child(db["box"])
	v.add_child(ct)
	play_only.append(ct)
	ct_node = ct

	money_node = LookScript.panel_kind("black", 4)
	money_label = _center(LookScript.big("$0", 28, LookScript.GOLD))
	money_node.add_child(money_label)

	var ar := VBoxContainer.new()
	ar.add_theme_constant_override("separation", -2)
	ante_label = _label("", 15, LookScript.TEXT)
	round_no_label = _label("", 15, LookScript.MUTED)
	ar.add_child(ante_label)
	ar.add_child(round_no_label)
	ar_node = ar

	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	info.add_child(money_node)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(sp)
	info.add_child(ar_node)
	v.add_child(info)
	info_node = info
	var grow := Control.new()
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(grow)
	grow_node = grow
	spirit.custom_minimum_size = Vector2(0, 120)
	v.add_child(spirit)
	left_parts = [banner_panel, boss_row, tb, rs, hand_name_label, cm, bt, ct, info, grow, spirit]
	return panel


func screen_c() -> Vector2:
	return Vector2(360, 640) if portrait else Vector2(640, 360)


const LAND_SIZE := Vector2i(1280, 720)
const PORT_SIZE := Vector2i(720, 1280)


## The portrait top bar: table name, money/ante, Run Info + Options and the small Spirit on the first row; target,
## round score and Hands/Discards on the second; hand name and Chips x Mult across the full width on the third.
func _build_top_bar() -> void:
	top_bar = LookScript.panel_kind("black", 8)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	top_bar.add_child(v)
	top_row1 = HBoxContainer.new()
	top_row1.add_theme_constant_override("separation", 8)
	v.add_child(top_row1)
	v.add_child(Control.new())   # placeholder slot 1: boss_row moves here
	top_row2 = HBoxContainer.new()
	top_row2.add_theme_constant_override("separation", 8)
	v.add_child(top_row2)
	top_row3 = HBoxContainer.new()
	top_row3.add_theme_constant_override("separation", 8)
	v.add_child(top_row3)
	top_row4 = HBoxContainer.new()
	top_row4.add_theme_constant_override("separation", 8)
	v.add_child(top_row4)


func _check_orientation() -> void:
	var win := get_window()
	if win == null:
		return
	var want: bool = win.size.y > win.size.x
	if want != portrait or win.content_scale_size != (PORT_SIZE if want else LAND_SIZE):
		set_portrait(want)


## Switches between the landscape layout and the portrait one. The current screen is rebuilt in the new layout.
func set_portrait(p: bool) -> void:
	portrait = p
	get_window().content_scale_size = PORT_SIZE if p else LAND_SIZE
	main_box.vertical = p
	var mx: int = 16 if p else 14
	var my: int = 16 if p else 10
	margin_box.add_theme_constant_override("margin_left", mx)
	margin_box.add_theme_constant_override("margin_right", mx)
	margin_box.add_theme_constant_override("margin_top", my)
	margin_box.add_theme_constant_override("margin_bottom", my)
	spirit.portrait_mode = p
	_arrange_left(p)
	_position_wall_pile()
	_rebuild_screen()


func _arrange_left(p: bool) -> void:
	for row in [top_row1, top_row2, top_row3, top_row4]:
		if row != null:
			for c in row.get_children():
				row.remove_child(c)
	for n in left_parts:
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
	if money_node != null and money_node.get_parent() != null:
		money_node.get_parent().remove_child(money_node)
	if ar_node != null and ar_node.get_parent() != null:
		ar_node.get_parent().remove_child(ar_node)
	if p:
		if left_panel.get_parent() == main_box:
			main_box.remove_child(left_panel)
		if top_bar.get_parent() == null:
			main_box.add_child(top_bar)
			main_box.move_child(top_bar, 0)
		var v: VBoxContainer = top_bar.get_child(0)
		# Row 1: Table name banner (left ~60%) | Money (big gold) | Dice Spirit (64 px, right)
		banner_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		banner_panel.size_flags_stretch_ratio = 1.8
		top_row1.add_child(banner_panel)
		money_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		money_node.size_flags_stretch_ratio = 0.9
		top_row1.add_child(money_node)
		spirit.custom_minimum_size = Vector2(64, 64)
		spirit.size_flags_horizontal = Control.SIZE_SHRINK_END
		top_row1.add_child(spirit)
		# Boss rule line between Row 1 and Row 2
		var ph: Node = v.get_child(1)
		if ph != boss_row:
			v.remove_child(ph)
			ph.queue_free()
			v.add_child(boss_row)
			v.move_child(boss_row, 1)
		# Row 2: Score at least + target + $$$ (left 1/3) | Round score (middle 1/3) | Hands and Discards (right 1/3)
		for n in [tb_node, rs_node, ct_node]:
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_row2.add_child(n)
		# Row 3: Hand name + level (left 1/3) | Chips x Mult boxes (right 2/3)
		hand_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hand_name_label.size_flags_stretch_ratio = 1.0
		top_row3.add_child(hand_name_label)
		cm_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cm_node.size_flags_stretch_ratio = 2.0
		top_row3.add_child(cm_node)
		# Row 4: Ante 1/8 · Round 1 (left) | Run Info and Options buttons (right)
		ar_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row4.add_child(ar_node)
		bt_node.size_flags_horizontal = Control.SIZE_SHRINK_END
		top_row4.add_child(bt_node)
		left_panel = top_bar
	else:
		if top_bar.get_parent() == main_box:
			main_box.remove_child(top_bar)
		var lp: Control = left_v.get_parent()
		if lp.get_parent() == null:
			main_box.add_child(lp)
			main_box.move_child(lp, 0)
		banner_panel.size_flags_horizontal = Control.SIZE_FILL
		banner_panel.size_flags_stretch_ratio = 1.0
		for n in left_parts:
			left_v.add_child(n)
		for c in info_node.get_children():
			info_node.remove_child(c)
		info_node.add_child(money_node)
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_node.add_child(sp)
		info_node.add_child(ar_node)
		spirit.custom_minimum_size = Vector2(0, 120)
		left_panel = lp
	_update_left()


## Re-renders whatever screen is up so it picks up the new layout (a rotation never breaks the screen).
func _rebuild_screen() -> void:
	if content == null or run == null:
		return
	match state:
		"select":
			show_select()
		"play":
			show_play(false)
		"reels":
			_render_reels(reel_status)
		"shop":
			if pack_cards.is_empty():
				_render_shop()
		"result":
			if seq_running:
				skip_result()


func _build_options() -> void:
	options_panel = Control.new()
	options_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_panel.visible = false
	add_child(options_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_panel.add_child(center)
	var card := LookScript.panel_kind("black", 20)
	card.custom_minimum_size = Vector2(440, 0)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	v.add_child(_center(LookScript.big("Options", 34, LookScript.GOLD)))
	mute_btn = LookScript.button("", Vector2(0, 52), 20, Color("8aa39a"))
	mute_btn.set_meta("silent", true)
	mute_btn.pressed.connect(toggle_mute)
	v.add_child(mute_btn)
	hints_btn = LookScript.button("", Vector2(0, 52), 20, Color("8aa39a"))
	hints_btn.set_meta("silent", true)
	hints_btn.pressed.connect(toggle_hints)
	v.add_child(hints_btn)
	for bus in ["Master", "Music", "SFX", "Ambience", "Voice"]:
		var hrow := HBoxContainer.new()
		hrow.add_theme_constant_override("separation", 10)
		var nm := _label(bus, 16, LookScript.TEXT)
		nm.custom_minimum_size = Vector2(100, 0)
		hrow.add_child(nm)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.custom_minimum_size = Vector2(0, 24)
		sl.value = _load_volume(bus)
		sl.name = "Vol" + bus
		sl.value_changed.connect(func(val: float):
			var sx = get_node_or_null("/root/Sfx")
			if sx != null:
				sx.set_volume(bus, val)
			_save_volume(bus, val))
		hrow.add_child(sl)
		v.add_child(hrow)
		var sx0 = get_node_or_null("/root/Sfx")
		if sx0 != null:
			sx0.set_volume(bus, sl.value)
	var hg := LookScript.button("Hands guide", Vector2(0, 52), 20, Color("4a8fe0"))
	hg.pressed.connect(func():
		close_options()
		open_guide())
	v.add_child(hg)
	var tut := LookScript.button("How to play", Vector2(0, 52), 20, Color("4a8fe0"))
	tut.pressed.connect(func():
		close_options()
		open_tutorial())
	v.add_child(tut)
	var back := LookScript.button("Back", Vector2(0, 60), 26)
	back.pressed.connect(close_options)
	v.add_child(back)


func open_options() -> void:
	options_panel.visible = true
	_sfx("other1")


func close_options() -> void:
	options_panel.visible = false
	_sfx("cancel")


func _load_volume(bus: String) -> float:
	var cf := ConfigFile.new()
	if SaveScript.load_cfg(cf) == OK:
		return float(cf.get_value("volume", bus, 1.0))
	return 1.0


func _save_volume(bus: String, val: float) -> void:
	var cf := ConfigFile.new()
	if SaveScript.load_cfg(cf) == OK or not SaveScript.has_cfg():
		cf.set_value("volume", bus, val)
		SaveScript.save_cfg(cf)


func _load_hints() -> bool:
	var cf := ConfigFile.new()
	if SaveScript.load_cfg(cf) == OK:
		return bool(cf.get_value("game", "hints", true))
	return true


func toggle_hints() -> void:
	_sfx("generic1")
	hints_on = not hints_on
	_refresh_hints()
	var cf := ConfigFile.new()
	if SaveScript.load_cfg(cf) == OK or not SaveScript.has_cfg():
		cf.set_value("game", "hints", hints_on)
		SaveScript.save_cfg(cf)
	if state == "play":
		refresh()


func _refresh_hints() -> void:
	if hints_btn != null:
		hints_btn.text = "Hints: ON" if hints_on else "Hints: OFF"


## Keeps the left panel in step with the run and the screen.
## The ink swirl's colours follow the screen: select teal, table felt green, boss accent + black lacquer,
## shop gold + red, game over grey (the pack colours are set when a pack opens).
func _ink_for_state() -> void:
	if ink == null:
		return
	match state:
		"select":
			ink.set_state("select")
		"reels", "play", "result":
			if table != null and not table.rule.is_empty() and state != "reels":
				ink.set_state("boss", BOSS_ACCENT.get(run.boss()["id"], Color("5a1a1a")))
			else:
				ink.set_state("table")
		"cashout":
			ink.set_state("table")
		"shop":
			ink.set_state("shop")
		"retry", "over":
			ink.set_state("over")


func _update_left() -> void:
	_ink_for_state()
	if left_panel == null:
		return
	var playing: bool = table != null and (state == "play" or state == "result")
	for n in play_only:
		n.visible = playing
	if top_row2 != null:
		top_row2.visible = playing
		top_row3.visible = playing
	MotionScript.roll(money_label, "$%d" % run.money)
	if portrait:
		ante_label.text = ("Ante %d/%d · Round %d" % [run.ante, RunScript.WIN_ANTE, (run.ante - 1) * 3 + run.table_index + 1]) if run.ante <= RunScript.WIN_ANTE else ("Ante %d · Round %d" % [run.ante, (run.ante - 1) * 3 + run.table_index + 1])
		round_no_label.text = ""
	else:
		ante_label.text = ("Ante %d/%d" % [run.ante, RunScript.WIN_ANTE]) if run.ante <= RunScript.WIN_ANTE else ("Ante %d (endless)" % run.ante)
		round_no_label.text = "Round %d" % ((run.ante - 1) * 3 + run.table_index + 1)
	var name_text := ""
	var kind := "blue"
	boss_row.visible = false
	if playing:
		name_text = RunScript.TABLE_NAMES[run.table_index]
		kind = TABLE_KIND[run.table_index]
		if not table.rule.is_empty():
			var b: Dictionary = run.boss()
			name_text = b["name"]
			boss_row.visible = true
			boss_icon_rect.texture = boss_icon(b["id"])
			boss_rule_label.text = b["desc"]
		target_label.text = JuiceScript.fmt(table.target)
		reward_label.text = "$".repeat(RunScript.TABLE_PAY[run.table_index])
		hands_label.text = str(table.hands_left)
		discards_label.text = str(table.discards_left)
		if state == "play":
			round_label.text = JuiceScript.fmt(table.total)
	else:
		match state:
			"select":
				name_text = "Choose a table"
			"reels":
				name_text = "Spirit Reels"
				kind = "orange"
			"shop":
				name_text = "Shop"
				kind = "orange"
			"cashout":
				name_text = "Cleared!"
			"retry", "over":
				name_text = "Missed"
				kind = "red"
	banner_label.text = name_text
	var file := {"black": "panel9", "blue": "panel_blue", "red": "panel_red", "orange": "panel_orange"}[kind] as String
	banner_panel.add_theme_stylebox_override("panel", LookScript._tex_box("res://assets/art/ui/%s.png" % file, 16, 6))


func _load_muted() -> bool:
	var cf := ConfigFile.new()
	if SaveScript.load_cfg(cf) == OK:
		return bool(cf.get_value("audio", "muted", false))
	return false


func toggle_mute() -> void:
	TuneScript.muted = not TuneScript.muted
	_sfx("generic1")
	_refresh_mute()
	var cf := ConfigFile.new()
	if SaveScript.load_cfg(cf) == OK or not SaveScript.has_cfg():   # never overwrite a file we could not read
		cf.set_value("audio", "muted", TuneScript.muted)
		SaveScript.save_cfg(cf)


func _refresh_mute() -> void:
	if mute_btn != null:
		mute_btn.text = "Sound: OFF" if TuneScript.muted else "Sound: ON"
	_apply_audio()


## The master bus is silent while the player has sound off. Focus loss never mutes (GamePix); the page pausing does, in Platform.
func _apply_audio() -> void:
	AudioServer.set_bus_mute(0, TuneScript.muted)
	var pf = get_node_or_null("/root/Platform")
	if pf != null:
		pf.player_sound_on = not TuneScript.muted
		pf.log_bus_states("apply_audio")


func _tutorial_seen() -> bool:
	var cf := ConfigFile.new()
	if SaveScript.load_cfg(cf) == OK:
		return bool(cf.get_value("ante_tutorial", "seen", false))
	return false


func open_tutorial() -> void:
	if tutorial_open:
		return
	tutorial_open = true
	var t = TutorialScript.new()
	t.closed.connect(func():
		tutorial_open = false
		if not skip_tutorial:
			var cf := ConfigFile.new()
			if SaveScript.load_cfg(cf) == OK or not SaveScript.has_cfg():   # never overwrite a file we could not read
				cf.set_value("ante_tutorial", "seen", true)
				SaveScript.save_cfg(cf))
	add_child(t)


func open_guide() -> void:
	if guide_open:
		return
	_sfx("other1")
	guide_open = true
	var g = GuideScript.new()
	g.closed.connect(func(): guide_open = false)
	add_child(g)


func open_info() -> void:
	if info_open:
		return
	_sfx("other1")
	info_open = true
	var ri = RunInfoScript.new()
	ri.run = run
	ri.closed.connect(func(): info_open = false)
	add_child(ri)


func open_wall() -> void:
	if wall_open or table == null:
		return
	_sfx("other1")
	wall_open = true
	var w = WallViewScript.new()
	w.wall = table.wall.duplicate()
	w.closed.connect(func(): wall_open = false)
	add_child(w)


func _label(text: String, size: int = 20, color: Color = LookScript.TEXT) -> Label:
	return LookScript.label(text, size, color)


func _para(text: String, size: int = 20, color: Color = LookScript.TEXT) -> Label:
	return LookScript.para(text, size, color)


func _clear() -> void:
	seq_token += 1
	seq_running = false
	_fire_stop(0.2)
	hide_ids.clear()
	fly_ids.clear()
	played_views.clear()
	score_views.clear()
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	for c in overlay.get_children():
		c.queue_free()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_left()


func _top_bar(title: String) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	content.add_child(top)
	top.add_child(LookScript.big(title, 34, LookScript.GOLD))


func _slot_style() -> StyleBoxFlat:
	return LookScript.box(Color(0, 0, 0, 0.28), Color(1, 1, 1, 0.22), 10, 2, 0)


## The Charm row: 5 slots (owned Charms as small cards) with "n/5" under the left end, and the 2 Fortune
## slots at the right with "n/2". Hover a card for its text.
func _slots_row() -> Control:
	charm_slot_nodes.clear()
	charm_springs.clear()
	charm_slot_list.clear()
	fortune_slot_list.clear()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16 if portrait else 8)
	if portrait:
		top.alignment = BoxContainer.ALIGNMENT_CENTER
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 2)
	top.add_child(cv)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 6)
	cv.add_child(crow)
	var k: float = slot_w() / CharmCardScript.CARD_W
	for i in RunScript.MAX_CHARMS:
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(slot_w(), slot_h())
		slot.add_theme_stylebox_override("panel", _slot_style())
		crow.add_child(slot)
		charm_slot_list.append(slot)
		if i < run.charms.size():
			var c: Dictionary = run.charms[i]
			var card = CharmCardScript.new()
			card.setup(c)
			slot.add_child(card)
			card.position = Vector2.ZERO
			var csp = SpringScript.attach(card)
			csp.base_scale = k
			csp.pivot_offset_fix(Vector2.ZERO)   # scale from the slot's top-left corner, so the card stays inside its slot
			csp.idle = true
			csp.hover = true
			csp.hover_lift = 4.0
			charm_springs[c["name"]] = csp
			slot.tooltip_text = "%s: %s" % [c["name"], c["desc"]]
			slot.mouse_filter = Control.MOUSE_FILTER_STOP
			slot.mouse_entered.connect(_hover_tick)
			slot.gui_input.connect(func(ev):
				if state == "shop" and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					_owned_menu(i, slot))
			charm_slot_nodes[c["name"]] = slot
	cv.add_child(_center(_label("%d/%d" % [run.charms.size(), RunScript.MAX_CHARMS], 14, LookScript.MUTED)))
	var sp := Control.new()
	if portrait:
		sp.custom_minimum_size = Vector2(20, 0)
	else:
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 2)
	top.add_child(fv)
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 6)
	fv.add_child(frow)
	for i in RunScript.MAX_FORTUNES:
		var fs := Panel.new()
		fs.custom_minimum_size = Vector2(slot_w() * 0.8, slot_h() * 0.8)
		fs.add_theme_stylebox_override("panel", _slot_style())
		frow.add_child(fs)
		fortune_slot_list.append(fs)
		if i < run.fortunes.size():
			var fid: String = run.fortunes[i]
			var ic := TextureRect.new()
			ic.texture = fortune_icon(fid)
			ic.set_anchors_preset(Control.PRESET_FULL_RECT)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			fs.add_child(ic)
			fs.tooltip_text = "%s: %s" % [FortuneScript.by_id(fid)["name"], FortuneScript.by_id(fid)["desc"]]
			fs.mouse_filter = Control.MOUSE_FILTER_STOP
			fs.gui_input.connect(func(ev):
				if state == "shop" and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					open_fortune_picker(i))
	fv.add_child(_center(_label("%d/%d" % [run.fortunes.size(), RunScript.MAX_FORTUNES], 14, LookScript.MUTED)))
	return top


# ---------------------------------------------------------------------- run flow

func _save_run(st: String = "") -> void:
	if run != null and run.alive:
		SaveScript.write("mahjong_run", {
			"run": run.to_dict(),
			"state": st if st != "" else state,
			"seed": run_seed,
			"counter": run_counter,
			"table_counter": table_counter
		})


static func can_continue() -> bool:
	var saved: Dictionary = SaveScript.read("mahjong_run")
	return not saved.is_empty() and saved.has("run") and bool(saved["run"].get("alive", false))


func continue_run() -> bool:
	var saved: Dictionary = SaveScript.read("mahjong_run")
	if not saved.is_empty() and saved.has("run") and bool(saved["run"].get("alive", false)):
		run = RunScript.from_dict(saved["run"])
		run_seed = int(saved.get("seed", run_seed))
		run_counter = int(saved.get("counter", run_counter))
		table_counter = int(saved.get("table_counter", table_counter))
		picked.clear()
		var saved_state: String = str(saved.get("state", "select"))
		if saved_state == "shop":
			shop = ShopScript.new(run, run_seed * 31 + table_counter)
			_render_shop()
		else:
			show_select()
		return true
	return false


func start_run() -> void:
	SaveScript.clear("mahjong_run")
	run = RunScript.new()
	run.seed_value = run_seed * 31 + run_counter * 7919 + 1   # a different boss order every run
	table_counter = run_counter * 1000   # never repeats a table seed within a session
	run_counter += 1
	picked.clear()
	show_select()


func show_select() -> void:
	state = "select"
	_clear()
	_save_run("select")
	spirit.say("table", SpiritScript.Mood.IDLE)
	content.add_child(_slots_row())
	var row := BoxContainer.new()
	row.vertical = portrait
	row.add_theme_constant_override("separation", 12 if portrait else 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(row)
	for i in 3:
		var current: bool = i == run.table_index
		var done: bool = i < run.table_index
		var wrap := Control.new()
		wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		wrap.custom_minimum_size = Vector2(0, 250 if portrait else 360)
		row.add_child(wrap)
		var card := LookScript.panel_kind("black", 12)
		card.set_anchors_preset(Control.PRESET_FULL_RECT)
		wrap.add_child(card)
		var base_top := 0.0 if (current or portrait) else 28.0
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		var hb: HBoxContainer = null
		if portrait:
			# picture on the left, name / score / button on the right
			hb = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 14)
			card.add_child(hb)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.alignment = BoxContainer.ALIGNMENT_CENTER
		else:
			card.add_child(v)
		var bn := LookScript.panel_kind(TABLE_KIND[i], 6)
		bn.add_child(_center(LookScript.big(RunScript.TABLE_NAMES[i], 26, Color.WHITE)))
		v.add_child(bn)
		var icon_area := CenterContainer.new()
		icon_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if portrait:
			hb.add_child(icon_area)
			hb.add_child(v)
		else:
			v.add_child(icon_area)
		if i == 2:
			var boss: Dictionary = run.boss()
			var bcard = ArtCardScript.new()
			bcard.setup("boss", boss["name"], boss["desc"], boss_icon(boss["id"]))
			var bwrap := CenterContainer.new()
			bwrap.custom_minimum_size = Vector2(ArtCardScript.CARD_W, ArtCardScript.CARD_H)
			bwrap.add_child(bcard)
			icon_area.add_child(bwrap)
			if not TuneScript.reduced_motion:
				bcard.pivot_offset = Vector2(ArtCardScript.CARD_W, ArtCardScript.CARD_H) / 2.0
				var bsway: Tween = bcard.create_tween().set_loops()
				bsway.tween_interval(0.4 * i)
				bsway.tween_property(bcard, "rotation", deg_to_rad(2.0), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				bsway.tween_property(bcard, "rotation", deg_to_rad(-2.0), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		else:
			# Small and Big get a picture of their table on a card, like the boss gets its portrait.
			var tcard = ArtCardScript.new()
			tcard.setup("boss", "Small Table" if i == 0 else "Big Table", "Tiles score as normal." if i == 0 else "A bigger pot.", ArtCardScript.tex("res://assets/art/tables/%s.png" % ("small" if i == 0 else "big")))
			var twrap := CenterContainer.new()
			twrap.custom_minimum_size = Vector2(ArtCardScript.CARD_W, ArtCardScript.CARD_H)
			twrap.add_child(tcard)
			icon_area.add_child(twrap)
			if not TuneScript.reduced_motion:
				tcard.pivot_offset = Vector2(ArtCardScript.CARD_W, ArtCardScript.CARD_H) / 2.0
				var sway: Tween = tcard.create_tween().set_loops()
				sway.tween_interval(0.4 * i)
				sway.tween_property(tcard, "rotation", deg_to_rad(2.0), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				sway.tween_property(tcard, "rotation", deg_to_rad(-2.0), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		v.add_child(_center(_label("Score at least", 15, LookScript.MUTED)))
		v.add_child(_center(LookScript.big(JuiceScript.fmt(RunScript.target_for(run.ante, i)), 40, TARGET_RED)))
		v.add_child(_center(LookScript.big("$".repeat(RunScript.TABLE_PAY[i]), 24, LookScript.GOLD)))
		if done:
			v.add_child(_center(LookScript.big("CLEARED", 22, LookScript.GOOD)))
		elif current:
			var b := LookScript.button("Select", Vector2(0, 64 if portrait else 52), 24, Color("4a8fe0"))
			b.pressed.connect(start_table)
			v.add_child(b)
		else:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 64 if portrait else 52)
			v.add_child(gap)
		if not current:
			card.modulate = Color(0.6, 0.6, 0.6)
		# The tables rise up from the bottom.
		card.offset_top = base_top + 420.0
		card.offset_bottom = 420.0
		var tw: Tween = card.create_tween().set_parallel(true)
		tw.tween_property(card, "offset_top", base_top, TuneScript.t(0.35 + 0.08 * i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "offset_bottom", 0.0, TuneScript.t(0.35 + 0.08 * i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Boss selected: during explosion_buildup1 the screen dims and the shake grows with the sound's loudness curve,
## then explosion_release1 lands on its attack as the name stamps.
func _boss_buildup() -> void:
	var snd := "explosion_buildup1"
	var length: float = TimingScript.duration(snd)
	_sfx(snd)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var tw := dim.create_tween()
	tw.tween_property(dim, "color:a", 0.4, TuneScript.t(length))
	var steps := 20
	for i in steps:
		var tt: float = length * float(i) / float(steps)
		get_tree().create_timer(TuneScript.t(tt)).timeout.connect(func():
			juice.shake(0.05 + 0.25 * TimingScript.build_curve(snd, tt)))
	get_tree().create_timer(TuneScript.t(length)).timeout.connect(func():
		_mark("explosion_release1")
		_sfx_peak_in("explosion_release1", 0.0)
		juice.shake(0.4 * TimingScript.size("explosion_release1"))
		var fade := dim.create_tween()
		fade.tween_property(dim, "color:a", 0.0, TuneScript.t(0.4))
		fade.tween_callback(dim.queue_free))


func start_table() -> void:
	if state != "select":
		return
	if run.table_index == 2:
		_boss_buildup()
	if reels_enabled:
		show_reels()
	else:
		begin_table()


## The first drawn frame is on screen: tell GamePix the game is loaded (only the first time).
func _tell_platform_loaded() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var pf = get_node_or_null("/root/Platform")
	if pf != null:
		pf.loaded()


func begin_table() -> void:
	var pf = get_node_or_null("/root/Platform")
	if pf != null:
		pf.game_start()
	table_counter += 1
	table = run.new_table(run_seed * 1009 + table_counter)
	table.set_sort(sort_pref)
	picked.clear()
	message = ""
	show_play()


# ----------------------------------------------------------------------- Spirit Reels

func show_reels() -> void:
	state = "reels"
	_clear()
	_sfx("cardSlide")
	reel_busy = false
	reels = ReelsScript.new(run_seed * 211 + table_counter * 17 + run_counter)
	reel_hold = -1
	spirit.say("reels", SpiritScript.Mood.IDLE)
	_render_reels("Pull the lever. The first spin is free.")


## One symbol for a reel window: -2 is the "?" before the first spin, otherwise a Ghost or a tile.
func _reel_symbol(s: int) -> Control:
	var c: Control
	if s == -2:
		var q := _label("?", 90, LookScript.MUTED)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.custom_minimum_size = Vector2(100, 120)
		c = q
		c.size = Vector2(100, 120)
	elif s == ReelsScript.GHOST:
		var g := TextureRect.new()
		g.texture = ArtCardScript.tex("res://assets/art/ui/reel_ghost.png")
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		g.size = Vector2(118, 138)
		c = g
	else:
		var tv: Control = TileViewScript.new()
		tv.setup(ReelsScript.tile_id(s), -1, true, false, false)
		tv.size = Vector2(TileViewScript.W, TileViewScript.H + TileViewScript.LIFT)
		c = tv
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## The free spin: reels scroll symbols downward, then stop left to right (held reel stays put), each with a bounce and
## a clunk. The result is already decided by the logic; this only shows it.
func _spin_animation(final_syms: Array, held: int, o: int, status: String) -> void:
	reel_busy = true
	var stops: Array = [0.9, 1.4, 1.9]
	var last_stop := 0.0
	for i in 3:
		if i == held:
			continue
		last_stop = maxf(last_stop, stops[i])
		_spin_one_reel(i, int(final_syms[i]), float(stops[i]))
	_sfx("cardSlide", 0.7)
	get_tree().create_timer(TuneScript.t(last_stop + 0.5)).timeout.connect(func():
		if state != "reels":
			return
		reel_busy = false
		if o in [ReelsScript.O.DRAGONS, ReelsScript.O.TRIPLE, ReelsScript.O.RUN123]:
			juice.flash(0.5)
			juice.shake(0.2)
		_reel_result_sounds(o)
		_render_reels(status))


func _spin_one_reel(i: int, final_sym: int, stop_at: float) -> void:
	var win: Control = reel_windows[i]
	if win == null or not is_instance_valid(win):
		return
	for c in win.get_children():
		c.queue_free()
	var wwin: WeakRef = weakref(win)
	var t := 0.0
	var step := 0.07
	while t < stop_at - 0.2:
		var at: float = t
		get_tree().create_timer(TuneScript.t(at)).timeout.connect(func():
			var w: Control = wwin.get_ref()
			if w == null or state != "reels":
				return
			var f: Control = _reel_symbol(_random_reel_sym())
			w.add_child(f)
			f.modulate.a = 0.75
			f.position = Vector2((w.size.x - f.size.x) / 2.0, -f.size.y)
			var tw: Tween = f.create_tween()
			tw.tween_property(f, "position:y", w.size.y, TuneScript.t(0.2)).set_trans(Tween.TRANS_LINEAR)
			tw.tween_callback(f.queue_free)
			if randi() % 2 == 0:
				_sfx("card", 1.5 + randf() * 0.4, -10.0, false))
		t += step
		step *= 1.04
	# the stop: the real symbol drops in from the top and settles with a bounce
	get_tree().create_timer(TuneScript.t(stop_at - 0.2)).timeout.connect(func():
		var w: Control = wwin.get_ref()
		if w == null or state != "reels":
			return
		var f: Control = _reel_symbol(final_sym)
		w.add_child(f)
		var rest_y: float = (w.size.y - f.size.y) / 2.0
		f.position = Vector2((w.size.x - f.size.x) / 2.0, -f.size.y)
		var tw: Tween = f.create_tween()
		tw.tween_property(f, "position:y", rest_y, TuneScript.t(0.3)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_sfx("cardFan2", 1.2 + 0.1 * i)
		_sfx("chips1", 0.8, -6.0)
		juice.shake(0.12))


func _random_reel_sym() -> int:
	return randi() % ReelsScript.GHOST if randf() > 0.12 else ReelsScript.GHOST


func _reel_box(i: int) -> Control:
	## Generated frame (assets/art/ui/reel_frame.png, 200x286, dark window at 21,21 to 178,264) with the symbol inside.
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	var cab := Control.new()
	cab.custom_minimum_size = Vector2(200, 286)
	root.add_child(cab)
	var win := ColorRect.new()
	win.color = Color("0d1a1a")
	win.position = Vector2(21, 21)
	win.size = Vector2(158, 244)
	cab.add_child(win)
	var s: int = reels.symbols[i] if (reels.spins > 0 and not reel_busy) else -2
	var sym := Control.new()
	sym.position = win.position
	sym.size = win.size
	sym.clip_contents = true
	cab.add_child(sym)
	reel_windows[i] = sym
	var face: Control = _reel_symbol(s)
	sym.add_child(face)
	face.position = (sym.size - face.size) / 2.0
	var fr := TextureRect.new()
	fr.texture = ArtCardScript.tex("res://assets/art/ui/reel_frame.png")
	fr.position = Vector2.ZERO
	fr.size = Vector2(200, 286)
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cab.add_child(fr)
	if reel_hold == i:
		var hl := Label.new()
		hl.text = "HELD"
		hl.add_theme_font_size_override("font_size", 16)
		hl.add_theme_color_override("font_color", LookScript.GOLD)
		hl.position = Vector2(76, 236)
		cab.add_child(hl)
	if reels.spins > 0 and reels.next_cost() >= 0 and not reel_busy:
		var hb := LookScript.button("HOLD" if reel_hold != i else "HELD", Vector2(0, 34), 16, Color("5cb86a") if reel_hold == i else Color("8aa39a"))
		hb.pressed.connect(func():
			reel_hold = -1 if reel_hold == i else i
			_render_reels("Held reels keep their symbol on the next spin."))
		root.add_child(hb)
	return root


func _render_reels(status: String) -> void:
	reel_status = status
	_clear()
	content.add_child(_slots_row())
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 20)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(mid)
	for i in 3:
		mid.add_child(_reel_box(i))
	# The payout plaque: short results, odds in the tooltip.
	var plaque := LookScript.panel_kind("black", 10)
	plaque.tooltip_text = "Odds: any three of a kind 1 in 64, a 1-2-3 about 1 in 43, a pair about 1 in 3.5, Ghosts about 1 in 16.\nPayouts last for the %s only." % RunScript.TABLE_NAMES[run.table_index]
	plaque.mouse_filter = Control.MOUSE_FILTER_STOP
	mid.add_child(plaque)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 3)
	plaque.add_child(pv)
	pv.add_child(LookScript.big("PAYOUTS", 20, LookScript.GOLD))
	for o in range(ReelsScript.NAMES.size() - 1):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		pv.add_child(line)
		var nm := _label(ReelsScript.NAMES[o], 13, Color("e8d9a0"))
		nm.custom_minimum_size = Vector2(120, 0)
		line.add_child(nm)
		line.add_child(_label(ReelsScript.PAYOUT_TEXT[o], 13, LookScript.TEXT))
	var res := LookScript.big(status, 22, LookScript.GOLD)
	res.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(res)
	var cost: int = reels.next_cost()
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(buttons)
	var spin_text := "SPIN  FREE" if cost == 0 else ("SPIN  $%d" % cost if cost > 0 else "No spins left")
	var spin := LookScript.button(spin_text, Vector2(260, 60), 26, Color("5cb86a"))
	spin.disabled = reel_busy or not reels.can_spin(run.money)
	spin.set_meta("silent", true)
	spin.pressed.connect(on_spin)
	buttons.add_child(spin)
	var go := LookScript.button("Play  >", Vector2(240, 60), 26)
	go.disabled = reel_busy
	go.pressed.connect(leave_reels)
	buttons.add_child(go)


func on_spin() -> void:
	if state != "reels" or reels == null or reel_busy:
		return
	var held_reel: int = reel_hold
	var res: Dictionary = reels.do_spin(run, reel_hold)
	if not res["ok"]:
		_render_reels(str(res["text"]))
		return
	var o: int = int(res["outcome"])
	var good: bool = o in [ReelsScript.O.DRAGONS, ReelsScript.O.TRIPLE, ReelsScript.O.RUN123]
	var ghost_hit: bool = o in [ReelsScript.O.GHOSTS, ReelsScript.O.TWO_GHOSTS]
	var mood_for_spin: int = SpiritScript.Mood.IDLE
	if good:
		mood_for_spin = SpiritScript.Mood.HAPPY
	elif ghost_hit:
		mood_for_spin = SpiritScript.Mood.SHOCKED   # ghosts spook it
	elif o == ReelsScript.O.PAIR:
		mood_for_spin = SpiritScript.Mood.SMUG
	spirit.say("reel_good" if good else ("reel_bad" if ghost_hit else "reel_none"), mood_for_spin)
	_sfx("button", 0.8)
	reel_hold = -1
	var status := "%s   (%s)" % [res["text"], ReelsScript.NAMES[o]]
	reel_busy = true
	_render_reels("Spinning...")
	_spin_animation(reels.symbols.duplicate(), held_reel, o, status)


func _reel_result_sounds(o: int) -> void:
	match o:
		ReelsScript.O.PAIR:
			_sfx("coin")
			get_tree().create_timer(TuneScript.t(0.12)).timeout.connect(func(): _sfx("coin"))
		ReelsScript.O.RUN123:
			_sfx("chips2")
			get_tree().create_timer(TuneScript.t(0.3)).timeout.connect(func(): _sfx("multhit1"))
		ReelsScript.O.TRIPLE:
			_sfx("timpani")
			for i in 12:
				get_tree().create_timer(TuneScript.t(0.12 + 0.06 * i)).timeout.connect(func(): _sfx("coin", 1.0 + 0.03 * i, 0.0, false))
		ReelsScript.O.DRAGONS:
			_sfx("gong")
			_sfx("polychrome1")
		ReelsScript.O.GHOSTS, ReelsScript.O.TWO_GHOSTS:
			_sfx("negative")
		_:
			_sfx("cancel", 1.2)


func leave_reels() -> void:
	if state != "reels":
		return
	_sfx("whoosh")
	begin_table()


# ------------------------------------------------------------------------ play

func show_play(deal: bool = true) -> void:
	state = "play"
	SpringScript.idle_scale = 1.0
	_clear()
	content.add_child(_slots_row())
	played_area = Control.new()
	played_area.size_flags_vertical = Control.SIZE_SHRINK_CENTER if portrait else Control.SIZE_EXPAND_FILL
	played_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	played_area.custom_minimum_size = Vector2(0, 200 if portrait else 110)
	content.add_child(played_area)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", LookScript._tex_box("res://assets/art/ui/panel9.png", 16, 6))
	strip.custom_minimum_size = Vector2(0, 40 if portrait else 30)
	coach_label = _center(_label("", 14 if portrait else 15, Color("fff3b0")))
	strip.add_child(coach_label)
	strip.name = "CoachStrip"
	content.add_child(strip)
	hand_row = Control.new()
	hand_row.custom_minimum_size = Vector2(0, 160 if portrait else 138)
	hand_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_row.resized.connect(_refan)
	content.add_child(hand_row)
	hand_count_label = _center(_label("", 14, LookScript.MUTED))
	content.add_child(hand_count_label)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12 if portrait else 14)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(bottom)
	play_btn = LookScript.button("Play Hand", Vector2(188 if portrait else 180, 74 if portrait else 58), 24, Color("4a8fe0"))
	play_btn.pressed.connect(on_play)
	bottom.add_child(play_btn)
	var sort_box := LookScript.panel_kind("orange", 6)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	sort_box.add_child(sv)
	sv.add_child(_center(_label("Sort Hand", 14 if portrait else 13, Color("fff3d0"))))
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 4)
	sv.add_child(sh)
	var sort_suit := LookScript.button("Suit", Vector2(76 if portrait else 70, 48 if portrait else 28), 14, Color("8aa39a"))
	sort_suit.pressed.connect(func():
		sort_pref = 0
		table.set_sort(0)
		picked.clear()
		_sfx("cardSlide")
		refresh()
		_sort_ripple())
	sh.add_child(sort_suit)
	var sort_rank := LookScript.button("Number", Vector2(84 if portrait else 80, 48 if portrait else 28), 14, Color("8aa39a"))
	sort_rank.pressed.connect(func():
		sort_pref = 1
		table.set_sort(1)
		picked.clear()
		_sfx("cardSlide")
		refresh()
		_sort_ripple())
	sh.add_child(sort_rank)
	bottom.add_child(sort_box)
	discard_btn = LookScript.button("Discard", Vector2(188 if portrait else 180, 74 if portrait else 58), 24, Color("d9695a"))
	discard_btn.pressed.connect(on_discard)
	bottom.add_child(discard_btn)
	wall_pile = _build_wall_pile()
	overlay.add_child(wall_pile)
	_position_wall_pile()
	message_label = coach_label
	refresh()
	if deal:
		_deal_animation()


## Tiles fly one by one from the wall pile to their slot in the fan, flipping face-up halfway and leaning as they go.
## A fresh table deals the whole hand; the hand-refill after a play has its own version in _finish_play.
func _deal_animation() -> void:
	if table == null or hand_row == null:
		return
	await get_tree().process_frame
	if state != "play" or hand_row == null:
		return
	var from_local: Vector2 = wall_pile.global_position - hand_row.global_position if wall_pile != null else Vector2(900, 100)
	var j := 0
	for tv in hand_row.get_children():
		var spr = (tv.get_meta("spring") if tv.has_meta("spring") else null)
		if spr == null:
			continue
		var rest: Vector2 = tv.get_meta("rest_pos")
		var rest_rot: float = tv.get_meta("rest_rot")
		var delay: float = 0.06 * j
		j += 1
		tv.flip = -1.0
		tv.modulate.a = 0.0
		tv.queue_redraw()
		spr.snap_to(from_local)
		spr.rot = 0.0
		spr.vel = Vector2.ZERO
		spr.lean = true
		var wt: WeakRef = weakref(tv)
		var wsp: WeakRef = weakref(spr)
		get_tree().create_timer(TuneScript.t(delay)).timeout.connect(func():
			var tn: Control = wt.get_ref()
			var sn = wsp.get_ref()
			if tn == null or sn == null:
				return
			tn.modulate.a = 1.0
			sn.go(rest)          # the spring carries it (and leans it) to its slot
			sn.target_rot = rest_rot
			var ft: Tween = tn.create_tween()
			ft.tween_method(func(v: float):
				tn.flip = v
				tn.queue_redraw(), -1.0, 1.0, TuneScript.t(0.3)).set_trans(Tween.TRANS_SINE))
	_deal_sounds()


## The deal sounds: one `card` per tile with the pitch climbing 2% a tile, then `cardFan2` as the hand settles.
func _deal_sounds() -> void:
	if table == null:
		return
	var n: int = table.hand.size()
	for i in n:
		get_tree().create_timer(TuneScript.t(0.05 * i)).timeout.connect(func(): _sfx("card", 1.0 + 0.02 * i, 0.0, false))
	get_tree().create_timer(TuneScript.t(0.05 * n + 0.1)).timeout.connect(func(): _sfx("cardFan2"))


func _position_wall_pile() -> void:
	if wall_pile == null or not is_instance_valid(wall_pile):
		return
	var m_x: float = 16.0 if portrait else 14.0
	var m_y: float = 16.0 if portrait else 10.0
	wall_pile.anchor_left = 1.0
	wall_pile.anchor_right = 1.0
	wall_pile.anchor_top = 1.0
	wall_pile.anchor_bottom = 1.0
	wall_pile.offset_left = -m_x - 64.0
	wall_pile.offset_right = -m_x
	wall_pile.offset_top = -m_y - 86.0
	wall_pile.offset_bottom = -m_y


func _build_wall_pile() -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(64, 86)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	box.tooltip_text = "The wall: tiles you have not drawn yet. Click to look."
	for k in 3:
		var t := TextureRect.new()
		t.texture = ArtCardScript.tex("res://assets/art/ui/tile_back.png")
		t.position = Vector2(2 + k * 3, 2 - k * 3 + 6)
		t.size = Vector2(40, 60)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(t)
	wall_count_label = _label("", 14, LookScript.TEXT)
	wall_count_label.position = Vector2(0, 66)
	wall_count_label.size = Vector2(64, 18)
	wall_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wall_count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(wall_count_label)
	box.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			open_wall())
	return box


func hand_tile_w() -> float:
	return 68.0 if portrait else TileViewScript.W


func hand_tile_h() -> float:
	return 97.0 if portrait else TileViewScript.H


func hand_tile_lift() -> float:
	return 17.0 if portrait else TileViewScript.LIFT


func hand_tile_spacing() -> float:
	return -4.0 if portrait else -2.0


## Lays the hand tiles out as a gentle arc: overlapping a little, outer tiles tilted a few degrees.
func _refan() -> void:
	if hand_row == null or not is_instance_valid(hand_row):
		return
	var n := hand_row.get_child_count()
	var cx: float = table_cx() - content.global_position.x   # local to the hand row (it spans the table area)
	var tw: float = hand_tile_w()
	var th: float = hand_tile_h()
	var tlift: float = hand_tile_lift()
	var tsp: float = hand_tile_spacing()
	var tile_size := Vector2(tw, th + tlift)
	for i in n:
		var tv: Control = hand_row.get_child(i)
		tv.set_tile_size(tw, th, tlift)
		var d: float = float(i) - float(n - 1) / 2.0
		tv.size = tile_size
		tv.pivot_offset = tile_size / 2.0
		var p := Vector2(group_centre_x(cx, n, i, tw, tsp) - tile_size.x / 2.0, (12.0 if portrait else 20.0) + d * d * (0.8 if portrait else 0.9))
		var r: float = deg_to_rad(d * (1.8 if portrait else 2.2))
		tv.set_meta("rest_pos", p)
		tv.set_meta("rest_rot", r)
		var sp = (tv.get_meta("spring") if tv.has_meta("spring") else null)
		if sp == null:
			sp = SpringScript.attach(tv)
			sp.idle = true
			sp.idle_amp_rot = 1.2
			sp.idle_amp_y = 1.5
			sp.snap_to(p)
			sp.rot = r
			tv.set_meta("spring", sp)
		sp.target_rot = r
		sp.go(p)


func _rebuild_hand(hidden: Array) -> void:
	var pv: Dictionary = table.preview(picked)
	var scoring_idx: Array = []
	if not pv.is_empty():
		var want: Array = pv["tiles"].duplicate()
		for i in picked:
			var k := want.find(table.hand[i])
			if k >= 0:
				want.remove_at(k)
				scoring_idx.append(i)
	var glow_ids: Array = []
	if hints_on and picked.is_empty() and hidden.is_empty():
		glow_ids = CoachScript.glow_tiles(CoachScript.advice(table.hand, table.wall, table.levels, table.charms, table.rule))
	var existing: Array = hand_row.get_children()
	var same: bool = hidden.is_empty() and existing.size() == table.hand.size()
	if same:
		for i in existing.size():
			if existing[i].tile_id != table.hand[i]:
				same = false
	if not same:
		for c in existing:
			hand_row.remove_child(c)
			c.queue_free()
		for i in table.hand.size():
			var nv: Control = TileViewScript.new()
			hand_row.add_child(nv)
			nv.clicked.connect(_on_tile_clicked)
	var hide_left: Array = hidden.duplicate()
	for i in table.hand.size():
		var tv: Control = hand_row.get_child(i)
		tv.setup(table.hand[i], i, scoring_idx.has(i), picked.has(i), true)
		tv.glow = false
		tv.modulate = Color.WHITE
		tv.remove_meta("hidden") if tv.has_meta("hidden") else null
		var gk := glow_ids.find(table.hand[i])
		if gk >= 0:
			glow_ids.remove_at(gk)
			tv.glow = true
		if picked.has(i) and not pv.is_empty() and not scoring_idx.has(i):
			tv.modulate = Color(0.62, 0.62, 0.62)   # selected but it will not score
		var hk := hide_left.find(table.hand[i])
		if hk >= 0:
			hide_left.remove_at(hk)
			tv.modulate.a = 0.0
			tv.set_meta("hidden", true)
	_refan()


func refresh(hidden: Array = []) -> void:
	if state != "play":
		return
	_update_left()
	_rebuild_hand(hidden)
	var pv: Dictionary = table.preview(picked)
	if pv.is_empty():
		hand_name_label.text = ""
		MotionScript.roll(chips_label, "0")
		MotionScript.roll(mult_label, "0")
	else:
		var base: Dictionary = pv["steps"][0]
		hand_name_label.text = "%s%s" % [pv["name"], ("  Lv %d" % pv["level"]) if pv["level"] > 0 else ""]
		MotionScript.roll(chips_label, JuiceScript.fmt(int(base["chips"])))
		MotionScript.roll(mult_label, _m(float(base["mult"])))
	wall_count_label.text = "%d/%d" % [table.wall.size(), run.deck.size()]
	hand_count_label.text = "%d/%d" % [table.hand.size(), TableScript.HAND_SIZE]
	play_btn.disabled = picked.is_empty() or table.hands_left <= 0
	discard_btn.disabled = picked.is_empty() or table.discards_left <= 0
	var line := ""
	if message != "":
		line = message
	elif hints_on:
		line = CoachScript.short(CoachScript.advice(table.hand, table.wall, table.levels, table.charms, table.rule))
	coach_label.text = line
	coach_label.get_parent().visible = line != ""


func _m(x: float) -> String:
	return str(int(round(x))) if is_equal_approx(x, round(x)) else "%.1f" % x


## After a sort the tiles spring to their new spots in a ripple (0.02 s between neighbours).
func _sort_ripple() -> void:
	if hand_row == null:
		return
	var j := 0
	for tv in hand_row.get_children():
		var spr = (tv.get_meta("spring") if tv.has_meta("spring") else null)
		if spr == null:
			continue
		var rest: Vector2 = tv.get_meta("rest_pos")
		spr.snap_to(rest + Vector2(0, 26))   # start a little low, then each tile springs up in turn
		spr.go_after(rest, 0.02 * j)
		spr.juice_up(0.08, 2.0)
		j += 1


func _juice_tile(index: int) -> void:
	if hand_row == null or index < 0 or index >= hand_row.get_child_count():
		return
	var sp = (hand_row.get_child(index).get_meta("spring") if hand_row.get_child(index).has_meta("spring") else null)
	if sp != null:
		sp.juice_up(0.12, 3.0)


func _on_tile_clicked(view) -> void:
	on_select(view.index)


func on_select(index: int) -> void:
	if state != "play":
		return
	if picked.has(index):
		picked.erase(index)
		message = ""
		_sfx("card", 0.9)
		_juice_tile(index)
	elif picked.size() >= TableScript.MAX_PLAY:
		message = "You can select at most 5 tiles."
		_sfx("cancel")
	else:
		picked.append(index)
		message = ""
		_sfx("card", 1.1)
		_juice_tile(index)
	refresh()


func on_discard() -> void:
	if state != "play" or picked.is_empty():
		return
	var old_hand: Array = table.hand.duplicate()
	var gone: Array = picked.duplicate()
	if table.discard(picked):
		message = ""
		picked.clear()
		_sfx("whoosh")
		spirit.say("discard", SpiritScript.Mood.SMUG)
		if table.is_over():   # the wall ran dry: the table ends here
			last_cash = run.finish_table(table)
			show_retry() if run.alive else show_over()
			return
		var kept: Array = old_hand.duplicate()
		gone.sort()
		for k in range(gone.size() - 1, -1, -1):
			kept.remove_at(gone[k])
		var fresh_ids: Array = table.hand.duplicate()
		for t in kept:
			fresh_ids.erase(t)
		refresh(fresh_ids)
		_fly_in_hidden()
	else:
		message = "No discards left."
		_sfx("cancel")
		refresh()


func on_play() -> void:
	if state != "play" or picked.is_empty():
		return
	var before_total: int = table.total
	var idxs: Array = picked.duplicate()
	idxs.sort()
	var ids: Array = []
	var starts: Array = []
	for i in idxs:
		ids.append(table.hand[i])
		var v: Control = hand_row.get_child(i) if i < hand_row.get_child_count() else null
		starts.append(v.global_position if v != null else played_area.global_position)
	_sfx("cardSlide")
	var old_hand: Array = table.hand.duplicate()
	var res: Dictionary = table.play(picked)
	if res.is_empty():
		return
	picked.clear()
	var remaining: int = maxi(table.target - before_total, 1)
	if int(res["total"]) * 2 >= remaining:
		spirit.say("good_attempt", SpiritScript.Mood.HAPPY)
	else:
		spirit.say("weak_attempt", SpiritScript.Mood.SMUG)
	# Which tiles in the new hand were just drawn (they fly in from the wall pile later).
	var kept: Array = old_hand.duplicate()
	for k in range(idxs.size() - 1, -1, -1):
		kept.remove_at(idxs[k])
	var drawn: Array = table.hand.duplicate()
	for t in kept:
		drawn.erase(t)
	show_result(res, before_total, ids, starts, drawn)


# ---------------------------------------------------------------- scoring sequence (on the table)

func show_result(res: Dictionary, prev_total: int, ids: Array, starts: Array, drawn: Array) -> void:
	state = "result"
	SpringScript.idle_scale = 0.5
	message = ""
	hide_ids = drawn.duplicate()
	_rebuild_hand(hide_ids)
	coach_label.get_parent().visible = false
	play_btn.disabled = true
	discard_btn.disabled = true
	wall_count_label.text = "%d/%d" % [table.wall.size(), run.deck.size()]
	# The played tiles slide up out of the hand into the middle of the table.
	for c in played_area.get_children():
		c.queue_free()
	played_views.clear()
	var area: Vector2 = played_area.size
	var n := ids.size()
	var tw_size: float = hand_tile_w()
	var th: float = hand_tile_h()
	var tlift: float = hand_tile_lift()
	var tsize := Vector2(tw_size, th + tlift)
	var y_rest: float = maxf((area.y - th) / 2.0 - tlift, -tlift)
	for k in n:
		var tv: Control = TileViewScript.new()
		played_area.add_child(tv)
		tv.set_tile_size(tw_size, th, tlift)
		tv.setup(ids[k], -1, false, false, false)
		tv.size = tsize
		tv.pivot_offset = tsize / 2.0
		tv.position = Vector2(starts[k]) - played_area.global_position
		var target := Vector2(group_centre_x(table_cx() - played_area.global_position.x, n, k, tw_size, 20.0 if portrait else 24.0) - tsize.x / 2.0, y_rest)
		var tw := tv.create_tween()
		tw.tween_interval(TuneScript.t(0.04 * k))
		tw.tween_property(tv, "position", target, TuneScript.t(0.22)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(tv, "rotation", deg_to_rad(randf_range(-3.0, 3.0)), TuneScript.t(0.22))
		played_views.append(tv)
	# Match scoring tiles (in the order the steps fire) to the views.
	score_views.clear()
	var used := {}
	for t in res["tiles"]:
		for k in n:
			if not used.has(k) and ids[k] == t:
				used[k] = true
				score_views.append(played_views[k])
				break
	for k in n:
		if not used.has(k):
			played_views[k].modulate = Color(0.55, 0.55, 0.55)   # a tile that does not score stays dim
	# Big total (shown at the slam) and the CLEARED stamp live over the played area.
	var plate := LookScript.panel_kind("orange", 10)
	plate.visible = false
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var big := LookScript.big("", 56, Color("fff3b0"))
	plate.add_child(big)
	overlay.add_child(plate)
	var stamp := LookScript.big("", 60, LookScript.GOOD)
	stamp.visible = false
	overlay.add_child(stamp)
	r = {"prev": prev_total, "big": big, "plate": plate, "stamp": stamp}
	r_res = res
	r_crossed = false
	seq_token += 1
	seq_running = true
	var remaining: int = maxi(table.target - prev_total, 1)
	var intensity: float = clampf(float(res["total"]) / float(remaining), 0.0, TuneScript.INTENSITY_MAX)
	_play_sequence(res, seq_token, intensity)


func _input(event: InputEvent) -> void:
	if state == "result" and seq_running:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo):
			skip_result()
	elif state == "play" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if not picked.is_empty():
			picked.clear()
			message = ""
			refresh()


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


## A popup on a rotated-square badge ("+5", blue for chips, red for mult) above a tile or Charm.
func _badge(text: String, near: Control, red: bool, below: bool = false, sound: String = "chips1") -> void:
	if not is_instance_valid(near):
		return
	_mark(sound)
	var life: float = TimingScript.duration(sound)
	var sz: float = TimingScript.size(sound)
	var holder := Control.new()
	holder.size = Vector2(70, 70)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr := TextureRect.new()
	tr.texture = ArtCardScript.tex("res://assets/art/ui/%s.png" % ("badge_red" if red else "badge_blue"))
	tr.size = Vector2(70, 70)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tr)
	var l := LookScript.big(text, 20, Color.WHITE)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(l)
	overlay.add_child(holder)
	var centre: Vector2 = near.global_position + near.size * near.scale / 2.0
	var half_h: float = near.size.y * near.scale.y / 2.0
	holder.global_position = centre - Vector2(35, 35 + half_h + 6.0) if not below else centre + Vector2(-35, half_h - 24.0)
	holder.pivot_offset = Vector2(35, 35)
	holder.scale = Vector2(0.4, 0.4)
	holder.rotation = deg_to_rad(randf_range(-10.0, 10.0))
	var pop: float = clampf(life * 0.3, 0.06, 0.2)
	var tw := holder.create_tween().set_parallel(true)
	tw.tween_property(holder, "scale", Vector2.ONE * sz, TuneScript.t(pop)).set_trans(TimingScript.trans(sound)).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "rotation", 0.0, TuneScript.t(pop)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw2 := holder.create_tween()
	tw2.tween_interval(TuneScript.t(pop + maxf(life * 0.45, 0.05)))
	var tw3 := tw2.chain().set_parallel(true)
	tw3.tween_property(holder, "modulate:a", 0.0, TuneScript.t(maxf(life * 0.28, 0.06)))
	tw3.tween_property(holder, "position:y", holder.position.y - 14.0, TuneScript.t(maxf(life * 0.28, 0.06))).set_ease(Tween.EASE_OUT)
	tw2.chain().tween_callback(holder.queue_free)
	if text.begins_with("x"):
		_burst(holder, 8)


func _bump(node: Control, up: float = 14.0, sound: String = "highlight2") -> void:
	if not is_instance_valid(node):
		return
	for nm in charm_springs:
		if charm_slot_nodes.get(nm) == node and is_instance_valid(charm_springs[nm]):
			charm_springs[nm].juice_up(0.25, 8.0)
	var y0: float = node.position.y
	var total: float = TimingScript.duration(sound)
	var rise: float = clampf(total * 0.25, 0.05, 0.14)   # the top of the bump is the sound's attack
	var tw := node.create_tween()
	tw.tween_property(node, "position:y", y0 - up * TimingScript.size(sound), TuneScript.t(rise)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position:y", y0, TuneScript.t(clampf(total * 0.5, 0.08, 0.3))).set_trans(TimingScript.trans(sound)).set_ease(Tween.EASE_OUT)


func _lift_tile(i: int) -> void:
	if i < 0 or i >= score_views.size() or not is_instance_valid(score_views[i]):
		return
	var t: Control = score_views[i]
	t.counted = true
	t.queue_redraw()
	_bump(t, 18.0)


func _charm_node(label: String) -> Control:
	for key in charm_slot_nodes:
		if label.begins_with(str(key)):
			return charm_slot_nodes[key]
	return mult_box


func _play_sequence(res: Dictionary, tok: int, intensity: float) -> void:
	var chips := 0
	var mult := 0.0
	var pitch := 1.0
	var gap: float = TuneScript.FIRST_GAP
	var tile_i := 0
	chips_label.text = "0"
	mult_label.text = "0"
	hand_name_label.text = ""
	if not await _w(0.3, tok):
		return
	for st in res["steps"]:
		if not await _w(gap, tok):
			return
		gap = maxf(gap * TuneScript.GAP_SHRINK, TuneScript.MIN_GAP)
		match str(st["kind"]):
			"base":
				chips = int(st["chips"])
				mult = float(st["mult"])
				MotionScript.set_now(chips_label, JuiceScript.fmt(chips))
				MotionScript.set_now(mult_label, _m(mult))
				hand_name_label.text = str(st["label"])
				_pop(chips_box, TuneScript.POP_SET)
				_pop(mult_box, TuneScript.POP_MULT)
				_pop(hand_name_label, 1.2)
				_sfx("chips1", pitch, 0.0, false)
			"chips":
				chips += int(st["chips"])
				MotionScript.roll(chips_label, JuiceScript.fmt(chips))
				_pop(chips_box, TuneScript.POP_SET)
				if tile_i < score_views.size():
					MotionScript.trail(overlay, score_views[tile_i].global_position + score_views[tile_i].size / 2.0, chips_box.global_position + chips_box.size / 2.0, Color("5aa9ff"), 5)
					_badge("+%d" % int(st["chips"]), score_views[tile_i], false, false, "highlight2")
				_lift_tile(tile_i)
				tile_i += 1
				_sfx("highlight2", 1.0)
				_sfx("chips", pitch, 0.0, false)
			"charm_chips":
				chips += int(st["chips"])
				MotionScript.roll(chips_label, JuiceScript.fmt(chips))
				_pop(chips_box, TuneScript.POP_SET)
				var cn := _charm_node(str(st["label"]))
				_badge("+%d" % int(st["chips"]), cn, false, true, "chips1")
				_bump(cn, 10.0)
				_sfx("chips", pitch, 0.0, false)
			"charm_mult":
				mult += float(st["mult"])
				MotionScript.roll(mult_label, _m(mult))
				_pop(mult_box, TuneScript.POP_MULT)
				var cn2 := _charm_node(str(st["label"]))
				_badge("+%s" % _m(float(st["mult"])), cn2, true, true, "multhit1")
				_bump(cn2, 10.0, "multhit1")
				_sfx("multhit1", pitch, 0.0, false)
			"charm_xmult":
				mult *= float(st["xmult"])
				MotionScript.roll(mult_label, _m(mult))
				_pop(mult_box, 1.5)
				var cn3 := _charm_node(str(st["label"]))
				_badge("x%s" % _m(float(st["xmult"])), cn3, true, true, "multhit2")
				_bump(cn3, 10.0, "multhit2")
				_sfx("multhit2", pitch, 0.0, false)
				get_tree().create_timer(TuneScript.t(0.08)).timeout.connect(func(): _sfx("slice1"))
				juice.shake(0.15)
				await juice.hitstop(0.06)
				if tok != seq_token:
					return
		pitch = minf(pitch * TuneScript.PITCH_STEP, TuneScript.PITCH_CAP)
	if not await _w(TuneScript.SLAM_PAUSE, tok):
		return
	# Points flow. 1) the Chips and Mult boxes squeeze together and flash; 2) the total forms on a gold plate right
	# there (the played tiles stay visible); 3) the plate arcs to Round score leaving a gold trail; 4) Round score
	# rolls up to its new value, and a "+N" rises beside it.
	var plate: PanelContainer = r["plate"]
	var big: Label = r["big"]
	big.text = JuiceScript.fmt(int(res["total"]))
	var cm_centre: Vector2 = (chips_box.global_position + chips_box.size / 2.0 + mult_box.global_position + mult_box.size / 2.0) / 2.0
	_squeeze_boxes()
	_mark("highlight1")
	if ink != null:
		ink.pulse(HAND_COLOR.get(str(res["name"]), Color("f4c542")), 1.0, 0.8)
		ink.surge(clampf(intensity, 0.0, 1.5) * 2.5, 1.5)
	if crt != null:
		crt.boost(0.15, 0.2)
	MotionScript.trail(overlay, mult_box.global_position + mult_box.size / 2.0, cm_centre, Color("ff6b6b"), 6)
	MotionScript.trail(overlay, chips_box.global_position + chips_box.size / 2.0, cm_centre, Color("5aa9ff"), 6)
	if not await _w(0.14, tok):
		return
	plate.visible = true
	plate.reset_size()
	plate.size = plate.get_combined_minimum_size()
	plate.pivot_offset = plate.size / 2.0
	plate.global_position = cm_centre - plate.size / 2.0
	var form: float = TuneScript.SLAM_SCALE * TimingScript.size("highlight1")
	plate.scale = Vector2.ONE * 0.3
	plate.rotation = deg_to_rad(randf_range(-6.0, 6.0))
	var tw := plate.create_tween().set_parallel(true)
	tw.tween_property(plate, "scale", Vector2.ONE * form, TuneScript.t(0.16)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(plate, "rotation", 0.0, TuneScript.t(0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(plate, "scale", Vector2.ONE * 1.1, TuneScript.t(0.14))
	juice.shake(TuneScript.SHAKE_BASE + TuneScript.SHAKE_PER_INTENSITY * intensity)
	juice.flash(0.5 + intensity * 0.5)
	_sfx("highlight1", 0.9 + 0.2 * clampf(intensity / TuneScript.INTENSITY_MAX, 0.0, 1.0), 0.0, false)
	_sfx_duck(-6.0)
	_fire_check(int(res["total"]))
	if int(res["total"]) * 2 > maxi(table.target - r["prev"], 1):
		_burst(plate, 8 + int(intensity * 24.0))
	if not await _w(TuneScript.SLAM_SETTLE + 0.22, tok):
		return
	# the arc: a curved flight (not a straight line) with a trail of gold sparks
	var from_p: Vector2 = plate.global_position
	var to_p: Vector2 = round_label.global_position + round_label.size / 2.0 - plate.size / 2.0
	var ctrl: Vector2 = (from_p + to_p) / 2.0 + Vector2(0, -150)
	var flight := 0.42
	var fly := plate.create_tween()
	fly.tween_method(func(t: float):
		if not is_instance_valid(plate):
			return
		var q0: Vector2 = from_p.lerp(ctrl, t)
		var q1: Vector2 = ctrl.lerp(to_p, t)
		plate.global_position = q0.lerp(q1, t)
		plate.scale = Vector2.ONE * lerpf(1.1, 0.55, t * t)
		plate.rotation = deg_to_rad(-14.0 * sin(t * PI))
		if randf() < 0.9:
			MotionScript.trail(overlay, plate.global_position + plate.size * plate.scale / 2.0, plate.global_position + plate.size * plate.scale / 2.0 + Vector2(randf_range(-10, 10), randf_range(6, 22)), Color("f4c542"), 1), 0.0, 1.0, TuneScript.t(flight)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if not await _w(flight, tok):
		return
	plate.visible = false
	_land_points(int(res["total"]))
	var prev: int = r["prev"]
	var dur: float = lerpf(TuneScript.TOTAL_COUNT_MIN, TuneScript.TOTAL_COUNT_MAX, clampf(float(res["total"]) / maxf(float(table.target), 1.0), 0.0, 1.0))
	var ticks := [0]
	var counter := round_label.create_tween()
	var on_count := func(x: float) -> void:
		if tok != seq_token or not is_instance_valid(round_label):
			return
		var shown := prev + int(x)
		MotionScript.set_now(round_label, JuiceScript.fmt(shown))
		ticks[0] += 1
		if ticks[0] % 3 == 0:
			_sfx("generic1", 1.0 + 0.3 * clampf(x / maxf(float(res["total"]), 1.0), 0.0, 1.0), 0.0, false)
		if shown >= table.target and not r_crossed:
			_fire_cross()
	counter.tween_method(on_count, 0.0, float(res["total"]), TuneScript.t(dur))
	if not await _w(dur, tok):
		return
	round_label.text = JuiceScript.fmt(table.total)
	if not r_crossed and table.total >= table.target:
		_fire_cross()
	if r_crossed:
		await juice.hitstop(TuneScript.CROSS_HITSTOP)
		if tok != seq_token:
			return
		if not await _w(0.4, tok):
			return
	await _finish_play(tok)


## The Chips and Mult boxes squeeze toward each other, then flash (they merge into the total).
func _squeeze_boxes() -> void:
	for pair in [[chips_box, 1.0], [mult_box, -1.0]]:
		var bx: Control = pair[0]
		bx.pivot_offset = Vector2(bx.size.x if pair[1] > 0 else 0.0, bx.size.y / 2.0)
		var tw := bx.create_tween()
		tw.tween_property(bx, "scale", Vector2(0.82, 1.0), TuneScript.t(0.1)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(bx, "modulate", Color(2.2, 2.2, 2.0), TuneScript.t(0.05))
		tw.tween_property(bx, "scale", Vector2.ONE, TuneScript.t(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(bx, "modulate", Color.WHITE, TuneScript.t(0.25))


## The points land in Round score: it pops, flashes, and a "+N" rises beside it and fades.
func _land_points(total: int) -> void:
	_pop(round_label, 1.4)
	_burst(round_label, 14)
	var rp: Control = round_label.get_parent().get_parent() if round_label.get_parent() != null else round_label
	var plus := LookScript.big("+%s" % JuiceScript.fmt(total), 30, Color("f4c542"))
	overlay.add_child(plus)
	plus.reset_size()
	plus.global_position = round_label.global_position + Vector2(round_label.size.x / 2.0 + 30.0, -4.0)
	plus.pivot_offset = plus.size / 2.0
	plus.scale = Vector2(0.4, 0.4)
	var tw := plus.create_tween()
	tw.tween_property(plus, "scale", Vector2.ONE, TuneScript.t(0.14)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(plus, "global_position:y", plus.global_position.y - 34.0, TuneScript.t(0.9)).set_ease(Tween.EASE_OUT)
	tw.tween_interval(TuneScript.t(0.35))
	tw.tween_property(plus, "modulate:a", 0.0, TuneScript.t(0.4))
	tw.tween_callback(plus.queue_free)
	var box: Control = round_label.get_parent().get_parent()
	if is_instance_valid(box):
		box.modulate = Color(1.8, 1.7, 1.2)
		box.create_tween().tween_property(box, "modulate", Color.WHITE, TuneScript.t(0.4))


## After the numbers land: the played tiles fly off to the right, the hand refills from the wall pile.
func _finish_play(tok: int) -> void:
	seq_running = false
	if table.is_over():
		if not await _w(0.25, tok):
			return
		on_result_continue()
		return
	var k := 0
	for v in played_views:
		if is_instance_valid(v):
			var tw: Tween = v.create_tween().set_parallel(true)
			tw.tween_property(v, "position:x", v.position.x + 700.0, TuneScript.t(0.35)).set_delay(TuneScript.t(0.03 * k)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(v, "modulate:a", 0.0, TuneScript.t(0.35)).set_delay(TuneScript.t(0.03 * k))
		k += 1
	seq_running = true
	_sfx("whoosh")
	_fire_stop(0.8)
	if not await _w(0.42, tok):
		return
	var j := _fly_in_hidden()
	if not await _w(0.25 + 0.07 * j, tok):
		return
	on_result_continue()


## New tiles (hidden in the hand) slide in from the wall pile one by one, face up, with no spin.
func _fly_in_hidden() -> int:
	if wall_pile == null or hand_row == null:
		return 0
	var from_local: Vector2 = wall_pile.global_position - hand_row.global_position
	var j := 0
	for tv in hand_row.get_children():
		if tv.has_meta("hidden"):
			var rest: Vector2 = tv.get_meta("rest_pos")
			var rest_rot: float = tv.get_meta("rest_rot")
			var spr = (tv.get_meta("spring") if tv.has_meta("spring") else null)
			if spr != null:
				spr.enabled = false
				var wt: WeakRef = weakref(tv)
				var wsp2: WeakRef = weakref(spr)
				get_tree().create_timer(TuneScript.t(0.07 * j + 0.3)).timeout.connect(func():
					var tn: Control = wt.get_ref()
					var sn = wsp2.get_ref()
					if tn != null and sn != null:
						sn.snap_to(rest)
						sn.rot = rest_rot
						sn.enabled = true)
			tv.position = from_local
			tv.rotation = 0.0
			var tw2: Tween = tv.create_tween().set_parallel(true)
			tw2.tween_property(tv, "modulate:a", 1.0, TuneScript.t(0.1)).set_delay(TuneScript.t(0.07 * j))
			tw2.tween_property(tv, "position", rest, TuneScript.t(0.25)).set_delay(TuneScript.t(0.07 * j)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw2.tween_property(tv, "rotation", rest_rot, TuneScript.t(0.25)).set_delay(TuneScript.t(0.07 * j))
			j += 1
	if j > 0:
		_sfx("cardFan2")
	return j



## Boss won: the portrait shatters into 8-12 shards on the explosion's attack (dark sound: heavy, slow, smoky).
func _boss_shatter(delay: float) -> void:
	var peak: float = delay + 0.25
	_sfx_peak_in("explosion1", peak)
	get_tree().create_timer(TuneScript.t(peak)).timeout.connect(func():
		_mark("explosion1")
		juice.flash(1.0)
		juice.shake(0.7 * TimingScript.size("explosion1"))
		if not is_instance_valid(boss_icon_rect):
			return
		var origin: Vector2 = boss_icon_rect.global_position + boss_icon_rect.size / 2.0
		_shockwave(origin, Color("c43a2d"))
		_burst(boss_icon_rect, 24)
		for k in randi_range(10, 16):
			var shard := ColorRect.new()
			shard.color = [Color("c43a2d"), Color("e0b84a"), Color("2b2b2b")][k % 3]
			shard.size = Vector2(randf_range(6, 14), randf_range(6, 14))
			shard.rotation = randf() * TAU
			shard.pivot_offset = shard.size / 2.0
			overlay.add_child(shard)
			shard.global_position = origin
			var dir := Vector2.from_angle(randf() * TAU) * randf_range(70, 240)
			var tw := shard.create_tween().set_parallel(true)
			tw.tween_property(shard, "position", shard.position + dir, TuneScript.t(1.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(shard, "rotation", shard.rotation + randf_range(-6.0, 6.0), TuneScript.t(1.2))
			tw.tween_property(shard, "modulate:a", 0.0, TuneScript.t(1.2))
			tw.chain().tween_callback(shard.queue_free)
		boss_icon_rect.modulate.a = 0.0)


## Ducks Music and Ambience for the slam / target cross, recovering over 0.4 s.
func _sfx_duck(db: float) -> void:
	var sx = get_node_or_null("/root/Sfx")
	if sx != null:
		sx.duck(db, 0.4)


## The score catching fire: one fire loop per 1x / 2x / 4x of the target in a single hand, all started at the
## same playback position so they layer cleanly.
var fire_nodes: Array = []


func _fire_check(hand_total: int) -> void:
	var lvl := _fire_level(hand_total)
	var sx = get_node_or_null("/root/Sfx")
	if lvl == 0 or sx == null or TuneScript.muted:
		return
	for k in lvl:
		sx.loop_start("ambientFire%d" % (k + 1), 0.0, 0.3)
	_fire_visual(lvl)


static func _flame_gradient() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.98, 0.88, 1.0))     # white-hot core
	g.set_color(1, Color(0.2, 0.02, 0.0, 0.0))      # dissipating smoke
	g.add_point(0.2, Color(1.0, 0.82, 0.15, 1.0))   # radiant gold
	g.add_point(0.55, Color(1.0, 0.35, 0.04, 0.95)) # fiery orange
	g.add_point(0.82, Color(0.68, 0.08, 0.0, 0.6))  # dark red ember
	return g


static func _ember_gradient() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 1.0, 0.9, 1.0))
	g.set_color(1, Color(0.3, 0.05, 0.0, 0.0))
	g.add_point(0.3, Color(1.0, 0.88, 0.4, 0.95))
	g.add_point(0.7, Color(1.0, 0.45, 0.05, 0.7))
	return g


static func _flame_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 0.35))
	c.add_point(Vector2(0.25, 1.0))
	c.add_point(Vector2(0.65, 0.55))
	c.add_point(Vector2(1.0, 0.0))
	return c


static func _spark_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 1.0))
	c.add_point(Vector2(0.7, 0.8))
	c.add_point(Vector2(1.0, 0.0))
	return c


func _shockwave(pos: Vector2, col: Color = Color("f4c542")) -> void:
	if TuneScript.reduced_motion:
		return
	var sw := Control.new()
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw.global_position = pos
	overlay.add_child(sw)
	var r := [20.0]
	var a := [1.0]
	sw.draw.connect(func():
		sw.draw_arc(Vector2.ZERO, r[0], 0.0, TAU, 36, Color(col.r, col.g, col.b, a[0]), 3.5, true))
	var tw := sw.create_tween().set_parallel(true)
	tw.tween_method(func(v: float):
		r[0] = v
		sw.queue_redraw(), 20.0, 220.0, TuneScript.t(0.42)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float):
		a[0] = v
		sw.queue_redraw(), 1.0, 0.0, TuneScript.t(0.42))
	tw.chain().tween_callback(sw.queue_free)


func _fire_visual(lvl: int) -> void:
	_fire_stop_visual()
	var anchor: Control = round_label.get_parent() if round_label != null and is_instance_valid(round_label.get_parent()) else left_panel
	if anchor == null or not is_instance_valid(anchor):
		return

	# 1. Warm breathing underglow aura behind the scoring box
	var glow := Panel.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.size = anchor.size + Vector2(24, 20)
	glow.global_position = anchor.global_position - Vector2(12, 10)
	glow.add_theme_stylebox_override("panel", LookScript.box(Color(1.0, 0.45, 0.08, 0.28 * float(lvl)), Color(1.0, 0.8, 0.2, 0.18 * float(lvl)), 14, 2, 0))
	glow.modulate.a = 0.5
	overlay.add_child(glow)
	fire_nodes.append(glow)
	var gtw := glow.create_tween().set_loops()
	gtw.tween_property(glow, "modulate:a", 0.9, 0.35).set_trans(Tween.TRANS_SINE)
	gtw.tween_property(glow, "modulate:a", 0.4, 0.35).set_trans(Tween.TRANS_SINE)

	# 2. Layer 1: Licking flame tongues
	var p_flame := CPUParticles2D.new()
	p_flame.amount = 22 + 16 * lvl
	p_flame.lifetime = 0.72 + 0.12 * float(lvl)
	p_flame.preprocess = 0.35
	p_flame.direction = Vector2(0, -1)
	p_flame.spread = 16.0
	p_flame.initial_velocity_min = 60.0 + 30.0 * float(lvl)
	p_flame.initial_velocity_max = 130.0 + 40.0 * float(lvl)
	p_flame.gravity = Vector2(0, -60)
	p_flame.scale_amount_min = 4.0
	p_flame.scale_amount_max = 9.0 + 2.0 * float(lvl)
	p_flame.scale_amount_curve = _flame_curve()
	p_flame.color_ramp = _flame_gradient()
	p_flame.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p_flame.emission_rect_extents = Vector2(anchor.size.x * 0.46, 5.0)
	overlay.add_child(p_flame)
	p_flame.global_position = anchor.global_position + Vector2(anchor.size.x / 2.0, anchor.size.y - 2.0)
	p_flame.emitting = true
	fire_nodes.append(p_flame)

	# 3. Layer 2: Drifting embers & sparks
	var p_ember := CPUParticles2D.new()
	p_ember.amount = 14 + 10 * lvl
	p_ember.lifetime = 0.95 + 0.15 * float(lvl)
	p_ember.preprocess = 0.35
	p_ember.direction = Vector2(0, -1)
	p_ember.spread = 38.0
	p_ember.initial_velocity_min = 90.0 + 40.0 * float(lvl)
	p_ember.initial_velocity_max = 190.0 + 50.0 * float(lvl)
	p_ember.gravity = Vector2(0, -45)
	p_ember.linear_accel_min = -25.0
	p_ember.linear_accel_max = 25.0
	p_ember.angular_velocity_min = -140.0
	p_ember.angular_velocity_max = 140.0
	p_ember.scale_amount_min = 2.0
	p_ember.scale_amount_max = 4.5
	p_ember.scale_amount_curve = _spark_curve()
	p_ember.color_ramp = _ember_gradient()
	p_ember.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p_ember.emission_rect_extents = Vector2(anchor.size.x * 0.48, 5.0)
	overlay.add_child(p_ember)
	p_ember.global_position = anchor.global_position + Vector2(anchor.size.x / 2.0, anchor.size.y - 2.0)
	p_ember.emitting = true
	fire_nodes.append(p_ember)

	# High level flame boost on Chips / Mult boxes if target is crushed (lvl >= 2)
	if lvl >= 2 and chips_box != null and is_instance_valid(chips_box) and mult_box != null and is_instance_valid(mult_box):
		for box in [chips_box, mult_box]:
			var bp := CPUParticles2D.new()
			bp.amount = 12 + 6 * lvl
			bp.lifetime = 0.65
			bp.direction = Vector2(0, -1)
			bp.spread = 18.0
			bp.initial_velocity_min = 50.0
			bp.initial_velocity_max = 110.0
			bp.gravity = Vector2(0, -50)
			bp.scale_amount_min = 3.0
			bp.scale_amount_max = 6.5
			bp.scale_amount_curve = _flame_curve()
			bp.color_ramp = _flame_gradient()
			bp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			bp.emission_rect_extents = Vector2(box.size.x * 0.42, 4.0)
			overlay.add_child(bp)
			bp.global_position = box.global_position + Vector2(box.size.x / 2.0, box.size.y - 2.0)
			bp.emitting = true
			fire_nodes.append(bp)


func _fire_stop_visual() -> void:
	for n in fire_nodes:
		if is_instance_valid(n):
			if n is CPUParticles2D:
				n.emitting = false
				get_tree().create_timer(1.2).timeout.connect(n.queue_free)
			else:
				var ft: Tween = (n as Control).create_tween()
				ft.tween_property(n, "modulate:a", 0.0, 0.45)
				ft.tween_callback(n.queue_free)
	fire_nodes.clear()


func _fire_stop(fade: float = 0.8) -> void:
	var sx = get_node_or_null("/root/Sfx")
	if sx != null:
		sx.stop_all_loops(fade)
	_fire_stop_visual()


func _burst(near: Control, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = clampi(amount, 8, 60)
	p.lifetime = 0.75
	p.explosiveness = 0.95
	p.spread = 180.0
	p.initial_velocity_min = 130.0
	p.initial_velocity_max = 300.0
	p.gravity = Vector2(0, 380)
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.5
	p.scale_amount_curve = _spark_curve()
	p.color_ramp = _flame_gradient()
	overlay.add_child(p)
	p.global_position = near.global_position + near.size / 2.0
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func _fire_cross() -> void:
	r_crossed = true
	var st: Label = r["stamp"]
	st.text = "CLEARED!"
	st.visible = true
	st.reset_size()
	st.global_position = played_area.global_position + played_area.size / 2.0 - st.size / 2.0 + Vector2(0, 50)
	st.pivot_offset = st.size / 2.0
	var boss_table: bool = table != null and not table.rule.is_empty()
	var snd := "gong" if boss_table else "timpani"
	st.scale = Vector2.ONE * 2.2 * TimingScript.size(snd)
	var land: float = maxf(TimingScript.attack(snd), 0.12)
	var tw := st.create_tween()
	tw.tween_property(st, "scale", Vector2.ONE * 0.95, TuneScript.t(land)).set_trans(TimingScript.trans(snd)).set_ease(Tween.EASE_OUT)
	tw.tween_property(st, "scale", Vector2.ONE, TuneScript.t(0.12)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sfx_peak_in(snd, land)
	get_tree().create_timer(TuneScript.t(land)).timeout.connect(func():
		_mark(snd)
		juice.flash(0.9, Color(1, 0.85, 0.35))
		juice.shake(0.55 * TimingScript.size(snd))
		_shockwave(st.global_position + st.size / 2.0, Color("ffd700"))
		_burst(st, 36))
	_sfx_duck(-6.0)
	if boss_table:
		_boss_shatter(land)
	if boss_table:
		_boss_shatter(land)


## Jump to the end of the scoring show (the exact final numbers), then carry on by itself.
func _snap_final() -> void:
	if r.is_empty():
		return
	var res := r_res
	chips_label.text = JuiceScript.fmt(int(res["chips"]))
	mult_label.text = _m(float(res["mult"]))
	hand_name_label.text = str(res["name"]) + ("  Lv %d" % int(res["level"]) if int(res["level"]) > 0 else "")
	round_label.text = JuiceScript.fmt(table.total)
	if is_instance_valid(r.get("plate")):
		r["plate"].visible = false
	if table.total >= table.target:
		if not r_crossed:
			_fire_cross()
		r["stamp"].scale = Vector2.ONE


func skip_result() -> void:
	if state != "result" or not seq_running:
		return
	seq_token += 1
	_fire_stop(0.2)
	_snap_final()
	seq_running = false
	var tok := seq_token
	call_deferred("_advance", tok)


func _advance(tok: int) -> void:
	if tok == seq_token:
		on_result_continue()


func on_result_continue() -> void:
	if state != "result":
		return
	seq_token += 1
	seq_running = false
	if table.is_over():
		last_cash = run.finish_table(table)
		if table.phase == TableScript.Phase.WON:
			show_cashout()
		elif run.alive:
			show_retry()
		else:
			show_over()
	else:
		show_play(false)   # the refill already flew in during the result; do not deal the whole hand again


# ----------------------------------------------------------- cash-out, shop, end screens

func _slide_up(card: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(card):
		return
	var y1: float = card.position.y
	card.position.y = y1 + 500.0
	var tw := card.create_tween()
	tw.tween_property(card, "position:y", y1, TuneScript.t(0.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _end_panel() -> VBoxContainer:
	var card := LookScript.panel(LookScript.PANEL, LookScript.GOLD, 20, 28)
	content.add_child(card)
	if state == "cashout":
		_slide_up(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	return v


func show_cashout() -> void:
	state = "cashout"
	_clear()
	_save_run("cashout")
	_sfx("cardSlide")
	_cashout_coins.call_deferred()
	spirit.say("win", SpiritScript.Mood.SHOCKED)
	var v := _end_panel()
	v.add_child(_label("TABLE CLEARED!", 46, LookScript.GOOD))
	v.add_child(_label("Score %s / %s in %d hand(s)" % [JuiceScript.fmt(table.total), JuiceScript.fmt(table.target), table.played.size()], 22, LookScript.TEXT))
	v.add_child(_label("Table reward            $%d" % int(last_cash["base"]), 24, LookScript.GOLD))
	v.add_child(_label("Unused hands (%d x $1)    $%d" % [table.hands_unused, int(last_cash["hands"])], 24, LookScript.GOLD))
	v.add_child(_label("Interest ($1 per $5 held)  $%d" % int(last_cash["interest"]), 24, LookScript.GOLD))
	if int(last_cash.get("charms", 0)) > 0:
		v.add_child(_label("Charm income  $%d" % int(last_cash["charms"]), 24, LookScript.GOLD))
	v.add_child(_label("Total: +$%d     You now have $%d" % [int(last_cash["total"]), run.money], 28, LookScript.GOLD))
	if run.won_run() and not run.victory_shown:
		run.victory_shown = true   # the banner appears once, not after every endless table
		_sfx("win", 1.0, 0.0, false)
		_sfx_duck(-30.0)
		spirit.say("victory", SpiritScript.Mood.SHOCKED)
		v.add_child(_label("YOU BEAT THE RUN! Ante %d cleared." % RunScript.WIN_ANTE, 34, LookScript.GOLD))
		var more := LookScript.button("Continue to endless", Vector2(320, 60), 24)
		more.pressed.connect(on_cashout_continue)
		v.add_child(more)
		var again := LookScript.button("New run", Vector2(320, 52), 22, Color("8aa39a"))
		again.pressed.connect(start_run)
		v.add_child(again)
		return
	var b := LookScript.button("Visit the shop", Vector2(320, 64), 26)
	b.pressed.connect(on_cashout_continue)
	v.add_child(b)


## One coin per dollar paid, on the coin ladder (+3% each, max 1.4), 0.06 s apart.
func _cashout_coins() -> void:
	if last_cash.is_empty():
		return
	var dollars: int = mini(int(last_cash.get("total", 0)), 24)
	for i in dollars:
		get_tree().create_timer(TuneScript.t(0.3 + 0.06 * i)).timeout.connect(func():
			_mark("coin")
			_sfx("coin", minf(1.0 + 0.03 * i, 1.4), 0.0, false))
	if int(last_cash.get("charms", 0)) > 0:
		_sfx("gold_seal")


func on_cashout_continue() -> void:
	if state != "cashout":
		return
	message = ""
	shop = ShopScript.new(run, run_seed * 31 + table_counter)
	spirit.say("shop", SpiritScript.Mood.IDLE)
	_render_shop()


func show_retry() -> void:
	state = "retry"
	_clear()
	_sfx("cancel", 0.8)
	spirit.say("fail", SpiritScript.Mood.SAD)
	var v := _end_panel()
	v.add_child(_label("TARGET MISSED", 46, LookScript.BAD))
	v.add_child(_para("You scored %s of the %s needed." % [JuiceScript.fmt(table.total), JuiceScript.fmt(table.target)], 22))
	v.add_child(_para("Normally one miss ends the run. Ante 1 is practice, so you get ONE free retry. From here on there are no retries.", 20, LookScript.GOLD))
	var b := LookScript.button("Retry this table", Vector2(320, 64), 26)
	b.pressed.connect(on_retry)
	v.add_child(b)


func on_retry() -> void:
	if state != "retry":
		return
	show_select()


func show_over() -> void:
	state = "over"
	_clear()
	SaveScript.clear("mahjong_run")
	_sfx("gong", 0.75, 0.0, false)
	spirit.say("over", SpiritScript.Mood.SAD)
	var v := _end_panel()
	v.add_child(_label("RUN OVER", 50, LookScript.BAD))
	v.add_child(_para("You scored %s of the %s needed on the %s of ante %d." % [JuiceScript.fmt(table.total), JuiceScript.fmt(table.target), RunScript.TABLE_NAMES[run.table_index], run.ante], 22))
	v.add_child(_label("Tables cleared: %d" % run.tables_won, 26, LookScript.GOLD))
	var n := LookScript.button("New run", Vector2(320, 64), 26)
	n.pressed.connect(func():
		SaveScript.clear("mahjong_run")
		if can_continue():
			continue_run()
		else:
			start_run())
	v.add_child(n)


## Shows the open pack: 3 choices to take 1 from, or skip. Taking a choice is free.
var pack_cards: Array = []     ## [{node, spring, pick, j}] while a pack is open
var pack_busy := false
const PACK_COLORS := {"scroll": Color("e8d9a0"), "charm": Color("e0a526"), "fortune": Color("5cb86a")}


func open_pack_overlay() -> void:
	if shop == null or shop.open_pack_kind == "":
		return
	var kind: String = shop.open_pack_kind
	for c in overlay.get_children():
		c.queue_free()
	pack_cards.clear()
	pack_busy = true
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	# 1. the screen changes to the pack's colour
	var dim := ColorRect.new()
	dim.color = Color(PACK_COLORS[kind].r * 0.25, PACK_COLORS[kind].g * 0.25, PACK_COLORS[kind].b * 0.25, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.name = "PackDim"
	overlay.add_child(dim)
	dim.create_tween().tween_property(dim, "color:a", 0.88, TuneScript.t(0.35))
	if ink != null:
		ink.set_state(kind)
	# 2. the pack flies to the centre of the screen and shakes twice
	var pack := TextureRect.new()
	pack.texture = ArtCardScript.tex("res://assets/art/packs/%s.png" % kind)
	pack.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pack.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pack.size = Vector2(150, 214)
	pack.pivot_offset = pack.size / 2.0
	pack.name = "OpenPack"
	overlay.add_child(pack)
	var from := screen_c() + Vector2(0, 160)
	for e in shop_packs:
		if is_instance_valid(e["node"]) and e.get("pack_kind", "") == kind:
			from = e["node"].global_position
	pack.global_position = from
	pack.scale = Vector2(0.8, 0.8)
	var centre := screen_c() + Vector2(0, -60) - pack.size / 2.0
	_sfx("crumpleLong")
	var tw := pack.create_tween()
	tw.tween_property(pack, "global_position", centre, TuneScript.t(0.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pack, "scale", Vector2(1.3, 1.3), TuneScript.t(0.4))
	for k in 2:
		tw.tween_property(pack, "rotation", deg_to_rad(4.0), TuneScript.t(0.06))
		tw.tween_property(pack, "rotation", deg_to_rad(-4.0), TuneScript.t(0.06))
	tw.tween_property(pack, "rotation", 0.0, TuneScript.t(0.05))
	tw.tween_callback(func(): _pack_burst(pack, kind))


## 3. the wrapper bursts: sparks in the pack's colour and it dissolves; 4. the 3 cards fan out and flip face-up.
func _pack_burst(pack: Control, kind: String) -> void:
	if not is_instance_valid(pack) or shop == null:
		return
	_sfx("magic_crumple3" if kind == "fortune" else "crumple")
	_burst(pack, 40)
	juice.shake(0.25)
	MotionScript.dissolve(pack, PACK_COLORS[kind], 0.45)
	var n: int = shop.open_choices.size()
	for j in n:
		var pick = shop.open_choices[j]
		var visual: Control
		match kind:
			"scroll":
				var hi: int = HandScript.NAMES.find(pick)
				var lv: int = int(run.levels.get(pick, 0))
				var ac = ArtCardScript.new()
				ac.setup("scroll", pick, "%d x %d" % [HandScript.BASE[hi][0] + HandScript.PER_LEVEL[hi][0] * lv, HandScript.BASE[hi][1] + HandScript.PER_LEVEL[hi][1] * lv], scroll_icon(pick), "Lv %d" % lv if lv > 0 else "")
				visual = ac
			"charm":
				var cc = CharmCardScript.new()
				cc.setup(pick)
				visual = cc
			_:
				var fc = ArtCardScript.new()
				fc.setup("fortune", pick["name"], pick["desc"], fortune_icon(pick["id"]))
				visual = fc
		var holder := MotionScript.card_holder(Vector2(132, 184), visual)
		holder.name = "PackCard%d" % j
		overlay.add_child(holder)
		holder.position = screen_c() + Vector2(0, -60) - holder.size / 2.0
		holder.scale = Vector2(0.2, 0.2)
		var sp = SpringScript.attach(holder)
		sp.idle = true
		sp.hover = true
		sp.enable_tilt(Vector2(132, 184))
		var rest := screen_c() + Vector2((float(j) - float(n - 1) / 2.0) * (160.0 if portrait else 200.0), -60) - holder.size / 2.0
		sp.target_scale = 1.05 if portrait else 1.35
		sp.go(rest)
		sp.target_rot = deg_to_rad((float(j) - float(n - 1) / 2.0) * 3.0)
		holder.pivot_offset = holder.size / 2.0
		# flip face-up, one by one
		holder.scale = Vector2(0.0, 0.3)
		var e := {"node": holder, "spring": sp, "pick": pick, "j": j}
		pack_cards.append(e)
		var flip := holder.create_tween()
		flip.tween_interval(TuneScript.t(0.1 * j + 0.15))
		flip.tween_callback(func(): _sfx("card", 1.0 + 0.1 * j))
		flip.tween_property(holder, "scale:x", 1.0, TuneScript.t(0.18)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		holder.gui_input.connect(func(ev):
			if pack_busy and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_pack_select(e))
	var title := LookScript.big("%s PACK: pick 1" % kind.to_upper(), 30, LookScript.GOLD)
	title.name = "PackTitle"
	title.position = Vector2(screen_c().x - 190, 90 if not portrait else 240)
	overlay.add_child(title)
	var skip := LookScript.button("Skip", Vector2(200, 46), 20, Color("8aa39a"))
	skip.name = "PackSkip"
	skip.position = Vector2(screen_c().x - 100, screen_c().y + 160)
	skip.pressed.connect(_pack_skip)
	overlay.add_child(skip)


func _pack_select(e: Dictionary) -> void:
	for o in pack_cards:
		o["spring"].lift = 0.0
	e["spring"].lift = 20.0
	var holder: Control = e["node"]
	var old = overlay.get_node_or_null("PackTake")
	if old != null:
		overlay.remove_child(old)
		old.queue_free()
	var b := LookScript.button("Take", Vector2(160, 44), 18, Color("4a8fe0"))
	b.name = "PackTake"
	b.position = Vector2(holder.position.x + holder.size.x / 2.0 - 80.0, holder.position.y + holder.size.y * (1.05 if portrait else 1.35) + 20.0)
	b.pressed.connect(func(): _pack_take(e))
	overlay.add_child(b)
	_sfx("card", 1.1)


## 6. the chosen card flies to its slot (or is used on the spot); the others dissolve.
func _pack_take(e: Dictionary) -> void:
	if not pack_busy or shop == null:
		return
	var kind: String = shop.open_pack_kind
	if not shop.take_pack_choice(int(e["j"])):
		message = "No free slot for that: sell something or skip."
		_sfx("cancel")
		return
	pack_busy = false
	spirit.say("buy", SpiritScript.Mood.HAPPY)
	_sfx("card")
	if kind == "scroll":
		_sfx("chips2")
	for nm in ["PackTake", "PackSkip", "PackTitle"]:
		var n = overlay.get_node_or_null(nm)
		if n != null:
			overlay.remove_child(n)
			n.queue_free()
	var node: Control = e["node"]
	for o in pack_cards:
		if o != e and is_instance_valid(o["node"]):
			o["spring"].enabled = false
			MotionScript.dissolve(o["node"], PACK_COLORS[kind], 0.5)
	e["spring"].enabled = false
	var dest := Vector2(screen_c().x, 60)
	var slot_i: int = run.charms.size() - 1 if kind == "charm" else run.fortunes.size() - 1
	var dest_list: Array = charm_slot_list if kind == "charm" else fortune_slot_list
	var dest_node: Control = dest_list[slot_i] if kind != "scroll" and slot_i >= 0 and slot_i < dest_list.size() else null
	if dest_node != null:
		dest = dest_node.global_position
	var tw := node.create_tween().set_parallel(true)
	tw.tween_property(node, "global_position", dest, TuneScript.t(0.45)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	if kind == "scroll":
		tw.tween_property(node, "modulate:a", 0.0, TuneScript.t(0.45))
	else:
		tw.tween_property(node, "scale", Vector2.ONE * (slot_w() / 132.0), TuneScript.t(0.45))
	tw.tween_property(node, "rotation", deg_to_rad(10.0), TuneScript.t(0.2))
	tw.chain().tween_interval(TuneScript.t(0.25))
	tw.chain().tween_callback(close_pack_overlay)


func _pack_skip() -> void:
	if not pack_busy or shop == null:
		return
	pack_busy = false
	_sfx("cancel")
	var kind: String = shop.open_pack_kind
	shop.skip_pack()
	for nm in ["PackTake", "PackSkip", "PackTitle"]:
		var n = overlay.get_node_or_null(nm)
		if n != null:
			overlay.remove_child(n)
			n.queue_free()
	for o in pack_cards:
		if is_instance_valid(o["node"]):
			o["spring"].enabled = false
			MotionScript.dissolve(o["node"], PACK_COLORS[kind], 0.5)
	get_tree().create_timer(TuneScript.t(0.6)).timeout.connect(close_pack_overlay)


func close_pack_overlay() -> void:
	if ink != null:
		ink.set_state("shop")
	pack_cards.clear()
	pack_busy = false
	for c in overlay.get_children():
		overlay.remove_child(c)
		c.queue_free()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_render_shop()


## Pick which tile kind a held Fortune acts on. Shows every kind in the wall with its count.
func open_fortune_picker(slot: int) -> void:
	if state != "shop" or slot < 0 or slot >= run.fortunes.size():
		return
	fortune_slot = slot
	for c in overlay.get_children():
		c.queue_free()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := LookScript.panel(LookScript.PANEL, LookScript.GOLD, 18, 18)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var fid: String = run.fortunes[slot]
	var fd: Dictionary = FortuneScript.by_id(fid)
	v.add_child(_label("%s: choose a tile" % fd["name"], 28, LookScript.GOLD))
	v.add_child(_para(fd["desc"], 16, LookScript.MUTED))
	var counts := {}
	for t in run.deck:
		counts[t] = int(counts.get(t, 0)) + 1
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	v.add_child(row)
	var kinds: Array = counts.keys()
	kinds.sort()
	var line := 0
	for k in kinds:
		var ok: bool = FortuneScript.can_use(fid, run.deck, k)
		var col := VBoxContainer.new()
		row.add_child(col)
		var tv: Control = TileViewScript.new()
		col.add_child(tv)
		tv.setup(k, k, ok, false, ok)
		tv.clicked.connect(func(view):
			if run.use_fortune(fortune_slot, view.index):
				spirit.say("buy", SpiritScript.Mood.HAPPY)
				_sfx("tarot2")
				get_tree().create_timer(TuneScript.t(0.25)).timeout.connect(func(): _sfx("glass" if fid == "destroy" else "magic_crumple2"))
				close_fortune_picker()
				_render_shop()
			else:
				message = "That Fortune cannot be used on this tile."
				_sfx("cancel"))
		var l := _label("x%d" % int(counts[k]), 15, LookScript.TEXT if ok else LookScript.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		line += 1
		if line == 11:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 5)
			v.add_child(row)
	var cancel := LookScript.button("Cancel", Vector2(200, 46), 20, Color("8aa39a"))
	cancel.pressed.connect(func():
		_sfx("cancel")
		close_fortune_picker())
	v.add_child(cancel)


func close_fortune_picker() -> void:
	fortune_slot = -1
	for c in overlay.get_children():
		c.queue_free()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE


func leave_shop() -> void:
	if state != "shop":
		return
	message = ""
	show_select()


## A Charm shown as its generated card (fixed size) with a button under it.
func _charm_shop_card(c: Dictionary, btn_text: String, enabled: bool, cb: Callable) -> Control:
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", LookScript.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 4))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	holder.add_child(v)
	var card = CharmCardScript.new()
	card.setup(c)
	var wrap := CenterContainer.new()
	wrap.custom_minimum_size = Vector2(CharmCardScript.CARD_W, CharmCardScript.CARD_H)
	wrap.add_child(card)
	v.add_child(wrap)
	var b := LookScript.button(btn_text, Vector2(0, 34), 16)
	b.disabled = not enabled
	b.pressed.connect(cb)
	v.add_child(b)
	return holder


## A Fortune / Scroll / Boss card (generated frame + icon) with a button under it.
func _art_card(kind: String, title: String, effect: String, icon: Texture2D, btn_text: String, enabled: bool, cb: Callable, badge: String = "") -> Control:
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", LookScript.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 4))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	holder.add_child(v)
	var card = ArtCardScript.new()
	card.setup(kind, title, effect, icon, badge)
	var wrap := CenterContainer.new()
	wrap.custom_minimum_size = Vector2(ArtCardScript.CARD_W, ArtCardScript.CARD_H)
	wrap.add_child(card)
	v.add_child(wrap)
	var b := LookScript.button(btn_text, Vector2(0, 34), 16)
	b.disabled = not enabled
	b.pressed.connect(cb)
	v.add_child(b)
	return holder


## A booster pack: the generated packet image with a button under it.
func _pack_card(kind: String, label: String, btn_text: String, enabled: bool, cb: Callable) -> Control:
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", LookScript.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 4))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	holder.add_child(v)
	var img := TextureRect.new()
	img.texture = ArtCardScript.tex("res://assets/art/packs/%s.png" % kind)
	img.custom_minimum_size = Vector2(112, 160)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var wrap := CenterContainer.new()
	wrap.custom_minimum_size = Vector2(132, 160)
	wrap.add_child(img)
	v.add_child(wrap)
	var cap := LookScript.label(label, 14, LookScript.GOLD)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	var b := LookScript.button(btn_text, Vector2(0, 34), 16)
	b.disabled = not enabled
	b.pressed.connect(cb)
	v.add_child(b)
	return holder


## Boss ids in the code differ from portrait file names for two bosses (short_hand, circle_ban).
static func boss_icon(id: String) -> Texture2D:
	var n: String = {"honorless": "honorless", "short_hand": "shorthand", "circle_ban": "circleban", "thrifty": "thrifty", "plain": "plain"}.get(id, id)
	return ArtCardScript.tex("res://assets/art/bosses/%s.png" % n)


static func scroll_icon(hand_name: String) -> Texture2D:
	return ArtCardScript.tex("res://assets/art/scrolls/%s.png" % hand_name.to_lower().replace(" ", "_"))


static func fortune_icon(id: String) -> Texture2D:
	var n: String = {"swap_suit": "change_suit", "raise": "raise", "copy": "duplicate", "destroy": "destroy"}.get(id, id)
	return ArtCardScript.tex("res://assets/art/fortunes/%s.png" % n)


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


## Buying: one coin at pitch 0.85; the item lands with a card sound, and a pricier Charm gets an edition shimmer.
func _buy_sounds(cost: int) -> void:
	_sfx("coin", 0.85)
	get_tree().create_timer(TuneScript.t(0.2)).timeout.connect(func():
		_sfx("card")
		if cost >= 7:
			_sfx("holo1")
		elif cost >= 5:
			_sfx("foil"))


# ----------------------------------------------------------------------------- the shop (one fixed screen)

const SHOP_CARD_LAND := Vector2(122, 170)    ## shop cards are drawn at 0.92 of the real 132 x 184 so everything fits at once
var shop_area: Control
var shop_items: Array = []             ## [{kind, i, cost, node, spring, label, enabled, buy: Callable}]
var shop_packs: Array = []
var shop_sel = null                    ## the selected entry (lifted, with its Buy button)
var shop_btn: Control
var shop_menu: Control                 ## Sell / move popup for an owned Charm


func shop_card() -> Vector2:
	return Vector2(104, 145) if portrait else SHOP_CARD_LAND


func _render_shop() -> void:
	var SHOP_CARD: Vector2 = shop_card()
	var gapx: float = 8.0 if portrait else 14.0
	var lx: float = 24.0 if portrait else 166.0      # the tray's left edge
	var ty: float = 84.0 if portrait else 0.0        # the tray's top edge (portrait: buttons sit above it)
	var first_open: bool = state != "shop"
	state = "shop"
	_clear()
	_save_run("shop")
	shop_items.clear()
	shop_packs.clear()
	shop_sel = null
	shop_btn = null
	shop_menu = null
	if first_open:
		_sfx("cardSlide")
	content.add_child(_slots_row())
	shop_area = Control.new()
	shop_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_area.custom_minimum_size = Vector2(0, 640 if portrait else 470)
	content.add_child(shop_area)
	# left column: SHOP sign, Next Round (red), Reroll (green)
	var sign := LookScript.panel_kind("red", 8)
	sign.position = Vector2(0, 0)
	sign.size = Vector2(150, 66)
	sign.add_child(MotionScript.living_label("SHOP", 34, Color("f4d77a")))
	if not portrait:
		shop_area.add_child(sign)
		var tag := _label("Improve your run!", 14, LookScript.MUTED)
		tag.position = Vector2(8, 70)
		shop_area.add_child(tag)
	var nxt := LookScript.button("Next Round", Vector2(150, 62), 22, Color("d9695a"))
	nxt.position = Vector2(24, 8) if portrait else Vector2(0, 100)
	nxt.size = Vector2(300, 66) if portrait else Vector2(150, 62)
	nxt.set_meta("silent", false)
	nxt.pressed.connect(leave_shop)
	shop_area.add_child(nxt)
	var rr := LookScript.button("Reroll  $%d" % shop.reroll_price(), Vector2(150, 62), 20, Color("5cb86a"))
	rr.position = Vector2(348, 8) if portrait else Vector2(0, 170)
	rr.size = Vector2(300, 66) if portrait else Vector2(150, 62)
	rr.disabled = run.money < shop.reroll_price()
	rr.name = "RerollButton"
	rr.pressed.connect(_shop_reroll)
	shop_area.add_child(rr)
	# the item tray: Charms, Scrolls and the Fortune, each with a gold price tab above it
	var tray := LookScript.panel_kind("black", 8)
	tray.position = Vector2(lx, ty)
	tray.size = Vector2(5 * (SHOP_CARD.x + gapx) + 28, SHOP_CARD.y + 56)
	shop_area.add_child(tray)
	var x0 := lx + 20.0
	var slot_i := 0
	for i in shop.charms.size():
		var c: Dictionary = shop.charms[i]
		var cost: int = int(c["cost"])
		var ok: bool = run.money >= cost and run.can_add_charm()
		var cc = CharmCardScript.new()
		cc.setup(c)
		_shop_entry("charm", i, cost, cc, Vector2(x0 + slot_i * (SHOP_CARD.x + gapx), ty + 36), "Buy" if run.can_add_charm() else "No room", ok, func():
			if shop.buy_charm(i):
				spirit.say("buy", SpiritScript.Mood.HAPPY)
				_buy_sounds(cost)
				_shop_after_buy("charm"))
		slot_i += 1
	for i in shop.scrolls.size():
		var hn: String = shop.scrolls[i]
		var lv: int = int(run.levels.get(hn, 0))
		var hi: int = HandScript.NAMES.find(hn)
		var scroll_text: String = "%d x %d" % [HandScript.BASE[hi][0] + HandScript.PER_LEVEL[hi][0] * lv, HandScript.BASE[hi][1] + HandScript.PER_LEVEL[hi][1] * lv]
		var ac = ArtCardScript.new()
		ac.setup("scroll", hn, scroll_text, scroll_icon(hn), "Lv %d" % lv if lv > 0 else "")
		_shop_entry("scroll", i, ShopScript.SCROLL_COST, ac, Vector2(x0 + slot_i * (SHOP_CARD.x + gapx), ty + 36), "Buy and use", run.money >= ShopScript.SCROLL_COST, func():
			if shop.buy_scroll(i):
				spirit.say("buy", SpiritScript.Mood.HAPPY)
				_buy_sounds(ShopScript.SCROLL_COST)
				_sfx("tarot1")
				get_tree().create_timer(TuneScript.t(0.25)).timeout.connect(func(): _sfx("chips2"))
				_shop_after_buy("scroll"))
		slot_i += 1
	if not shop.fortune.is_empty():
		var sf: Dictionary = shop.fortune
		var fcost: int = int(sf["cost"])
		var fc = ArtCardScript.new()
		fc.setup("fortune", sf["name"], sf["desc"], fortune_icon(sf["id"]))
		var fok: bool = run.money >= fcost and run.can_add_fortune()
		_shop_entry("fortune", 0, fcost, fc, Vector2(x0 + slot_i * (SHOP_CARD.x + gapx), ty + 36), "Buy" if run.can_add_fortune() else "No room", fok, func():
			if shop.buy_fortune():
				spirit.say("buy", SpiritScript.Mood.HAPPY)
				_buy_sounds(fcost)
				_shop_after_buy("fortune"))
		slot_i += 1
	# booster packs: below the tray, two side by side, each with its own price tab
	var pbar := LookScript.panel_kind("black", 8)
	pbar.position = Vector2(lx, ty + tray.size.y + 56)
	pbar.size = Vector2(tray.size.x, SHOP_CARD.y + 52)
	shop_area.add_child(pbar)
	var plabel := _label("BOOSTER PACKS", 13, LookScript.MUTED)
	plabel.position = Vector2(pbar.position.x + 12, pbar.position.y - 20)
	shop_area.add_child(plabel)
	for i in shop.packs.size():
		var pk: String = shop.packs[i]["kind"]
		var slot_ok: bool = not ((pk == "charm" and not run.can_add_charm()) or (pk == "fortune" and not run.can_add_fortune()))
		var img := TextureRect.new()
		img.texture = ArtCardScript.tex("res://assets/art/packs/%s.png" % pk)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.size = Vector2(SHOP_CARD.x * 0.8, SHOP_CARD.y)
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var e := _shop_entry("pack", i, ShopScript.PACK_COST, img, Vector2(pbar.position.x + 28 + i * (SHOP_CARD.x + 28), pbar.position.y + 38), "Open" if slot_ok else "No room", run.money >= ShopScript.PACK_COST and slot_ok, func():
			if shop.buy_pack(i):
				_sfx("coin", 0.85)
				open_pack_overlay(), Vector2(SHOP_CARD.x * 0.8, SHOP_CARD.y))
		e["pack_kind"] = pk
	# the Talisman compartment: empty, so the layout will not change when Talismans arrive
	var tal := Panel.new()
	tal.add_theme_stylebox_override("panel", _slot_style())
	tal.position = Vector2(pbar.position.x + pbar.size.x - SHOP_CARD.x - 28, pbar.position.y + 38)
	tal.size = Vector2(SHOP_CARD.x, SHOP_CARD.y)
	tal.tooltip_text = "Talismans (coming later)"
	tal.mouse_filter = Control.MOUSE_FILTER_STOP
	shop_area.add_child(tal)
	if message != "":
		var ml := _label(message, 17, LookScript.BAD)
		ml.position = Vector2(0, ty + tray.size.y + pbar.size.y + 22)
		shop_area.add_child(ml)
	if first_open:
		_shop_drop_in()


## Click an owned Charm in the shop: a Sell button pops out beside it with its sell value, plus move arrows.
func _owned_menu(i: int, slot: Control) -> void:
	if i >= run.charms.size() or shop_area == null:
		return
	_shop_clear_popups()
	for o in shop_items + shop_packs:
		o["spring"].lift = 0.0
		o["spring"].lift_scale = 1.0
	shop_sel = null
	var c: Dictionary = run.charms[i]
	var value: int = int(c.get("cost", 0)) / 2
	var m := VBoxContainer.new()
	m.add_theme_constant_override("separation", 4)
	var sell := LookScript.button("Sell $%d" % value, Vector2(96, 36), 15, Color("d9695a"))
	sell.pressed.connect(func():
		var card_node: Control = slot.get_child(0) if slot.get_child_count() > 0 else null
		if shop.sell_charm(i):
			if card_node != null:
				MotionScript.dissolve(card_node, Color("f4c542"), 0.35, false)
			for k in maxi(value, 1):
				get_tree().create_timer(TuneScript.t(0.05 * k)).timeout.connect(func(): _sfx("coin", 1.1, 0.0, false))
			get_tree().create_timer(TuneScript.t(0.38)).timeout.connect(func():
				if state == "shop":
					_render_shop()))
	m.add_child(sell)
	var mv := HBoxContainer.new()
	mv.add_theme_constant_override("separation", 4)
	var left := LookScript.button("<", Vector2(46, 30), 16, Color("8aa39a"))
	left.disabled = i == 0
	left.pressed.connect(func():
		if run.move_charm(i, -1):
			_render_shop())
	mv.add_child(left)
	var right := LookScript.button(">", Vector2(46, 30), 16, Color("8aa39a"))
	right.disabled = i == run.charms.size() - 1
	right.pressed.connect(func():
		if run.move_charm(i, 1):
			_render_shop())
	mv.add_child(right)
	m.add_child(mv)
	overlay.add_child(m)
	m.global_position = slot.global_position + Vector2(slot.size.x + 4.0, 10.0)
	if m.global_position.x > screen_c().x * 2.0 - 180.0:
		m.global_position.x = slot.global_position.x - 100.0
	m.pivot_offset = Vector2(0, 20)
	m.scale = Vector2.ZERO
	m.create_tween().tween_property(m, "scale", Vector2.ONE, TuneScript.t(0.2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shop_menu = m
	slot.get_parent()
	_sfx("card", 1.1)


## One item or pack on the shelf: a spring-driven holder with a gold price tab above it. Click to select.
func _shop_entry(kind: String, i: int, cost: int, visual: Control, pos: Vector2, label: String, enabled: bool, buy: Callable, size: Vector2 = Vector2(-1, -1)) -> Dictionary:
	if size.x < 0.0:
		size = shop_card()
	var holder := MotionScript.card_holder(size)
	holder.position = pos
	shop_area.add_child(holder)
	if visual is CharmCardScript or visual is ArtCardScript:
		visual.scale = Vector2.ONE * (shop_card().x / 132.0)
		visual.use_parent_material = true
	visual.position = Vector2.ZERO
	holder.add_child(visual)
	var tab := LookScript.panel_kind("orange", 3)
	tab.size = Vector2(52, 26)
	tab.position = Vector2(size.x / 2.0 - 26.0, -30.0)
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl := _center(LookScript.big("$%d" % cost, 16, Color("fff3b0")))
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.add_child(tl)
	holder.add_child(tab)
	var sp = SpringScript.attach(holder)
	sp.idle = true
	sp.hover = true
	sp.enable_tilt(Vector2(132, 184) if kind != "pack" else size)
	var e := {"kind": kind, "i": i, "cost": cost, "node": holder, "spring": sp, "tab": tab, "label": label, "enabled": enabled, "buy": buy, "home": pos}
	holder.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_shop_select(e))
	if kind == "pack":
		shop_packs.append(e)
	else:
		shop_items.append(e)
	return e


func _shop_select(e: Dictionary) -> void:
	_shop_clear_popups()
	if shop_sel == e:
		shop_sel = null
		e["spring"].lift = 0.0
		e["spring"].lift_scale = 1.0
		return
	# Can't afford: the price tab shakes, nothing is selected.
	if run.money < int(e["cost"]):
		_sfx("cancel")
		var tab: Control = e["tab"]
		var x0: float = tab.position.x
		var tw := tab.create_tween()
		for k in 3:
			tw.tween_property(tab, "position:x", x0 + 6.0, TuneScript.t(0.035))
			tw.tween_property(tab, "position:x", x0 - 6.0, TuneScript.t(0.035))
		tw.tween_property(tab, "position:x", x0, TuneScript.t(0.035))
		tab.modulate = Color(1, 0.55, 0.5)
		tw.tween_callback(func(): tab.modulate = Color.WHITE)
	for o in shop_items + shop_packs:
		o["spring"].lift = 0.0
		o["spring"].lift_scale = 1.0
	shop_sel = e
	e["spring"].lift = 24.0
	e["spring"].lift_scale = 1.08
	e["spring"].juice_up(0.1, 3.0)
	_sfx("card", 1.1)
	# The Buy button pops out under it (a second "Buy and Use" for Fortunes).
	var holder: Control = e["node"]
	var b := LookScript.button(str(e["label"]), Vector2(holder.size.x + 12.0, 38), 16, Color("4a8fe0"))
	b.disabled = not bool(e["enabled"])
	b.size = Vector2(holder.size.x + 12.0, 38)
	b.position = Vector2(holder.position.x - 6.0, holder.position.y + holder.size.y + 6.0)
	b.name = "BuyButton"
	b.pressed.connect(e["buy"])
	shop_area.add_child(b)
	b.pivot_offset = b.size / 2.0
	b.scale = Vector2.ZERO
	create_tween().tween_property(b, "scale", Vector2.ONE, TuneScript.t(0.2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shop_btn = b
	if e["kind"] == "fortune" and bool(e["enabled"]):
		var b2 := LookScript.button("Buy and use", Vector2(holder.size.x + 12.0, 34), 14, Color("5cb86a"))
		b2.size = Vector2(holder.size.x + 12.0, 34)
		b2.position = b.position + Vector2(0, 44)
		b2.name = "BuyUseButton"
		b2.pressed.connect(func():
			if shop.buy_fortune():
				spirit.say("buy", SpiritScript.Mood.HAPPY)
				_buy_sounds(int(e["cost"]))
				_render_shop()
				open_fortune_picker(run.fortunes.size() - 1))
		shop_area.add_child(b2)
		b2.pivot_offset = b2.size / 2.0
		b2.scale = Vector2.ZERO
		create_tween().tween_property(b2, "scale", Vector2.ONE, TuneScript.t(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _shop_clear_popups() -> void:
	for n in shop_area.get_children():
		if n.name == "BuyButton" or n.name == "BuyUseButton":
			shop_area.remove_child(n)   # out of the tree now, so nothing finds a stale button this frame
			n.queue_free()
	shop_btn = null
	if shop_menu != null and is_instance_valid(shop_menu):
		if shop_menu.get_parent() != null:
			shop_menu.get_parent().remove_child(shop_menu)
		shop_menu.queue_free()
	shop_menu = null


## After buying: the bought card flies to its slot (leaning as it goes) while the shelf redraws without it.
func _shop_after_buy(kind: String) -> void:
	var from := Vector2.ZERO
	var ghost_src = null
	if shop_sel != null and is_instance_valid(shop_sel["node"]):
		ghost_src = shop_sel["node"]
		from = ghost_src.global_position
	var target_node: Control = null
	var made: Control = null
	if ghost_src != null and kind != "scroll":
		made = ghost_src.get_child(0).duplicate()
	var dest_slot: int = (run.charms.size() - 1) if kind == "charm" else (run.fortunes.size() - 1)
	_render_shop()
	if made != null:
		var slots: Array = _slot_nodes_for(kind)
		if dest_slot >= 0 and dest_slot < slots.size():
			var slot: Control = slots[dest_slot]
			overlay.add_child(made)
			made.use_parent_material = false
			made.global_position = from
			made.scale = Vector2(0.92, 0.92)
			slot.modulate.a = 0.0
			var dest: Vector2 = slot.global_position
			var tw := made.create_tween().set_parallel(true)
			tw.tween_property(made, "global_position", dest, TuneScript.t(0.38)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(made, "scale", Vector2.ONE * (slot_w() / 132.0 if kind == "charm" else 1.0), TuneScript.t(0.38))
			tw.tween_property(made, "rotation", deg_to_rad(8.0), TuneScript.t(0.15))
			tw.chain().tween_property(made, "rotation", 0.0, TuneScript.t(0.2)).set_trans(Tween.TRANS_BACK)
			tw.chain().tween_callback(func():
				if is_instance_valid(slot):
					slot.modulate.a = 1.0
				made.queue_free())
	elif kind == "scroll":
		_sfx("tarot1")


func _slot_nodes_for(kind: String) -> Array:
	var out: Array = []
	var arr: Array = charm_slot_list if kind == "charm" else fortune_slot_list
	for n in arr:
		if is_instance_valid(n):
			out.append(n)
	return out


## The shop panel slides up from the bottom and the items drop into their slots 0.08 s apart.
func _shop_drop_in() -> void:
	var all: Array = []
	for n in shop_area.get_children():
		all.append(n)
	for n in all:
		n.position.y += 520.0
		n.modulate.a = 0.0
	var k := 0
	for n in all:
		var delay: float = TuneScript.t(minf(0.03 * k, 0.3))
		k += 1
		var wr: WeakRef = weakref(n)   # a quick re-render can free the card before its turn
		get_tree().create_timer(delay).timeout.connect(func():
			var node: Control = wr.get_ref()
			if node == null:
				return
			node.modulate.a = 1.0
			var tw: Tween = node.create_tween()
			tw.tween_property(node, "position:y", node.position.y - 520.0, TuneScript.t(0.45)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	# springs follow the real home position again once the drop ends
	var refs: Array = []
	for e in shop_items + shop_packs:
		e["spring"].enabled = false
		refs.append([weakref(e["node"]), weakref(e["spring"])])
	get_tree().create_timer(TuneScript.t(0.3 + 0.5)).timeout.connect(func():
		for pair in refs:
			var nd: Control = pair[0].get_ref()
			var spr = pair[1].get_ref()
			if nd != null and spr != null:
				spr.snap_to(nd.position)
				spr.enabled = true)


## Reroll: the offered cards (never the packs) dissolve, then new ones flip in; the price ticks up.
func _shop_reroll() -> void:
	if state != "shop" or run.money < shop.reroll_price():
		_sfx("cancel")
		return
	_shop_clear_popups()
	_sfx("cardSlide")
	_sfx("coin", 0.85)
	for e in shop_items:
		if is_instance_valid(e["node"]):
			MotionScript.dissolve(e["node"], Color("f4c542"), 0.3, false)
	await get_tree().create_timer(TuneScript.t(0.32)).timeout
	if state != "shop":
		return
	if shop.reroll():
		_render_shop()
		for e in shop_items:
			var n: Control = e["node"]
			n.pivot_offset = n.size / 2.0
			n.scale.x = 0.0
			n.create_tween().tween_property(n, "scale:x", 1.0, TuneScript.t(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			e["spring"].enabled = false
			var wn: WeakRef = weakref(n)
			var wsp: WeakRef = weakref(e["spring"])
			get_tree().create_timer(TuneScript.t(0.3)).timeout.connect(func():
				var nd: Control = wn.get_ref()
				var spr = wsp.get_ref()
				if nd != null and spr != null:
					spr.snap_to(nd.position)
					nd.scale = Vector2.ONE
					spr.enabled = true)

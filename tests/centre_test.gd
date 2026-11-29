extends SceneTree
## Centring on the play screen: godot --headless --script tests/centre_test.gd
## Hand fan, played row, hint bar and button row must all centre on the table area's centre (TABLE_CX) within 2 px.
const TuneScript := preload("res://scripts/ui/juice_tuning.gd")
const TileViewScript := preload("res://scripts/ui/tile_view.gd")
const TOL := 2.0

var failures := 0
var checks := 0

func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", label)

func _init() -> void:
	run.call_deferred()

## Horizontal extent of a rotated rect (rotation about its centre).
func extent(top_left: Vector2, size: Vector2, rot: float) -> Vector2:
	var c := top_left + size / 2.0
	var half_w: float = absf(cos(rot)) * size.x / 2.0 + absf(sin(rot)) * size.y / 2.0
	return Vector2(c.x - half_w, c.x + half_w)

func run() -> void:
	TuneScript.speed = 8.0
	root.size = Vector2i(1280, 720)
	var s = load("res://scenes/main.tscn").instantiate()
	s.run_seed = 7
	s.skip_tutorial = true
	s.reels_enabled = false
	root.add_child(s)
	await process_frame
	s.start_table()
	for i in 4:
		await process_frame
	var cx: float = s.table_cx()
	# the table area is to the right of the left panel
	check(cx > s.left_panel.global_position.x + s.left_panel.size.x, "TABLE_CX is right of the left panel")
	check(absf(cx - (s.content.global_position.x + s.content.size.x / 2.0)) < 0.01, "TABLE_CX is the content centre")

	# Hand fan for 1..10 tiles. Tiles are measured at their rest (spring target) positions.
	var full_hand: Array = s.table.hand.duplicate()
	for n in range(1, 11):
		s.table.hand = full_hand.slice(0, n)
		s.picked.clear()
		s.refresh()
		await process_frame
		var lo := 1e9
		var hi := -1e9
		for tv in s.hand_row.get_children():
			var p: Vector2 = tv.get_meta("rest_pos")
			var e: Vector2 = extent(s.hand_row.global_position + p, Vector2(TileViewScript.W, TileViewScript.H + TileViewScript.LIFT), float(tv.get_meta("rest_rot")))
			lo = minf(lo, e.x)
			hi = maxf(hi, e.y)
		check(absf((lo + hi) / 2.0 - cx) <= TOL, "hand of %d is centred (off by %.2f)" % [n, (lo + hi) / 2.0 - cx])
	s.table.hand = full_hand.duplicate()
	s.refresh()

	# Button row (Play, Sort, Discard) and hint bar.
	var row: Control = s.play_btn.get_parent()
	var lo2: float = row.get_child(0).global_position.x
	var last: Control = row.get_child(row.get_child_count() - 1)
	var hi2: float = last.global_position.x + last.size.x
	check(row.get_child_count() == 3, "the button row holds only Play, Sort, Discard (the wall pile is not in it)")
	check(absf((lo2 + hi2) / 2.0 - cx) <= TOL, "button row is centred (off by %.2f)" % ((lo2 + hi2) / 2.0 - cx))
	s.message = "A hint for the strip"
	s.refresh()
	await process_frame
	await process_frame
	var strip: Control = s.coach_label.get_parent()
	check(strip.visible and absf(strip.global_position.x + strip.size.x / 2.0 - cx) <= TOL, "hint bar is centred")
	var cnt: Control = s.hand_count_label
	check(absf(cnt.global_position.x + cnt.size.x / 2.0 - cx) <= TOL, "the 10/10 count is centred")
	check(s.wall_pile.get_parent() == s.overlay, "the wall pile lives in its own corner, outside the button row")
	var wp_r: float = s.wall_pile.global_position.x + s.wall_pile.size.x
	check(wp_r <= 1280.0 and wp_r > 1200.0, "the wall pile sits in the bottom-right corner")

	# Played rows of 1..5 tiles.
	for n in range(1, 6):
		var t = s.table
		t.target = 1000000
		t.hands_left = 4
		t.hand = full_hand.duplicate()
		s.picked.clear()
		s.refresh()
		await process_frame
		for i in n:
			s.on_select(i)
		TuneScript.speed = 1.0
		s.on_play()
		await create_timer(0.55).timeout
		var plo := 1e9
		var phi := -1e9
		for v in s.played_views:
			if is_instance_valid(v):
				var e2: Vector2 = extent(s.played_area.global_position + v.position, v.size, v.rotation)
				plo = minf(plo, e2.x)
				phi = maxf(phi, e2.y)
		check(s.played_views.size() == n, "%d tiles are shown as played" % n)
		check(absf((plo + phi) / 2.0 - cx) <= TOL, "played row of %d is centred (off by %.2f)" % [n, (plo + phi) / 2.0 - cx])
		TuneScript.speed = 8.0
		s.skip_result()
		await create_timer(0.4).timeout
		if s.state != "play":
			s.on_result_continue()
		await create_timer(0.3).timeout
		check(s.state == "play", "back on the play screen after row %d" % n)
		if s.state != "play":
			break
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

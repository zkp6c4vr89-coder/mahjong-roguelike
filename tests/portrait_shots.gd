extends SceneTree
const OUT := "/tmp/gamejam_shots"

func _init() -> void:
	run.call_deferred()

func snap(n: String, w := 0.7) -> void:
	await create_timer(w).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, n])

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(720, 1280)
	var s = load("res://scenes/main.tscn").instantiate()
	s.run_seed = 7
	s.skip_tutorial = true
	s.reels_enabled = false
	root.add_child(s)
	await process_frame
	await process_frame
	await snap("p1_select", 0.5)

	# Start table 0 (Small Table, target 150)
	s.start_table()
	await snap("p2_play_150", 1.2)

	# Test 5-digit target: 12,000 and 99,999 to verify no clipping
	s.table.target = 12000
	s.table.total = 4680
	s.refresh()
	await snap("p2_play_5digit", 0.4)

	# Restore normal target
	s.table.target = 150
	s.table.total = 0
	s.refresh()

	# Select tiles (including Green Dragon to verify its vivid new contrast)
	# Hand has dragon tiles at the end
	s.on_select(0)
	s.on_select(1)
	s.on_select(2)
	await snap("p3_selected", 0.5)

	# Play hand
	s.table.target = 1000000
	s.on_play()
	await snap("p4_played", 0.8)

	quit(0)

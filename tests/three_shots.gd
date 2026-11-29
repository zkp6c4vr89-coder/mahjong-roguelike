extends SceneTree
const OUT := "/tmp/gamejam_shots"

func _init() -> void:
	run.call_deferred()

func snap(n: String, w := 0.8) -> void:
	await create_timer(w).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, n])

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(390, 844)
	var s = load("res://scenes/main.tscn").instantiate()
	s.run_seed = 7
	s.skip_tutorial = true
	s.reels_enabled = false
	root.add_child(s)
	await process_frame
	await process_frame

	# 1. Start table and play 5 tiles
	s.start_table()
	await create_timer(1.2).timeout
	for i in 5:
		s.on_select(i)
	await create_timer(0.4).timeout

	# Play hand and capture mid-scoring (after tiles rise, while plate/scoring slam triggers)
	s.table.target = 1000000
	s.on_play()
	await create_timer(0.85).timeout
	await snap("shot_mid_scoring_390x844", 0.05)

	# 2. Complete table to reach the shop
	s.skip_result()
	await create_timer(0.8).timeout
	s.table.target = 1
	s.picked.clear()
	s.on_select(0)
	s.on_play()
	s.skip_result()
	await create_timer(1.0).timeout

	# On cashout continue to shop
	s.run.money = 35
	s.on_cashout_continue()
	await create_timer(1.0).timeout
	await snap("shot_shop_390x844", 0.3)

	# 3. Buy and open booster pack
	s.shop.buy_pack(0)
	s.open_pack_overlay()
	await create_timer(1.8).timeout
	await snap("shot_pack_open_390x844", 0.3)

	quit(0)

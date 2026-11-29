extends SceneTree
const OUT := "/tmp/gamejam_shots"

func _init() -> void:
	run.call_deferred()

func snap(n: String, w := 0.8) -> void:
	await create_timer(w).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, n])

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var devices = [
		{"name": "dev_720x1280", "size": Vector2i(720, 1280)},
		{"name": "dev_iphone_390x844", "size": Vector2i(390, 844)},
		{"name": "dev_android_412x915", "size": Vector2i(412, 915)},
	]

	for d in devices:
		root.size = d["size"]
		var s = load("res://scenes/main.tscn").instantiate()
		s.run_seed = 7
		s.skip_tutorial = true
		s.reels_enabled = false
		root.add_child(s)
		await process_frame
		await process_frame
		s.start_table()
		await create_timer(1.2).timeout
		await snap("%s_play" % d["name"], 0.6)
		# select 3 tiles
		s.on_select(0)
		s.on_select(1)
		s.on_select(2)
		await snap("%s_selected" % d["name"], 0.4)
		s.table.target = 1000000
		s.on_play()
		await snap("%s_played" % d["name"], 0.7)
		s.queue_free()
		await process_frame
		await process_frame

	quit(0)

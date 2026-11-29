extends SceneTree
## Times the scoring sequence at 1x and renders frames during it (needs a window):
##   godot --path . -s tests/seq_shots.gd
const OUT := "/tmp/gamejam_shots"

func _init() -> void:
	run.call_deferred()

func shot(name: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, name])

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1280, 720)
	var scene = load("res://scenes/v1_main.tscn").instantiate()
	scene.run_seed = 7
	scene.skip_tutorial = true
	root.add_child(scene)
	await process_frame
	scene.pick_karma(scene.karma_choices[0])
	scene.lvl.target = 600
	scene.lvl.hand = [0,1,2, 0,1,2, 3,4,5, 3,4,5, 8, 8]
	scene.on_score()
	var t0 := Time.get_ticks_msec()
	var marks := [0.8, 1.6, 2.6]
	var mi := 0
	while scene.seq_running:
		await process_frame
		var el: float = (Time.get_ticks_msec() - t0) / 1000.0
		if mi < marks.size() and el >= marks[mi]:
			await shot("seq_%d" % mi)
			mi += 1
	print("sequence length at 1x: %.2f s, steps: %d" % [(Time.get_ticks_msec() - t0) / 1000.0, scene.r_res["steps"].size()])
	await shot("seq_end")
	quit(0)

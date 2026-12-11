extends SceneTree
func _initialize():
	await process_frame
	root.get_window().mode = Window.MODE_WINDOWED
	root.get_window().size = Vector2i(1280, 720)
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	for i in 5:
		await process_frame
	var args = OS.get_cmdline_user_args()
	var mode = args[0] if args.size() else "recovery"
	if mode == "recovery":
		m.gold = 260
		m.open_recovery()
	elif mode == "settle":
		m.dango = 3
		m.finished = true
		m.open_settle()
	elif mode == "settle_bad":
		m.dango = 1
		m.finished = false
		m.fail_reason = "超时"
		m.open_settle()
	elif mode == "esc":
		m.valid_count = 9
		m.gold = 180
		m.toggle_esc()
	elif mode == "quiz":
		m.start_run()
		m.open_quiz(0)
	elif mode == "quiz_review":
		m.start_run()
		m.open_quiz(0)
		m.answer("A")
	elif mode == "sem_grad":
		m.valid_count = 27
		m.whole_count = 6
		m.open_semester("auto")
	elif mode == "sem_fail":
		m.valid_count = 12
		m.open_semester("auto")
	var waits = 200 if mode == "sem_grad" else 50
	for i in waits:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://docs/ui_" + mode + ".png")
	quit()

extends SceneTree
func _initialize() -> void:
	await process_frame
	root.get_window().mode = Window.MODE_WINDOWED
	root.get_window().size = Vector2i(1280, 720)
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	for i in 30:
		await process_frame
	m.start_run()
	m.point_done = [true, true, true]
	for i in 20:
		await process_frame
	m.bike_on = true
	for shot in [["right", 0.0], ["down", 74.0], ["up", 274.0]]:
		m.dist = shot[1]
		m.char_anim_t = 0.0
		for i in 3:
			await process_frame
		var p: Vector2 = m.track_pos(m.S0 + m.dist, m.lane_off(1.0))
		print(shot[0], " player ", p)
		root.get_viewport().get_texture().get_image().save_png("D:/Codex/项目/光star/主角骑车-" + shot[0] + ".png")
	quit()

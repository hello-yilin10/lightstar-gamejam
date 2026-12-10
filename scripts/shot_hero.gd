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
	for want in ["down", "up", "left", "right"]:
		var found := -1.0
		var d := 0.0
		while d < 400.0:
			var a: Vector2 = m.track_pos(m.S0 + d + 2.0, m.lane_off(1.0)) - m.track_pos(m.S0 + d - 2.0, m.lane_off(1.0))
			var dir := ""
			if absf(a.x) > absf(a.y):
				dir = "right" if a.x > 0 else "left"
			else:
				dir = "down" if a.y > 0 else "up"
			if dir == want:
				found = d
				break
			d += 2.0
		if found < 0.0:
			print("no segment for ", want)
			continue
		m.dist = found
		for i in 6:
			await process_frame
		print(want, " at dist ", found, " dir=", m.player_dir())
		root.get_viewport().get_texture().get_image().save_png("D:/Codex/项目/光star/主角方向-" + want + ".png")
	quit()


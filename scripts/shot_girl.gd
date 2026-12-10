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
		m.dist = found
		var w = m.debug_spawn("walker", fposmod(m.player_s() + 12.0, 400.0), m.lane)
		w.anim = 0.0
		for i in 6:
			await process_frame
		var wp: Vector2 = m.track_pos(m.S0 + float(w.s), m.lane_offs[int(w.lane)])
		print(want, " walker at ", wp)
		root.get_viewport().get_texture().get_image().save_png("D:/Codex/项目/光star/女孩方向-" + want + ".png")
	quit()

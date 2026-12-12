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
	m.dist = 74.0
	m.npcs = []
	var n = m.debug_spawn("cyclist", fposmod(m.player_s() + 14.0, 400.0), 1)
	for fr in [0.0, 1.0]:
		n.anim = fr
		n.speed = 0.0
		for i in 3:
			await process_frame
		var p: Vector2 = m.track_pos(m.S0 + float(n.s), m.lane_offs[int(n.lane)])
		print("frame ", fr, " at ", p)
		root.get_viewport().get_texture().get_image().save_png("D:/Codex/项目/光star/骑车正面帧%d.png" % int(fr))
	quit()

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
	var types := ["jogger", "couple", "sports", "shouter", "stinky"]
	for shot in [["right", 0.0], ["down", 74.0]]:
		m.dist = shot[1]
		m.npcs = []
		var off := 8.0
		for t in types:
			var n = m.debug_spawn(t, fposmod(m.player_s() + off, 400.0), 1)
			n.anim = 1.0
			off += 10.0
		for i in 6:
			await process_frame
		for n in m.npcs:
			var p: Vector2 = m.track_pos(m.S0 + float(n.s), m.lane_offs[int(n.lane)])
			print(shot[0], " ", n.type, " ", p)
		root.get_viewport().get_texture().get_image().save_png("D:/Codex/项目/光star/全员NPC-" + shot[0] + ".png")
	quit()

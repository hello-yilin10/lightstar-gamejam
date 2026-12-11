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
	# 把唯一的走路NPC放到主角前方同跑道，便于截图验证
	var w = m.debug_spawn("walker", fposmod(m.player_s() + 12.0, 400.0), m.lane)
	var cnt := 0
	for n in m.npcs:
		if n.type == "walker":
			cnt += 1
	print("walker count = ", cnt)
	for i in 40:
		await process_frame
	pass
	root.get_viewport().get_texture().get_image().save_png("D:/Codex/项目/光star/走路NPC验证.png")
	for i in 12:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("D:/Codex/项目/光star/走路NPC验证2.png")
	quit()

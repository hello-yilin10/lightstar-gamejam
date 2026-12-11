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
	for i in 70:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("res://docs/角色-跑.png")
	m.sprint = true
	for i in 25:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("res://docs/角色-冲刺.png")
	m.sprint = false
	m.mode = 0
	for i in 25:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("res://docs/角色-走.png")
	quit()

extends SceneTree
func _initialize() -> void:
	await process_frame
	root.get_window().mode = Window.MODE_WINDOWED
	root.get_window().size = Vector2i(1280, 720)
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	for i in 100:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("res://docs/标题页-验收.png")
	m.show_page("recovery")
	for i in 11:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("res://docs/转场-黑幕.png")
	for i in 40:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("res://docs/转场-恢复页.png")
	quit()

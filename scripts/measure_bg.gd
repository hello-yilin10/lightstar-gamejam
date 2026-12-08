extends SceneTree
func _initialize() -> void:
	var s = load("res://assets/art/bg/playground.tscn").instantiate()
	root.add_child(s)
	await process_frame
	var layer: TileMapLayer = s.get_child(0)
	var cx := 37
	var col := []
	for y in range(-4, 44):
		col.append(str(y) + ":" + str(layer.get_cell_source_id(Vector2i(cx, y))) + "/" + str(layer.get_cell_atlas_coords(Vector2i(cx, y))))
	print(" ".join(col))
	quit()
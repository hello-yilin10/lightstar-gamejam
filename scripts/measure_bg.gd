extends SceneTree
func _initialize() -> void:
	var s = load("res://assets/art/bg/playground.tscn").instantiate()
	root.add_child(s)
	await process_frame
	var layer: TileMapLayer = s.get_child(0)
	var cx := 37
	for y in range(0, 14):
		var v := Vector2i(cx, y)
		print("y=", y, " sid=", layer.get_cell_source_id(v), " atlas=", layer.get_cell_atlas_coords(v))
	print("--- layer2 sample ---")
	var l2: TileMapLayer = s.get_child(1)
	var ur2: Rect2i = l2.get_used_rect()
	print("l2 rect=", ur2)
	for y in range(ur2.position.y, ur2.position.y + mini(8, ur2.size.y)):
		print("y=", y, " sid=", l2.get_cell_source_id(Vector2i(cx, y)), " atlas=", l2.get_cell_atlas_coords(Vector2i(cx, y)))
	quit()
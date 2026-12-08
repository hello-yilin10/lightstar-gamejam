extends SceneTree
func _initialize() -> void:
	var s = load("res://assets/art/bg/playground.tscn").instantiate()
	root.add_child(s)
	await process_frame
	var layer: TileMapLayer = s.get_child(0)
	var ur: Rect2i = layer.get_used_rect()
	var bounds := {}
	var col := {}
	var cx: int = ur.position.x + ur.size.x / 2
	for y in range(ur.position.y, ur.position.y + ur.size.y):
		for x in range(ur.position.x, ur.position.x + ur.size.x):
			var sid: int = layer.get_cell_source_id(Vector2i(x, y))
			if sid < 0:
				continue
			if not bounds.has(sid):
				bounds[sid] = Rect2i(x, y, 1, 1)
			else:
				bounds[sid] = bounds[sid].expand(Vector2i(x, y))
			if x == cx:
				if not col.has(sid):
					col[sid] = []
				col[sid].append(y)
	for sid in bounds:
		var src = layer.tile_set.get_source(sid)
		var tex: String = src.texture.resource_path if src and src.texture else "?"
		print("sid=", sid, " tex=", tex.get_file(), " bounds_cells=", bounds[sid])
		if col.has(sid):
			print("   column ys=", col[sid])
	quit()
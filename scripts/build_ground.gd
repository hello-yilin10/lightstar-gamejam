extends SceneTree
func _initialize() -> void:
	await process_frame
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var g := TileSetAtlasSource.new()
	g.texture = load("res://assets/art/bg/Farm RPG FREE 16x16 - Tiny Asset Pack/Tileset/Tileset Grass Spring.png")
	for yy in 4:
		for xx in 12:
			g.create_tile(Vector2i(xx, yy))
	ts.add_source(g, 0)
	var w := TileSetAtlasSource.new()
	w.texture = load("res://assets/art/bg/brackeys_platformer_assets/sprites/world_tileset.png")
	for yy in range(3, 10):
		for xx in range(0, 10):
			w.create_tile(Vector2i(xx, yy))
	ts.add_source(w, 1)
	var layer := TileMapLayer.new()
	layer.tile_set = ts
	layer.scale = Vector2(3, 3)
	for xx in 40:
		layer.set_cell(Vector2i(xx, 0), 0, Vector2i(6, 0))
	var row1 := [2, 6, 10, 14, 18, 22, 26, 30, 34, 38]
	for i in row1.size():
		layer.set_cell(Vector2i(row1[i], 1), 1, Vector2i(1, 6) if i % 2 == 0 else Vector2i(1, 5))
	var row2 := [4, 9, 13, 20, 25, 33]
	for i in row2.size():
		layer.set_cell(Vector2i(row2[i], 2), 1, Vector2i(1, 5) if i % 2 == 0 else Vector2i(1, 6))
	var row6 := [24, 28, 32, 36]
	for i in row6.size():
		layer.set_cell(Vector2i(row6[i], 6), 1, Vector2i(1, 6) if i % 2 == 0 else Vector2i(1, 5))
	var row7 := [26, 30, 34]
	for i in row7.size():
		layer.set_cell(Vector2i(row7[i], 7), 1, Vector2i(1, 5))
	var ps := PackedScene.new()
	ps.pack(layer)
	ResourceSaver.save(ps, "res://assets/art/bg/title_ground.tscn")
	print("saved")
	quit()

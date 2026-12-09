extends Node2D
# 标题页背景：天空+云+太阳+草地+跑道+点缀，全部像素拼搭；标题三段艺术字直接绘字。
const S := 3                      # 整数倍缩放
const T := 16                     # 素材 tile 边长
const PINK := Color(0.93, 0.45, 0.47)   # 跑道粉（与 (2,11) 砖同色系）
const GOLD := Color(1.0, 0.82, 0.29)
const INK := Color(0.13, 0.14, 0.20)
var world_tex: Texture2D
var grass_tex: Texture2D
var t := 0.0
var enter_t := 99.0               # 入场计时
var clouds := []
var grass_col := Color(0.475, 0.749, 0.337)
var ground: TileMapLayer
var front: Node2D
var front_base := Vector2.ZERO

func _ready() -> void:
	world_tex = load("res://assets/art/bg/brackeys_platformer_assets/sprites/world_tileset.png")
	grass_tex = load("res://assets/art/bg/Farm RPG FREE 16x16 - Tiny Asset Pack/Tileset/Tileset Grass Spring.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	grass_col = grass_tex.get_image().get_pixel(6 * 16 + 8, 2 * 16 + 8)
	ground = load("res://assets/art/bg/title_ground.tscn").instantiate()
	ground.visible = false
	add_child(ground)
	front = load("res://assets/art/title_front.tscn").instantiate()
	add_child(front)
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for l in front.find_children("*", "TileMapLayer", true, false):
		if not l.visible:
			continue
		var r: Rect2i = l.get_used_rect()
		var o: Vector2 = l.global_position + Vector2(r.position * 16)
		mn = mn.min(o)
		mx = mx.max(o + Vector2(r.size * 16))
	front_base = Vector2(get_viewport_rect().size.x / 2 - (mn.x + mx.x) / 2, 8 - mn.y)
	front.position = front_base
	clouds = [
		{"x": 120.0, "y": 70.0, "s": 1.0, "v": 9.0},
		{"x": 520.0, "y": 40.0, "s": 0.8, "v": 6.0},
		{"x": 880.0, "y": 110.0, "s": 1.2, "v": 12.0},
		{"x": 300.0, "y": 170.0, "s": 0.7, "v": 7.0},
	]

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	t += dt
	enter_t += dt
	if front:
		var e := clampf(enter_t / 0.4, 0.0, 1.0)
		var ease := 1.0 - pow(1.0 - e, 3.0)
		front.position = front_base + Vector2(0, -(1.0 - ease) * 70)
	queue_redraw()

func tile(tex: Texture2D, c: int, r: int, x: float, y: float, w: int = 1, h: int = 1) -> void:
	draw_texture_rect_region(tex, Rect2(x, y, T * w * S, T * h * S), Rect2(c * T, r * T, T * w, T * h))

func _draw() -> void:
	var vp := get_viewport_rect().size
	var W := vp.x
	var H := vp.y
	var horizon := roundf(H * 0.55)
	# 天空：像素色带渐变
	var sky := [Color(0.24, 0.55, 0.83), Color(0.30, 0.61, 0.86), Color(0.38, 0.68, 0.89), Color(0.47, 0.75, 0.92), Color(0.58, 0.82, 0.94), Color(0.70, 0.88, 0.96)]
	var bh := horizon / sky.size()
	for i in sky.size():
		draw_rect(Rect2(0, i * bh, W, bh + 1), sky[i])
	# 太阳（像素圆）
	var sx := W - 190.0
	var sy := 64.0
	var u := 6.0
	var rows := [4, 6, 8, 8, 8, 6, 4]
	for i in rows.size():
		var w: int = rows[i]
		draw_rect(Rect2(sx + (8 - w) * u / 2, sy + i * u, w * u, u), GOLD)
	draw_rect(Rect2(sx + 2 * u, sy + 2 * u, 4 * u, 3 * u), Color(1.0, 0.92, 0.62))
	# 云（像素块拼，缓慢横移）
	for c in clouds:
		var cw: float = 96 * c["s"]
		var cx: float = fmod(c["x"] + t * c["v"], W + cw * 2) - cw
		var cy: float = c["y"]
		var q: float = 8 * c["s"]
		draw_rect(Rect2(cx, cy + q, cw, q * 2), Color.WHITE)
		draw_rect(Rect2(cx + q, cy, cw - q * 3, q), Color.WHITE)
		draw_rect(Rect2(cx + q * 2, cy - q, q * 3, q), Color.WHITE)
		draw_rect(Rect2(cx, cy + q * 2, cw, q), Color(0.82, 0.91, 0.98))
	# 草地：纯色铺底；草边/草丛/点缀全部读可编辑的 title_ground.tscn（Godot 编辑器里画）
	var gy := horizon
	draw_rect(Rect2(0, gy, W, T * S), sky[sky.size() - 1])
	draw_rect(Rect2(0, gy + T * S, W, H - gy - T * S), grass_col)
	if ground:
		for cell in ground.get_used_cells():
			var sid := ground.get_cell_source_id(cell)
			var src: TileSetAtlasSource = ground.tile_set.get_source(sid)
			var ac := ground.get_cell_atlas_coords(cell)
			draw_texture_rect_region(src.texture, Rect2(cell.x * T * S, gy + cell.y * T * S, T * S, T * S), Rect2(ac.x * T, ac.y * T, T, T))
	# 跑道：粉面三画道 + 白漆分道线
	var tt := roundf(H * 0.70)
	var lane := T * S
	var tx0 := 0.0
	while tx0 < W:
		for li in 3:
			tile(world_tex, 2, 11, tx0, tt + li * lane)
		tx0 += T * S
	for i in 4:
		draw_rect(Rect2(0, tt + i * lane - 3, W, 6), Color.WHITE)
	# 道边点缀（地平线与道旁）
	tile(world_tex, 0, 3, 60, horizon - 48 * 2 + 12, 1, 3)      # 高树
	tile(world_tex, 1, 3, 150, horizon - 24, 1, 2)             # 圆树冠
	tile(world_tex, 1, 5, 100, horizon + 10)                   # 灌木
	tile(world_tex, 1, 6, 60, horizon + 6)                     # 花丛
	tile(world_tex, 2, 5, W - 160, horizon - 64 + 8, 2, 3)     # 棕榈
	tile(world_tex, 3, 8, W - 160 + 48, horizon - 64 + 8 + 48)
	tile(world_tex, 7, 8, W - 100, horizon - 12)               # 单 tile 树
	tile(world_tex, 6, 8, W - 40, horizon - 6)
	tile(world_tex, 9, 3, 120, tt + T * S * 3 + 8)             # 栅栏（道下）
	tile(world_tex, 9, 3, 168, tt + T * S * 3 + 8)
	tile(world_tex, 8, 3, 1150, tt + T * S * 3 + 8)            # 路牌
	# 小卖部一角：门+招牌+货箱+饮料
	var bx := W - 420.0
	var by := tt - 66.0
	tile(world_tex, 7, 3, bx, by)                              # 门
	tile(world_tex, 8, 4, bx + 54, by + 6)                     # 粉招牌
	tile(world_tex, 2, 8, bx + 108, by + 24)                   # 货箱
	tile(world_tex, 2, 8, bx + 108, by - 24)
	tile(world_tex, 0, 7, bx + 60, by + 30)                    # 饮料瓶
	tile(world_tex, 1, 7, bx + 78, by + 30)
	tile(world_tex, 1, 8, bx + 96, by + 30)

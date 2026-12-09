extends Node2D
# 标题页背景：天空+云+太阳+草地+跑道+点缀，全部像素拼搭；标题三段艺术字直接绘字。
const S := 3                      # 整数倍缩放
const T := 16                     # 素材 tile 边长
const PINK := Color(0.93, 0.45, 0.47)   # 跑道粉（与 (2,11) 砖同色系）
const GOLD := Color(1.0, 0.82, 0.29)
const INK := Color(0.13, 0.14, 0.20)
var world_tex: Texture2D
var grass_tex: Texture2D
var pix: FontFile
var t := 0.0
var enter_t := 99.0               # 入场计时
var clouds := []
var grass_col := Color(0.475, 0.749, 0.337)
var tufts := []

func _ready() -> void:
	world_tex = load("res://assets/art/bg/brackeys_platformer_assets/sprites/world_tileset.png")
	grass_tex = load("res://assets/art/bg/Farm RPG FREE 16x16 - Tiny Asset Pack/Tileset/Tileset Grass Spring.png")
	pix = load("res://assets/art/fonts/fusion-pixel-12px-proportional-zh_hans.ttf")
	pix.hinting = TextServer.HINTING_NONE
	pix.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	pix.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	pix.allow_system_fallback = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	grass_col = grass_tex.get_image().get_pixel(6 * 16 + 8, 2 * 16 + 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261209
	for i in 14:
		tufts.append(Vector2(rng.randf(), rng.randf()))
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
	queue_redraw()

func tile(tex: Texture2D, c: int, r: int, x: float, y: float, w: int = 1, h: int = 1) -> void:
	draw_texture_rect_region(tex, Rect2(x, y, T * w * S, T * h * S), Rect2(c * T, r * T, T * w, T * h))

func _draw() -> void:
	var vp := get_viewport_rect().size
	var W := vp.x
	var H := vp.y
	var horizon := roundf(H * 0.46)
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
	# 草地：地平线草边砖 + 纯色铺底 + 稀疏草丛砖
	var gy := horizon
	draw_rect(Rect2(0, gy, W, T * S), sky[sky.size() - 1])
	var x := 0.0
	while x < W:
		tile(grass_tex, 6, 0, x, gy)
		x += T * S
	draw_rect(Rect2(0, gy + T * S, W, H - gy - T * S), grass_col)
	var tt0 := roundf(H * 0.65)
	for tf in tufts:
		var ty0: float = tf.y
		var band_top := gy + T * S
		var band_bot := tt0 - T * S
		var yy := band_top + ty0 * (band_bot - band_top)
		if tf.x > 0.5:
			yy = tt0 + T * S * 3 + 8 + ty0 * (H - tt0 - T * S * 3 - 100)
		if int(tf.x * 14) % 2 == 0:
			tile(world_tex, 1, 6, tf.x * (W - 48), yy)
		else:
			tile(world_tex, 1, 5, tf.x * (W - 48), yy)
	# 跑道：粉面三画道 + 白漆分道线
	var tt := roundf(H * 0.65)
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
	tile(world_tex, 2, 5, 230, horizon - 64 + 8, 2, 3)         # 棕榈
	tile(world_tex, 3, 8, 230 + 48, horizon - 64 + 8 + 48)
	tile(world_tex, 1, 6, 420, horizon + 6)                    # 花丛
	tile(world_tex, 9, 3, 500, horizon - 6)                    # 栅栏
	tile(world_tex, 9, 3, 548, horizon - 6)
	tile(world_tex, 8, 3, 640, horizon - 12)                   # 路牌
	tile(world_tex, 7, 8, W - 260, horizon - 12)               # 单 tile 树
	tile(world_tex, 6, 8, W - 150, horizon - 6)
	tile(world_tex, 1, 5, W - 90, horizon + 10)                # 灌木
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
	# 标题三段艺术字
	var e := clampf(enter_t / 0.4, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - e, 3.0)
	var ty := H * 0.20 - (1.0 - ease) * 70.0
	var f1 := 48
	var f2 := 72
	var f3 := 60
	var s1 := "你想"
	var s2 := "串"
	var s3 := "出怎样的"
	var s4 := "校园跑"
	var w1 := pix.get_string_size(s1, HORIZONTAL_ALIGNMENT_LEFT, -1, f1).x
	var w2 := pix.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, f2).x
	var w3 := pix.get_string_size(s3, HORIZONTAL_ALIGNMENT_LEFT, -1, f1).x
	var w4 := pix.get_string_size(s4, HORIZONTAL_ALIGNMENT_LEFT, -1, f3).x
	var gap := 14.0
	var total := w1 + w2 + w3 + w4 + gap * 3
	var px := (W - total) / 2.0
	var base := ty + f1
	draw_string_outline(pix, Vector2(px, base), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, f1, 6, INK)
	draw_string(pix, Vector2(px, base), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, f1, Color.WHITE)
	px += w1 + gap
	# 「串」：放大金色 + 循环浮动摆动
	var bob := sin(t * 2.2) * 4.0
	var rot := sin(t * 1.7) * 0.06
	draw_set_transform_matrix(Transform2D(rot, Vector2.ONE, 0.0, Vector2(px + w2 / 2, base - f2 * 0.35 + bob)))
	draw_string_outline(pix, Vector2(-w2 / 2, f2 * 0.35), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, f2, 8, INK)
	draw_string(pix, Vector2(-w2 / 2, f2 * 0.35), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, f2, GOLD)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	px += w2 + gap
	draw_string_outline(pix, Vector2(px, base), s3, HORIZONTAL_ALIGNMENT_LEFT, -1, f1, 6, INK)
	draw_string(pix, Vector2(px, base), s3, HORIZONTAL_ALIGNMENT_LEFT, -1, f1, Color.WHITE)
	px += w3 + gap
	# 「校园跑」：跑道粉 + 白描边 + 前斜 + 速度线
	draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE, -0.2, Vector2(px, base)))
	draw_string_outline(pix, Vector2.ZERO, s4, HORIZONTAL_ALIGNMENT_LEFT, -1, f3, 8, Color.WHITE)
	draw_string(pix, Vector2.ZERO, s4, HORIZONTAL_ALIGNMENT_LEFT, -1, f3, PINK)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 3:
		var off := fmod(t * 90.0 + i * 22.0, 66.0)
		var ly := base - 14.0 - i * 16.0
		draw_rect(Rect2(px - 18 - off, ly, 26, 5), Color(1, 1, 1, 0.85 - off / 90.0))

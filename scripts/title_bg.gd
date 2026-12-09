extends Node2D
# 标题页封面：整幅背景图 + front 砖拼大字（title_front.tscn）+ 入场动画。
var cover_tex: Texture2D
var front: Node2D
var front_base := Vector2.ZERO
var enter_t := 99.0
var front_h := 0.0
var front_top := 0.0
var pix: FontFile

func _ready() -> void:
	cover_tex = load("res://assets/art/bg/title_cover.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	front = load("res://assets/art/title_front.tscn").instantiate()
	add_child(front)
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for l in front.find_children("*", "TileMapLayer", true, false):
		l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if not shown(l):
			continue
		var r: Rect2i = l.get_used_rect()
		var o: Vector2 = l.global_position + Vector2(r.position * 16)
		mn = mn.min(o)
		mx = mx.max(o + Vector2(r.size * 16))
	front_h = mx.y - mn.y
	var vp0 := get_viewport_rect().size
	front_top = (vp0.y - (front_h + 50)) / 2
	front_base = Vector2(vp0.x / 2 - (mn.x + mx.x) / 2, front_top - mn.y)
	front.position = front_base
	pix = load("res://assets/art/fonts/fusion-pixel-12px-proportional-zh_hans.ttf")
	pix.hinting = TextServer.HINTING_NONE
	pix.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	pix.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	pix.allow_system_fallback = false

func shown(l: Node) -> bool:
	var n: Node = l
	while n and n != front:
		if n is CanvasItem and not n.visible:
			return false
		n = n.get_parent()
	return true

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	enter_t += dt
	if front:
		var e := clampf(enter_t / 0.4, 0.0, 1.0)
		var ease := 1.0 - pow(1.0 - e, 3.0)
		front.position = front_base + Vector2(0, -(1.0 - ease) * 70)
		if e < 1.0:
			queue_redraw()

func _draw() -> void:
	var vp := get_viewport_rect().size
	if cover_tex:
		var s := maxf(vp.x / cover_tex.get_width(), vp.y / cover_tex.get_height())
		var dw := cover_tex.get_width() * s
		var dh := cover_tex.get_height() * s
		draw_texture_rect(cover_tex, Rect2((vp.x - dw) / 2, (vp.y - dh) / 2, dw, dh), false)
	# 徽标下方补全游戏名（像素字）
	if pix:
		var e := clampf(enter_t / 0.4, 0.0, 1.0)
		var ease := 1.0 - pow(1.0 - e, 3.0)
		var name := "你想串出怎样的校园跑"
		var fs := 36
		var nw := pix.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var np := Vector2((vp.x - nw) / 2, front_top + front_h + 44 - (1.0 - ease) * 70)
		draw_string_outline(pix, np, name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.13, 0.14, 0.20))
		draw_string(pix, np, name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

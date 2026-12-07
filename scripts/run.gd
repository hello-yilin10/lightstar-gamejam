extends Node2D
# 灰盒 P0：标准400m田径场（直道+半圆端）/三车道/走跑冲刺/精力/大表/慢速警告。数值 TUNING 占位。

const LAP_M := 400.0
const TOTAL_M := 1000.0        # 2.5 圈
const LIMIT_S := 120.0
const WARN_FAIL_S := 24.0      # 现实24秒=游戏2分钟
# 跑道几何（米）：直道长 L，半圆半径 R，2L+2πR=400
const R_M := 36.5
const L_M := (400.0 - TAU * 36.5) / 2.0
const LANE_W := 3.0            # 每道宽（夸张化便于看）
const BAND := 4.5              # 跑道面半宽（3道）
const PX := 5.2                # 像素/米
const CENTER := Vector2(480, 320)
const S0 := L_M / 2.0          # 起终点在顶直道中点
# TUNING 占位
const SPD := [5.0, 12.0, 16.0]  # 走/跑/冲刺 m/s
const STAM := [2.0, -0.6, -3.5] # 走回/跑耗/冲刺耗 每秒

var lane := 1
var lane_f := 1.0
var mode := 1                  # 0走 1跑
var sprint := false
var stamina := 100.0
var dist := 0.0
var elapsed := 0.0
var warning := false
var warn_t := 0.0
var finished := false
var failed := false
var fail_reason := ""

@onready var hud_time: Label = $HUD/Time
@onready var hud_dist: Label = $HUD/Dist
@onready var hud_stam: Label = $HUD/Stam
@onready var hud_state: Label = $HUD/State
@onready var hud_warn: Label = $HUD/Warn

func perimeter() -> float:
	return LAP_M

func reset() -> void:
	lane = 1; lane_f = 1.0; mode = 1; sprint = false
	stamina = 100.0; dist = 0.0; elapsed = 0.0
	warning = false; warn_t = 0.0; finished = false; failed = false; fail_reason = ""
	queue_redraw()

func change_lane(d: int) -> void:
	lane = clampi(lane + d, 0, 2)

func toggle_walk() -> void:
	mode = 0 if mode == 1 else 1

func toggle_sprint() -> void:
	sprint = not sprint

func speed_now() -> float:
	if sprint and stamina > 0.0:
		return SPD[2]
	return SPD[mode]

func simulate(delta: float) -> void:
	if finished or failed:
		return
	elapsed += delta
	var sp := speed_now()
	var idx := 2 if (sprint and stamina > 0.0) else mode
	stamina = clampf(stamina + STAM[idx] * delta, 0.0, 100.0)
	if stamina <= 0.0:
		failed = true; fail_reason = "瘫倒"; return
	dist += sp * delta
	lane_f = lerpf(lane_f, float(lane), minf(1.0, delta * 10.0))
	var remain := TOTAL_M - dist
	var proj := remain / sp
	warning = proj > (LIMIT_S - elapsed)
	if warning:
		warn_t += delta
		if warn_t > WARN_FAIL_S:
			failed = true; fail_reason = "慢速警告超时"; return
	else:
		warn_t = 0.0
	if dist >= TOTAL_M:
		finished = true

func _process(delta: float) -> void:
	simulate(delta)
	_refresh_hud()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT: change_lane(-1)
			KEY_RIGHT: change_lane(1)
			KEY_DOWN: toggle_walk()
			KEY_SHIFT: toggle_sprint()
			KEY_R: reset()

func _refresh_hud() -> void:
	hud_time.text = "大表剩余 %.0f s" % maxf(0.0, LIMIT_S - elapsed)
	hud_dist.text = "进度 %.0f / 1000 m（%.2f 圈）" % [dist, dist / LAP_M]
	hud_stam.text = "精力 %.0f" % stamina
	hud_state.text = "状态：" + ("冲刺" if sprint and stamina > 0 else ("走" if mode == 0 else "跑")) + "　道：" + ["内", "中", "外"][lane]
	hud_warn.visible = warning
	hud_warn.modulate = Color(1, 0.3, 0.3) if int(elapsed * 4) % 2 == 0 else Color(1, 0.6, 0.6)
	if finished:
		hud_state.text = "完赛！（答题判定待 T04）"
	elif failed:
		hud_state.text = "本次无效：" + fail_reason

# 跑道中心线按弧长 s（米）取点；off 为向外偏移（米）
func track_pos(s_m: float, off_m: float) -> Vector2:
	var s := fposmod(s_m, LAP_M)
	var r := R_M + off_m
	var p: Vector2
	if s < L_M:
		p = Vector2(-L_M / 2.0 + s, -r)
	elif s < L_M + PI * R_M:
		var a := -PI / 2.0 + (s - L_M) / R_M
		p = Vector2(L_M / 2.0 + r * cos(a), r * sin(a))
	elif s < 2.0 * L_M + PI * R_M:
		var t := s - (L_M + PI * R_M)
		p = Vector2(L_M / 2.0 - t, r)
	else:
		var a2 := PI / 2.0 + (s - (2.0 * L_M + PI * R_M)) / R_M
		p = Vector2(-L_M / 2.0 + r * cos(a2), r * sin(a2))
	return CENTER + p * PX

func ring(off_m: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var i := 0
	while i < 200:
		pts.append(track_pos(LAP_M * i / 200.0, off_m))
		i += 1
	pts.append(pts[0])
	return pts

func mrect(x0: float, y0: float, x1: float, y1: float) -> Rect2:
	return Rect2(CENTER + Vector2(x0, y0) * PX, Vector2(x1 - x0, y1 - y0) * PX)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(960, 640)), Color(0.10, 0.22, 0.12))
	# 红色塑胶跑道面
	draw_colored_polygon(ring(BAND), Color(0.72, 0.25, 0.22))
	# 内场绿色草坪
	draw_colored_polygon(ring(-BAND), Color(0.20, 0.45, 0.22))
	# 白色边线 + 2 条分道线（3 道）
	draw_polyline(ring(BAND), Color(1, 1, 1, 0.9), 2.0)
	draw_polyline(ring(-BAND), Color(1, 1, 1, 0.9), 2.0)
	draw_polyline(ring(-1.5), Color(1, 1, 1, 0.85), 2.0)
	draw_polyline(ring(1.5), Color(1, 1, 1, 0.85), 2.0)
	# 足球场白色场地线
	var fw := Color(1, 1, 1, 0.9)
	draw_rect(mrect(-52.5, -30, 52.5, 30), fw, false, 2.0)
	draw_line(CENTER + Vector2(0, -30) * PX, CENTER + Vector2(0, 30) * PX, fw, 2.0)
	draw_circle(CENTER, 9.15 * PX, fw, false, 2.0)
	draw_circle(CENTER, 1.0 * PX, fw)
	draw_rect(mrect(-52.5, -20.16, -36.0, 20.16), fw, false, 2.0)
	draw_rect(mrect(36.0, -20.16, 52.5, 20.16), fw, false, 2.0)
	draw_rect(mrect(-52.5, -9.16, -47.0, 9.16), fw, false, 2.0)
	draw_rect(mrect(47.0, -9.16, 52.5, 9.16), fw, false, 2.0)
	# 起终点线
	draw_line(track_pos(S0, -BAND), track_pos(S0, BAND), Color.WHITE, 4.0)
	# 角色灰盒
	var off := (lane_f - 1.0) * LANE_W
	var c := track_pos(S0 + dist, off)
	draw_circle(c, 12.0, Color(0.95, 0.85, 0.3))
	draw_circle(c, 12.0, Color(0.2, 0.2, 0.2), false, 2.0)
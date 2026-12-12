extends Node2D
# P0+T04+T05+T06：田径场/答题/金币/效果题/双层串/恢复页/小卖部/道具/页面流转。数值 TUNING 占位。

const LAP_M := 400.0
const LIMIT_S := 120.0
const WARN_FAIL_S := 24.0
const SEMESTER_S := 5400.0     # 现实90分钟
var R_M := 36.5
var L_M := (400.0 - TAU * 36.5) / 2.0
var LANE_W := 3.0
const BAND := 4.5
var PX := 6.8
var has_bg := false
var lane_offs := [-3.0, 0.0, 3.0]
var lane_offs_px_cache := []
var bg: Node2D
var fx: Node2D
const CENTER := Vector2(640, 360)
var S0 := L_M / 2.0
const SPD := [5.0, 12.0, 16.0]
const CHAR_FPS := [5.0, 9.0, 13.0]   # 走/跑/冲刺 帧率
const STAM := [2.0, -0.6, -3.5]
const GAME_MIN_S := 131.0
const GAME_MAX_S := 600.0
const TIME_SCALE := 5.0
const QUIZ_S := 20.0
const WRONG_STAM := 8.0
const WRONG_TIME := 5.0
const POINTS := [100.0, 200.0, 300.0]
const BIKE_SPD := 20.0
const OBJECT_SPD := 14.0
const PRICES := {"object": 520, "bike": 200, "shoes": 150, "drink": 30, "soap": 20, "can": 40, "tape": 60}
const ITEM_NAMES := {"object": "对象", "bike": "自行车", "shoes": "跑鞋", "drink": "能量饮料", "soap": "肥皂", "can": "猫罐头", "tape": "肌贴"}
const ITEM_DESC := {
	"object": "对象：O 键部署后替你跑一圈400m（速度14、不耗精力）；该圈打卡仍要你自己答；你臭臭时拒绝部署。",
	"bike": "自行车：B 键骑/下，速度20、不耗精力；每局首次上车30%概率保安在→当场没收本局禁用；骑行时撞伤规则照旧。",
	"shoes": "跑鞋：永久速度+10%，可叠但每层递减；下一局起生效。",
	"drink": "能量饮料：跑中按 1 喝，精力+40；配料表第一位是糖。",
	"soap": "肥皂：跑中按 2 用，清除臭臭状态，对象恢复接单。",
	"can": "猫罐头：下次恢复猫必来蹲你；撸猫+60精力/10s，比吃饭快比吃饭补。",
	"tape": "肌贴：被动，开局自动挂盾，挡一次撞伤/追尾后报废。"
}
# TUNING 恢复动作：真实秒成本 / 精力回复
const RECOVERY := {"eat": [15.0, 40.0], "sleep": [40.0, 80.0], "cat": [10.0, 60.0], "shower_skip": [0.0, 0.0]}
const SHOWER_S := 120.0   # 默认洗澡：游戏10分钟=现实120秒，从学期大表扣
const HUNGER_MULT := 1.5  # TUNING 没吃饭：下局掉耐力×1.5

var page := "title"
var esc_open := false
var confirm_early := false
# 跨局 meta
var semester_elapsed := 0.0
var valid_count := 0
var run_index := 0
var gold := 0
var stamina := 100.0
var stamina_cap := 100.0
var inventory := {"object": 0, "bike": 0, "shoes": 0, "drink": 0, "soap": 0, "can": 0, "tape": 0}
var speed_stacks := 0
var cap_stacks := 0
var stinky_reduce_stacks := 0
var neg_limp := false
var neg_doubt := false
var stinky_next := false
var hungry_next := false
var hungry := false
var whole_count := 0
var cat_count := 0
var shower_streak := 0
var can_bought := 0
var security_total := 0
var achievements := []
# 单局
var lane := 1
var lane_f := 1.0
var mode := 1
var char_tex: Texture2D
var cyc_tex: Texture2D
var heart_tex: Texture2D
var flag_tex: Texture2D
var cutscene_tex: Texture2D
var cutscene_tex_couple: Texture2D
var cutscene_tex_player: Texture2D

var cutscene_t := 0.0
var walker_tex: Texture2D
var walker_sheets := {}
var walker_meta := {}
var npc_sheets := {}
var cyc_sheets := {}
var cyc_meta := {}
var bike_sheets := {}
var bike_meta := {}
var npc_meta := {}
var char_sheets := {}
var char_anim_t := 0.0
var sprint := false
var dist := 0.0
var elapsed := 0.0
var warning := false
var warn_t := 0.0
var finished := false
var failed := false
var fail_reason := ""
var run_target_m := 1000.0
var speed_mult := 1.0
var drain_mult := 1.0
var meta_next_speed := 1.0
var meta_next_drain := 1.0
var bike_immunity := false
var bike_on := false
var bike_rolled := false
var bike_confiscated := false
var object_left := 0.0
var object_used := false
var shield := false
var stinky := false
var pending_mile_gold := 0.0
var mile_acc := 0.0
var run_gold_start := 0
var checkpoints_enabled := true
var point_done := [false, false, false]
var dango := 0
var msg := ""
var msg_t := 0.0
var sem_t := 0.0
var prev_warning := false
var cat_here := false
var recovery_used := {}
var debug_bike_present := false
# 事件层 T08/T11
var npcs := []
var npcs_enabled := true
var event_window := 0.0
var event_cyclist: Dictionary = {}
var stagger_t := 0.0
var security_summons := 0
var zone_hit := false
var warn_said := false
var sports_zone_s := 200.0
const ZONE_LEN := 60.0
const COLLIDE_STAM := 25.0   # TUNING 体育生撞伤（重）
const REAR_STAM := 10.0      # TUNING 追尾
const AURA_MULT := 1.8       # TUNING 臭光环耗精倍数
# 题库/答题
var bank: Array = []
var used_ids := []
var quiz_open := false
var quiz_point := -1
var quiz_phase := "question"
var q_time := 0.0
var current_q: Dictionary = {}
var review_ok := false

@onready var hud_time: Label = $HUD/Time
@onready var hud_dist: Label = $HUD/Dist
@onready var hud_stam: Label = $HUD/Stam
@onready var hud_state: Label = $HUD/State
@onready var hud_warn: Label = $HUD/Warn
@onready var hud_gold: Label = $HUD/Gold
@onready var hud_keys: Label = $HUD/Keys
@onready var quiz_layer: CanvasLayer = $Quiz
@onready var q_stem: Label = $Quiz/Panel/Stem
@onready var q_opts: Array = [$Quiz/Panel/OptA, $Quiz/Panel/OptB, $Quiz/Panel/OptC]
@onready var q_time_label: Label = $Quiz/Panel/QTime
@onready var q_review: Label = $Quiz/Panel/Review
@onready var q_continue: Button = $Quiz/Panel/Continue
var hud_semester: Label
var pages := {}
var ui := {}
var ui_theme: Theme
const INK_C := Color(0.13, 0.14, 0.20)
const GOLD_C := Color(1.0, 0.82, 0.29)
var pix_cache: FontFile
var fade_layer: CanvasLayer
var fade_rect: ColorRect
var fade_tween: Tween
var page_first := true

func _ready() -> void:
	bank = load_bank()
	char_tex = load("res://assets/art/char/runner_front.png")
	cyc_tex = load("res://assets/art/char/cyclist_left.png")
	cyc_sheets = {"down": load("res://assets/art/char/cyclist_front.png"), "up": load("res://assets/art/char/cyclist_back.png"), "left": cyc_tex, "right": load("res://assets/art/char/cyclist_right.png")}
	heart_tex = load("res://assets/art/fx/heart.png")
	flag_tex = load("res://assets/art/fx/checkpoint_flag.png")
	cutscene_tex = load("res://assets/art/fx/cutscene_bike_caught.jpg")
	cutscene_tex_couple = load("res://assets/art/fx/cutscene_couple_intervene.jpg")
	cutscene_tex_player = load("res://assets/art/fx/cutscene_player_caught.jpg")
	# 各方向缩放/中心/脚底（自行车轮底对齐跑道）
	cyc_meta = {"down": {"k": 2.0092, "cx": 8.0, "by": 37.0}, "up": {"k": 2.065, "cx": 8.0, "by": 36.0}, "left": {"k": 2.1865, "cx": 14.5, "by": 34.0}, "right": {"k": 2.1865, "cx": 14.5, "by": 34.0}}
	# 左右共用高分侧视图（原生朝左，右行翻转），避免低分辨率左图发糊/宽度跳变
	var bike_side := load("res://assets/art/char/player_bike_side.png")
	bike_sheets = {"down": load("res://assets/art/char/player_bike_front.png"), "up": load("res://assets/art/char/player_bike_back.png"), "left": bike_side, "right": bike_side}
	# 高分辨率车图按净高88px缩放（车轮底对齐跑道），不复用NPC的32px比例
	for bdir in bike_sheets:
		var bt: Texture2D = bike_sheets[bdir]
		if bt:
			bike_meta[bdir] = {"k": 74.0 / bt.get_height(), "cx": bt.get_width() / 4.0, "by": bt.get_height()}  # 与骑车NPC同高74px
	walker_tex = load("res://assets/art/char/walker_front.png")
	walker_sheets["down"] = walker_tex
	walker_sheets["up"] = load("res://assets/art/char/walker_back.png")
	walker_sheets["left"] = load("res://assets/art/char/walker_left.png")
	walker_sheets["right"] = load("res://assets/art/char/walker_right.png")
	# 各方向帧内人物水平中心（脚底统一在 y=31）
	walker_meta = {"down": 17.0, "up": 15.0, "left": 15.5, "right": 17.0}
	for t in [["sports", "athlete"], ["jogger", "jogger"], ["couple_a", "couple_a"], ["couple_b", "couple_b"], ["stinky", "stinky"], ["shouter", "shouter"]]:
		load_npc_set(t[0], t[1])
	char_sheets["down"] = char_tex
	char_sheets["up"] = load("res://assets/art/char/runner_back.png")
	char_sheets["left"] = load("res://assets/art/char/runner_left.png")
	char_sheets["right"] = load("res://assets/art/char/runner_right.png")
	for i in 3:
		var idx := i
		q_opts[i].pressed.connect(func(): answer(["A", "B", "C"][idx]))
	q_continue.pressed.connect(continue_quiz)
	style_quiz()
	build_ui()
	fade_layer = CanvasLayer.new()
	fade_layer.layer = 90
	add_child(fade_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.modulate.a = 0.0
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade_rect)
	setup_bg()
	show_page("title")
	var ua := OS.get_cmdline_user_args()
	if ua.has("autostinky"):
		stinky = true
	if ua.has("autotier10"):
		run_index = 9
	if ua.has("autotier19"):
		run_index = 18
	if ua.has("autoanswer"):
		var twa := create_tween()
		twa.tween_interval(9.0)
		twa.tween_callback(func():
			if quiz_open and quiz_phase == "question":
				answer(current_q.correct if current_q.type == "normal" else "A"))
	if ua.has("autoquizoff"):
		checkpoints_enabled = false
	if ua.has("autostart"):
		start_run()
	if ua.has("autokiss"):
		for n in npcs:
			if n.type == "couple":
				n.kiss = true
	if ua.has("autobike"):
		var twb := create_tween()
		twb.tween_interval(1.0)
		twb.tween_callback(func():
			inventory.bike = 1
			bike_rolled = true
			bike_on = true)
	if ua.has("autograd"):
		valid_count = 27
		whole_count = 5
		cat_count = 3
		security_total = 10
		gold = 1314
		achievements = ["燃冬主人公", "保安之友", "整串大师", "猫奴", "保安老熟人"]
	if ua.has("autoobject"):
		var two := create_tween()
		two.tween_interval(4.0)
		two.tween_callback(func():
			inventory.object = 1
			deploy_object())
	if ua.has("autocaught"):
		var twp := create_tween()
		twp.tween_interval(4.0)
		twp.tween_callback(func():
			inventory.bike = 1
			debug_bike_present = true
			toggle_bike())
	if ua.has("autointervene"):
		var twi := create_tween()
		twi.tween_interval(4.0)
		twi.tween_callback(func():
			var n := debug_spawn("couple", fposmod(player_s() + 5.0, LAP_M), 1)
			n.kiss = true
			lane = 0
			do_e())
	if ua.has("autocatch"):
		var twc := create_tween()
		twc.tween_interval(4.0)
		twc.tween_callback(func():
			var n := debug_spawn("cyclist", fposmod(player_s() + 5.0, LAP_M), lane)
			event_window = 3.0
			event_cyclist = n
			do_e())
	if ua.has("autofinish"):
		var twf := create_tween()
		twf.tween_interval(2.0)
		twf.tween_callback(func():
			dango = 3
			point_done = [true, true, true]
			stamina = maxf(stamina, 30.0)
			dist = run_target_m - 0.5)
	if ua.has("autoshot"):
		var tws := create_tween()
		tws.tween_interval(6.0)
		tws.tween_callback(func():
			get_viewport().get_texture().get_image().save_png("D:/Codex/项目/光star/自动截图.png"))

func build_ui() -> void:
	hud_semester = $HUD/Semester
	ui.event_label = $HUD/Event
	var csl := CanvasLayer.new()
	csl.layer = 80
	add_child(csl)
	ui.cutscene_frame = TextureRect.new()
	ui.cutscene_frame.texture = load("res://assets/ui/quiz_card_bg.png")
	ui.cutscene_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ui.cutscene_frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ui.cutscene_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.cutscene_frame.offset_left = 280; ui.cutscene_frame.offset_right = -280
	ui.cutscene_frame.offset_top = 20; ui.cutscene_frame.offset_bottom = -80
	ui.cutscene_frame.visible = false
	csl.add_child(ui.cutscene_frame)
	ui.cutscene = TextureRect.new()
	ui.cutscene.texture = cutscene_tex
	ui.cutscene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ui.cutscene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ui.cutscene.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.cutscene.offset_left = 400; ui.cutscene.offset_right = -400
	ui.cutscene.offset_top = 100; ui.cutscene.offset_bottom = -160
	ui.cutscene.visible = false
	csl.add_child(ui.cutscene)
	ui.cutscene_cap = Label.new()
	ui.cutscene_cap.text = "保安拦车成功！骑车妹：我车呢？保安：学分自己跑。"
	ui.cutscene_cap.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.cutscene_cap.anchor_top = 1.0
	ui.cutscene_cap.offset_top = -230; ui.cutscene_cap.offset_bottom = -194
	ui.cutscene_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.cutscene_cap.add_theme_font_size_override("font_size", 20)
	ui.cutscene_cap.add_theme_font_override("font", pixel_font())
	ui.cutscene_cap.add_theme_color_override("font_color", UI_INK)
	ui.cutscene_cap.visible = false
	csl.add_child(ui.cutscene_cap)
	$Quiz/Panel.theme = ui_theme
	ui_theme = Theme.new()
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Sans-serif"])
	ui_theme.default_font = pixel_font()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.12, 0.15, 1.0)
	ui_theme.set_stylebox("panel", "Panel", sb)
	# 标题页：像素拼搭背景 + 三段艺术字（title_bg 绘制）
	var tp := mk_page("title")
	var tbg := Node2D.new()
	tbg.set_script(load("res://scripts/title_bg.gd"))
	pages["title"].add_child(tbg)
	pages["title"].move_child(tbg, 0)
	ui.title_bg = tbg
	tp.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	ui.title_card = mk_label(tp, "本学期校园跑 KPI：27 次。90 分钟内补完，否则体育重修。", Rect2(0.10, 0.7069, 0.90, 0.7403), 24)
	ui.title_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.title_card.add_theme_constant_override("outline_size", 4)
	ui.title_card.add_theme_color_override("font_outline_color", INK_C)
	ui.start_btn = mk_button(tp, "开始跑", Rect2(0.42, 0.779, 0.58, 0.846), start_run)
	ui.start_btn.add_theme_font_size_override("font_size", 24)
	var sbn := StyleBoxFlat.new()
	sbn.bg_color = INK_C
	sbn.border_color = Color.WHITE
	sbn.set_border_width_all(4)
	sbn.set_corner_radius_all(0)
	sbn.content_margin_left = 8; sbn.content_margin_right = 8
	sbn.content_margin_top = 4; sbn.content_margin_bottom = 4
	ui.start_btn.add_theme_stylebox_override("normal", sbn)
	var sbh := sbn.duplicate()
	sbh.bg_color = Color(0.24, 0.26, 0.34)
	ui.start_btn.add_theme_stylebox_override("hover", sbh)
	var sbp := sbn.duplicate()
	sbp.bg_color = Color(0.07, 0.08, 0.11)
	ui.start_btn.add_theme_stylebox_override("pressed", sbp)
	ui.start_btn.add_theme_color_override("font_color", Color.WHITE)
	ui.start_btn.add_theme_color_override("font_hover_color", GOLD_C)
	var hint := mk_label(tp, "←向内道　→向外道　↓走/跑　Shift冲刺　B自行车　O对象　1饮料　2肥皂　E保安/介入亲嘴　Esc面板　M静音　F11全屏　R重开", Rect2(0.02, 0.925, 0.98, 0.95), 12)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	hint.add_theme_constant_override("outline_size", 3)
	hint.add_theme_color_override("font_outline_color", INK_C)
	var cred := mk_label(tp, "字体：缝合像素字体 OFL-1.1 · 标题BGM《主界面》 · 音乐音效免费库 · 主角场景 B/C 原创", Rect2(0.02, 0.95, 0.98, 0.975), 12)
	cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cred.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	cred.add_theme_constant_override("outline_size", 3)
	cred.add_theme_color_override("font_outline_color", INK_C)
	apply_pixel(tp)
	# 单局结算页
	var sp := mk_page("settle")
	add_bg(sp, "result_bg.png")
	ui.settle_head = mk_label(sp, "", ui_fr(Rect2(320, 74, 640, 56)), 35, UI_INK)
	ui.settle_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.stamp = mk_icon(sp, "stamp_pass.png", Rect2(990, 74, 64, 54))
	ui.settle_body = mk_label(sp, "", ui_fr(Rect2(180, 228, 426, 170)), 24, UI_INK)
	ui.settle_quip = mk_label(sp, "", ui_fr(Rect2(180, 407, 426, 135)), 24, UI_INK)
	mk_icon(sp, "tanghulu_stick.png", Rect2(800, 338, 160, 14))
	ui.balls = []
	for i in 3:
		ui.balls.append(mk_icon(sp, "tanghulu_ball_off.png", Rect2(816 + i * 48, 324, 32, 27)))
	ui.buff_plates = []
	var plate_rects := [Rect2(147, 609, 222, 77), Rect2(437, 609, 192, 77), Rect2(647, 609, 193, 77)]
	for i in 3:
		var pl := mk_icon(sp, "buff_plate_%d.png" % (i + 1), plate_rects[i])
		pl.visible = false
		ui.buff_plates.append(pl)
	ui.buff_btns = []
	var buff_rects := [Rect2(164, 623, 187, 41), Rect2(454, 623, 158, 41), Rect2(664, 623, 158, 41)]
	var buff_icons := ["buff_speed.png", "buff_stamina.png", "buff_less_stinky.png"]
	var buff_texts := ["提速+10%\n（永久叠）", "耐力上限+10\n（永久叠）", "臭臭的人变少\n（永久叠）"]
	for i in 3:
		var k := i
		ui.buff_btns.append(mk_flat(sp, buff_texts[i], buff_rects[i], func(): apply_buff_choice(k), buff_icons[i], 16, 35))
	mk_flat(sp, "继续 → 恢复", Rect2(875, 623, 157, 41), open_recovery, "", 19, 0)
	apply_pixel(sp)
	# 恢复页
	var rp := mk_page("recovery")
	add_bg(rp, "recovery_shop_bg.png")
	ui.rec_clock = mk_label(rp, "", ui_fr(Rect2(27, 18, 1226, 38)), 29, UI_INK)
	ui.rec_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.rec_head = mk_label(rp, "局间恢复：每件事限一次；大表照流；默认洗澡扣游戏10分钟，选不洗澡免扣但下局臭；不吃饭下局掉耐力加快", ui_fr(Rect2(80, 74, 1120, 38)), 24, UI_INK)
	ui.rec_btns = {}
	var acts := [["eat", "吃饭 +40精力 / 15s", "item_meal.png"], ["sleep", "睡觉 +80精力 / 40s", "item_sleep.png"], ["shower_skip", "今天不洗澡（下局臭）/ 0s", "item_no_shower.png"], ["cat", "撸猫 +60精力 / 10s", "item_cat.png"]]
	var act_rects := [Rect2(265, 145, 348, 70), Rect2(667, 145, 348, 70), Rect2(265, 262, 348, 71), Rect2(667, 262, 348, 71)]
	for i in acts.size():
		var a: Array = acts[i]
		ui.rec_btns[a[0]] = mk_flat(rp, a[1], act_rects[i], func(): recovery_action(a[0]), a[2], 19, 48)
	mk_texbtn(rp, "硬扛接着跑 →", Rect2(80, 351, 320, 45), leave_recovery)
	ui.shop_head = mk_label(rp, "小卖部（金币 %d）" % gold, ui_fr(Rect2(80, 402, 1120, 34)), 27, UI_INK)
	ui.shop_btns = {}
	var items := ["object", "bike", "shoes", "drink", "soap", "can", "tape"]
	var item_icons := {"object": "item_partner.png", "bike": "item_bike.png", "shoes": "item_shoes.png", "drink": "item_energy_drink.png", "soap": "item_soap.png", "can": "item_cat_food.png", "tape": "item_tape.png"}
	var shop_rects := [Rect2(204, 471, 184, 67), Rect2(433, 471, 184, 67), Rect2(663, 471, 184, 67), Rect2(891, 470, 188, 68), Rect2(204, 578, 184, 66), Rect2(433, 578, 184, 66), Rect2(663, 578, 184, 66)]
	for i in items.size():
		var it: String = items[i]
		ui.shop_btns[it] = mk_flat(rp, "%s %d币" % [ITEM_NAMES[it], PRICES[it]], shop_rects[i], func(): buy(it), item_icons[it], 19, 40)
		ui.shop_btns[it].tooltip_text = ITEM_DESC[it]
	ui.inv_label = mk_label(rp, "", ui_fr(Rect2(27, 686, 1226, 22)), 19, UI_INK)
	ui.inv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	apply_pixel(rp)
	# 学期结算页
	var sep := mk_page("semester")
	add_bg(sep, "semester_result_bg.png")
	ui.sem_head = mk_label(sep, "", ui_fr(Rect2(315, 72, 648, 58)), 35, UI_INK)
	ui.sem_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.sem_stamp = mk_icon(sep, "stamp_pass.png", Rect2(985, 70, 64, 54))
	ui.sem_skewer = mk_label(sep, "", ui_fr(Rect2(91, 178, 1098, 38)), 24)
	ui.sem_skewer.visible = false
	ui.sem_balls = mk_skewer(sep, 100, 183, 1080, 27)
	ui.sem_body = mk_label(sep, "", ui_fr(Rect2(100, 262, 1080, 180)), 24, UI_INK)
	ui.sem_quip = mk_label(sep, "", ui_fr(Rect2(100, 486, 1080, 40)), 24, UI_INK)
	mk_flat(sep, "再来一学期", Rect2(71, 599, 286, 42), full_reset, "", 20, 0)
	mk_flat(sep, "回标题", Rect2(415, 600, 289, 41), func(): show_page("title"), "", 20, 0)
	apply_pixel(sep)
	# Esc 进度面板
	var ep := mk_page("esc")
	add_bg(ep, "esc_progress_bg.png")
	ui.esc_body = mk_label(ep, "", ui_fr(Rect2(100, 65, 1080, 265)), 24, UI_INK)
	mk_flat(ep, "继续跑", Rect2(71, 400, 289, 43), toggle_esc, "", 20, 0)
	ui.early_btn = mk_flat(ep, "提前结束学期", Rect2(417, 400, 302, 43), func(): confirm_early = true; refresh_esc(), "", 20, 0)
	ui.early_confirm = mk_flat(ep, "不跑了？体育老师可看着你呢。确认交卷", Rect2(71, 489, 781, 41), func(): open_semester("early"), "", 20, 0)
	ui.early_confirm.visible = false
	ui.esc_balls = mk_skewer(ep, 100, 616, 1080, 27)
	apply_pixel(ep)

func mk_page(n: String) -> Panel:
	var layer := CanvasLayer.new()
	add_child(layer)
	var p := Panel.new()
	p.anchor_right = 1.0
	p.anchor_bottom = 1.0
	p.theme = ui_theme
	layer.add_child(p)
	layer.visible = false
	pages[n] = layer
	return p

func mk_label(parent: Node, text: String, fr: Rect2, fsize: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.anchor_left = fr.position.x
	l.anchor_top = fr.position.y
	l.anchor_right = fr.size.x
	l.anchor_bottom = fr.size.y
	l.add_theme_font_size_override("font_size", fsize)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Sans-serif"])
	l.add_theme_font_override("font", f)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l

func mk_button(parent: Node, text: String, fr: Rect2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.anchor_left = fr.position.x
	b.anchor_top = fr.position.y
	b.anchor_right = fr.size.x
	b.anchor_bottom = fr.size.y
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Sans-serif"])
	b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b
const UI_INK := Color(0.23, 0.13, 0.08)
const UI_DIR := "res://assets/ui/"

func ui_fr(r: Rect2) -> Rect2:
	return Rect2(r.position.x / 1280.0, r.position.y / 720.0, (r.position.x + r.size.x) / 1280.0, (r.position.y + r.size.y) / 720.0)

func add_bg(p: Panel, fname: String) -> void:
	var t := TextureRect.new()
	t.texture = load(UI_DIR + fname)
	t.anchor_right = 1.0
	t.anchor_bottom = 1.0
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(t)

func mk_icon(parent: Node, fname: String, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(UI_DIR + fname)
	var fr := ui_fr(r)
	t.anchor_left = fr.position.x
	t.anchor_top = fr.position.y
	t.anchor_right = fr.size.x
	t.anchor_bottom = fr.size.y
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

func style_quiz() -> void:
	var pnl: Panel = $Quiz/Panel
	pnl.anchor_top = 0.0854
	pnl.anchor_bottom = 0.9146
	pnl.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var bg := TextureRect.new()
	bg.texture = load(UI_DIR + "quiz_card_bg.png")
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pnl.add_child(bg)
	pnl.move_child(bg, 0)
	var qfr := func(r: Rect2) -> Rect2: return Rect2(r.position.x / 896.0, r.position.y / 597.0, (r.position.x + r.size.x) / 896.0, (r.position.y + r.size.y) / 597.0)
	var place := func(c: Control, r: Rect2) -> void:
		var f: Rect2 = qfr.call(r)
		c.anchor_left = f.position.x
		c.anchor_top = f.position.y
		c.anchor_right = f.size.x
		c.anchor_bottom = f.size.y
	place.call(q_stem, Rect2(72, 85, 750, 140))
	q_stem.add_theme_font_size_override("font_size", 24)
	q_stem.add_theme_color_override("font_color", UI_INK)
	place.call(q_time_label, Rect2(72, 240, 400, 52))
	q_time_label.add_theme_font_size_override("font_size", 20)
	q_time_label.add_theme_color_override("font_color", Color(0.72, 0.25, 0.10))
	var opt_rects := [Rect2(72, 300, 750, 56), Rect2(72, 366, 750, 56), Rect2(72, 432, 750, 56)]
	for i in 3:
		place.call(q_opts[i], opt_rects[i])
		dress_btn(q_opts[i], 20)
	place.call(q_review, Rect2(72, 300, 750, 188))
	q_review.add_theme_font_size_override("font_size", 20)
	q_review.add_theme_color_override("font_color", UI_INK)
	place.call(q_continue, Rect2(72, 498, 750, 54))
	dress_btn(q_continue, 20)

func mk_skewer(parent: Node, x: float, y: float, span: float, n: int) -> Array:
	mk_icon(parent, "tanghulu_stick.png", Rect2(x, y + 14, span, 14))
	var balls := []
	for i in n:
		balls.append(mk_icon(parent, "tanghulu_ball_off.png", Rect2(x + i * (span - 32) / (n - 1), y, 32, 27)))
	return balls

func dress_btn(b: Button, fsize: int) -> void:
	b.focus_mode = Control.FOCUS_NONE
	var states := [["normal", "btn_normal.png"], ["hover", "btn_normal.png"], ["pressed", "btn_pressed.png"], ["disabled", "btn_disabled.png"]]
	for st in states:
		var sb := StyleBoxTexture.new()
		sb.texture = load(UI_DIR + st[1])
		sb.texture_margin_left = 11
		sb.texture_margin_right = 11
		sb.texture_margin_top = 10
		sb.texture_margin_bottom = 10
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		b.add_theme_stylebox_override(st[0], sb)
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", UI_INK)
	b.add_theme_color_override("font_hover_color", Color(0.45, 0.25, 0.10))
	b.add_theme_color_override("font_pressed_color", Color(0.12, 0.07, 0.04))
	b.add_theme_color_override("font_disabled_color", Color(0.62, 0.58, 0.52))

func mk_flat(parent: Node, text: String, r: Rect2, cb: Callable, icon: String, fsize: int, icon_w: int) -> Button:
	var b := Button.new()
	b.text = text
	var fr := ui_fr(r)
	b.anchor_left = fr.position.x
	b.anchor_top = fr.position.y
	b.anchor_right = fr.size.x
	b.anchor_bottom = fr.size.y
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", UI_INK)
	b.add_theme_color_override("font_hover_color", Color(0.45, 0.25, 0.10))
	b.add_theme_color_override("font_pressed_color", Color(0.12, 0.07, 0.04))
	b.add_theme_color_override("font_disabled_color", Color(0.62, 0.58, 0.52))
	if icon != "":
		b.icon = load(UI_DIR + icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", icon_w)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func mk_texbtn(parent: Node, text: String, r: Rect2, cb: Callable) -> Button:
	var b := mk_button(parent, text, ui_fr(r), cb)
	b.focus_mode = Control.FOCUS_NONE
	var states := [["normal", "btn_normal.png"], ["hover", "btn_normal.png"], ["pressed", "btn_pressed.png"], ["disabled", "btn_disabled.png"]]
	for st in states:
		var sb := StyleBoxTexture.new()
		sb.texture = load(UI_DIR + st[1])
		sb.texture_margin_left = 11
		sb.texture_margin_right = 11
		sb.texture_margin_top = 10
		sb.texture_margin_bottom = 10
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		b.add_theme_stylebox_override(st[0], sb)
	b.add_theme_color_override("font_color", UI_INK)
	b.add_theme_color_override("font_hover_color", Color(0.45, 0.25, 0.10))
	b.add_theme_color_override("font_pressed_color", Color(0.12, 0.07, 0.04))
	b.add_theme_color_override("font_disabled_color", Color(0.62, 0.58, 0.52))
	return b

func show_page(n: String) -> void:
	page = n
	if page_first:
		page_first = false
		_apply_page(n)
		return
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "modulate:a", 1.0, 0.18)
	fade_tween.tween_callback(func(): _apply_page(n))
	fade_tween.tween_property(fade_rect, "modulate:a", 0.0, 0.22)

func _apply_page(n: String) -> void:
	page = n
	for k in pages:
		pages[k].visible = (k == n)
	$HUD.visible = (n == "run")
	quiz_layer.visible = (n == "run" and quiz_open)
	if n == "recovery":
		refresh_recovery()
	if n == "esc":
		refresh_esc()
	if n == "title":
		ui.title_bg.enter_t = 0.0
		ui.start_btn.pivot_offset = ui.start_btn.size / 2.0
		ui.start_btn.scale = Vector2(0.6, 0.6)
		var tw := create_tween()
		tw.tween_property(ui.start_btn, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioMan.set_bgm_for(n)

func apply_pixel(n: Node) -> void:
	if n is Label or n is Button:
		n.remove_theme_font_override("font")
		n.add_theme_font_override("font", pixel_font())
	for ch in n.get_children():
		apply_pixel(ch)

func pixel_font() -> FontFile:
	if pix_cache == null:
		pix_cache = load("res://assets/art/fonts/fusion-pixel-12px-proportional-zh_hans.ttf")
		pix_cache.hinting = TextServer.HINTING_NONE
		pix_cache.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		pix_cache.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		pix_cache.allow_system_fallback = false
	return pix_cache


func setup_bg() -> void:
	var sc = load("res://assets/art/bg/playground.tscn")
	if sc == null:
		return
	bg = sc.instantiate()
	add_child(bg)
	var layer: TileMapLayer = null
	for c in bg.get_children():
		if c is TileMapLayer:
			layer = c
			break
	if layer == null:
		return
	var ur: Rect2i = layer.get_used_rect()
	var ts: Vector2i = layer.tile_set.tile_size
	var grass_sid := -1
	var track_sid := -1
	for sid in layer.tile_set.get_source_count():
		var src = layer.tile_set.get_source(sid)
		if src and src.texture:
			var fn: String = src.texture.resource_path.get_file()
			if fn.contains("Grass Spring"):
				grass_sid = sid
			elif fn.contains("world_tileset"):
				track_sid = sid
	if grass_sid < 0 or track_sid < 0:
		return
	var cx: int = ur.position.x + ur.size.x / 2
	var runs := []
	var cur: Array = []
	for y in range(ur.position.y, ur.position.y + ur.size.y):
		if layer.get_cell_source_id(Vector2i(cx, y)) == grass_sid:
			cur.append(y)
		elif cur.size() > 0:
			runs.append(cur)
			cur = []
	if cur.size() > 0:
		runs.append(cur)
	if runs.size() < 4:
		return
	var top0: int = runs[0][runs[0].size() - 1] + 1
	var top1: int = runs[1][0] - 1
	var bot0: int = runs[2][runs[2].size() - 1] + 1
	var bot1: int = runs[3][0] - 1
	var minx := 99999
	var maxx := -99999
	for y in range(ur.position.y, ur.position.y + ur.size.y):
		for x in range(ur.position.x, ur.position.x + ur.size.x):
			if layer.get_cell_source_id(Vector2i(x, y)) == track_sid:
				minx = mini(minx, x)
				maxx = maxi(maxx, x)
	var ro_px: float = (bot1 - top0 + 1) * ts.y / 2.0
	var band_px: float = (top1 - top0 + 1) * ts.y
	#  painted 分道：白内线 atlas(0,9) 之间的中线才是道中心
	# 粉面 run = 一条画道；取每 run 中线，内道在前
	var runs_px := []
	var run_start := -1
	for y in range(top0, top1 + 1):
		var a: Vector2i = layer.get_cell_atlas_coords(Vector2i(cx, y))
		var is_pink := a == Vector2i(2, 11)
		if is_pink and run_start < 0:
			run_start = y
		elif not is_pink and run_start >= 0:
			runs_px.append((run_start + y) * ts.y / 2.0)
			run_start = -1
	if run_start >= 0:
		runs_px.append((run_start + top1 + 1) * ts.y / 2.0)
	var cy_px: float = (top0 + bot1 + 1) * ts.y / 2.0
	var lane_px: float = band_px / 3.0
	var rg_px: float = ro_px - band_px / 2.0
	if runs_px.size() >= 3:
		var offs_px := [runs_px[2] - cy_px, runs_px[1] - cy_px, runs_px[0] - cy_px]
		lane_px = offs_px[1] - offs_px[0]
		rg_px = -offs_px[1]
		lane_offs_px_cache = offs_px
	var lc_px: float = (maxx - minx + 1) * ts.x - 2.0 * ro_px
	var q: float = lc_px / rg_px
	R_M = 400.0 / (2.0 * q + TAU)
	L_M = q * R_M
	PX = rg_px / R_M
	LANE_W = lane_px / PX
	if lane_offs_px_cache.size() == 3:
		lane_offs = [lane_offs_px_cache[0] / PX, lane_offs_px_cache[1] / PX, lane_offs_px_cache[2] / PX]
	var art_c := Vector2((minx + maxx + 1) * ts.x / 2.0, (top0 + bot1 + 1) * ts.y / 2.0)
	bg.scale = Vector2.ONE
	bg.position = CENTER - art_c
	has_bg = true
	fx = Node2D.new()
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(fx)
	fx.draw.connect(_on_fx_draw)
func lane_off(f: float) -> float:
	if f <= 1.0:
		return lerpf(lane_offs[0], lane_offs[1], f)
	return lerpf(lane_offs[1], lane_offs[2], f - 1.0)

func perimeter() -> float:
	return LAP_M

func full_reset() -> void:
	semester_elapsed = 0.0; valid_count = 0; run_index = 0; gold = 0
	stamina = 100.0; stamina_cap = 100.0
	inventory = {"object": 0, "bike": 0, "shoes": 0, "drink": 0, "soap": 0, "can": 0, "tape": 0}
	speed_stacks = 0; cap_stacks = 0; stinky_reduce_stacks = 0
	neg_limp = false; neg_doubt = false; stinky_next = false
	whole_count = 0; cat_count = 0; achievements = []
	shower_streak = 0; can_bought = 0; security_total = 0
	start_run()

func start_run() -> void:
	run_index += 1
	lane = 1; lane_f = 1.0; mode = 1; sprint = false; char_anim_t = 0.0
	dist = 0.0; elapsed = 0.0
	warning = false; warn_t = 0.0; finished = false; failed = false; fail_reason = ""
	run_target_m = 1000.0
	speed_mult = 1.0
	for i in speed_stacks:
		speed_mult += 0.10 * pow(0.8, i)
	if neg_limp:
		speed_mult *= 0.9
	speed_mult *= meta_next_speed; meta_next_speed = 1.0
	drain_mult = 1.0
	if neg_doubt:
		drain_mult *= 1.15
	drain_mult *= meta_next_drain; meta_next_drain = 1.0
	stamina = clampf(stamina, 0.0, stamina_cap)
	stinky = stinky_next; stinky_next = false
	hungry = hungry_next; hungry_next = false
	if hungry:
		drain_mult *= HUNGER_MULT
	bike_on = false; bike_rolled = false; bike_confiscated = false
	object_left = 0.0
	object_used = false
	shield = false
	if inventory.tape > 0:
		inventory.tape -= 1
		shield = true
	point_done = [false, false, false]; dango = 0
	used_ids = []; quiz_open = false
	pending_mile_gold = 0.0; mile_acc = 0.0
	run_gold_start = gold
	AudioMan.play_voice("start")
	security_summons = 0
	zone_hit = false
	warn_said = false
	stagger_t = 0.0
	event_window = 0.0
	event_cyclist = {}
	spawn_npcs()
	esc_open = false; confirm_early = false
	show_page("run")
	queue_redraw()

func reset() -> void:
	start_run()

func change_lane(d: int) -> void:
	lane = clampi(lane + d, 0, 2)

func toggle_walk() -> void:
	mode = 0 if mode == 1 else 1

func toggle_sprint() -> void:
	sprint = not sprint

func toggle_bike() -> void:
	if inventory.bike <= 0 or bike_confiscated or object_left > 0.0:
		return
	if bike_on:
		bike_on = false
		return
	if not bike_rolled:
		bike_rolled = true
		var present := debug_bike_present or randf() < 0.30
		if bike_immunity:
			bike_immunity = false
			present = false
			say("保安笑场放行：下次别报他名字。")
		if present:
			bike_confiscated = true
			ui.cutscene.texture = cutscene_tex_player
			ui.cutscene_cap.text = "被抓！车本局没收。保安：学分在自己腿上。"
			cutscene_t = 3.0
			say("车在保安处，学分在自己腿上。")
			return
	bike_on = true

func deploy_object() -> void:
	if inventory.object <= 0 or object_left > 0.0 or object_used:
		if object_used:
			say("对象：一圈代跑已用完，本局不加班。")
		return
	object_used = true
	if stinky:
		say("对象嫌你臭，拒绝代跑。")
		return
	object_left = LAP_M
	bike_on = false
	say("对象：题你自己答，跑我替你。")

func use_drink() -> void:
	if inventory.drink <= 0:
		return
	inventory.drink -= 1
	stamina = clampf(stamina + 40.0, 0.0, stamina_cap)
	say("能量饮料+40精力，配料表第一位是糖。")

func use_soap() -> void:
	if inventory.soap <= 0 or not stinky:
		return
	inventory.soap -= 1
	stinky = false
	say("肥皂生效，味道清零，对象恢复接单。")

func say(s: String) -> void:
	msg = s
	msg_t = 3.0

func speed_now() -> float:
	if object_left > 0.0:
		return OBJECT_SPD
	if bike_on:
		return BIKE_SPD * speed_mult  # 吃速度buff，保证永远快于跑/冲刺
	var base: float = SPD[2] if (sprint and stamina > 0.0) else SPD[mode]
	return base * speed_mult

func simulate(delta: float) -> void:
	if finished or failed or quiz_open:
		return
	elapsed += delta
	semester_elapsed += delta
	var sp := speed_now()
	if stagger_t > 0.0:
		stagger_t -= delta
		sp *= 0.5
	sp = block_speed(sp)
	var idx := 2 if (sprint and stamina > 0.0) else mode
	char_anim_t += delta * CHAR_FPS[idx]
	var rate: float = STAM[idx]
	var aura := aura_factor()
	if object_left > 0.0 or bike_on:
		rate = 0.0
	elif aura > 1.0:
		# 臭圈内：跑步耗精×1.8；走路再生转为掉精×1.8
		rate = (rate if rate < 0.0 else -1.0) * drain_mult * aura
	elif rate < 0.0:
		rate *= drain_mult
	stamina = clampf(stamina + rate * delta, 0.0, stamina_cap)
	if stamina <= 0.0:
		failed = true; fail_reason = "瘫倒"; pending_mile_gold = 0.0; return
	var step := sp * delta
	dist += step
	if object_left > 0.0:
		object_left = maxf(0.0, object_left - step)
		if object_left == 0.0:
			say("对象：一圈代跑完成，打卡记得自己答。")
	mile_acc += step
	while mile_acc >= 100.0:
		mile_acc -= 100.0
		pending_mile_gold += 2.0
	lane_f = lerpf(lane_f, float(lane), minf(1.0, delta * 10.0))
	update_npcs(delta)
	if checkpoints_enabled and dist < LAP_M:
		for i in 3:
			if not point_done[i] and dist >= POINTS[i]:
				open_quiz(i)
				return
	var remain := run_target_m - dist
	var proj := remain / sp
	warning = proj > (LIMIT_S - elapsed)
	if warning:
		warn_t += delta
		if warn_t > WARN_FAIL_S:
			failed = true; fail_reason = "慢速警告超时"; pending_mile_gold = 0.0; return
	else:
		warn_t = 0.0
	if dist >= run_target_m:
		if elapsed * TIME_SCALE < GAME_MIN_S:
			failed = true
			fail_reason = "配速过快（低于2'11\"）"
			pending_mile_gold = 0.0
		else:
			finished = true
			gold += int(pending_mile_gold)

func _process(delta: float) -> void:
	if cutscene_t > 0.0:
		cutscene_t -= delta
		ui.cutscene.visible = cutscene_t > 0.0
		ui.cutscene_frame.visible = cutscene_t > 0.0
		ui.cutscene_cap.visible = cutscene_t > 0.0
		_refresh_hud()
		queue_redraw()
		if fx:
			fx.queue_redraw()
		return
	ui.cutscene.visible = false
	ui.cutscene_frame.visible = false
	ui.cutscene_cap.visible = false
	if msg_t > 0.0:
		msg_t -= delta
		if msg_t <= 0.0:
			msg = ""
	match page:
		"run":
			if esc_open:
				pass
			elif quiz_open:
				if quiz_phase == "question":
					q_time -= delta
					q_time_label.text = "答题剩余 %.0f s" % maxf(0.0, q_time)
					if q_time <= 0.0:
						timeout_answer()
			else:
				simulate(delta)
				if finished or failed:
					open_settle()
				if semester_elapsed >= SEMESTER_S or valid_count >= 27:
					open_semester("auto")
		"semester":
			sem_t += delta
			if valid_count >= 27:
				var lit := mini(27, int(sem_t * 9.0))
				ui.sem_skewer.text = "●".repeat(lit) + "○".repeat(27 - lit)
				for i in 27:
					ui.sem_balls[i].texture = load(UI_DIR + ("tanghulu_ball_on.png" if i < lit else "tanghulu_ball_off.png"))
				ui.sem_head.modulate = Color(1, 0.9, 0.4) if int(sem_t * 6) % 2 == 0 else Color.WHITE
			else:
				ui.sem_skewer.text = "●".repeat(valid_count) + "○".repeat(27 - valid_count)
				for i in 27:
					ui.sem_balls[i].texture = load(UI_DIR + ("tanghulu_ball_on.png" if i < valid_count else "tanghulu_ball_off.png"))
		"recovery":
			semester_elapsed += delta
			ui.rec_clock.text = "学期剩余 %s　精力 %.0f/%.0f　金币 %d" % [fmt_real(SEMESTER_S - semester_elapsed), stamina, stamina_cap, gold]
			if semester_elapsed >= SEMESTER_S:
				open_semester("auto")
	_refresh_hud()
	queue_redraw()
	if fx:
		fx.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if cutscene_t > 0.0:
		if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
			cutscene_t = 0.0
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11:
			var wm := DisplayServer.window_get_mode()
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if wm == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
			return
		if event.keycode == KEY_F5 and page == "run":
			# 调试键：直接上车免掷骰，测试主角骑车
			inventory.bike = 1
			bike_rolled = true
			bike_confiscated = false
			bike_on = true
			say("调试：已上车，20m/s 巡航，再按 B 下车。")
			return
		if event.keycode == KEY_F6 and page == "run":
			# 调试键：发一个对象，免攒520币体验代跑
			inventory.object = 1
			say("调试：对象已发，按 O 部署代跑一圈。")
			return
		if event.keycode == KEY_F7 and page == "run":
			# 调试键：循环跳事件层 1→10→19，免跑十几局测情侣/体育生
			var tiers := [1, 10, 19]
			var cur := 0
			if run_index >= 19:
				cur = 2
			elif run_index >= 10:
				cur = 1
			var nxt: int = tiers[(cur + 1) % 3]
			run_index = nxt - 1
			start_run()
			say("调试跳层：第 %d 关事件层。" % nxt)
			return
		if event.keycode == KEY_F8 and page == "run":
			# 调试键：直接跳到完赛，免跑整局（测试用）
			dango = 3
			point_done = [true, true, true]
			stamina = maxf(stamina, 30.0)
			dist = run_target_m - 0.5
			return
		if event.keycode == KEY_F9:
			get_viewport().get_texture().get_image().save_png("D:/Codex/项目/光star/全屏验证.png")
			return
		if event.keycode == KEY_M:
			toggle_mute()
			return
		if event.keycode == KEY_ESCAPE and (page == "run" or page == "esc") and not quiz_open:
			toggle_esc()
			return
		if page != "run" or quiz_open or esc_open:
			return
		match event.keycode:
			KEY_LEFT: change_lane(-1)
			KEY_RIGHT: change_lane(1)
			KEY_DOWN: toggle_walk()
			KEY_SHIFT: toggle_sprint()
			KEY_B: toggle_bike()
			KEY_O: deploy_object()
			KEY_1: use_drink()
			KEY_2: use_soap()
			KEY_E: do_e()
			KEY_R: start_run()

func toggle_mute() -> void:
	AudioMan.toggle_mute()
	say("已静音。" if AudioMan.muted else "声音开。")

func toggle_esc() -> void:
	esc_open = not esc_open
	confirm_early = false
	if esc_open:
		show_page("esc")
	else:
		show_page("run")

func refresh_esc() -> void:
	ui.esc_body.text = "有效校园跑 %d / 27（%.0f%%）\n金币 %d　精力 %.0f/%.0f\nbuff：提速×%d 耐力×%d 除臭×%d%s%s\n背包：对象%d 自行车%d 跑鞋%d 饮料%d 肥皂%d 罐头%d 肌贴%d\n成就：%s" % [
		valid_count, valid_count / 27.0 * 100.0, gold, stamina, stamina_cap,
		speed_stacks, cap_stacks, stinky_reduce_stacks,
		"　负面：瘸了" if neg_limp else "", "　负面：怀疑人生" if neg_doubt else "",
		inventory.object, inventory.bike, inventory.shoes, inventory.drink, inventory.soap, inventory.can, inventory.tape,
		"、".join(achievements) if achievements.size() > 0 else "（暂无）"]
	ui.early_confirm.visible = confirm_early
	for i in 27:
		ui.esc_balls[i].texture = load(UI_DIR + ("tanghulu_ball_on.png" if i < valid_count else "tanghulu_ball_off.png"))

func open_settle() -> void:
	var valid := finished and dango == 3
	if valid:
		valid_count += 1
	var whole := dango == 3
	if finished and stinky and not achievements.has("生化武器"):
		achievements.append("生化武器")
	if finished and whole and hungry and not achievements.has("饿狼传说"):
		achievements.append("饿狼传说")
	if whole:
		whole_count += 1
		if whole_count >= 5 and not achievements.has("整串大师"):
			achievements.append("整串大师")
	ui.settle_head.text = "有效校园跑！" if valid else "本次无效：" + fail_reason
	ui.settle_body.text = "打卡 %d/3　本局金币 +%d　学期 %d/27\n用时 %s（要求 2'11\"~10'00\"）" % [dango, gold - run_gold_start, valid_count, game_time_str()]
	if whole:
		ui.settle_quip.text = "整串！三丸子全对，选一个永久buff。"
	elif finished:
		ui.settle_quip.text = "串没满：学分认识你一半。"
	elif fail_reason == "瘫倒":
		ui.settle_quip.text = "身体比意志先躺在了跑道上。"
	elif fail_reason == "慢速警告超时":
		ui.settle_quip.text = "红闪闪了24秒，你全程目送。"
	elif fail_reason.begins_with("配速过快"):
		ui.settle_quip.text = "快过2'11\"，APP怀疑你是体育生替跑。"
	else:
		ui.settle_quip.text = "跑步部说：下次记得打卡。"
	ui.stamp.texture = load(UI_DIR + ("stamp_pass.png" if valid else "stamp_reject.png"))
	for i in 3:
		ui.balls[i].texture = load(UI_DIR + ("tanghulu_ball_on.png" if i < dango else "tanghulu_ball_off.png"))
	AudioMan.play("fanfare" if finished else "sad")
	if finished:
		AudioMan.play_voice("finish")
	for b in ui.buff_btns:
		b.visible = whole
	for pl in ui.buff_plates:
		pl.visible = whole
	show_page("settle")

func apply_buff_choice(k: int) -> void:
	match k:
		0:
			speed_stacks += 1
			neg_limp = false
		1:
			cap_stacks += 1
			stamina_cap += 10.0
			stamina += 10.0
			neg_doubt = false
		2:
			stinky_reduce_stacks += 1
	for b in ui.buff_btns:
		b.visible = false
	for pl in ui.buff_plates:
		pl.visible = false
	ui.settle_quip.text = "buff 已挂上大串签，下一局起生效。"

func open_recovery() -> void:
	cat_here = false
	if inventory.can > 0:
		inventory.can -= 1
		cat_here = true
	elif run_index >= 10 and randf() < 0.35:
		cat_here = true
	recovery_used = {}
	show_page("recovery")

func refresh_recovery() -> void:
	ui.rec_clock.text = "学期剩余 %s　精力 %.0f/%.0f　金币 %d" % [fmt_real(SEMESTER_S - semester_elapsed), stamina, stamina_cap, gold]
	for k in ui.rec_btns:
		var b: Button = ui.rec_btns[k]
		b.disabled = recovery_used.has(k) or (k == "cat" and not cat_here)
		if k == "cat":
			b.text = "撸猫 +60精力 / 10s" if cat_here else "猫今天没来"
	ui.shop_head.text = "小卖部（金币 %d）" % gold
	for it in ui.shop_btns:
		ui.shop_btns[it].disabled = gold < PRICES[it]
	ui.inv_label.text = "背包：对象%d 自行车%d 跑鞋%d 饮料%d 肥皂%d 罐头%d 肌贴%d　%s" % [inventory.object, inventory.bike, inventory.shoes, inventory.drink, inventory.soap, inventory.can, inventory.tape, ("臭臭预备中" if stinky_next else "")]

func recovery_action(act: String) -> void:
	if recovery_used.has(act):
		return
	if act == "cat" and not cat_here:
		return
	recovery_used[act] = true
	var cost: float = RECOVERY[act][0]
	var gain: float = RECOVERY[act][1]
	semester_elapsed += cost
	stamina = clampf(stamina + gain, 0.0, stamina_cap)
	if act == "shower_skip":
		stinky_next = true
		say("今天不洗澡，明天臭臭的，别人躲着你跑。")
	if act == "cat":
		AudioMan.play("purr")
		cat_count += 1
		if cat_count >= 3 and not achievements.has("猫奴"):
			achievements.append("猫奴")
		say("呼噜呼噜。猫：罐头钱记得结。")
	refresh_recovery()

func buy(it: String) -> void:
	if gold < PRICES[it]:
		return
	gold -= PRICES[it]
	inventory[it] += 1
	AudioMan.play("coin")
	if it == "can":
		can_bought += 1
		if can_bought >= 3 and not achievements.has("猫罐头股东"):
			achievements.append("猫罐头股东")
	say("买到%s，背包+1。" % ITEM_NAMES[it])
	refresh_recovery()

func leave_recovery() -> void:
	if not recovery_used.has("shower_skip"):
		semester_elapsed += SHOWER_S
		shower_streak += 1
		if shower_streak >= 5 and not achievements.has("洗澡强迫症"):
			achievements.append("洗澡强迫症")
		say("默认洗澡：游戏10分钟（现实2分钟）已从大表扣掉。")
	else:
		shower_streak = 0
	hungry_next = not recovery_used.has("eat")
	if hungry_next:
		say("没吃饭：下局掉耐力×1.5，饿着跑吧。")
	start_run()

func open_semester(reason: String) -> void:
	sem_t = 0.0
	var grad := valid_count >= 27
	var tier_line := ""
	if grad:
		ui.sem_head.text = "毕业快乐，学分到账！"
		ui.sem_quip.text = "27 颗串签串满，一学期的汗没白流。"
	else:
		var tier := "体育重修年"
		if valid_count >= 19:
			tier = "差一个学分"
		elif valid_count >= 10:
			tier = "补跑战士"
		ui.sem_head.text = "学期结束：" + tier
		ui.sem_quip.text = "你的人生将无人在意这次失败"
		tier_line = "体育老师的花名册上，你的名字被圈了红。"
		if valid_count >= 19:
			tier_line = "差一个学分，毕业照上少一个你。"
		elif valid_count >= 10:
			tier_line = "你跑了一半学期，另一半学期跑你。"
	ui.sem_body.text = "有效校园跑 %d / 27（%.0f%%）\n整串 %d 次　金币余 %d\n成就：%s\n%s" % [
		valid_count, valid_count / 27.0 * 100.0, whole_count, gold,
		"、".join(achievements) if achievements.size() > 0 else "（暂无）",
		"（提前交卷）" if reason == "early" else ""]
	ui.sem_stamp.texture = load(UI_DIR + ("stamp_pass.png" if grad else "stamp_reject.png"))
	for i in 27:
		ui.sem_balls[i].texture = load(UI_DIR + ("tanghulu_ball_on.png" if i < valid_count else "tanghulu_ball_off.png"))
	if tier_line != "":
		ui.sem_body.text += "\n" + tier_line
	show_page("semester")

func fmt_real(sec: float) -> String:
	var s := int(maxf(0.0, sec))
	return "%d'%02d\"" % [s / 60, s % 60]

func game_time_str() -> String:
	var gs := int(elapsed * TIME_SCALE)
	return "%d'%02d\"" % [gs / 60, gs % 60]

# ---------- 题库解析 ----------
func load_bank() -> Array:
	var out := []
	var txt := FileAccess.get_file_as_string("res://data/bank.md")
	var blocks := []
	var cur: Array = []
	for line in txt.split("\n"):
		var m := RegEx.create_from_string("^\\s*(\\d+)\\.\\s*(.*)$").search(line)
		if m:
			if cur.size() > 0:
				blocks.append(cur)
			cur = [m.get_string(1), m.get_string(2)]
		elif cur.size() > 0 and not line.begins_with("#"):
			cur.append(line)
	if cur.size() > 0:
		blocks.append(cur)
	for b in blocks:
		var q := {"id": int(b[0]), "stem": b[1].replace("【效果题】", "").strip_edges(), "type": "normal", "opts": [], "correct": "", "analysis": "", "quips": {}, "effects": {}, "analysis_letters": {}}
		if b[1].contains("【效果题】"):
			q.type = "effect"
		for line in b.slice(2):
			var s: String = line.strip_edges()
			var om := RegEx.create_from_string("(?:^|\\s)([A-C])\\s+").search_all(s)
			var single := RegEx.create_from_string("^([A-C])[:：\\s]\\s*(.+)$").search(s)
			if om.size() >= 2:
				q.opts = parse_opts(s)
			elif single and q.opts.size() < 3:
				q.opts.append({"letter": single.get_string(1), "text": single.get_string(2).strip_edges()})
			elif s.begins_with("正确") or s.begins_with("答案"):
				var cm := RegEx.create_from_string("([A-C])").search(s)
				if cm:
					q.correct = cm.get_string(1)
				var ai := s.find("解析：")
				if ai >= 0:
					q.analysis = s.substr(ai + 3).strip_edges()
			elif s.begins_with("解析") or s.begins_with("解释"):
				q.analysis = s
				if q.type == "effect":
					for am in RegEx.create_from_string("解析([A-C])[：:](.*?)(?=解析[A-C][：:]|$)").search_all(s):
						q.analysis_letters[am.get_string(1)] = am.get_string(2).strip_edges()
			elif s.begins_with("错") and s.contains("吐槽"):
				var lm := RegEx.create_from_string("错([A-C])吐槽[：:](.*)").search(s)
				if lm:
					q.quips[lm.get_string(1)] = lm.get_string(2)
			elif s.begins_with("效果"):
				q.effects = parse_effects(s)
		if q.opts.size() >= 2:
			out.append(q)
	return out

func parse_opts(s: String) -> Array:
	var re := RegEx.create_from_string("(?:^|\\s)([A-C])\\s+")
	var ms := re.search_all(s)
	var opts := []
	for i in ms.size():
		var start := ms[i].get_end()
		var end := s.length() if i == ms.size() - 1 else ms[i + 1].get_start()
		opts.append({"letter": ms[i].get_string(1), "text": s.substr(start, end - start).strip_edges()})
	return opts

func parse_effects(s: String) -> Dictionary:
	var eff := {}
	for seg in s.replace("效果：", "").split("；"):
		var lm := RegEx.create_from_string("^\\s*([A-C])=(.*)$").search(seg)
		if not lm:
			continue
		var letter := lm.get_string(1)
		var body := lm.get_string(2)
		var e := {}
		var g := RegEx.create_from_string("金币([+-]\\d+)").search(body)
		if g:
			e.gold = int(g.get_string(1))
		var c := RegEx.create_from_string("耐力上限\\+(\\d+)").search(body)
		if c:
			e.cap = int(c.get_string(1))
		if body.contains("圈目标+1"):
			e.laps = 1
		var sp := RegEx.create_from_string("下一局速度\\+(\\d+)%").search(body)
		if sp:
			e.next_speed = 1.0 + int(sp.get_string(1)) / 100.0
		var dr := RegEx.create_from_string("下一局精力消耗\\+(\\d+)%").search(body)
		if dr:
			e.next_drain = 1.0 + int(dr.get_string(1)) / 100.0
		var st := RegEx.create_from_string("精力([+-]\\d+)").search(body)
		if st:
			e.stam = int(st.get_string(1))
		if body.contains("免没收"):
			e.immunity = true
		eff[letter] = e
	return eff

func draw_question() -> Dictionary:
	var pool := []
	for q in bank:
		if not used_ids.has(q.id):
			pool.append(q)
	if pool.is_empty():
		pool = bank
	var pick: Dictionary = pool[randi() % pool.size()]
	used_ids.append(pick.id)
	return pick

func force_question(id: int) -> void:
	for q in bank:
		if q.id == id:
			current_q = q
			used_ids.append(id)
			return

func open_quiz(i: int) -> void:
	quiz_point = i
	current_q = draw_question()
	quiz_open = true
	quiz_phase = "question"
	q_time = QUIZ_S
	quiz_layer.visible = true
	show_question()

func show_question() -> void:
	q_stem.text = current_q.stem
	for i in 3:
		if i < current_q.opts.size():
			q_opts[i].visible = true
			q_opts[i].text = current_q.opts[i].letter + ". " + current_q.opts[i].text
		else:
			q_opts[i].visible = false
	q_review.visible = false
	q_continue.visible = false
	q_time_label.visible = true
	q_time_label.text = "答题剩余 %.0f s" % q_time

func answer(letter: String) -> void:
	if not quiz_open or quiz_phase != "question":
		return
	var ok: bool = current_q.type == "effect" or letter == current_q.correct
	review_ok = ok
	if ok:
		if current_q.type == "effect":
			AudioMan.play("coin")
			apply_effect(current_q.effects.get(letter, {}))
			var e: Dictionary = current_q.effects.get(letter, {})
			q_review.text = "打卡成功！效果：" + effect_summary(e) + "。" + current_q.analysis_letters.get(letter, current_q.analysis)
		else:
			gold += 10
			AudioMan.play("ding")
			AudioMan.play_voice("check_ok")
			q_review.text = "打卡成功！" + current_q.analysis
		if quiz_point >= 0:
			point_done[quiz_point] = true
			dango += 1
	else:
		stamina = clampf(stamina - WRONG_STAM, 0.0, stamina_cap)
		elapsed += WRONG_TIME
		AudioMan.play("buzz")
		AudioMan.play_voice("check_fail")
		q_review.text = "很遗憾，本次打卡无效。" + current_q.quips.get(letter, "") + " " + current_q.analysis
		if stamina <= 0.0:
			failed = true
			fail_reason = "瘫倒"
			pending_mile_gold = 0.0
			quiz_open = false
			quiz_layer.visible = false
			return
	quiz_phase = "review"
	for o in q_opts:
		o.visible = false
	q_time_label.visible = false
	q_review.visible = true
	q_continue.visible = true
	q_continue.text = "继续跑" if ok else "换一题再答"

func timeout_answer() -> void:
	review_ok = false
	stamina = clampf(stamina - WRONG_STAM, 0.0, stamina_cap)
	elapsed += WRONG_TIME
	AudioMan.play("buzz")
	q_review.text = "很遗憾，本次打卡无效（超时）。" + current_q.analysis
	if stamina <= 0.0:
		failed = true
		fail_reason = "瘫倒"
		pending_mile_gold = 0.0
		quiz_open = false
		quiz_layer.visible = false
		return
	quiz_phase = "review"
	for o in q_opts:
		o.visible = false
	q_time_label.visible = false
	q_review.visible = true
	q_continue.visible = true
	q_continue.text = "换一题再答"

func continue_quiz() -> void:
	if review_ok:
		quiz_open = false
		quiz_layer.visible = false
	else:
		current_q = draw_question()
		quiz_phase = "question"
		q_time = QUIZ_S
		show_question()

func effect_summary(e: Dictionary) -> String:
	var parts := []
	if e.has("gold"):
		parts.append("金币%+d" % int(e.gold))
	if e.has("cap"):
		parts.append("耐力上限+%d（永久）" % int(e.cap))
	if e.has("laps"):
		parts.append("本局圈目标+%d（被教导主任罚跑）" % int(e.laps))
	if e.has("next_speed"):
		parts.append("下一局速度+%d%%" % int(round((float(e.next_speed) - 1.0) * 100)))
	if e.has("next_drain"):
		parts.append("下一局精力消耗+%d%%" % int(round((float(e.next_drain) - 1.0) * 100)))
	if e.has("immunity"):
		parts.append("下一局自行车免没收一次")
	if e.has("stam"):
		parts.append("精力%+d" % int(e.stam))
	if parts.is_empty():
		return "无效果（世界暂时安全）"
	return "、".join(parts)

func apply_effect(e: Dictionary) -> void:
	if e.has("gold"):
		gold += int(e.gold)
	if e.has("cap"):
		stamina_cap += int(e.cap)
		stamina += int(e.cap)
	if e.has("laps"):
		run_target_m += LAP_M * int(e.laps)
	if e.has("next_speed"):
		meta_next_speed *= float(e.next_speed)
	if e.has("next_drain"):
		meta_next_drain *= float(e.next_drain)
	if e.has("immunity"):
		bike_immunity = true
	if e.has("stam"):
		stamina = clampf(stamina + float(e.stam), 0.0, stamina_cap)

func _refresh_hud() -> void:
	hud_time.text = "用时 " + game_time_str() + "　要求 2'11\"~10'00\""
	hud_dist.text = "进度 %.0f / %.0f m（%.2f 圈）" % [dist, run_target_m, dist / LAP_M]
	hud_stam.text = "精力 %.0f / %.0f" % [stamina, stamina_cap]
	hud_stam.add_theme_color_override("font_color", Color(1, 0.25, 0.25) if stamina < 20.0 else (Color(0.45, 0.8, 0.3) if aura_factor() > 1.0 else Color.WHITE))
	hud_gold.text = "金币 %d" % gold
	hud_semester.text = "学期剩余 " + fmt_real(SEMESTER_S - semester_elapsed)
	var st: String = "状态：" + ("对象代跑" if object_left > 0 else ("自行车" if bike_on else ("冲刺" if sprint and stamina > 0 else ("走" if mode == 0 else "跑")))) + "　道：" + ["内", "中", "外"][lane] + "　串：%d/3" % dango
	if stinky:
		st += "　臭臭"
	if hungry:
		st += "　饿"
	if msg != "":
		st += "　" + msg
	hud_state.text = st
	var keys := "←向内道　→向外道　↓走/跑　Shift冲刺　E保安/介入亲嘴　Esc面板　R重开"
	if inventory.bike > 0 and not bike_confiscated:
		keys += "　B自行车"
	if inventory.object > 0:
		keys += "　O对象"
	if inventory.drink > 0:
		keys += "　1饮料"
	if inventory.soap > 0:
		keys += "　2肥皂"
	hud_keys.text = keys
	if event_window > 0.0:
		ui.event_label.text = "骑车超车！按 E 召唤保安（%.1fs）" % event_window
	elif not couple_near().is_empty():
		ui.event_label.text = "情侣亲嘴！按 E 介入，领「燃冬主人公」"
	else:
		ui.event_label.text = ""
	if warning and not prev_warning:
		AudioMan.play("alarm")
	prev_warning = warning
	hud_warn.visible = warning
	hud_warn.modulate = Color(1, 0.3, 0.3) if int(elapsed * 4) % 2 == 0 else Color(1, 0.6, 0.6)
	if finished:
		hud_state.text = "完赛！"
	elif failed:
		hud_state.text = "本次无效：" + fail_reason

func track_pos(s_m: float, off_m: float) -> Vector2:
	var s := fposmod(s_m, LAP_M)
	var r := (-off_m) if has_bg else (R_M + off_m)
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
	draw_rect(Rect2(-200, -200, 1680, 1120), Color(0.475, 0.749, 0.337) if has_bg else Color(0.10, 0.22, 0.12))

func _on_fx_draw() -> void:
	var ci: CanvasItem = fx
	if not has_bg:
		ci.draw_colored_polygon(ring(BAND), Color(0.72, 0.25, 0.22))
		ci.draw_colored_polygon(ring(-BAND), Color(0.20, 0.45, 0.22))
		ci.draw_polyline(ring(BAND), Color(1, 1, 1, 0.9), 2.0)
		ci.draw_polyline(ring(-BAND), Color(1, 1, 1, 0.9), 2.0)
		ci.draw_polyline(ring(-1.5), Color(1, 1, 1, 0.85), 2.0)
		ci.draw_polyline(ring(1.5), Color(1, 1, 1, 0.85), 2.0)
		var fw := Color(1, 1, 1, 0.9)
		ci.draw_rect(mrect(-52.5, -30, 52.5, 30), fw, false, 2.0)
		ci.draw_line(CENTER + Vector2(0, -30) * PX, CENTER + Vector2(0, 30) * PX, fw, 2.0)
		ci.draw_circle(CENTER, 9.15 * PX, fw, false, 2.0)
		ci.draw_circle(CENTER, 1.0 * PX, fw)
		ci.draw_rect(mrect(-52.5, -20.16, -36.0, 20.16), fw, false, 2.0)
		ci.draw_rect(mrect(36.0, -20.16, 52.5, 20.16), fw, false, 2.0)
		ci.draw_rect(mrect(-52.5, -9.16, -47.0, 9.16), fw, false, 2.0)
		ci.draw_rect(mrect(47.0, -9.16, 52.5, 9.16), fw, false, 2.0)
		ci.draw_line(track_pos(S0, -BAND), track_pos(S0, BAND), Color.WHITE, 4.0)
	if run_index >= 19:
		# 训练区：沿内道弧线铺红色半透明带（不再用直线弦切弯道）
		var zpts := PackedVector2Array()
		var zs := sports_zone_s
		while zs <= sports_zone_s + ZONE_LEN:
			zpts.append(track_pos(S0 + zs, lane_offs[0]))
			zs += 4.0
		zpts.append(track_pos(S0 + sports_zone_s + ZONE_LEN, lane_offs[0]))
		ci.draw_polyline(zpts, Color(1, 0.2, 0.2, 0.28), LANE_W * PX * 0.9)
		ci.draw_polyline(zpts, Color(1, 0.2, 0.2, 0.55), 2.0)
		var zl := track_pos(S0 + sports_zone_s, lane_offs[0]) + Vector2(-14, -26)
		ci.draw_string(ThemeDB.fallback_font, zl, "训练区", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.85, 0.85))
	# 臭臭绿圈预pass：先画圈再画人，圈在人物图层下
	for n in npcs:
		if n.type == "stinky":
			var sc := track_pos(S0 + float(n.s), lane_offs[int(n.lane)])
			ci.draw_circle(sc, 12.0 * PX, Color(0.5, 0.8, 0.3, 0.10))
			ci.draw_circle(sc, 12.0 * PX, Color(0.5, 0.8, 0.3, 0.55), false, 2.0)
	for n in npcs:
		var nc := track_pos(S0 + float(n.s), lane_offs[int(n.lane)])
		match n.type:
			"walker":
				if walker_tex:
					# 2x2 共4帧走路图，按移动方向切换四方向；净高与主角统一64px
					var off_w: float = lane_offs[int(n.lane)]
					var tw := track_pos(S0 + float(n.s) + 2.0, off_w) - track_pos(S0 + float(n.s) - 2.0, off_w)
					var wdir := "down"
					if absf(tw.x) >= absf(tw.y):
						wdir = "right" if tw.x > 0 else "left"
					else:
						wdir = "down" if tw.y > 0 else "up"
					var ws: Texture2D = walker_sheets.get(wdir, walker_tex)
					var cxw: float = walker_meta.get(wdir, 17.0)
					var k := 64.0 / 30.0
					var fr := int(float(n.get("anim", 0.0))) % 4
					var dw := 32.0 * k
					ci.draw_texture_rect_region(ws, Rect2(nc.x - cxw * k, nc.y + 12.0 - 31.0 * k, dw, dw), Rect2((fr % 2) * 32, (fr / 2) * 32, 32, 32))
				else:
					ci.draw_circle(nc, 9.0, Color(0.6, 0.6, 0.6))
			"jogger": draw_npc(ci, nc, "jogger", npc_dir(n), float(n.get("anim", 0.0)))
			"cyclist":
				if cyc_tex:
					var cdir2 := npc_dir(n)
					var ctex: Texture2D = cyc_sheets.get(cdir2, cyc_tex)
					var cm: Dictionary = cyc_meta.get(cdir2, {"k": 2.0, "cx": 14.5, "by": 34.0})
					var ck: float = cm.k
					var cfw := ctex.get_width() / 2.0
					var cfh := ctex.get_height()
					var fr2 := int(float(n.get("anim", 0.0))) % 2
					ci.draw_texture_rect_region(ctex, Rect2(nc.x - float(cm.cx) * ck, nc.y + 12.0 - float(cm.by) * ck, cfw * ck, cfh * ck), Rect2(fr2 * cfw, 0, cfw, cfh))
				else:
					ci.draw_circle(nc, 9.0, Color(1.0, 0.6, 0.1))
			"couple":
				# 一人一道：并排走，各占一条跑道
				var ca := track_pos(S0 + float(n.s), lane_offs[int(n.lane)])
				var cb := track_pos(S0 + float(n.s), lane_offs[int(n.lane) + 1])
				var cdir := npc_dir(n)
				draw_npc(ci, ca, "couple_a", cdir, float(n.get("anim", 0.0)))
				draw_npc(ci, cb, "couple_b", cdir, float(n.get("anim", 0.0)) + 2.0)
				if n.kiss and heart_tex:
					var hm := (ca + cb) / 2.0
					if not couple_near().is_empty() and float(n.s) == float(couple_near().get("s", -1.0)):
						var bp2 := hm + Vector2(-56, -112)
						ci.draw_rect(Rect2(bp2, Vector2(112, 24)), Color(1, 1, 1, 0.92))
						ci.draw_string(ThemeDB.fallback_font, bp2 + Vector2(8, 17), "按 E 介入亲嘴！", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.1, 0.3))
					var bob := sin(float(n.get("anim", 0.0)) * 2.0) * 2.0
					var hw := 26.0
					var hh := hw * heart_tex.get_height() / heart_tex.get_width()
					ci.draw_texture_rect(heart_tex, Rect2(hm.x - hw / 2.0, hm.y - 81.0 + bob, hw, hh), false)
			"sports": draw_npc(ci, nc, "sports", npc_dir(n), float(n.get("anim", 0.0)))
			"shouter":
				draw_npc(ci, nc, "shouter", npc_dir(n), 0.0)
				var ps_sh := player_s()
				if ps_sh > sports_zone_s - 70.0 and ps_sh < sports_zone_s + ZONE_LEN:
					var bp := nc + Vector2(-52, -86)
					ci.draw_rect(Rect2(bp, Vector2(104, 24)), Color(1, 1, 1, 0.92))
					ci.draw_string(ThemeDB.fallback_font, bp + Vector2(8, 17), "不要跑内道！", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.1, 0.1))
			"stinky":
				draw_npc(ci, nc, "stinky", npc_dir(n), float(n.get("anim", 0.0)))
	for i in 3:
		if not point_done[i]:
			var mp := track_pos(S0 + POINTS[i], lane_offs[1])
			if flag_tex:
				var fwf: float = flag_tex.get_width() / 4.0
				var fhf: float = flag_tex.get_height()
				var fh := 56.0
				var fww := fwf / fhf * fh
				var frf := int(Time.get_ticks_msec() * 0.006) % 4
				ci.draw_texture_rect_region(flag_tex, Rect2(mp.x - fww * 0.184, mp.y + 6.0 - fh, fww, fh), Rect2(frf * fwf, 0, fwf, fhf))
			else:
				ci.draw_circle(mp, 9.0, Color(1, 0.85, 0.2, 0.9))
	for i in 3:
		var dc := Vector2(1180 + i * 26, 70)
		ci.draw_circle(dc, 10.0, Color(0.8, 0.2, 0.2) if i < dango else Color(0.3, 0.3, 0.3, 0.6))
	ci.draw_line(Vector2(1170, 70), Vector2(1242, 70), Color(0.6, 0.4, 0.2), 3.0)
	for i in 27:
		var bc := Vector2(316 + i * 24, 36)
		ci.draw_circle(bc, 7.0, Color(0.85, 0.3, 0.25) if i < valid_count else Color(0.35, 0.35, 0.35, 0.5))
	ci.draw_line(Vector2(308, 36), Vector2(972, 36), Color(0.6, 0.4, 0.2), 2.0)
	var c := track_pos(S0 + dist, lane_off(lane_f))
	if stinky:
		ci.draw_circle(c, 20.0, Color(0.5, 0.8, 0.3, 0.25))
	if bike_on and bike_sheets.size() == 4:
		# 主角骑车四方向两帧：车轮底对齐跑道，尺寸与骑车NPC一致
		var bdir := player_dir()
		var btex: Texture2D = bike_sheets.get(bdir, bike_sheets["down"])
		var bm: Dictionary = bike_meta.get(bdir, {"k": 2.0, "cx": 8.0, "by": 36.0})
		var bk: float = bm.k
		var bfw := btex.get_width() / 2.0
		var bfh := btex.get_height()
		var bfr := int(char_anim_t) % 2
		var btint := Color(0.72, 1.12, 0.72) if stinky else Color.WHITE
		# 侧视图原生朝左：右行时水平翻转
		var bflip := -1.0 if bdir == "right" else 1.0
		ci.draw_set_transform(c, 0.0, Vector2(bflip, 1.0))
		ci.draw_texture_rect_region(btex, Rect2(-float(bm.cx) * bk, 12.0 - float(bm.by) * bk, bfw * bk, bfh * bk), Rect2(bfr * bfw, 0, bfw, bfh), btint)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif char_tex:
		# 四方向精灵图：down正面 / up背面 / left左侧 / right右侧，按移动方向切换
		var sheet: Texture2D = char_sheets.get(player_dir(), char_sheets["down"])
		var fr := int(char_anim_t) % 4
		var fw := sheet.get_width() / 4.0
		var fh := sheet.get_height()
		var k := 64.0 / fh   # 人物净高统一64px，脚底对齐跑道
		var dw := fw * k
		var tint := Color(0.72, 1.12, 0.72) if stinky else Color.WHITE  # 没洗澡：皮肤泛绿
		ci.draw_texture_rect_region(sheet, Rect2(c.x - dw / 2.0, c.y + 12.0 - 64.0, dw, 64.0), Rect2(fr * fw, 0, fw, fh), tint)
	else:
		ci.draw_circle(c, 12.0, Color(0.95, 0.85, 0.3))
	if object_left > 0.0:
		draw_npc(ci, c + Vector2(20, 0), "couple_b", player_dir(), char_anim_t)
# ---------- 事件层 ----------
func player_dir() -> String:
	var a := track_pos(S0 + dist + 2.0, lane_off(lane_f)) - track_pos(S0 + dist - 2.0, lane_off(lane_f))
	if absf(a.x) > absf(a.y):
		return "right" if a.x > 0 else "left"
	return "down" if a.y > 0 else "up"

func npc_dir(n: Dictionary) -> String:
	var off: float = lane_offs[int(n.lane)]
	var t := track_pos(S0 + float(n.s) + 2.0, off) - track_pos(S0 + float(n.s) - 2.0, off)
	if absf(t.x) >= absf(t.y):
		return "right" if t.x > 0 else "left"
	return "down" if t.y > 0 else "up"

func load_npc_set(type: String, prefix: String) -> void:
	var d := {}
	d["down"] = load("res://assets/art/char/" + prefix + "_front.png")
	d["up"] = load("res://assets/art/char/" + prefix + "_back.png")
	d["left"] = load("res://assets/art/char/" + prefix + "_left.png")
	d["right"] = load("res://assets/art/char/" + prefix + "_right.png")
	npc_sheets[type] = d
	# 帧内人物水平中心；脚底统一 y=32
	npc_meta[type] = {"down": 16.0, "up": 16.0, "left": 16.75, "right": 15.25}

func draw_npc(ci: CanvasItem, at: Vector2, type: String, dir: String, anim: float) -> void:
	if not npc_sheets.has(type):
		ci.draw_circle(at, 9.0, Color(0.6, 0.6, 0.6))
		return
	var tex: Texture2D = npc_sheets[type].get(dir, npc_sheets[type]["down"])
	var cx: float = npc_meta[type].get(dir, 16.0)
	var k := 64.0 / 30.0   # 与主角/女孩同一像素比例
	var fr := int(anim) % 4
	var dw := 32.0 * k
	ci.draw_texture_rect_region(tex, Rect2(at.x - cx * k, at.y + 12.0 - 32.0 * k, dw, dw), Rect2((fr % 2) * 32, (fr / 2) * 32, 32, 32))

func player_s() -> float:
	return fposmod(dist, LAP_M)

func spawn_npcs() -> void:
	npcs = []
	if not npcs_enabled:
		return
	var tier := 1
	if run_index >= 19:
		tier = 3
	elif run_index >= 10:
		tier = 2
	# 走路NPC全图只允许一个
	npcs.append({"type": "walker", "s": randf() * LAP_M, "lane": randi() % 3, "speed": 1.5, "dodged": false, "hit_cd": 0.0, "anim": 0.0})
	npcs.append({"type": "jogger", "s": randf() * LAP_M, "lane": randi() % 3, "speed": 6.0, "hit_cd": 0.0, "dodged": false})
	npcs.append({"type": "cyclist", "s": fposmod(player_s() - 60.0, LAP_M), "lane": randi() % 3, "speed": 22.0, "passed": false})
	if tier >= 2:
		var cl := randi() % 2
		npcs.append({"type": "couple", "s": randf() * LAP_M, "lane": cl, "speed": 1.2, "kiss": true, "dodged": false, "intervened": false})  # 12/12：亲嘴保底出现，保证爱心与介入成就玩得到
	if tier >= 3:
		npcs.append({"type": "sports", "s": sports_zone_s + 30.0, "lane": 0, "speed": 0.0})
		npcs.append({"type": "shouter", "s": sports_zone_s - 40.0, "lane": 0, "speed": 0.0})
	var stinky_n := maxi(0, 2 - stinky_reduce_stacks)
	for i in stinky_n:
		npcs.append({"type": "stinky", "s": randf() * LAP_M, "lane": randi() % 3, "speed": 1.5, "dodged": false})

func block_speed(sp: float) -> float:
	var ps := player_s()
	for n in npcs:
		if n.type in ["walker", "couple", "stinky"]:
			var lanes := [int(n.lane)]
			if n.type == "couple":
				lanes.append(int(n.lane) + 1)
			if lanes.has(lane):
				var gap := fposmod(float(n.s) - ps, LAP_M)
				if gap < 8.0:
					sp = minf(sp, float(n.speed) + 0.5)
	return sp

func aura_factor() -> float:
	var ps := player_s()
	for n in npcs:
		if n.type == "stinky":
			var gap := fposmod(float(n.s) - ps, LAP_M)
			var dg := minf(gap, LAP_M - gap)
			if dg < 12.0 and absi(int(n.lane) - lane) <= 1:
				return AURA_MULT
	return 1.0

func npc_lanes(n: Dictionary) -> Array:
	var ls := [int(n.lane)]
	if n.type == "couple":
		ls.append(int(n.lane) + 1)
	return ls

func update_npcs(delta: float) -> void:
	var ps := player_s()
	if event_window > 0.0:
		event_window -= delta
		if event_window <= 0.0:
			event_cyclist = {}
	for n in npcs:
		# NPC 之间也会躲/超：同车道前方近距有更慢者→变道超车，无空道→跟速不穿透
		var eff := float(n.speed)
		if n.type in ["walker", "jogger", "cyclist", "stinky"]:
			var ahead_npc := {}
			var ahead_gap := 999.0
			for m in npcs:
				if m == n or not npc_lanes(m).has(int(n.lane)):
					continue
				var g := fposmod(float(m.s) - float(n.s), LAP_M)
				if g > 0.0 and g < 12.0 and g < ahead_gap:
					ahead_gap = g
					ahead_npc = m
			if not ahead_npc.is_empty() and float(n.speed) > float(ahead_npc.speed):
				var changed := false
				for dl: int in [-1, 1]:
					var nl: int = int(n.lane) + dl
					if nl < 0 or nl > 2:
						continue
					var free := true
					for m in npcs:
						if m == n or not npc_lanes(m).has(nl):
							continue
						var g2 := fposmod(float(m.s) - float(n.s), LAP_M)
						if minf(g2, LAP_M - g2) < 14.0:
							free = false
							break
					if free:
						n.lane = nl
						changed = true
						break
				if not changed:
					eff = float(ahead_npc.speed)
		# 从后方接近主角的更快NPC：变道超主角，无空道则跟速不撞
		if n.type in ["cyclist", "jogger"] and float(n.speed) > speed_now():
			var gb := fposmod(ps - float(n.s), LAP_M)
			if gb > 0.0 and gb < 10.0 and npc_lanes(n).has(lane):
				var changed2 := false
				for dl2: int in [-1, 1]:
					var nl2: int = int(n.lane) + dl2
					if nl2 < 0 or nl2 > 2 or nl2 == lane:
						continue
					var free2 := true
					for m in npcs:
						if m == n or not npc_lanes(m).has(nl2):
							continue
						var g3 := fposmod(float(m.s) - float(n.s), LAP_M)
						if minf(g3, LAP_M - g3) < 14.0:
							free2 = false
							break
					if free2:
						n.lane = nl2
						changed2 = true
						break
				if not changed2:
					eff = speed_now()
		n.s = fposmod(float(n.s) + eff * delta, LAP_M)
		if n.type == "cyclist":
			n.anim = float(n.get("anim", 0.0)) + delta * 10.0
		if n.type == "walker":
			n.anim = float(n.get("anim", 0.0)) + delta * 6.0
		if n.type == "jogger":
			n.anim = float(n.get("anim", 0.0)) + delta * 10.0
		if n.type == "sports":
			n.anim = float(n.get("anim", 0.0)) + delta * 8.0
		if n.type in ["couple", "stinky"]:
			n.anim = float(n.get("anim", 0.0)) + delta * 5.0
		if n.has("hit_cd") and float(n.hit_cd) > 0.0:
			n.hit_cd = float(n.hit_cd) - delta
		var gap_ahead := fposmod(float(n.s) - ps, LAP_M)
		var gap_behind := fposmod(ps - float(n.s), LAP_M)
		if stinky and not bool(n.get("dodged", true)) and gap_ahead < 15.0:
			if n.type == "couple":
				var occ := [int(n.lane), int(n.lane) + 1]
				if occ.has(lane):
					var alt := 1 - int(n.lane)
					if not [alt, alt + 1].has(lane):
						n.lane = alt
						n.dodged = true
						say("臭臭生效：情侣整体换边躲你。")
			elif n.type in ["walker", "jogger"] and int(n.lane) == lane:
				n.lane = clampi(int(n.lane) + (1 if int(n.lane) < 2 else -1), 0, 2)
				n.dodged = true
				say("臭臭生效：对方主动变道躲你。")
		match n.type:
			"cyclist":
				if not bool(n.passed) and gap_ahead < 30.0 and gap_behind > 30.0:
					n.passed = true
					event_window = 3.0
					event_cyclist = n
			"jogger":
				if int(n.lane) == lane and gap_ahead < 6.0 and float(n.hit_cd) <= 0.0 and speed_now() > float(n.speed):
					n.hit_cd = 3.0
					hit("追尾慢跑者", REAR_STAM)
			"sports":
				if not warn_said and ps > sports_zone_s - 70.0 and ps < sports_zone_s:
					warn_said = true
					say("体育生喊话：不要跑内道！")
				if not zone_hit and lane == 0 and ps >= sports_zone_s and ps <= sports_zone_s + ZONE_LEN:
					zone_hit = true
					hit("被体育生撞伤", COLLIDE_STAM)

func hit(reason: String, stam: float) -> void:
	if shield:
		shield = false
		say("肌贴挡下：" + reason + "，肌贴报废。")
		return
	stamina = clampf(stamina - stam, 0.0, stamina_cap)
	stagger_t = 1.5
	AudioMan.play("thud")
	say(reason + "，精力-%.0f，踉跄！" % stam)
	if stamina <= 0.0:
		failed = true
		fail_reason = "瘫倒"
		pending_mile_gold = 0.0

func couple_near() -> Dictionary:
	var ps := player_s()
	for n in npcs:
		if n.type == "couple" and bool(n.kiss) and not bool(n.intervened):
			var gap := fposmod(float(n.s) - ps, LAP_M)
			var dg := minf(gap, LAP_M - gap)
			var adjacent := lane == int(n.lane) - 1 or lane == int(n.lane) + 2
			if dg < 12.0 and adjacent:
				return n
	return {}

func do_e() -> void:
	if event_window > 0.0 and not event_cyclist.is_empty():
		npcs.erase(event_cyclist)
		event_cyclist = {}
		event_window = 0.0
		security_summons += 1
		security_total += 1
		ui.cutscene.texture = cutscene_tex
		ui.cutscene_cap.text = "保安拦车成功！骑车妹：我车呢？保安：学分自己跑。"
		cutscene_t = 3.0
		if security_total >= 10 and not achievements.has("保安老熟人"):
			achievements.append("保安老熟人")
		stamina = clampf(stamina + 15.0, 0.0, stamina_cap)
		AudioMan.play("whistle")
		say("保安拦车成功，得瑟回精力+15。")
		if security_summons >= 3 and not achievements.has("保安之友"):
			achievements.append("保安之友")
		return
	var ps := player_s()
	for n in npcs:
		if n.type == "couple" and not bool(n.intervened):
			var gap := fposmod(float(n.s) - ps, LAP_M)
			var dg := minf(gap, LAP_M - gap)
			var adjacent := lane == int(n.lane) - 1 or lane == int(n.lane) + 2
			if dg < 12.0 and adjacent:
				n.intervened = true
				ui.cutscene.texture = cutscene_tex_couple
				if bool(n.kiss):
					ui.cutscene_cap.text = "介入成功！成就「燃冬主人公」到账，情侣：你谁啊？"
				else:
					ui.cutscene_cap.text = "情侣齐刷刷瞪了你一眼，你假装看风景。"
				cutscene_t = 3.0
				if bool(n.kiss):
					if not achievements.has("燃冬主人公"):
						achievements.append("燃冬主人公")
					say("你介入了亲嘴现场，成就「燃冬主人公」到账。")
				else:
					say("情侣齐刷刷瞪了你一眼，你假装看风景。")
				return
	say("E 了个寂寞：附近没有可交互对象。")

func debug_spawn(type: String, s: float, lane_i: int) -> Dictionary:
	if type == "walker":
		for e in npcs:
			if e.type == "walker":
				e.s = s
				e.lane = lane_i
				return e
	var n := {"type": type, "s": s, "lane": lane_i, "speed": 1.5, "dodged": false, "hit_cd": 0.0, "passed": false, "kiss": false, "intervened": false}
	npcs.append(n)
	return n
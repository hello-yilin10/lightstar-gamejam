extends Node2D
# P0+T04+T05+T06：田径场/答题/金币/效果题/双层串/恢复页/小卖部/道具/页面流转。数值 TUNING 占位。

const LAP_M := 400.0
const LIMIT_S := 120.0
const WARN_FAIL_S := 24.0
const SEMESTER_S := 5400.0     # 现实90分钟
const R_M := 36.5
const L_M := (400.0 - TAU * 36.5) / 2.0
const LANE_W := 3.0
const BAND := 4.5
const PX := 5.2
const CENTER := Vector2(480, 320)
const S0 := L_M / 2.0
const SPD := [5.0, 12.0, 16.0]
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
# TUNING 恢复动作：真实秒成本 / 精力回复
const RECOVERY := {"eat": [15.0, 40.0], "sleep": [40.0, 80.0], "cat": [10.0, 60.0], "shower_skip": [0.0, 0.0]}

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
var whole_count := 0
var cat_count := 0
var achievements := []
# 单局
var lane := 1
var lane_f := 1.0
var mode := 1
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
var cat_here := false
var recovery_used := {}
var debug_bike_present := false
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

func _ready() -> void:
	bank = load_bank()
	for i in 3:
		var idx := i
		q_opts[i].pressed.connect(func(): answer(["A", "B", "C"][idx]))
	q_continue.pressed.connect(continue_quiz)
	build_ui()
	show_page("title")

func build_ui() -> void:
	hud_semester = mk_label($HUD, "学期剩余 90'00\"", Vector2(400, 12), Vector2(560, 40), 20)
	# 标题页
	var t := mk_page("title")
	ui.title_card = mk_label(t, "【开场卡占位】本学期校园跑 KPI：27 次。90 分钟内补完，否则体育重修。", Vector2(60, 120), Vector2(840, 120), 26)
	mk_label(t, "校园跑「串」", Vector2(60, 50), Vector2(600, 60), 40)
	mk_label(t, "←→变道　↓走/跑　Shift冲刺　B自行车　O对象　1饮料　2肥皂　E交互　Esc面板　M静音　R重开", Vector2(60, 260), Vector2(860, 60), 18)
	mk_label(t, "字体：缝合像素字体 OFL-1.1 · 音乐音效免费库 · 主角场景 B/C 原创", Vector2(60, 560), Vector2(860, 40), 14)
	mk_button(t, "开始跑", Vector2(60, 340), Vector2(220, 56), start_run)
	# 单局结算页
	var s := mk_page("settle")
	ui.settle_head = mk_label(s, "", Vector2(60, 60), Vector2(840, 60), 28)
	ui.settle_body = mk_label(s, "", Vector2(60, 130), Vector2(840, 120), 20)
	ui.settle_quip = mk_label(s, "", Vector2(60, 260), Vector2(840, 60), 20)
	ui.buff_btns = []
	for i in 3:
		var k := i
		ui.buff_btns.append(mk_button(s, ["提速+10%（永久叠）", "耐力上限+10（永久叠）", "臭臭的人变少（永久叠）"][i], Vector2(60 + i * 290, 340), Vector2(270, 56), func(): apply_buff_choice(k)))
	mk_button(s, "继续 → 恢复", Vector2(60, 430), Vector2(240, 56), open_recovery)
	# 恢复页
	var r := mk_page("recovery")
	ui.rec_clock = mk_label(r, "", Vector2(60, 40), Vector2(840, 40), 22)
	ui.rec_head = mk_label(r, "局间恢复：每件事限一次；大表照流", Vector2(60, 80), Vector2(840, 40), 20)
	ui.rec_btns = {}
	var acts := [["eat", "吃饭 +40精力 / 15s"], ["sleep", "睡觉 +80精力 / 40s"], ["shower_skip", "今天不洗澡（下局臭）/ 0s"], ["cat", "撸猫 +60精力 / 10s"]]
	for i in acts.size():
		var a: Array = acts[i]
		ui.rec_btns[a[0]] = mk_button(r, a[1], Vector2(60 + (i % 2) * 440, 130 + (i / 2) * 64), Vector2(420, 56), func(): recovery_action(a[0]))
	mk_button(r, "硬扛接着跑 →", Vector2(60, 270), Vector2(240, 56), leave_recovery)
	ui.shop_head = mk_label(r, "小卖部（金币 %d）" % gold, Vector2(60, 350), Vector2(840, 40), 22)
	ui.shop_btns = {}
	var items := ["object", "bike", "shoes", "drink", "soap", "can", "tape"]
	for i in items.size():
		var it: String = items[i]
		ui.shop_btns[it] = mk_button(r, "%s %d币" % [ITEM_NAMES[it], PRICES[it]], Vector2(60 + (i % 4) * 220, 400 + (i / 4) * 64), Vector2(200, 56), func(): buy(it))
	ui.inv_label = mk_label(r, "", Vector2(60, 540), Vector2(860, 60), 16)
	# 学期结算页
	var se := mk_page("semester")
	ui.sem_head = mk_label(se, "", Vector2(60, 60), Vector2(840, 80), 30)
	ui.sem_body = mk_label(se, "", Vector2(60, 160), Vector2(840, 160), 20)
	ui.sem_quip = mk_label(se, "", Vector2(60, 340), Vector2(840, 60), 22)
	mk_button(se, "再来一学期", Vector2(60, 430), Vector2(240, 56), full_reset)
	mk_button(se, "回标题", Vector2(320, 430), Vector2(200, 56), func(): show_page("title"))
	# Esc 进度面板
	var e := mk_page("esc")
	ui.esc_body = mk_label(e, "", Vector2(60, 60), Vector2(840, 260), 20)
	mk_button(e, "继续跑", Vector2(60, 340), Vector2(200, 56), toggle_esc)
	ui.early_btn = mk_button(e, "提前结束学期", Vector2(280, 340), Vector2(240, 56), func(): confirm_early = true; refresh_esc())
	ui.early_confirm = mk_button(e, "不跑了？体育老师可看着你呢。确认交卷", Vector2(60, 410), Vector2(560, 56), func(): open_semester("early"))
	ui.early_confirm.visible = false

func mk_page(n: String) -> Panel:
	var layer := CanvasLayer.new()
	add_child(layer)
	var p := Panel.new()
	p.position = Vector2(0, 0)
	p.size = Vector2(960, 640)
	layer.add_child(p)
	layer.visible = false
	pages[n] = layer
	return p

func mk_label(parent: Node, text: String, pos: Vector2, size: Vector2, fsize: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", fsize)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Sans-serif"])
	l.add_theme_font_override("font", f)
	parent.add_child(l)
	return l

func mk_button(parent: Node, text: String, pos: Vector2, size: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Sans-serif"])
	b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func show_page(n: String) -> void:
	page = n
	for k in pages:
		pages[k].visible = (k == n)
	$HUD.visible = (n == "run")
	quiz_layer.visible = (n == "run" and quiz_open)
	if n == "recovery":
		refresh_recovery()
	if n == "esc":
		refresh_esc()

func perimeter() -> float:
	return LAP_M

func full_reset() -> void:
	semester_elapsed = 0.0; valid_count = 0; run_index = 0; gold = 0
	stamina = 100.0; stamina_cap = 100.0
	inventory = {"object": 0, "bike": 0, "shoes": 0, "drink": 0, "soap": 0, "can": 0, "tape": 0}
	speed_stacks = 0; cap_stacks = 0; stinky_reduce_stacks = 0
	neg_limp = false; neg_doubt = false; stinky_next = false
	whole_count = 0; cat_count = 0; achievements = []
	start_run()

func start_run() -> void:
	run_index += 1
	lane = 1; lane_f = 1.0; mode = 1; sprint = false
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
	bike_on = false; bike_rolled = false; bike_confiscated = false
	object_left = 0.0
	shield = false
	if inventory.tape > 0:
		inventory.tape -= 1
		shield = true
	point_done = [false, false, false]; dango = 0
	used_ids = []; quiz_open = false
	pending_mile_gold = 0.0; mile_acc = 0.0
	run_gold_start = gold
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
			say("车在保安处，学分在自己腿上。")
			return
	bike_on = true

func deploy_object() -> void:
	if inventory.object <= 0 or object_left > 0.0:
		return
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
		return BIKE_SPD
	var base: float = SPD[2] if (sprint and stamina > 0.0) else SPD[mode]
	return base * speed_mult

func simulate(delta: float) -> void:
	if finished or failed or quiz_open:
		return
	elapsed += delta
	semester_elapsed += delta
	var sp := speed_now()
	var idx := 2 if (sprint and stamina > 0.0) else mode
	var rate: float = STAM[idx]
	if object_left > 0.0 or bike_on:
		rate = 0.0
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
		"recovery":
			semester_elapsed += delta
			ui.rec_clock.text = "学期剩余 %s　精力 %.0f/%.0f　金币 %d" % [fmt_real(SEMESTER_S - semester_elapsed), stamina, stamina_cap, gold]
			if semester_elapsed >= SEMESTER_S:
				open_semester("auto")
	_refresh_hud()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and page == "run" and not quiz_open:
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
			KEY_R: start_run()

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

func open_settle() -> void:
	var valid := finished and dango == 3
	if valid:
		valid_count += 1
	var whole := dango == 3
	if whole:
		whole_count += 1
		if whole_count >= 5 and not achievements.has("整串大师"):
			achievements.append("整串大师")
	ui.settle_head.text = "有效校园跑！" if valid else "本次无效：" + fail_reason
	ui.settle_body.text = "打卡 %d/3　本局金币 +%d　学期 %d/27\n用时 %s（要求 2'11\"~10'00\"）" % [dango, gold - run_gold_start, valid_count, game_time_str()]
	ui.settle_quip.text = "整串！三丸子全对，选一个永久buff。" if whole else ("差一点，丸子没串满。" if finished else "跑步部说：下次记得打卡。")
	for b in ui.buff_btns:
		b.visible = whole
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
	say("买到%s，背包+1。" % ITEM_NAMES[it])
	refresh_recovery()

func leave_recovery() -> void:
	start_run()

func open_semester(reason: String) -> void:
	var grad := valid_count >= 27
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
	ui.sem_body.text = "有效校园跑 %d / 27（%.0f%%）\n整串 %d 次　金币余 %d\n成就：%s\n%s" % [
		valid_count, valid_count / 27.0 * 100.0, whole_count, gold,
		"、".join(achievements) if achievements.size() > 0 else "（暂无）",
		"（提前交卷）" if reason == "early" else ""]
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
			if s.begins_with("A ") or s.begins_with("A\t"):
				q.opts = parse_opts(s)
			elif s.begins_with("正确"):
				var cm := RegEx.create_from_string("([A-C])").search(s)
				if cm:
					q.correct = cm.get_string(1)
				var ai := s.find("解析：")
				if ai >= 0:
					q.analysis = s.substr(ai + 3).strip_edges()
			elif s.begins_with("解析"):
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
			apply_effect(current_q.effects.get(letter, {}))
			var e: Dictionary = current_q.effects.get(letter, {})
			q_review.text = "打卡成功！效果：" + effect_summary(e) + "。" + current_q.analysis_letters.get(letter, current_q.analysis)
		else:
			gold += 10
			q_review.text = "打卡成功！" + current_q.analysis
		if quiz_point >= 0:
			point_done[quiz_point] = true
			dango += 1
	else:
		stamina = clampf(stamina - WRONG_STAM, 0.0, stamina_cap)
		elapsed += WRONG_TIME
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

func _refresh_hud() -> void:
	hud_time.text = "用时 " + game_time_str() + "　要求 2'11\"~10'00\""
	hud_dist.text = "进度 %.0f / %.0f m（%.2f 圈）" % [dist, run_target_m, dist / LAP_M]
	hud_stam.text = "精力 %.0f / %.0f" % [stamina, stamina_cap]
	hud_stam.add_theme_color_override("font_color", Color(1, 0.25, 0.25) if stamina < 20.0 else Color.WHITE)
	hud_gold.text = "金币 %d" % gold
	hud_semester.text = "学期剩余 " + fmt_real(SEMESTER_S - semester_elapsed)
	var st: String = "状态：" + ("对象代跑" if object_left > 0 else ("自行车" if bike_on else ("冲刺" if sprint and stamina > 0 else ("走" if mode == 0 else "跑")))) + "　道：" + ["内", "中", "外"][lane] + "　串：%d/3" % dango
	if stinky:
		st += "　臭臭"
	if msg != "":
		st += "　" + msg
	hud_state.text = st
	var keys := "←→变道　↓走/跑　Shift冲刺　Esc面板　R重开"
	if inventory.bike > 0 and not bike_confiscated:
		keys += "　B自行车"
	if inventory.object > 0:
		keys += "　O对象"
	if inventory.drink > 0:
		keys += "　1饮料"
	if inventory.soap > 0:
		keys += "　2肥皂"
	hud_keys.text = keys
	hud_warn.visible = warning
	hud_warn.modulate = Color(1, 0.3, 0.3) if int(elapsed * 4) % 2 == 0 else Color(1, 0.6, 0.6)
	if finished:
		hud_state.text = "完赛！"
	elif failed:
		hud_state.text = "本次无效：" + fail_reason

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
	draw_colored_polygon(ring(BAND), Color(0.72, 0.25, 0.22))
	draw_colored_polygon(ring(-BAND), Color(0.20, 0.45, 0.22))
	draw_polyline(ring(BAND), Color(1, 1, 1, 0.9), 2.0)
	draw_polyline(ring(-BAND), Color(1, 1, 1, 0.9), 2.0)
	draw_polyline(ring(-1.5), Color(1, 1, 1, 0.85), 2.0)
	draw_polyline(ring(1.5), Color(1, 1, 1, 0.85), 2.0)
	var fw := Color(1, 1, 1, 0.9)
	draw_rect(mrect(-52.5, -30, 52.5, 30), fw, false, 2.0)
	draw_line(CENTER + Vector2(0, -30) * PX, CENTER + Vector2(0, 30) * PX, fw, 2.0)
	draw_circle(CENTER, 9.15 * PX, fw, false, 2.0)
	draw_circle(CENTER, 1.0 * PX, fw)
	draw_rect(mrect(-52.5, -20.16, -36.0, 20.16), fw, false, 2.0)
	draw_rect(mrect(36.0, -20.16, 52.5, 20.16), fw, false, 2.0)
	draw_rect(mrect(-52.5, -9.16, -47.0, 9.16), fw, false, 2.0)
	draw_rect(mrect(47.0, -9.16, 52.5, 9.16), fw, false, 2.0)
	draw_line(track_pos(S0, -BAND), track_pos(S0, BAND), Color.WHITE, 4.0)
	for i in 3:
		if not point_done[i]:
			var mp := track_pos(S0 + POINTS[i], 0.0)
			draw_circle(mp, 9.0, Color(1, 0.85, 0.2, 0.9))
			draw_string(ThemeDB.fallback_font, mp + Vector2(-8, -14), "卡", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	for i in 3:
		var dc := Vector2(880 + i * 26, 60)
		draw_circle(dc, 10.0, Color(0.8, 0.2, 0.2) if i < dango else Color(0.3, 0.3, 0.3, 0.6))
	draw_line(Vector2(870, 60), Vector2(942, 60), Color(0.6, 0.4, 0.2), 3.0)
	# 大串签 27 颗
	for i in 27:
		var bc := Vector2(200 + i * 21, 100)
		draw_circle(bc, 7.0, Color(0.85, 0.3, 0.25) if i < valid_count else Color(0.35, 0.35, 0.35, 0.5))
	draw_line(Vector2(192, 100), Vector2(766, 100), Color(0.6, 0.4, 0.2), 2.0)
	var off := (lane_f - 1.0) * LANE_W
	var c := track_pos(S0 + dist, off)
	if stinky:
		draw_circle(c, 20.0, Color(0.5, 0.8, 0.3, 0.25))
	draw_circle(c, 12.0, Color(0.95, 0.85, 0.3) if not bike_on else Color(0.4, 0.7, 1.0))
	draw_circle(c, 12.0, Color(0.2, 0.2, 0.2), false, 2.0)
	if object_left > 0.0:
		draw_circle(c + Vector2(18, 0), 10.0, Color(1.0, 0.6, 0.8))
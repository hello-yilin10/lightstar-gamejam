extends SceneTree
var failures := 0
func check(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else:
		failures += 1
		print("FAIL: ", msg)

func _initialize() -> void:
	var s = load("res://scenes/main.tscn").instantiate()
	root.add_child(s)
	await process_frame
	s.npcs_enabled = false
	check(s.page == "title", "启动在标题页")
	s.start_run()
	s.checkpoints_enabled = false
	s.dango = 3
	s.point_done = [true, true, true]
	for i in 90:
		s._process(1.0)
		if s.page == "settle":
			break
	check(s.page == "settle" and s.valid_count == 1, "完赛进单局结算+有效跑计数")
	check(s.ui.buff_btns[0].visible, "整串触发buff三选一")
	s.apply_buff_choice(0)
	check(s.speed_stacks == 1, "选提速buff叠1层")
	s.open_recovery()
	check(s.page == "recovery", "结算后进恢复页")
	var st0: float = s.stamina
	s.recovery_action("eat")
	check(s.stamina > st0 and s.recovery_used.has("eat"), "吃饭回精力且记一次")
	var st1: float = s.stamina
	s.recovery_action("eat")
	check(s.stamina == st1, "同一恢复期吃饭不能两次")
	var tip_ok := true
	for it in s.ui.shop_btns:
		if String(s.ui.shop_btns[it].tooltip_text).is_empty():
			tip_ok = false
	check(tip_ok, "小卖部七件都有悬停效果说明")
	s.gold = 300
	s.buy("drink")
	check(s.inventory.drink == 1 and s.gold == 270, "小卖部买饮料扣币入背包")
	var sem_before_skip: float = s.semester_elapsed
	s.recovery_action("shower_skip")
	check(s.stinky_next, "不洗澡预备下局臭臭")
	s.leave_recovery()
	check(s.semester_elapsed == sem_before_skip, "选不洗澡则免扣洗澡时间")
	s.open_recovery()
	var sem_before_shower: float = s.semester_elapsed
	s.leave_recovery()
	check(s.semester_elapsed == sem_before_shower + 120.0, "默认洗澡扣现实120秒")
	s.open_recovery()
	s.recovery_action("shower_skip")
	s.leave_recovery()
	check(s.page == "run" and s.stinky, "进新局臭臭状态生效")
	check(s.hungry, "没吃饭进新局带饿")
	var st_h: float = s.stamina
	s.simulate(1.0)
	var drop_h: float = st_h - s.stamina
	s.open_recovery()
	s.recovery_action("eat")
	s.leave_recovery()
	check(not s.hungry, "吃过饭新局不饿")
	var st_e: float = s.stamina
	s.simulate(1.0)
	var drop_e: float = st_e - s.stamina
	check(drop_h > drop_e * 1.4, "饿局掉耐力明显快于吃饱局")
	s.open_recovery()
	s.recovery_action("shower_skip")
	s.leave_recovery()
	s.inventory.soap = 1
	s.use_soap()
	check(not s.stinky and s.inventory.soap == 0, "肥皂清除臭臭")
	s.inventory.bike = 1
	s.debug_bike_present = true
	s.toggle_bike()
	check(s.bike_confiscated and not s.bike_on, "保安30%在→没收本局禁用")
	s.toggle_bike()
	check(not s.bike_on, "没收后B键失效")
	s.bike_confiscated = false
	s.bike_on = true
	s.event_window = 3.0
	s.event_cyclist = {"type": "cyclist"}
	var sum0: int = s.security_summons
	s.do_e()
	check(s.security_summons == sum0 and s.event_window > 0.0, "自己骑行中不能叫保安抓骑车人")
	s.bike_on = false
	s.do_e()
	check(s.security_summons == sum0 + 1, "下车后E正常叫保安")
	s.event_window = 0.0
	s.event_cyclist = {}
	s.cutscene_t = 0.0
	s.inventory.object = 1
	s.deploy_object()
	check(s.object_left == 400.0, "对象代跑一圈400m")
	var d0: float = s.dist
	s._process(1.0)
	check(abs(s.dist - d0 - 14.0) < 0.01, "对象代跑速度14")
	s.toggle_esc()
	check(s.page == "esc", "Esc开进度面板")
	var sem0: float = s.semester_elapsed
	s._process(1.0)
	check(s.semester_elapsed == sem0, "Esc面板全停表")
	s.toggle_esc()
	s.open_semester("early")
	check(s.page == "semester" and s.ui.sem_head.text.contains("体育重修年"), "提前交卷进学期结算+分档称号")
	check(s.ui.sem_quip.text.contains("无人在意"), "失败总评语")
	# 静音开关与毕业演出
	var am: Node = root.get_node("/root/AudioMan")
	check(am.bgm_title != null, "标题页《主界面》mp3已加载")
	am.set_bgm_for("title")
	var t_stream: AudioStream = am.bgm.stream
	am.set_bgm_for("run")
	check(am.bgm.stream != t_stream, "标题页与跑页BGM切换")
	am.set_bgm_for("title")
	check(am.bgm.stream == t_stream, "切回标题页恢复《主界面》")
	s.toggle_mute()
	check(bool(am.muted), "M静音开关生效")
	s.toggle_mute()
	check(not bool(am.muted), "再按恢复声音")
	s.valid_count = 27
	s.open_semester("auto")
	s._process(1.0)
	check(s.ui.sem_skewer.text.contains("●"), "毕业演出串签逐颗点亮")
	check(s.ui.sem_head.text.contains("毕业快乐"), "毕业变体头文案")
	s.full_reset()
	check(s.page == "run" and s.valid_count == 0 and s.gold == 0, "再来一学期全重置")
	# 新成就五连
	s.open_recovery()
	for i in 5:
		s.leave_recovery()
		s.open_recovery()
	check(s.achievements.has("洗澡强迫症"), "连续5局默认洗澡得洗澡强迫症")
	s.gold = 200
	for i in 3:
		s.buy("can")
	check(s.achievements.has("猫罐头股东"), "买罐头3次得猫罐头股东")
	for i in 10:
		s.event_window = 3.0
		s.event_cyclist = {"type": "cyclist"}
		s.do_e()
	check(s.achievements.has("保安老熟人"), "累计拦车10次得保安老熟人")
	s.stinky = true
	s.hungry = true
	s.finished = true
	s.dango = 3
	s.open_settle()
	check(s.achievements.has("生化武器"), "臭臭跑完得生化武器")
	check(s.achievements.has("饿狼传说"), "饿着整串得饿狼传说")
	if failures == 0: print("ALL TESTS PASSED")
	else: print("TESTS FAILED: ", failures)
	quit(0 if failures == 0 else 1)
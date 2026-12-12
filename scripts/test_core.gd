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
	s.checkpoints_enabled = false
	# 跑：前进+耗精力
	s.simulate(1.0)
	check(s.dist > 11.0 and s.dist < 13.0, "跑速约12m/s")
	check(s.stamina < 100.0, "跑步耗精力")
	# 走：回精力
	s.toggle_walk()
	var before: float = s.stamina
	s.simulate(1.0)
	check(s.stamina > before, "走路回精力")
	# 变道
	s.change_lane(1)
	check(s.lane == 2, "变道到外道")
	s.change_lane(1)
	check(s.lane == 2, "外道再右不变")
	# 慢速警告：走路预计超上限 → 亮；持续24秒 → 失败
	s.reset()
	s.toggle_walk()
	s.simulate(1.0)
	check(s.warning, "走路触发慢速警告")
	for i in 25:
		s.simulate(1.0)
	check(s.failed and s.fail_reason == "慢速警告超时", "警告持续超24秒判失败")
	# 冲刺单键切换
	s.reset()
	s.toggle_sprint()
	check(s.sprint, "Shift单按进入冲刺")
	s.toggle_sprint()
	check(not s.sprint, "再按退出冲刺")
	s.sprint = true
	s.simulate(1.0)
	check(s.dist > 15.0, "冲刺约16m/s")
	# 完赛
	s.reset()
	for i in 84:
		s.simulate(1.0)
	check(s.finished, "84秒跑完1000m完赛")
	# 自行车恒快于跑/冲刺（含buff）
	s.speed_mult = 1.5
	s.sprint = true
	var sp_sprint: float = s.speed_now()
	s.bike_on = true
	check(s.speed_now() > sp_sprint, "满buff下自行车仍快于冲刺")
	s.bike_on = false
	s.sprint = false
	check(s.speed_now() < 20.0 * 1.5, "跑速低于自行车速")
	s.reset()
	s.bike_on = true
	var st0: float = s.stamina
	s.simulate(1.0)
	check(absf(st0 - s.stamina - 0.3) < 0.05, "骑车耗精0.3/秒")
	s.bike_on = false
	s.mode = 1
	st0 = s.stamina
	s.simulate(1.0)
	check(st0 - s.stamina > 0.5, "跑步耗精比骑车快")
	if failures == 0: print("ALL TESTS PASSED")
	else: print("TESTS FAILED: ", failures)
	quit(0 if failures == 0 else 1)

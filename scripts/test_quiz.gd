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
	check(s.bank.size() >= 34, "题库按块解析 >=34 题，实际 %d" % s.bank.size())
	var eff_count := 0
	for q in s.bank:
		if q.type == "effect":
			eff_count += 1
	check(eff_count == 7, "效果题 7 道")
	var missing := 0
	for q in s.bank:
		if q.type == "normal":
			for o in q.opts:
				if o.letter != q.correct and not q.quips.has(o.letter):
					missing += 1
	check(missing == 0, "所有普通题错项都有专属吐槽，缺 %d" % missing)
	# 游戏内计时从0'00"起、格式M'SS"
	check(s.game_time_str() == "0'00\"", "开局游戏时间0'00\"")
	s.simulate(10.0)
	check(s.game_time_str() == "0'50\"", "现实10s=游戏50s显示0'50\"")
	s.reset()
	# UI：要求旁注无"游戏时间"；精力<20红字
	s._refresh_hud()
	check(not s.hud_time.text.contains("游戏时间"), "用时要求旁注已去掉游戏时间")
	s.stamina = 15.0
	s._refresh_hud()
	check(s.hud_stam.get_theme_color("font_color") == Color(1, 0.25, 0.25), "精力低于20红字")
	s.stamina = 80.0
	s._refresh_hud()
	check(s.hud_stam.get_theme_color("font_color") == Color.WHITE, "精力恢复后回白字")
	s.reset()
	# 到第一个打卡点自动开题
	for i in 9:
		s.simulate(1.0)
	check(s.quiz_open, "100m 打卡点自动开题")
	s.force_question(1)
	var d0: float = s.dist
	s.simulate(1.0)
	check(s.dist == d0, "答题期间跑步暂停")
	# 答错：扣精力+加时+换题重答
	var wrong := "B"
	var st0: float = s.stamina
	var el0: float = s.elapsed
	var id0: int = s.current_q.id
	s.answer(wrong)
	check(s.stamina < st0 and s.elapsed > el0, "答错扣精力+加时")
	check(s.quiz_phase == "review", "答错进入解析面")
	check(s.q_review.text.begins_with("很遗憾，本次打卡无效"), "答错提示打卡无效")
	s.continue_quiz()
	check(s.quiz_open and s.current_q.id != id0, "换一题原地重答")
	# 答对：丸子+金币+关面板
	s.force_question(2)
	s.answer(s.current_q.correct)
	check(s.q_review.text.begins_with("打卡成功"), "答对提示打卡成功")
	s.continue_quiz()
	check(not s.quiz_open and s.dango == 1 and s.gold >= 10, "答对关面板+丸子+金币")
	# 效果题：任选即成功+效果生效
	s.force_question(6)
	s.quiz_open = true
	s.quiz_phase = "question"
	var cap0: float = s.stamina_cap
	s.answer("A")
	check(s.review_ok and s.stamina_cap == cap0 + 10.0, "效果题任选即成功+耐力上限+10")
	check(s.q_review.text.contains("效果：") and s.q_review.text.contains("耐力上限+10"), "效果题告知对应效果")
	s.continue_quiz()
	check(not s.quiz_open, "效果题答后关面板")
	# 效果题31B 金币+20
	var g0: int = s.gold
	s.force_question(31)
	s.quiz_open = true
	s.quiz_phase = "question"
	s.answer("B")
	check(s.gold == g0 + 20, "效果题金币+20 生效")
	if failures == 0: print("ALL TESTS PASSED")
	else: print("TESTS FAILED: ", failures)
	quit(0 if failures == 0 else 1)
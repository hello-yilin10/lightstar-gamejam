extends SceneTree
var failures := 0
func check(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else:
		failures += 1
		print("FAIL: ", msg)

func has_type(s, ty: String) -> bool:
	for n in s.npcs:
		if n.type == ty:
			return true
	return false

func _initialize() -> void:
	var s = load("res://scenes/main.tscn").instantiate()
	root.add_child(s)
	await process_frame
	s.checkpoints_enabled = false
	s.start_run()
	check(has_type(s, "cyclist") and not has_type(s, "couple") and not has_type(s, "sports"), "1-9关只有第一层事件")
	check(s.heart_tex != null, "亲嘴爱心图已加载")
	check(s.bike_sheets.size() == 4 and s.bike_sheets["right"] != null, "主角骑车四向精灵已加载")
	check(s.bike_sheets["left"] == s.bike_sheets["right"], "左右共用高分侧视图（清晰度/宽度一致）")
	check(s.flag_tex != null and int(s.flag_tex.get_width()) % 4 == 0, "打卡旗四帧图已加载")
	check(s.cyc_tex != null and int(s.cyc_tex.get_width()) % 2 == 0 and s.cyc_sheets.size() == 4, "骑车四方向两帧精灵图已加载")
	s.run_index = 12
	s.start_run()
	check(has_type(s, "couple") and not has_type(s, "sports"), "10-18关加情侣")
	var cp := {}
	for n in s.npcs:
		if n.type == "couple":
			cp = n
	check(bool(cp.kiss), "情侣保底亲嘴（爱心必现）")
	cp.s = fposmod(s.player_s() + 5.0, 400.0)
	cp.lane = 1
	s.lane = 0
	check(not s.couple_near().is_empty(), "贴近相邻道触发E介入提示")
	s.lane = 2
	check(s.couple_near().is_empty(), "隔两道不提示介入")
	s.run_index = 20
	s.start_run()
	check(has_type(s, "sports") and has_type(s, "shouter"), "19-27关加体育生+喊话")
	# 保安窗口
	s.run_index = 1
	s.start_run()
	var cyc: Dictionary = s.debug_spawn("cyclist", fposmod(s.player_s() - 10.0, 400.0), s.lane)
	cyc.speed = 22.0
	for i in 20:
		s.simulate(0.2)
		if s.event_window > 0.0:
			break
	check(s.event_window > 0.0, "骑车超车触发3秒E窗口")
	var st0: float = s.stamina
	s.do_e()
	check(s.security_summons == 1 and s.stamina > st0 and not s.npcs.has(cyc), "E召唤保安拦车+回精力")
	check(s.cutscene_t > 0.0, "拦车成功触发情景插图")
	check(s.ui.cutscene_frame.texture != null, "插图外框（素材库clipboard卡）已加载")
	var d_cut: float = s.dist
	s._process(0.5)
	check(s.dist == d_cut, "插图期间跑步暂停")
	# 体育生撞伤
	s.run_index = 20
	s.start_run()
	s.lane = 0
	s.dist = s.sports_zone_s + 5.0
	var st1: float = s.stamina
	s.simulate(0.1)
	check(s.zone_hit and s.stamina < st1 - 20.0 and s.stagger_t > 0.0, "内道训练段撞伤重扣+踉跄")
	# 肌贴挡一次（移除慢跑者避免随机追尾抢盾）
	s.start_run()
	s.inventory.tape = 1
	s.start_run()
	s.npcs = s.npcs.filter(func(n): return n.type != "jogger")
	check(s.shield, "肌贴开局自动挂盾")
	s.lane = 0
	s.dist = s.sports_zone_s + 5.0
	var st2: float = s.stamina
	s.simulate(0.1)
	check(not s.shield and absf(s.stamina - st2) < 0.5, "肌贴挡下撞伤不扣精力")
	# 臭光环
	s.start_run()
	s.debug_spawn("stinky", fposmod(s.player_s() + 5.0, 400.0), s.lane)
	var st3: float = s.stamina
	s.simulate(1.0)
	check(st3 - s.stamina > 1.0, "臭光环内耗精加速")
	# 情侣介入成就
	s.run_index = 12
	s.start_run()
	for n in s.npcs:
		if n.type == "couple":
			n.kiss = true
			n.s = fposmod(s.player_s() + 5.0, 400.0)
			n.lane = 1
	s.lane = 0
	s.do_e()
	check(s.achievements.has("燃冬主人公"), "介入亲嘴得燃冬主人公")
	check(s.cutscene_t > 0.0 and s.ui.cutscene.texture == s.cutscene_tex_couple, "介入触发情侣插图")
	# 臭玩家躲行（清空随机NPC排除干扰）
	s.start_run()
	s.npcs = []
	s.stinky = true
	var w: Dictionary = s.debug_spawn("walker", fposmod(s.player_s() + 10.0, 400.0), s.lane)
	s.simulate(0.1)
	check(bool(w.dodged) and int(w.lane) != s.lane, "臭臭时占道NPC变道躲你")
	var j: Dictionary = s.debug_spawn("jogger", fposmod(s.player_s() + 10.0, 400.0), s.lane)
	j.dodged = false
	s.simulate(0.1)
	check(bool(j.dodged) and int(j.lane) != s.lane, "臭臭时慢跑者也会变道躲你")
	# NPC 互躲：同车道快追慢→变道或跟速，不穿透
	s.npcs_enabled = true
	s.run_index = 1
	s.start_run()
	s.npcs = []
	var slow: Dictionary = s.debug_spawn("walker", 100.0, 1)
	var fast: Dictionary = s.debug_spawn("jogger", 95.0, 1)
	fast.speed = 6.0
	for i in 30:
		s.update_npcs(0.1)
	var gap := fposmod(float(slow.s) - float(fast.s), 400.0)
	var same_lane := int(slow.lane) == int(fast.lane)
	check((not same_lane) or gap >= 4.0, "NPC快车不穿透慢车（变道或保持车距）")
	# SFX 响度统一（峰值0.5±5%）
	var am = root.get_node("/root/AudioMan")
	var loud_ok := true
	for sn in ["ding", "buzz", "coin", "fanfare", "sad", "thud", "purr", "whistle", "alarm"]:
		var d: PackedByteArray = am.streams[sn].data
		var pk := 0
		for i in d.size() / 2:
			pk = maxi(pk, absi(d.decode_s16(i * 2)))
		if absf(pk / 32767.0 - 0.5) > 0.05:
			loud_ok = false
	check(loud_ok, "SFX响度统一峰值0.5")
	# 臭臭光环范围：±12m且邻道内×1.8，超出×1.0
	s.npcs = []
	s.stinky = false
	var stk: Dictionary = s.debug_spawn("stinky", fposmod(s.player_s() + 8.0, 400.0), s.lane)
	check(s.aura_factor() > 1.0, "光环内耗精×1.8")
	stk.s = fposmod(s.player_s() + 20.0, 400.0)
	check(s.aura_factor() == 1.0, "超出12m无光环")
	stk.s = fposmod(s.player_s() + 8.0, 400.0)
	s.lane = 0
	stk.lane = 2
	check(s.aura_factor() == 1.0, "隔两道无光环")
	# 后方快车躲主角：变道或跟速
	s.npcs = []
	s.lane = 1
	var cyc2: Dictionary = s.debug_spawn("cyclist", fposmod(s.player_s() - 6.0, 400.0), 1)
	cyc2.speed = 22.0
	for i in 20:
		s.update_npcs(0.1)
	var gb2 := fposmod(s.player_s() - float(cyc2.s), 400.0)
	check(int(cyc2.lane) != 1 or gb2 >= 4.0, "后方骑车NPC变道躲主角或保持车距")
	if failures == 0: print("ALL TESTS PASSED")
	else: print("TESTS FAILED: ", failures)
	quit(0 if failures == 0 else 1)
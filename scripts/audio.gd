extends Node
# 音频接口 T14：占位合成音（正弦/噪声），正式 BGM/音效走免费库替换；自录语音留接口。
var muted := false
var streams := {}
var players := []
var bgm: AudioStreamPlayer
var bgm_title: AudioStream = null
var bgm_run: AudioStream = null

func _ready() -> void:
	# 打卡成功音：用户提供视频原声（1.56s），替代刺耳合成叮
	var ck = load("res://assets/audio/sfx_checkin.wav")
	streams["ding"] = ck if ck else tone(880.0, 0.12, 0.5)
	streams["buzz"] = tone(160.0, 0.25, 0.5)
	streams["coin"] = tone(880.0, 0.08, 0.4)
	streams["fanfare"] = melody([392, 494, 587, 784], 0.12)
	streams["sad"] = melody([392, 330, 262], 0.18)
	streams["thud"] = noise(0.15, 0.6)
	streams["purr"] = noise(0.6, 0.25)
	streams["whistle"] = melody([1000, 750], 0.09)  # 柔和双音哨
	streams["alarm"] = tone(520.0, 0.12, 0.25)  # 慢速警告柔化
	streams["bgm"] = melody([392, 440, 494, 440, 392, 330, 392, 440], 0.25)
	streams["bgm"].loop_mode = AudioStreamWAV.LOOP_FORWARD
	streams["bgm"].loop_end = loop_frames(streams["bgm"])
	var web := OS.has_feature("web")
	var ts = load("res://assets/audio/bgm_title.ogg") if web else load("res://assets/audio/bgm_title_norm.wav")
	if ts:
		set_loop(ts)
		bgm_title = ts
	var rs = load("res://assets/audio/bgm_run.ogg") if web else load("res://assets/audio/bgm_run_norm.wav")
	if rs:
		set_loop(rs)
		bgm_run = rs
	# 响度统一：所有SFX峰值归一到0.5；高音/噪声类先低通柔化
	for sn in ["ding", "buzz", "coin", "fanfare", "sad", "thud", "purr", "whistle", "alarm"]:
		var st: AudioStreamWAV = streams[sn]
		if st.format != AudioStreamWAV.FORMAT_16_BITS:
			continue  # 压缩格式不做PCM处理，避免损坏播放
		if sn in ["ding", "coin", "fanfare", "whistle", "thud", "purr"]:
			soft(st, 0.35)
		norm_peak(st, 0.5)
	bgm = AudioStreamPlayer.new()
	bgm.stream = streams["bgm"]
	bgm.volume_db = -4.0
	add_child(bgm)
	# 不在_ready里play：避免开局合成垫乐 blip 杂音；由 set_bgm_for 统一首播
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

func tone(freq: float, dur: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var env := minf(1.0, minf(i / 200.0, (n - i) / 400.0))
		var v := int(sin(TAU * freq * i / rate) * vol * env * 32767.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func melody(notes: Array, dur: float) -> AudioStreamWAV:
	var rate := 22050
	var per := int(rate * dur)
	var data := PackedByteArray()
	data.resize(per * notes.size() * 2)
	for k in notes.size():
		for i in per:
			var env := minf(1.0, minf(i / 200.0, (per - i) / 300.0))
			var v := int(sin(TAU * float(notes[k]) * i / rate) * 0.4 * env * 32767.0)
			var idx := (k * per + i) * 2
			data[idx] = v & 0xFF
			data[idx + 1] = (v >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func noise(dur: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	for i in n:
		var env := minf(1.0, (n - i) / (n * 0.5))
		var v := int(rng.randf_range(-1.0, 1.0) * vol * env * 32767.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func set_loop(s: AudioStream) -> void:
	if s is AudioStreamOggVorbis:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = loop_frames(s)

func loop_frames(s: AudioStreamWAV) -> int:
	# 立体声每帧4字节、单声道2字节；loop_end按帧数算，否则循环点越界不循环
	return s.data.size() / (4 if s.stereo else 2)

func norm_peak(s: AudioStreamWAV, target: float) -> void:
	var d := s.data
	var n := d.size() / 2
	var peak := 0
	for i in n:
		peak = maxi(peak, absi(d.decode_s16(i * 2)))
	if peak == 0:
		return
	var k := target * 32767.0 / peak
	for i in n:
		d.encode_s16(i * 2, int(d.decode_s16(i * 2) * k))
	s.data = d

func soft(s: AudioStreamWAV, alpha: float) -> void:
	# 一阶低通：磨掉高频毛刺，听感更柔
	var d := s.data
	var n := d.size() / 2
	var prev := 0.0
	for i in n:
		prev += alpha * (d.decode_s16(i * 2) - prev)
		d.encode_s16(i * 2, int(prev))
	s.data = d

func play(n: String) -> void:
	if muted or not streams.has(n):
		return
	for p in players:
		if not p.playing:
			p.stream = streams[n]
			p.play()
			return

func play_voice(key: String) -> void:
	# 自录语音接口：assets/voice/<key>.wav 存在才播，清单待用户给
	var path := "res://assets/voice/" + key + ".wav"
	if muted or not FileAccess.file_exists(path):
		return
	var s := load(path)
	if s:
		for p in players:
			if not p.playing:
				p.stream = s
				p.play()
				return

func set_bgm_for(page: String) -> void:
	# 标题/学期页《主界面》；跑圈/恢复/结算/Esc《running》；缺文件时回退占位旋律
	var want: AudioStream = streams["bgm"]
	if page in ["title", "semester"]:
		if bgm_title != null:
			want = bgm_title
	elif bgm_run != null:
		want = bgm_run
	if bgm.stream != want:
		bgm.stream = want
		bgm.play()

func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
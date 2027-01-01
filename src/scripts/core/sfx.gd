extends Node
## Sfx：程序化生成短音效 + 全局音乐/音效音量控制。

signal bgm_volume_changed(db: float)

var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players.append(p)

	_streams["shoot"] = _make_sweep(0.075, 760.0, 380.0, 0.24, false)
	_streams["bow_release"] = _make_sweep(0.16, 1450.0, 420.0, 0.30, false)
	_streams["hit"] = _make_sweep(0.055, 280.0, 110.0, 0.28, false)
	_streams["hurt"] = _make_sweep(0.16, 190.0, 75.0, 0.40, true)
	_streams["dash"] = _make_sweep(0.11, 320.0, 620.0, 0.22, true)
	_streams["spore"] = _make_sweep(0.09, 880.0, 1340.0, 0.20, false)
	_streams["heal"] = _make_sweep(0.20, 523.0, 784.0, 0.28, false)
	_streams["relic"] = _make_sweep(0.26, 587.0, 1174.0, 0.30, false)
	_streams["slash_light"] = _make_sweep(0.11, 680.0, 210.0, 0.24, true)
	_streams["slash_heavy"] = _make_sweep(0.17, 440.0, 115.0, 0.34, true)
	_streams["melee_hit"] = _make_sweep(0.08, 250.0, 68.0, 0.38, false)
	_streams["parry"] = _make_sweep(0.10, 1380.0, 2080.0, 0.22, false)
	_streams["enemy_warn"] = _make_sweep(0.13, 420.0, 680.0, 0.20, false)
	_streams["enemy_die"] = _make_sweep(0.14, 340.0, 88.0, 0.28, true)


func bgm_db() -> float:
	if SaveState.bgm_vol <= 0.01:
		return -80.0
	return linear_to_db(SaveState.bgm_vol) - 4.0


func sfx_db() -> float:
	if SaveState.sfx_vol <= 0.01:
		return -80.0
	return linear_to_db(SaveState.sfx_vol)


func set_bgm_vol(v: float) -> void:
	SaveState.set_volumes(v, SaveState.sfx_vol)
	bgm_volume_changed.emit(bgm_db())


func set_sfx_vol(v: float) -> void:
	SaveState.set_volumes(SaveState.bgm_vol, v)


func play(sfx_name: String, base_db := -10.0) -> void:
	if SaveState.sfx_vol <= 0.01:
		return
	if not _streams.has(sfx_name) or _players.is_empty():
		return
	var p := _players[_next % _players.size()]
	_next += 1
	p.stream = _streams[sfx_name]
	p.pitch_scale = randf_range(0.93, 1.07)
	p.volume_db = base_db + linear_to_db(SaveState.sfx_vol)
	p.play()


func _make_sweep(dur: float, f0: float, f1: float, amp: float, noisy: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := int(dur * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(maxi(1, count - 1))
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(rate)
		var env := (1.0 - t) * minf(1.0, t * 18.0)
		var sample := sin(phase)
		if noisy:
			sample = sample * 0.55 + randf_range(-0.45, 0.45)
		var val := clampi(int(sample * amp * env * 32767.0), -32767, 32767)
		data.encode_s16(i * 2, val)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav

func load_bgm(filename: String) -> AudioStream:
	var res_path := "res://assets/audio/bgm/" + filename
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as AudioStream
		if res:
			if res is AudioStreamOggVorbis:
				(res as AudioStreamOggVorbis).loop = true
			return res
	var ext_path := ProjectSettings.globalize_path("res://../reports/smoke-test/" + filename)
	if FileAccess.file_exists(ext_path):
		var ogg := AudioStreamOggVorbis.load_from_file(ext_path)
		if ogg:
			ogg.loop = true
			return ogg
	return null

extends Node
## Звуки синтезируются в коде - никаких ассетов.

const RATE := 22050
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _idx := 0


func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_streams["hit"] = _gen(0.09, func(t): return sin(TAU * 1250.0 * t) * exp(-t * 55.0) * 0.7 + (randf() * 2.0 - 1.0) * exp(-t * 110.0) * 0.45)
	_streams["click"] = _gen(0.05, func(t): return sin(TAU * 950.0 * t) * exp(-t * 90.0) * 0.6)
	_streams["miss"] = _gen(0.45, func(t): return _saw(t * lerpf(420.0, 70.0, t / 0.45)) * (1.0 - t / 0.45) * 0.5)
	_streams["coin"] = _gen(0.18, func(t): return _sq(t * (988.0 if t < 0.06 else 1319.0)) * exp(-t * 12.0) * 0.35)
	_streams["ult"] = _gen(0.7, func(t): return (sin(TAU * lerpf(200.0, 900.0, t / 0.7) * t) * 0.5 + (randf() * 2.0 - 1.0) * 0.35 * (1.0 - t / 0.7)) * minf(1.0, t * 20.0))
	_streams["gacha"] = _gen(0.5, func(t): return _sq(t * [523.0, 659.0, 784.0, 1046.0][mini(int(t / 0.12), 3)]) * 0.28 * exp(-fmod(t, 0.12) * 14.0))
	_streams["legend"] = _gen(1.4, func(t): return (sin(TAU * 523.0 * t) + sin(TAU * 659.0 * t) + sin(TAU * 784.0 * t) + sin(TAU * 1046.0 * t * (1.0 + 0.003 * sin(t * 30.0)))) * 0.17 * minf(1.0, t * 8.0) * (1.0 - t / 1.4))
	_streams["win"] = _gen(0.8, func(t): return _sq(t * [523.0, 659.0, 784.0, 1046.0, 1318.0][mini(int(t / 0.14), 4)]) * 0.25 * exp(-fmod(t, 0.14) * 8.0))
	_streams["lose"] = _gen(0.9, func(t): return _saw(t * [392.0, 349.0, 311.0, 262.0][mini(int(t / 0.22), 3)]) * 0.25 * exp(-fmod(t, 0.22) * 5.0))
	_streams["whoosh"] = _gen(0.3, func(t): return (randf() * 2.0 - 1.0) * sin(PI * t / 0.3) * 0.3)
	_streams["pop"] = _gen(0.12, func(t): return sin(TAU * lerpf(300.0, 900.0, t / 0.12) * t) * exp(-t * 20.0) * 0.5)
	_streams["hover"] = _gen(0.03, func(t): return sin(TAU * 2200.0 * t) * exp(-t * 160.0) * 0.25)
	_streams["error"] = _gen(0.25, func(t): return _sq(t * 160.0) * 0.25 * (1.0 if fmod(t, 0.12) < 0.09 else 0.0))


func _sq(phase: float) -> float:
	return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0


func _saw(phase: float) -> float:
	return fmod(phase, 1.0) * 2.0 - 1.0


func _gen(dur: float, fn: Callable) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v: float = clampf(fn.call(float(i) / RATE), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func play(name: String, pitch := 1.0, vol_db := 0.0) -> void:
	if not G.s.get("sound", true) or not _streams.has(name):
		return
	var p := _players[_idx]
	_idx = (_idx + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = pitch
	p.volume_db = vol_db
	p.play()

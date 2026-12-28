extends Node
## Небольшой оригинальный синтезатор: без сети и внешних звуковых файлов.
const HZ = 16000
var sounds = {}
var voices = []
var channel = 0
var bed = AudioStreamPlayer.new()
var master = .65
var music = .35
var fx = .75
var last = {}

func _ready():
	for k in range(10):
		var player = AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	var defs = {
		"fire":[650,240,.065,.01,.29],"hit":[350,150,.075,.12,.32],
		"burst":[165,47,.23,.54,.49],"leak":[124,32,.33,.23,.56],
		"warning":[325,345,.075,.00,.16],"wave":[303,606,.26,.00,.26],
		"break":[460,280,.22,.00,.19],"start":[280,560,.18,.00,.26],
		"won":[330,880,.57,.00,.32],"lost":[228,47,.56,.05,.35]}
	for kind in defs: sounds[kind] = _tone(defs[kind])
	add_child(bed)
	bed.stream = _music()
	set_mix(master,music,fx)
	if DisplayServer.get_name() != "headless": bed.play()

func _wave(buf, looped=false):
	var wave = AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = HZ
	wave.stereo = false
	wave.data = buf
	if looped:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_begin = 0
		wave.loop_end = buf.size()/2
	return wave

func _tone(d):
	var n = int(HZ*d[2])
	var buf = PackedByteArray()
	buf.resize(n*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 7351
	var phase = 0.0
	var soft = 0.0
	for i in range(n):
		var t = float(i)/n
		phase += TAU*lerpf(d[0],d[1],t)/HZ
		soft = lerpf(soft,rng.randf_range(-1,1),.25)
		var env = minf(1,t*33.0)*pow(1.0-t,1.8)
		var sample = (sin(phase)+sin(phase*2)*.12)*(1.0-d[3])+soft*d[3]
		buf.encode_s16(i*2,int(30000*d[4]*env*sample))
	return _wave(buf)

func _music():
	# Тихая восьмитактовая последовательность, стык по огибающей.
	var beats = [130.81,196.0,155.56,196.0,116.54,174.61,146.83,174.61,103.83,155.56,185.0,155.56,116.54,174.61,207.65,174.61]
	var period = .37
	var n = int(round(16*period*HZ))
	var buf = PackedByteArray()
	buf.resize(n*2)
	for i in range(n):
		var secs = float(i)/HZ
		var b = mini(15,int(secs/period))
		var bt = secs-b*period
		var env = minf(1.0,bt*35.0)*exp(-9.0*bt)*minf(1.0,(period-bt)*30.0)
		var f = beats[b]
		var bit = (.5+.5*exp(-2.0*b)) if b%2==0 else .7
		var s = (sin(TAU*f*bt)*.5+sin(TAU*f*2.0*bt)*.18)*env*bit
		buf.encode_s16(i*2,int(9000*s))
	return _wave(buf,true)

func set_mix(m,mu,s):
	master = m
	music = mu
	fx = s
	bed.volume_db = linear_to_db(maxf(.00001,m*mu))
	for player in voices: player.volume_db = linear_to_db(maxf(.00001,m*s))

func cue(kind):
	if DisplayServer.get_name() == "headless": return
	if not sounds.has(kind) or voices.is_empty() or master*fx <= .001: return
	var now = Time.get_ticks_msec()
	if kind == "hit" or kind == "burst":
		if now-int(last.get(kind,-100)) < 30: return
	last[kind] = now
	var v = voices[channel%voices.size()]
	channel += 1
	v.stream = sounds[kind]
	v.play()

func silence():
	# Сообщаем аудиосерверу о завершении до удаления менеджера и банка звуков.
	bed.stop()
	bed.stream = null
	for v in voices:
		v.stop()
		v.stream = null
	voices.clear()
	sounds.clear()

func _exit_tree():
	silence()

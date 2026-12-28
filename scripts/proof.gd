extends RefCounted
## Необязательный воспроизводимый показ: играет через тот же метод, что и клавиатура.
## Не меняет профиль и рекорд пользователя.
var main
var kind = ""
var out = ""
var ticks = 0
var stage = 0
var target = Vector2(570,190)
var capture_busy = false
var captures = []
var frame_index = 0
var frame_ms = []
var mark_us = 0
var started_measure = 0
var quiet_frames = 0
var end_delay = 0
var chain_captured = false

func configure(node,arg):
	main = node
	var at = arg.find("=")
	kind = arg.substr(2,at-2)
	out = arg.substr(at+1)
	DirAccess.make_dir_recursive_absolute(out)
	# Для доказательных снимков и замеров пишем только при явном параметре запуска.

	if kind == "proof": main.sim.event.connect(_event)

func piloted_step(dt,track=true):
	var s = main.sim
	var t = s.elapsed
	var desired = s.CORE+Vector2(cos(t*.55)*41,sin(t*.37)*32)
	var move = s.player_pos.direction_to(desired) if s.player_pos.distance_to(desired)>3.0 else Vector2.ZERO
	var best = 1e15
	var choice
	for e in s.enemies:
		var distance = e.p.distance_to(s.CORE)
		if distance < best:
			best = distance
			choice = e
	if choice != null:
		var d=choice.p.distance_to(s.player_pos)
		target = choice.p + choice.p.direction_to(s.CORE)*choice.speed*d/300.0
	s.advance(dt,move,target,track and choice != null)

func advance(dt):
	ticks += 1
	var s = main.sim
	if kind == "proof":
		if stage==0 and ticks > 10:
			queue_snap("01_menu")
			stage=1
		elif stage==1 and not capture_busy and captures.is_empty():
			main.on_command("start",0)
			stage=2
		elif stage==2:
			for i in range(16):
				if s.elapsed >= 93.0: break
				piloted_step(dt)
			if s.elapsed >= 93.0: stage=3
		elif stage==3:
			# Кадр настоящей третьей волны: патруль уже вошёл, следующее направление предупреждено.
			piloted_step(dt,false)
			if s.enemies.size()>=2 and not s.gates_pending.is_empty():
				queue_snap("02_gameplay")
				stage=4
		elif stage==4 and not capture_busy and captures.is_empty():
			main.on_command("pause",0)
			queue_snap("03_pause")
			stage=5
		elif stage==5 and not capture_busy and captures.is_empty():
			main.on_command("resume",0)
			stage=6
		elif stage==6:
			for i in range(16):
				if s.state != "playing": break
				piloted_step(dt)
			if s.state!="playing":
				queue_snap("04_result")
				stage=7
		elif stage==7 and not capture_busy and captures.is_empty():
			main.on_command("menu",0)
			main.on_command("settings",0)
			queue_snap("05_settings")
			stage=8
		elif stage==8 and not capture_busy and captures.is_empty(): main.request_quit()
	elif kind=="bench":
		if stage==0:
			main.on_command("start",0)
			# Прогрев: до второй волны, обычными шагами, вне измеряемого окна.
			for i in range(3500): piloted_step(1.0/60)
			quiet_frames=0
			stage=1
		elif stage==1:
			piloted_step(dt)
		elif stage==2:
			main.request_quit()
	elif kind=="film":
		if stage==0:
			main.on_command("start",0)
			for i in range(5550): piloted_step(1.0/60)
			stage=1
		elif stage==1:
			piloted_step(dt)
			if end_delay>0: main.request_quit()
	return target

func queue_snap(name_):
	captures.append(name_)

func rendered(_dt):
	if kind=="proof" and not capture_busy and not captures.is_empty():
		var name_=captures.pop_front()
		capture_busy=true
		_snap(name_)
	if kind=="bench" and stage==1:
		var now=Time.get_ticks_usec()
		quiet_frames+=1
		if quiet_frames==45: started_measure=now
		if quiet_frames>45:
			frame_ms.append((now-mark_us)/1000.0)
			if now-started_measure>=60000000:
				var count_=frame_ms.size()
				var actual_seconds=(now-started_measure)/1000000.0
				frame_ms.sort()
				var p95=frame_ms[ceili(.95*count_)-1]
				var file=FileAccess.open(out.path_join("benchmark.txt"),FileAccess.WRITE)
				if file:
					file.store_string("Godot %s\nGPU: %s\nDisplay: %s\nWindow: %s\nSeconds: %.3f\nFrames: %d\nFPS avg: %.2f\nFrame p95 ms: %.3f\n" % [Engine.get_version_info().string,RenderingServer.get_video_adapter_name(),DisplayServer.get_name(),DisplayServer.window_get_size(),actual_seconds,count_,count_/actual_seconds,p95])
					file.close()
				stage=2
		mark_us=now
	if kind=="film" and stage==1 and not capture_busy and frame_index < 210:
		capture_busy=true
		_snap("frame%04d"%frame_index,false)
		frame_index+=1
		if frame_index >= 210: end_delay=1

func _snap(name_,native_size=true):
	await RenderingServer.frame_post_draw
	var im=main.get_viewport().get_texture().get_image()
	if im and not im.is_empty():
		var size_=DisplayServer.window_get_size()
		if native_size and size_.x>0 and size_.y>0 and Vector2i(im.get_size()) != size_ and absf(float(size_.x)/size_.y-16.0/9)<.001:
			im.resize(size_.x,size_.y,Image.INTERPOLATE_NEAREST)
		im.save_png(out.path_join(name_+".png"))
	capture_busy=false

func _event(key, _position, amount):
	if stage == 2 and not chain_captured and key == "burst" and amount >= 2 and main.sim.elapsed > 50:
		chain_captured = true
		queue_snap("06_chain")

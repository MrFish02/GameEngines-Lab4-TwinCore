extends Node
## Связующее звено: ввод -> модель -> представление и звук.
var sim = preload("res://scripts/run_model.gd").new()
var profile = preload("res://scripts/profile.gd").new()
@onready var arena = $Arena
@onready var hud = $UILayer/Hud
@onready var audio = $Audio
var fire_guard = true
var retry_seed = 0
var showcase
var save_enabled = true
var closing = false

func _ready():
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(request_quit)
	var args = OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--proof=") or arg.begins_with("--bench=") or arg.begins_with("--film="):
			showcase = preload("res://scripts/duo_proof.gd").new()
			save_enabled = false
			showcase.configure(self,arg)
			break
	if save_enabled: profile.read_profile()
	if save_enabled and profile.fullscreen and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if DisplayServer.get_name() != "headless":
		profile.fullscreen = DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	hud.attach(sim,profile)
	hud.command.connect(on_command)
	sim.event.connect(on_event)
	audio.set_mix(profile.master,profile.music,profile.fx)
	arena.sync(sim,0,false,profile.reduced,Vector2.ZERO)
	if not showcase: get_window().focus_exited.connect(_focus_lost)

func _focus_lost():
	if sim.state=="playing": on_command("pause",0)

func on_event(kind,at,amount):
	arena.notice(kind,at,amount)
	audio.cue(kind)
	if kind in ["won","lost"]:
		hud.final_record = sim.score > profile.best
		profile.best = maxi(profile.best,sim.score)
		if save_enabled: profile.save_profile()
		hud.switch("result")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func on_command(action,value):
	match action:
		"start","restart":
			if action == "restart" and sim.state not in ["paused","won","lost"]: return
			var seed_ = 77 if showcase else int(Time.get_ticks_usec() % 2147483647)
			retry_seed = seed_
			sim.start_run(seed_)
			arena.reset()
			hud.switch("play")
			fire_guard = true
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		"pause":
			if sim.state != "playing": return
			sim.set_paused(true)
			hud.switch("paused")
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"resume":
			sim.set_paused(false)
			hud.switch("play")
			fire_guard = true
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		"menu":
			sim.to_menu()
			arena.reset()
			hud.switch("menu")
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"settings":
			hud.settings_origin = hud.mode
			hud.switch("settings")
		"back": hud.switch(hud.settings_origin)
		"master","music","fx":
			profile.set(action,clampf(value,0,1))
			audio.set_mix(profile.master,profile.music,profile.fx)
			if save_enabled: profile.save_profile()
		"reduced":
			profile.reduced = not profile.reduced
			if save_enabled: profile.save_profile()
		"fullscreen":
			profile.fullscreen = not profile.fullscreen
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if profile.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
			if save_enabled: profile.save_profile()
		"exit": request_quit()

func _input(ev):
	if not is_node_ready() or showcase: return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE:
			match hud.mode:
				"play": on_command("pause",0)
				"paused": on_command("resume",0)
				"settings": on_command("back",0)
				"result": on_command("menu",0)
			get_viewport().set_input_as_handled()
			return
		if ev.physical_keycode == KEY_R and hud.mode in ["paused","result"]:
			on_command("restart",0)
			get_viewport().set_input_as_handled()
			return
	if hud.route_input(ev): get_viewport().set_input_as_handled()

func _physics_process(dt):
	if not is_node_ready(): return
	var aim = arena.get_local_mouse_position()-Vector2.ZERO
	if showcase:
		aim = showcase.advance(dt)
	elif sim.state == "playing":
		var move = Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		var held = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if not held: fire_guard = false
		sim.advance(dt,move,aim,held and not fire_guard)
	arena.sync(sim,dt,sim.state=="playing" or hud.mode=="menu",profile.reduced,aim)
	hud.tick(dt)

func _process(_dt):
	if showcase: showcase.rendered(_dt)

func request_quit():
	if closing: return
	closing = true
	set_physics_process(false)
	set_process(false)
	set_process_input(false)
	audio.silence()
	# Даём аудиопотоку закончить текущий буфер, затем закрываем окно.
	await get_tree().create_timer(.30,true,false,true).timeout
	get_tree().quit()

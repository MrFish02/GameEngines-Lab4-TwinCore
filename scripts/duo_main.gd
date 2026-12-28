extends "res://scripts/main.gd"
var router=preload("res://scripts/two_player_input.gd").new()
var crew_choice=0
var release_actions=[true,true]

func _init():
	sim=preload("res://scripts/duo_model.gd").new()
	profile=preload("res://scripts/duo_profile.gd").new()

func _ready():
	super._ready()
	router.configure(profile.alternate)

func on_command(action,value):
	match action:
		"start":
			hud.lobby_operator=crew_choice
			hud.switch("roles")
		"crew":
			crew_choice=clampi(int(value),0,1)
			hud.lobby_operator=crew_choice
		"swap_choice":
			crew_choice=1-crew_choice
			hud.lobby_operator=crew_choice
		"begin","restart":
			if action=="begin" and hud.mode!="roles":return
			if action=="restart" and sim.state not in ["paused","won","lost"]:return
			retry_seed=77 if showcase else int(Time.get_ticks_usec()%2147483647)
			sim.start_duo(retry_seed,crew_choice)
			arena.reset()
			hud.switch("play")
			release_actions=[true,true]
			Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
		"alternate":
			profile.alternate=not profile.alternate
			router.configure(profile.alternate)
			if save_enabled:profile.save_profile()
		"resume":
			super.on_command(action,value)
			release_actions=[true,true]
		_:super.on_command(action,value)

func _input(ev):
	if not is_node_ready() or showcase:return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if hud.mode=="roles" and ev.keycode==KEY_ESCAPE:
			on_command("menu",0)
			get_viewport().set_input_as_handled()
			return
		if hud.mode=="result" and (ev.is_action_pressed("p1_act") or ev.is_action_pressed("p2_act")):
			on_command("restart",0)
			get_viewport().set_input_as_handled()
			return
	super._input(ev)

func _physics_process(dt):
	if not is_node_ready():return
	if showcase:showcase.advance(dt)
	elif sim.state=="playing":
		var h=router.holds()
		for i in range(2):
			if not h[i]:release_actions[i]=false
			h[i]=h[i] and not release_actions[i]
		sim.advance_duo(dt,router.moves(),h)
	arena.sync(sim,dt,sim.state=="playing" or hud.mode=="menu",profile.reduced,Vector2.ZERO)
	hud.tick(dt)

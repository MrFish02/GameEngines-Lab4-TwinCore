extends SceneTree
var count=0
var bad=[]
var scene
func check(name_,valid):
	if valid:
		count+=1
		print("PASS ",name_)
	else:
		bad.append(name_)
		print("FAIL ",name_)
func _init():call_deferred("start")
func key_(keycode,pressed=true):
	var ev=InputEventKey.new()
	ev.keycode=keycode
	ev.physical_keycode=keycode
	ev.pressed=pressed
	return ev
func tick(n):
	for k in range(n):scene._physics_process(1.0/60)
func start():
	scene=preload("res://scenes/Main.tscn").instantiate()
	scene.save_enabled=false
	root.add_child(scene)
	await process_frame
	scene.set_physics_process(false)
	check("actual HUD opens team main menu",scene.hud.mode=="menu" and scene.hud.options[0].key=="start")
	scene._input(key_(KEY_ENTER))
	check("Enter leads to role lobby, not directly into combat",scene.hud.mode=="roles" and scene.sim.state=="menu")
	scene._input(key_(KEY_DOWN))
	scene._input(key_(KEY_ENTER))
	check("keyboard can select other assignment",scene.crew_choice==1 and scene.hud.lobby_operator==1)
	scene._input(key_(KEY_UP))
	scene._input(key_(KEY_ENTER))
	check("lobby starts the match using selection",scene.sim.state=="playing" and scene.sim.operator_id==1)
	tick(2)
	var map_ok=true
	for n in ['p1_up','p1_down','p1_left','p1_right','p1_act','p2_up','p2_down','p2_left','p2_right','p2_act']:
		if not InputMap.has_action(n) or InputMap.action_get_events(n).is_empty():map_ok=false
	check("all 10 physical input actions mapped",map_ok and InputMap.event_is_action(key_(KEY_F),'p1_act') and not InputMap.event_is_action(key_(KEY_F),'p2_act') and InputMap.event_is_action(key_(KEY_ENTER),'p2_act'))
	var p0=scene.sim.partners[0].p
	var p1=scene.sim.partners[1].p
	for k in ['p1_right','p1_up','p1_act','p2_left','p2_act']:Input.action_press(k)
	tick(4)
	check("simultaneous P1 diagonal + dash and P2 move + shot on main entry",scene.sim.partners[0].p.x>p0.x and scene.sim.partners[0].p.y<p0.y and scene.sim.partners[0].dash_cd>1.5 and scene.sim.partners[1].p.x<p1.x and scene.sim.shots.size()==1)
	for k in ['p1_right','p1_up','p1_act','p2_left','p2_act']:Input.action_release(k)
	scene._input(key_(KEY_ESCAPE))
	var e=scene.sim.elapsed
	tick(600)
	check("actual pause freezes shared time and both players",scene.hud.mode=="paused" and scene.sim.elapsed==e)
	scene.on_command("settings",0)
	scene.on_command("alternate",0)
	check("reserve keyboard remaps P1/P2 independently",scene.profile.alternate and InputMap.event_is_action(key_(KEY_SPACE),'p1_act') and InputMap.event_is_action(key_(KEY_U),'p2_act') and not InputMap.event_is_action(key_(KEY_F),'p1_act'))
	scene._input(key_(KEY_ESCAPE))
	scene._input(key_(KEY_ESCAPE))
	check("settings returns via pause to the same match",scene.hud.mode=="play" and scene.sim.state=="playing" and scene.sim.elapsed==e)
	scene._input(key_(KEY_R))
	check("R in live play does not discard the team run",scene.sim.elapsed==e)
	scene.sim.score=900
	scene.sim.finish("won")
	check("shared result and independent local best",scene.hud.mode=="result" and scene.profile.best==900 and scene.profile.filename!="user://profile.cfg")
	scene._input(key_(KEY_SPACE))
	check("reserve P1 action can repeat from results",scene.hud.mode=="play" and scene.sim.score==0 and scene.sim.operator_id==1 and scene.profile.best==900)
	for i in range(10):
		scene.sim.spawn_enemy(scene.sim.CORE+Vector2(70,0))
		tick(1)
		scene._input(key_(KEY_ESCAPE))
		scene._input(key_(KEY_R))
		tick(1)
		await process_frame
	check("ten UI restarts leave exactly two assigned player views, no enemies/shots",scene.arena.villains.is_empty() and scene.arena.bullets.is_empty() and scene.arena.get_child_count()==4 and scene.sim.cargo==0 and scene.sim.energy==3)
	scene.sim.finish("lost")
	scene._input(key_(KEY_U))
	check("reserve P2 action can repeat too",scene.hud.mode=="play" and scene.profile.best==900)
	scene.on_command("menu",0)
	scene.on_command("settings",0)
	check("configuration reachable from title",scene.hud.mode=="settings")
	scene.on_command("alternate",0)
	var profile_=preload("res://scripts/duo_profile.gd").new()
	profile_.filename="user://twin-test-profile-%s.cfg"%OS.get_process_id()
	profile_.best=620
	profile_.alternate=true
	var saved=profile_.save_profile()
	var reread=preload("res://scripts/duo_profile.gd").new()
	reread.filename=profile_.filename
	reread.read_profile()
	check("separate settings and team record persist",saved==OK and reread.best==620 and reread.alternate)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_.filename))
	print("SUMMARY ",count," passed; failed=",bad)
	scene.queue_free()
	await process_frame
	quit(0 if bad.is_empty() else 1)

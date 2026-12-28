extends SceneTree
# Integration for two abstract players via Godot InputMap from synthetic keys, not desktop input.
const H=1.0/60
var checks=[]
var profile_path
var game
func _initialize():call_deferred("main")
func report(name,ok,details=null):
	checks.append({"name":name,"pass":ok,"details":details})
	print("PASS " if ok else "FAIL ",name," ",details if details!=null else "")
func frames(n):
	for i in range(n):await physics_frame
func proc(n):
	for i in range(n):await process_frame
func key(k,d):
	var e=InputEventKey.new()
	e.physical_keycode=k;e.keycode=k;e.pressed=d
	Input.parse_input_event(e);Input.flush_buffered_events()
func tap(k):
	key(k,true);await proc(2);key(k,false);await proc(2)
func open_game():
	game=load("res://scenes/Main.tscn").instantiate()
	game.profile.filename=profile_path
	root.add_child(game);current_scene=game
	await proc(2)
func keys(arr,v):
	for code in arr:key(code,v)
func translate(old,p):return p-old
func main():
	profile_path="user://twin_independent_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())+".cfg"
	await open_game()
	report("real scene opens duo menu rather than Neon solo; score/profile namespace isolated",game.hud.mode=="menu" and game.sim.has_method("advance_duo") and game.hud.options[0].key=="start" and game.profile.best==0)
	await tap(KEY_ENTER)
	report("menu Enter opens assign-roles lobby without starting or firing",game.hud.mode=="roles" and game.sim.state=="menu" and game.crew_choice==0)
	await tap(KEY_ESCAPE);report("Esc cancels role lobby",game.hud.mode=="menu")
	await tap(KEY_ENTER);await tap(KEY_TAB);await tap(KEY_ENTER)
	report("lobby operates which player controls pulse without swapping player IDs",game.hud.mode=="roles" and game.crew_choice==1 and game.hud.lobby_operator==1)
	await tap(KEY_UP);key(KEY_ENTER,true);await frames(8)
	var s=game.sim
	report("lobby confirmation starts but held Enter cannot become P2 operator's accidental first shot",game.hud.mode=="play" and s.operator_id==1 and s.state=="playing" and s.energy==3 and s.shots.is_empty())
	key(KEY_ENTER,false);await frames(3)
	var before0=s.partners[0].p;var before1=s.partners[1].p
	keys([KEY_W,KEY_D,KEY_F,KEY_UP,KEY_RIGHT,KEY_ENTER],true);await frames(10)
	var d0=translate(before0,s.partners[0].p);var d1=translate(before1,s.partners[1].p)
	var inputs=game.router.holds()
	report("six independent key states map to move+dash P1 and move+fire P2 in a single frame",d0.x>10 and d0.y< -10 and d1.x>6 and d1.y< -6 and s.partners[0].dash_cd>0 and s.partners[1].dash_cd==0 and s.energy_actions==1 and inputs==[true,true],{"p1":str(d0),"p2":str(d1),"simulated":true})
	keys([KEY_W,KEY_D,KEY_F,KEY_UP,KEY_RIGHT,KEY_ENTER],false);await frames(16)
	var p2=s.partners[1].p;before0=s.partners[0].p;key(KEY_A,true);await frames(12);key(KEY_A,false)
	report("P1-only movement never displaces P2",s.partners[0].p.x<before0.x-14 and s.partners[1].p.distance_to(p2)<.01)
	await tap(KEY_ESCAPE);var t=s.elapsed;var stored=[s.energy,s.cargo,s.partners[0].p,s.partners[1].p]
	keys([KEY_A,KEY_RIGHT,KEY_F,KEY_ENTER],true);await frames(35);keys([KEY_A,KEY_RIGHT,KEY_F,KEY_ENTER],false);await frames(2)
	# Enter in pause is allowed to activate the focused menu button, so re-enter pause if a user chose it.
	if game.hud.mode!="paused":await tap(KEY_ESCAPE)
	t=s.elapsed;stored=[s.energy,s.cargo,s.partners[0].p,s.partners[1].p]
	keys([KEY_A,KEY_LEFT],true);await frames(30);keys([KEY_A,KEY_LEFT],false)
	report("pause freezes both characters and ledger on simultaneous movement",game.hud.mode=="paused" and s.elapsed==t and stored==[s.energy,s.cargo,s.partners[0].p,s.partners[1].p])
	game.on_command("settings",0);game.on_command("alternate",0);game.on_command("back",0);game.on_command("resume",0);await frames(2)
	report("settings return to the same pause; reserve physical map is selected",game.profile.alternate and game.router.alt and game.hud.mode=="play")
	before0=s.partners[0].p;before1=s.partners[1].p
	keys([KEY_UP,KEY_RIGHT,KEY_ENTER],true);await frames(7);keys([KEY_UP,KEY_RIGHT,KEY_ENTER],false)
	report("old P2 directions/actions no longer apply in reserve layout",s.partners[1].p.distance_to(before1)<.01)
	var act=s.energy_actions;key(KEY_U,true);key(KEY_J,true);await frames(11);key(KEY_J,false);key(KEY_U,false)
	report("physical J+U now moves and fires P2 operator",s.partners[1].p.x<before1.x-10 and s.energy_actions>act)
	var id=s.spawn_enemy(s.CORE+Vector2(70,0),false,0);s.hit_enemy(id)
	for i in range(4):s.spawn_enemy(s.CORE,false,0)
	await frames(2)
	report("four leaks switch common UI to result and save score",game.hud.mode=="result" and s.state=="lost" and s.shields==0 and game.profile.best>=100)
	await tap(KEY_U);report("reserve player-2 result key starts new match, roles retained",game.hud.mode=="play" and s.shields==4 and s.operator_id==1 and s.energy==3 and s.score==0)
	for i in range(4):s.spawn_enemy(s.CORE,false,0)
	await frames(2);await tap(KEY_SPACE);report("reserve player-1 result key also starts clean match",game.hud.mode=="play" and s.energy==3 and s.shields==4)
	game.queue_free();await proc(3);await open_game()
	report("a new scene/profile instance keeps the separate co-op best score and reserve layout",game.profile.best>=100 and game.profile.alternate and game.router.alt and game.hud.mode=="menu")
	game.queue_free();await proc(3);if FileAccess.file_exists(profile_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path))
	var fails=0
	for c in checks:
		if not c["pass"]:fails+=1
	print("TWIN_UI_JSON ",JSON.stringify({"checks":checks,"failed":fails}));quit(1 if fails else 0)

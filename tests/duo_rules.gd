extends SceneTree
const Model=preload("res://scripts/duo_model.gd")
const Pilot=preload("res://scripts/duo_pilot.gd")
const DT=1.0/60
var ok_count=0
var bad=[]
var s
var all_runs=[]
var evs=[]
func check(name_,valid):
	if valid:
		ok_count+=1
		print("PASS ",name_)
	else:
		bad.append(name_)
		print("FAIL ",name_)
func _init():call_deferred("run")
func start(op=0):
	s=Model.new()
	s.start_duo(77,op)
func next(n,moves=[Vector2.ZERO,Vector2.ZERO],acts=[false,false]):
	for i in range(n):s.advance_duo(DT,moves,acts)
func run():
	start()
	check("two initial roles; two batteries; bank 3/8",s.operator_id==0 and s.courier_id()==1 and s.partners.size()==2 and s.batteries.size()==2 and s.energy==3 and s.shields==4)
	var a=s.partners[0].p
	var b=s.partners[1].p
	next(30,[Vector2.RIGHT,Vector2.UP])
	check("two independent directions",absf(s.partners[0].p.x-a.x-59)<.001 and absf(s.partners[1].p.y-b.y+59)<.001 and s.partners[0].p.y==a.y)
	var before=s.energy
	next(1,[Vector2.ZERO,Vector2.ZERO],[false,true])
	check("courier action dashes only",s.energy==before and s.shots.is_empty() and s.partners[1].dash_cd>1.8)
	next(1,[Vector2.ZERO,Vector2.ZERO],[true,false])
	check("operator action deducts once; no dash",s.energy==before-1 and s.shots.size()==1 and s.partners[0].dash_cd==0)
	start(1)
	next(1,[Vector2.ZERO,Vector2.ZERO],[true,false])
	check("swapping lobby assignment changes role, not keyset",s.partners[0].dash_cd>1.8 and s.shots.is_empty())
	start()
	s.partners[1].p=Vector2(350,190)
	var old=s.partners[1].p
	next(12,[Vector2.ZERO,Vector2.ZERO],[false,true])
	check("dash ~40px for .18s",absf(s.partners[1].p.distance_to(old)-40)<.01)
	s.partners[1].p=Vector2(32,40)
	s.partners[1].dash_cd=0
	next(1)
	next(12,[Vector2.ZERO,Vector2.LEFT],[false,true])
	check("dash cannot cross the arena wall",s.partners[1].p.x>=31)
	start()
	next(1,[Vector2.ZERO,Vector2.ZERO],[true,false])
	next(18,[Vector2.ZERO,Vector2.ZERO],[true,false])
	check("cooldown .35 prevents early second shot",s.energy==2)
	next(4,[Vector2.ZERO,Vector2.ZERO],[true,false])
	check("continuous action resumes after cooldown",s.energy==1)
	s.energy=0
	s.cargo=0
	s.batteries.clear()
	var shot_count=s.shots.size()
	next(1,[Vector2.ZERO,Vector2.ZERO],[true,false])
	check("empty bank neither fires nor goes negative; emergency capsule",s.energy==0 and s.shots.size()<=shot_count and s.batteries.size()==1)
	start()
	s.partners[1].p=s.DEPOTS[0]
	next(1)
	s.partners[1].p=s.DEPOTS[1]
	next(1)
	check("two real pickups",s.cargo==2 and s.batteries.is_empty())
	s.make_battery(s.partners[1].p,-1,true)
	next(1)
	check("third pickup blocked",s.cargo==2 and s.batteries.size()==1)
	s.energy=7
	s.partners[1].p=s.CORE
	next(1)
	check("full-ish bank keeps whole cargo",s.cargo==2 and s.energy==7)
	s.energy=5
	next(1)
	check("delivery gives exactly 3 never >8; extra retained",s.energy==8 and s.cargo==1)
	start()
	s.partners[1].p=s.DEPOTS[0]
	next(1)
	s.partners[1].p=Vector2(120,50)
	next(200)
	check("no early regular respawn",s.batteries.size()==1)
	next(110)
	check("timed accessible respawn within five seconds",s.batteries.size()==2)
	start()
	s.partners[1].p=s.DEPOTS[0]
	next(1)
	s.elapsed=40.05
	next(1)
	next(1,[Vector2.ZERO,Vector2.ZERO],[true,false])
	check("one confirmation cannot swap",s.swap_ready==[true,false] and s.operator_id==0)
	next(1,[Vector2.ZERO,Vector2.ZERO],[true,true])
	var loose=s.batteries.filter(func(i):return i.loose)
	check("two confirmations swap, carried unit safely dropped",s.swap_done and s.operator_id==1 and s.cargo==0 and loose.size()==1)
	next(6)
	next(2,[Vector2.ZERO,Vector2.ZERO],[true,true])
	check("same intermission cannot swap twice",s.operator_id==1)
	s.elapsed=45.01
	next(1)
	next(2,[Vector2.ZERO,Vector2.ZERO],[true,true])
	check("no active-wave role swap",s.operator_id==1)
	start()
	for i in range(3):s.spawn_enemy(s.CORE+Vector2(50+i*15,0),false,0)
	var far=s.spawn_enemy(s.CORE+Vector2(130,0),false,0)
	s.hit_enemy(s.enemies[0].id)
	check("common score ×1,×2,×3; distant intact",s.score==600 and s.index_of(far)>=0)
	s.set_paused(true)
	var snapshot=str([s.elapsed,s.energy,s.score,s.partners,s.batteries,s.gates_pending])
	next(600,[Vector2.RIGHT,Vector2.LEFT],[true,true])
	check("shared pause freezes both, bank and wave",snapshot==str([s.elapsed,s.energy,s.score,s.partners,s.batteries,s.gates_pending]))
	s.set_paused(false)
	for i in range(4):s.spawn_enemy(s.CORE,false,0)
	next(1)
	check("four core hits give one common loss",s.state=="lost" and s.shields==0)
	start()
	s.elapsed=129.99
	next(2)
	check("130 seconds with charge give common win",s.state=="won" and s.elapsed==130)
	for i in range(10):
		s.start_duo(22,i%2)
		s.cargo=2
		s.energy=1
		s.swap_ready=[true,true]
		s.score=100
		s.spawn_enemy(s.CORE+Vector2(55,0))
	s.start_duo(77,0)
	check("ten restarts clear both roles and resources",s.energy==3 and s.cargo==0 and s.score==0 and s.enemies.is_empty() and s.shots.is_empty() and s.batteries.size()==2 and s.swap_ready==[false,false] and not s.swap_done)
	var assisted=0
	for seed_ in [77,18,2026,35,48]:
		var pilot=Pilot.new()
		s.start_duo(seed_,0)
		var frames=0
		while s.state=="playing" and frames<8000:
			pilot.step(s,DT)
			frames+=1
		if s.state=="won":assisted+=1
		all_runs.append([seed_,s.state,s.shields,s.score,s.deliveries,frames])
	check("coordinated automatic team can win with genuine attacks/deliveries",assisted>=1)
	start()
	var solo=Pilot.new()
	var count=0
	while s.state=="playing" and count<8000:
		solo.step(s,DT,false,true)
		count+=1
	check("operator without courier runs dry and cannot solo-win",s.state=="lost" and s.energy==0 and s.deliveries==0)
	print("RUNS ",all_runs)
	print("SUMMARY ",ok_count," passed; failed=",bad)
	quit(0 if bad.is_empty() else 1)

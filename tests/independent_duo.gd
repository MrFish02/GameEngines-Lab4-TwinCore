extends SceneTree
# Независимые сценарии: проверки банка, кооператива и честной проходимости.
const Model=preload("res://scripts/duo_model.gd")
const H=1.0/60.0
const STILL=[Vector2.ZERO,Vector2.ZERO]
const OFF=[false,false]
var checks=[]
var trials=[]
var findings=[]
func _initialize(): call_deferred("run_all")
func check(label,ok,details=null):
	checks.append({"label":label,"pass":ok,"details":details})
	print("PASS " if ok else "FAIL ",label," ",details if details!=null else "")
func data(seed_value=37,operator=0):
	var s=Model.new()
	s.start_duo(seed_value,operator)
	return s
func ticks(s,n,m=STILL,h=OFF):
	for i in range(n): s.advance_duo(H,m,h)
func eq2(a,b): return a.distance_to(b)<.015
func by_id(s,bid):
	for b in s.batteries:
		if b.uid==bid:return b
	return {}
func map_m(s,op,cour):
	return [op,cour] if s.operator_id==0 else [cour,op]
func map_h(s,op,cour):
	return [op,cour] if s.operator_id==0 else [cour,op]
func filtered(bats):
	var arr=[]
	for b in bats:arr.append([b.uid,b.p,b.station,b.loose])
	return arr

func basic():
	var s=data()
	check("two distinct roles; start 3 energy, 2 depots, 4 shields",s.partners.size()==2 and s.operator_id==0 and s.courier_id()==1 and s.energy==3 and s.cargo==0 and s.shields==4 and s.batteries.size()==2)
	var u=data(11,1)
	check("role selection swaps functions, player IDs/positions stay fixed",u.operator_id==1 and u.courier_id()==0 and eq2(u.partners[0].p,s.partners[0].p) and eq2(u.partners[1].p,s.partners[1].p))
	var p0=s.partners[0].p;var p1=s.partners[1].p
	ticks(s,12,[Vector2.RIGHT,Vector2.UP])
	check("two independent and simultaneous movement vectors",eq2(s.partners[0].p,p0+Vector2.RIGHT*23.6) and eq2(s.partners[1].p,p1+Vector2.UP*23.6))
	s.advance_duo(H,STILL,[true,false])
	check("operator fires one pulse in last cardinal direction, costs one; courier untouched",s.energy==2 and s.shots.size()==1 and eq2(s.shots[0].v,Vector2.RIGHT*300) and s.partners[1].dash_cd==0)
	ticks(s,20,STILL,[true,false])
	check("no second firing before 0.35 seconds",s.energy==2)
	s.advance_duo(H,STILL,[true,false])
	check("second pulse exactly 21 ticks after first",s.energy==1 and s.energy_actions==2)
	s=data(4,1);s.partners[0].p=Vector2(103,120)
	s.advance_duo(H,[Vector2.RIGHT,Vector2.ZERO],[true,false]);ticks(s,10,STILL,[true,false])
	var dist=s.partners[0].p.x-103
	check("courier dash advances 40 units, no energy use or operator shot",absf(dist-40)<.05 and s.energy==3 and s.shots.is_empty(),dist)
	ticks(s,5,STILL);s.advance_duo(H,STILL,[true,false])
	check("dash cooldown stops early second activation",s.partners[0].dash_left==0 and s.partners[0].dash_cd>1)
	s=data();s.partners[1].p=s.LIMIT.end-Vector2(12,18);ticks(s,20,[Vector2.ZERO,Vector2(1,1)],[false,true])
	var stopped=s.partners[1].p;ticks(s,20,[Vector2.ZERO,Vector2(1,1)],[false,true])
	check("dash cannot escape rectangle or move beyond its inset HUD edge",stopped.x<=s.LIMIT.end.x+.001 and stopped.y<=s.LIMIT.end.y+.001 and stopped.x>=s.LIMIT.end.x-4 and stopped.y>=s.LIMIT.end.y-12 and eq2(s.partners[1].p,stopped),str(stopped))
	s=data();ticks(s,120,STILL,[true,false])
	check("holding empty fire never creates extra pulses or negative energy",s.energy==0 and s.energy_actions==3)
	s=data();var ids=[s.batteries[0].uid,s.batteries[1].uid];s.partners[s.operator_id].p=s.DEPOTS[0];ticks(s,1)
	check("operator cannot pick cargo for courier",s.cargo==0 and s.batteries.size()==2)
	s.partners[1].p=s.DEPOTS[0];ticks(s,1);s.partners[1].p=s.DEPOTS[1];ticks(s,1)
	var third=s.make_battery(s.partners[1].p,-1,true);ticks(s,3)
	check("only courier collects; maximum two, third stays on field",s.cargo==2 and s.batteries.size()==1 and third and by_id(s,ids[0]).is_empty() and by_id(s,ids[1]).is_empty())
	s.partners[1].p=s.CORE;ticks(s,1)
	check("auto-delivery consumes only whole capsules that fit: 3+3=6, one still held",s.cargo==1 and s.energy==6 and s.deliveries==1)
	check("at 6, 7, or 8 energy capsule is retained rather than partially discarded",partial())
	s.consume();ticks(s,1)
	check("bank now has room: held capsule deposits from 5 to 8 once",s.energy==8 and s.cargo==0 and s.deliveries==2)
	check("resource ledger: start + delivered*3 − fires equals bank",3+3*s.deliveries-s.energy_actions==s.energy)
	s=data();s.partners[1].p=s.DEPOTS[1];ticks(s,1);s.partners[1].p=s.CORE+Vector2(35,0)
	var wait=s.replenish[1];ticks(s,220)
	var before=s.batteries.size()
	ticks(s,90)
	check("used depot reappears after 4–5 seconds, not during first 3.68s",wait>=4 and wait<=5 and before==1 and s.batteries.size()==2,wait)
	s=data();s.energy=0;s.batteries.clear();s.replenish.clear();s.partners[1].p=s.CORE+Vector2(38,0);ticks(s,1)
	var emergency=s.batteries.duplicate(true);s.partners[1].p=emergency[0].p;ticks(s,1);s.partners[1].p=s.CORE;ticks(s,1)
	check("empty-bank rescue spawns nearest available battery and can restore 3 energy",emergency.size()==1 and eq2(emergency[0].p,s.DEPOTS[1]) and s.energy==3 and s.deliveries==1)

func partial():
	for initial in [6,7,8]:
		var s=data();s.cargo=1;s.energy=initial
		if s.deliver() or s.cargo!=1 or s.energy!=initial:return false
	return true

func switch_cases():
	var s=data();s.partners[1].p=s.DEPOTS[0];ticks(s,1);s.partners[1].p=s.DEPOTS[1];ticks(s,1);s.partners[1].p=s.CORE+Vector2(80,0)
	s.advance_duo(H,STILL,[true,true]);ticks(s,1)
	check("both actions in combat never swap roles",s.operator_id==0 and not s.swap_done)
	s.elapsed=39.975;ticks(s,1,STILL,[true,true]);ticks(s,2,STILL,[true,true])
	check("keys already held before break do not count as consent",s.operator_id==0 and not s.swap_ready[0] and not s.swap_ready[1])
	ticks(s,1);s.advance_duo(H,STILL,[true,false]);ticks(s,3)
	check("one fresh confirmation only sets its own flag",s.swap_ready==[true,false] and s.operator_id==0)
	var before=s.cargo+s.batteries.size();var pos0=s.partners[0].p;var pos1=s.partners[1].p
	s.advance_duo(H,STILL,[false,true]);var loose=[];for b in s.batteries:
		if b.loose:loose.append(b)
	check("second confirmation swaps once, both capsules preserved and player locations unchanged",s.operator_id==1 and s.cargo==0 and loose.size()==2 and before==s.cargo+s.batteries.size() and eq2(pos0,s.partners[0].p) and eq2(pos1,s.partners[1].p))
	ticks(s,2);ticks(s,1,STILL,[true,true]);check("cannot switch twice in same rest",s.operator_id==1)
	s.partners[0].p=s.DROP;ticks(s,24)
	check("new courier can collect both dropped capsules after grace",s.cargo==2)
	s.elapsed=45.01;ticks(s,1);check("leaving break clears stale ready flags",s.swap_ready==[false,false])
	s.elapsed=84.99;ticks(s,1);ticks(s,1,STILL,[true,true]);check("second rest allows an independently confirmed switch back",s.operator_id==0)
	s=data();s.elapsed=39.99;s.partners[0].p=s.CORE+Vector2(5,0);s.spawn_enemy(s.CORE+Vector2(20,0),false,31);s.advance_duo(H,STILL,[true,false]);ticks(s,20,STILL,[true,false])
	findings.append({"observation":"drone 5px outside core at start of actual 40–45s intermission; operator constantly holds action","coreAfter":s.shields,"pulseUsed":s.energy_actions,"time":s.elapsed})
	check("regression: operator can stop a late drone during rest (no unanswerable leak)",s.elapsed>=40 and s.elapsed<45 and s.shields==4 and s.energy_actions==1 and s.score==100,findings[-1])
	s=data();s.elapsed=40.05;ticks(s,1);s.advance_duo(H,STILL,[true,false]);ticks(s,1)
	s.spawn_enemy(s.CORE+Vector2(105,0),true,0);s.advance_duo(H,STILL,[false,true]);ticks(s,30,STILL,[false,true])
	check("confirming a swap is not an accidental shot for the new operator",s.operator_id==1 and s.energy_actions==0 and s.shots.is_empty())
	ticks(s,1);ticks(s,1,STILL,[false,true]);check("new operator can shoot a remaining drone after releasing and pressing again",s.operator_id==1 and s.energy_actions==1)
	s=data();var i=s.spawn_enemy(Vector2(82,80),false,0);var j=s.spawn_enemy(Vector2(110,80),false,0);var k=s.spawn_enemy(Vector2(140,80),false,0)
	s.hit_enemy(i);s.hit_enemy(i);s.hit_enemy(j);s.hit_enemy(k)
	check("shared 3-target cascade scores 100+200+300 exactly once",s.score==600 and s.kills==3)
	s.spawn_enemy(s.CORE,false,0);ticks(s,3);check("one contact subtracts exactly one shared shield",s.shields==3 and s.enemies.is_empty())
	for num in range(3):s.spawn_enemy(s.CORE,false,0)
	ticks(s,4);var t=s.elapsed;ticks(s,60,STILL,[true,true])
	check("four core breaches cause one common loss, simulation stopped",s.state=="lost" and s.shields==0 and s.elapsed==t)
	s=data();s.elapsed=129.99;s.spawn_enemy(s.CORE,false,0);ticks(s,3)
	check("deadline wins with live core, not a simultaneous post-finish leak",s.state=="won" and s.shields==4 and s.elapsed==130)
	s=data();s.partners[1].p=s.DEPOTS[0];s.advance_duo(H,[Vector2.RIGHT,Vector2.ZERO],[true,false]);s.set_paused(true)
	var old=[s.elapsed,s.energy,s.cargo,s.score,s.partners[0].p,s.partners[1].p,s.shots.duplicate(true),filtered(s.batteries),s.replenish.duplicate(true),s.swap_ready.duplicate()]
	ticks(s,600,[Vector2.DOWN,Vector2.LEFT],[true,true]);var current=[s.elapsed,s.energy,s.cargo,s.score,s.partners[0].p,s.partners[1].p,s.shots.duplicate(true),filtered(s.batteries),s.replenish.duplicate(true),s.swap_ready.duplicate()]
	check("pause freezes energy, depot clocks, inputs and positions for ten seconds",old==current);s.set_paused(false);ticks(s,1);check("resume runs precisely next step",absf(s.elapsed-float(old[0])-H)<.00001)
	var restart_ok=true
	for n in range(10):
		s.start_duo(77,1)
		if s.partners.size()!=2 or s.batteries.size()!=2 or s.cargo!=0 or s.energy!=3 or s.shields!=4 or s.elapsed!=0 or not s.enemies.is_empty() or not s.shots.is_empty() or s.energy_actions or s.deliveries or s.swap_ready!=[false,false]: restart_ok=false
		s.consume();s.spawn_enemy(s.CORE);ticks(s,2)
	check("10 consecutive restarts reset both players, ledger, spawns and consent",restart_ok)

func toward(pos,target):
	var d=target-pos
	return Vector2(signf(d.x),signf(d.y)) if absf(d.x)>2 and absf(d.y)>2 else (Vector2(signf(d.x),0) if absf(d.x)>2 else (Vector2(0,signf(d.y)) if absf(d.y)>2 else Vector2.ZERO))

func play(seed_value,op,play_operator,play_courier):
	var s=data(seed_value,op)
	var peak=0;var min_e=3;var deadbank=0;var max_bats=0;var deadlocks=0;var ledger=true
	var gap_target=-1;var target_id=-1
	var wait=0.0
	var engaged=-1
	while s.state=="playing":
		var po:Vector2=s.partners[s.operator_id].p;var pc:Vector2=s.partners[s.courier_id()].p
		var oc=Vector2.ZERO;var cc=Vector2.ZERO;var fire=false
		if play_operator:
			var threat={};var et=INF
			for e in s.enemies:
				var when=e.p.distance_to(s.CORE)/maxf(1,e.speed)
				if e.id==target_id: when-=.3
				if when<et:et=when;threat=e
			if threat.is_empty():oc=toward(po,s.CORE)
			else:
				target_id=threat.id
				var dv:Vector2=threat.p-s.CORE;var v:Vector2=threat.p.direction_to(s.CORE)*threat.speed
				var wish=Vector2(signf(dv.x),0) if absf(dv.x)>=absf(dv.y) else Vector2(0,signf(dv.y))
				var difference:Vector2=threat.p-po;var lead:Vector2=threat.p+v*(po.distance_to(threat.p)/300.0)
				var lateral=lead.y-po.y if wish.x!=0 else lead.x-po.x
				var along=difference.dot(wish)
				if absf(lateral)>4.4:
					oc=Vector2(0,signf(lateral)) if wish.x!=0 else Vector2(signf(lateral),0)
				elif along>12:
					oc=wish if s.partners[s.operator_id].look!=wish else Vector2.ZERO
					var pentry=po+wish*12.0
					var inflight=false
					for b in s.shots:
						var d:Vector2=threat.p-b.p
						if b.v.normalized().dot(wish)>.999 and d.dot(wish)>-5 and absf(d.cross(wish))<7:
							if threat.hp==1:inflight=true
					fire=not inflight
				else:oc=toward(po,s.CORE)
		if play_courier:
			var near={};var distance=INF
			for b in s.batteries:
				var dist=pc.distance_to(b.p)
				if dist<distance:distance=dist;near=b
			if s.cargo>0 and s.energy<=5:cc=toward(pc,s.CORE)
			elif s.cargo<2 and not near.is_empty():cc=toward(pc,near.p)
			elif s.cargo>0:cc=toward(pc,s.CORE)
		s.advance_duo(H,map_m(s,oc,cc),map_h(s,fire,false))
		peak=maxi(peak,s.enemies.size());min_e=mini(min_e,s.energy)
		if s.energy==0:deadbank+=1
		max_bats=maxi(max_bats,s.batteries.size())
		if s.state=="playing" and s.energy==0 and not s.cargo and s.batteries.is_empty():deadlocks+=1
		if s.energy!=3+s.deliveries*3-s.energy_actions or s.energy<0 or s.energy>8 or s.cargo>2:ledger=false
	return {"seed":seed_value,"op":op,"operators":play_operator,"couriers":play_courier,"state":s.state,"t":snappedf(s.elapsed,.001),"shields":s.shields,"score":s.score,"fires":s.energy_actions,"deliveries":s.deliveries,"peakDrones":peak,"minEnergy":min_e,"secondsEmpty":snappedf(deadbank/60.0,.01),"maxBatteries":max_bats,"deadlocks":deadlocks,"ledger":ledger}
func run_all():
	basic();switch_cases()
	var wins=0;var idle_lost=0;var no_one_wins=0;var integrity=true
	for seed_value in [11,23,37,77,101]:
		for mode in [[true,true],[true,false],[false,true],[false,false]]:
			var t=play(seed_value,seed_value%2,mode[0],mode[1]);trials.append(t);print("TRIAL ",JSON.stringify(t))
			if mode[0] and mode[1] and t.state=="won":wins+=1
			if not mode[0] and not mode[1] and t.state=="lost":idle_lost+=1
			if mode[0]!=mode[1] and t.state=="won":no_one_wins+=1
			integrity=integrity and t.ledger and t.deadlocks==0 and t.maxBatteries<=3 and t.peakDrones<=12
	var both_owners=true
	for seed_value in [11,23,37,77,101]:
		var alternate=play(seed_value,0,true,true)
		both_owners=both_owners and alternate.state=="won" and alternate.ledger and alternate.deadlocks==0
		trials.append(alternate)
	check("second initial role assignment also wins full 130s using public player inputs",both_owners)
	check("production ledger never leaks/duplicates and initial battery rescue never deadlocks",integrity)
	check("two scripted partners complete actual waves using only ordinary movement and action",wins>0,str(wins)+"/5; synthetic players, not human playtest")
	check("both inactive lose; either role alone cannot complete through this simple strategy",idle_lost==5 and no_one_wins==0)
	var n=0
	for c in checks:
		if not c["pass"]:n+=1
	print("TWIN_INDEPENDENT_JSON ",JSON.stringify({"checks":checks,"failed":n,"trials":trials,"observations":findings}));quit(1 if n else 0)

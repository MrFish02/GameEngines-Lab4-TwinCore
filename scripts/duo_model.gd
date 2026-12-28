extends "res://scripts/run_model.gd"
## Один матч на двоих: оружие, враги, ядро и счёт — общие с Neon Defense.
const DEPOTS = [Vector2(218,161),Vector2(422,219)]
const DROP = Vector2(320,217)
var operator_id = 0
var partners:Array[Dictionary] = []
var energy = 3
var cargo = 0
var batteries:Array[Dictionary] = []
var replenish = {}
var next_battery = 1
var swap_ready = [false,false]
var swap_done = false
var previous_holds = [false,false]
var break_tag = -1
var no_power_cool = 0.0
var pickup_grace = 0.0
var deliveries = 0
var energy_actions = 0
var operator_release = false

func _init():
	director.cfg = preload("res://data/duo_waves.tres")

func courier_id() -> int: return 1-operator_id

func start_duo(seed_value:int=77, first_operator:int=0):
	operator_id=clampi(first_operator,0,1)
	partners.clear()
	for i in range(2):
		var pos=CORE+Vector2(-28 if i==0 else 28,18 if i==0 else -18)
		partners.append({"p":pos,"look":Vector2.RIGHT if i==0 else Vector2.LEFT,"previous":Vector2.ZERO,"dash_left":0.0,"dash_cd":0.0,"dash_vec":Vector2.RIGHT,"push":Vector2.ZERO,"touch":0.0})
	energy=3
	cargo=0
	batteries.clear()
	replenish.clear()
	next_battery=1
	swap_ready=[false,false]
	swap_done=false
	previous_holds=[false,false]
	break_tag=-1
	no_power_cool=0
	pickup_grace=0
	deliveries=0
	energy_actions=0
	operator_release=false
	super.start_run(seed_value)
	make_battery(DEPOTS[0],0,false)
	make_battery(DEPOTS[1],1,false)
	_sync_operator()

func _sync_operator():
	player_pos=partners[operator_id].p
	facing=partners[operator_id].look

func consume()->bool:
	if energy<=0: return false
	energy-=1
	energy_actions+=1
	return true

func deliver()->bool:
	# Капсула целая: для сдачи нужны все три ячейки, остаток остаётся у курьера.
	if cargo<=0 or energy+3>8: return false
	energy+=3
	cargo-=1
	deliveries+=1
	emit_event("charge",CORE,energy)
	return true

func make_battery(pos:Vector2,station:int,loose:bool):
	if batteries.size()>=3: return false
	batteries.append({"uid":next_battery,"p":pos,"station":station,"loose":loose})
	next_battery+=1
	return true

func _supply(dt):
	pickup_grace=maxf(0,pickup_grace-dt)
	for station in replenish.keys():
		replenish[station]-=dt
		if replenish[station]>0: continue
		# Резервируем место под сброс переносимого груза при смене ролей.
		if batteries.size()+cargo>=3: continue
		var occupied=false
		for bat in batteries:
			if bat.station==station: occupied=true
		if not occupied: make_battery(DEPOTS[station],station,false)
		replenish.erase(station)
	if energy==0 and batteries.is_empty():
		var p=partners[courier_id()].p
		var station=0 if p.distance_to(DEPOTS[0])<p.distance_to(DEPOTS[1]) else 1
		make_battery(DEPOTS[station],station,false)
		replenish.erase(station)
	var c=partners[courier_id()]
	if pickup_grace<=0:
		for i in range(batteries.size()-1,-1,-1):
			if cargo>=2: break
			var bat=batteries[i]
			if c.p.distance_squared_to(bat.p)<=13.0*13.0:
				batteries.remove_at(i)
				cargo+=1
				if bat.station>=0 and not bat.loose:
					replenish[bat.station]=director.rng.randf_range(4.0,5.0)
				emit_event("pickup",bat.p,cargo)
	if c.p.distance_squared_to(CORE)<=22.0*22.0:
		while deliver(): pass

func _rest_at(t):
	if t>=40.0 and t<45.0:return 0
	if t>=85.0 and t<90.0:return 1
	return -1

func _swap():
	if swap_done: return
	var held=cargo
	for i in range(held):
		var drop=DROP+Vector2((i*2-1)*7,0)
		if make_battery(drop,-1,true): cargo-=1
	# Резерв в _supply гарантирует место для сброшенных капсул.
	operator_id=1-operator_id
	cooldown=0
	swap_done=true
	operator_release=true
	pickup_grace=.35
	for p in partners:
		p.dash_left=0
		p.dash_cd=0
	emit_event("swap",CORE,operator_id)

func _facing(old,prev,mv):
	var h=signf(mv.x)
	var v=signf(mv.y)
	if h==0 and v==0:return old
	if h!=0 and v!=0:
		if signf(prev.x)!=h:return Vector2(h,0)
		if signf(prev.y)!=v:return Vector2(0,v)
		if old==Vector2(0,v):return old
		return Vector2(h,0)
	return Vector2(h,0) if h!=0 else Vector2(0,v)

func advance_duo(dt:float,moves:Array,holds:Array):
	if state!="playing" or dt<=0 or partners.size()!=2:return
	if dt>STEP+.00001:
		var remain=dt
		while remain>.0000001 and state=="playing":
			var part=minf(STEP,remain)
			_duo_tick(part,moves,holds)
			remain-=part
	else:_duo_tick(dt,moves,holds)

func _duo_tick(dt,moves,holds):
	elapsed+=dt
	if elapsed+.000001>=ROUND:
		elapsed=ROUND
		finish("won")
		return
	director.update(self,dt)
	var rest=_rest_at(elapsed)
	if rest!=break_tag:
		break_tag=rest
		swap_ready=[false,false]
		swap_done=false
	var edge=[holds[0] and not previous_holds[0],holds[1] and not previous_holds[1]]
	previous_holds=[holds[0],holds[1]]
	cooldown=maxf(0,cooldown-dt)
	no_power_cool=maxf(0,no_power_cool-dt)
	if rest>=0 and not swap_done:
		for i in range(2):
			if edge[i]:swap_ready[i]=true
		if swap_ready[0] and swap_ready[1]:_swap()
	for i in range(2):
		var p=partners[i]
		var mv:Vector2=moves[i]
		p.look=_facing(p.look,p.previous,mv)
		p.previous=mv
		p.touch=maxf(0,p.touch-dt)
		p.dash_cd=maxf(0,p.dash_cd-dt)
		if i==courier_id() and edge[i] and rest<0 and p.dash_cd<=0.000001:
			p.dash_cd=2
			p.dash_left=.18
			p.dash_vec=mv.normalized() if mv.length_squared()>.001 else p.look
			emit_event("dash",p.p,i)
		var dash_time=minf(dt,p.dash_left)
		p.dash_left=maxf(0,p.dash_left-dt)
		p.p+=(p.dash_vec*(40.0/.18)*dash_time+118.0*mv.limit_length(1)* (dt-dash_time)+p.push*dt)
		p.p=p.p.clamp(Vector2(LIMIT.position.x,44),Vector2(LIMIT.end.x,326))
		p.push=p.push.move_toward(Vector2.ZERO,310.0*dt)
	_sync_operator()
	if not holds[operator_id]: operator_release=false
	if holds[operator_id] and not operator_release and (rest<0 or not enemies.is_empty()) and cooldown<=.000001:
		if consume():
			cooldown=.35
			shots.append({"p":player_pos+facing*12,"v":facing*300.0})
			emit_event("fire",player_pos+facing*12)
		elif no_power_cool<=.000001:
			no_power_cool=1
			emit_event("empty",player_pos)
	_supply(dt)
	_move_shots(dt)
	if state!="playing":return
	# Общая система врагов снимает заряды ядра. Контакт двух игроков не блокирует пути.
	contact_wait=10.0
	_move_enemies(dt)
	for p in partners:
		for e in enemies:
			if p.touch<=0 and p.p.distance_squared_to(e.p)<14.0*14:
				var away=e.p.direction_to(p.p)
				p.push=(Vector2.UP if away==Vector2.ZERO else away)*60
				p.touch=.2
				break

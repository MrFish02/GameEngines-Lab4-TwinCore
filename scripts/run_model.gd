extends RefCounted
## Модель ничего не знает об экране, звуковой карте или мыши.
signal event(kind, at, amount)
const CORE = Vector2(320,190)
const LIMIT = Rect2(31,40,578,292)
const ROUND = 130.0
const STEP = 1.0/60.0
var director = preload("res://scripts/wave_director.gd").new()
var state = "menu"
var elapsed = 0.0
var shields = 4
var score = 0
var enemies:Array[Dictionary] = []
var shots:Array[Dictionary] = []
var gates_pending:Array[Dictionary] = []
var player_pos = Vector2(285,204)
var facing = Vector2.RIGHT
var push = Vector2.ZERO
var cooldown = 0.0
var contact_wait = 0.0
var next_id = 1
var kills = 0
var best_chain = 0
var chain_last = 0

func emit_event(kind, at, amount = 0):
	event.emit(kind, at, amount)

func start_run(seed_value:int=77):
	state = "playing"
	elapsed = 0
	shields = 4
	score = 0
	enemies.clear()
	shots.clear()
	gates_pending.clear()
	player_pos = director.cfg.start_position
	facing = Vector2.RIGHT
	push = Vector2.ZERO
	cooldown = 0
	contact_wait = 0
	next_id = 1
	kills = 0
	best_chain = 0
	chain_last = 0
	director.restart(seed_value)
	emit_event("start", CORE)

func set_paused(value:bool):
	if value and state == "playing": state = "paused"
	elif not value and state == "paused": state = "playing"

func to_menu():
	state = "menu"
	enemies.clear()
	gates_pending.clear()
	shots.clear()

func spawn_enemy(at:Vector2, heavy:bool=false, speed:float=-1.0) -> int:
	if enemies.size() >= director.cfg.max_enemies: return -1
	var id = next_id
	next_id += 1
	enemies.append({"id":id,"p":at,"heavy":heavy,"hp":2 if heavy else 1,"speed":(23.0 if heavy else 32.0) if speed < 0 else speed,"flash":0.0,"born":elapsed})
	return id

func index_of(id:int) -> int:
	for i in range(enemies.size()):
		if enemies[i].id == id: return i
	return -1

func hit_enemy(id:int, damage:int=1):
	# Удаляем до импульса. Даже кольцевая цепь не начислит очки повторно.
	if state != "playing": return
	var first = index_of(id)
	if first < 0 or damage <= 0: return
	var todo = [[id,damage]]
	var chain = 0
	while not todo.is_empty():
		var pair = todo.pop_front()
		var i = index_of(pair[0])
		if i < 0: continue
		var e = enemies[i]
		e.hp -= pair[1]
		e.flash = .08
		emit_event("hit", e.p)
		if e.hp > 0: continue
		enemies.remove_at(i)
		chain += 1
		kills += 1
		var mult = mini(3,chain)
		score += 100*mult
		emit_event("burst",e.p,mult)
		for near in enemies:
			if e.p.distance_squared_to(near.p) <= 36.0*36.0:
				todo.append([near.id,1])
	if chain > 0:
		chain_last = chain
		best_chain = maxi(best_chain,chain)

func finish(outcome):
	if state != "playing": return
	state = outcome
	emit_event(outcome,CORE,score)

func advance(dt:float, move:Vector2, aim_world:Vector2, held:bool):
	if state != "playing" or dt <= 0: return
	# Обычный вызов — один тик Godot; дробим большой шаг для диагностики.
	if dt > STEP+.00001:
		var remain = dt
		while remain > .0000001 and state == "playing":
			var part = minf(STEP,remain)
			_tick(part, move, aim_world, held)
			remain -= part
	else: _tick(dt,move,aim_world,held)

func _tick(dt,move,aim_world,held):
	elapsed += dt
	if elapsed + .000001 >= ROUND:
		elapsed = ROUND
		finish("won")
		return
	director.update(self,dt)
	var m = move.limit_length(1.0)
	player_pos += (118.0*m + push)*dt
	player_pos = player_pos.clamp(LIMIT.position,LIMIT.end)
	push = push.move_toward(Vector2.ZERO,310.0*dt)
	contact_wait = maxf(0,contact_wait-dt)
	var aim = aim_world-player_pos
	if aim.length_squared() > .001: facing = aim.normalized()
	cooldown -= dt
	if held and cooldown <= .000001:
		shots.append({"p":player_pos+facing*10.0,"v":facing*300.0})
		cooldown = maxf(cooldown,-dt)+.24
		emit_event("fire",player_pos+facing*11)
	if not held: cooldown = maxf(0.0,cooldown)
	_move_shots(dt)
	if state != "playing": return
	_move_enemies(dt)

func _move_shots(dt):
	for i in range(shots.size()-1,-1,-1):
		var b = shots[i]
		var start = b.p
		var travel = b.v*dt
		var end = start+travel
		# Ищем первое пересечение на пройденном отрезке, а не только в конце кадра.
		var first = -1
		var first_t = INF
		var path_length = maxf(.000001,travel.length())
		var unit = travel/path_length
		for e in enemies:
			var radius = 9.0 if e.heavy else 7.0
			var relative = e.p-start
			var along = relative.dot(unit)
			var lateral_sq = maxf(0.0,relative.length_squared()-along*along)
			if lateral_sq > radius*radius: continue
			var reach = sqrt(maxf(0.0,radius*radius-lateral_sq))
			var enter = maxf(0.0,along-reach)
			if along+reach < 0.0 or enter > path_length: continue
			if enter < first_t:
				first_t = enter
				first = e.id
		if first != -1:
			shots.remove_at(i)
			hit_enemy(first)
		elif not Rect2(24,30,592,311).has_point(end): shots.remove_at(i)
		else: b.p = end

func _move_enemies(dt):
	var shifts = []
	for e in enemies:
		var sep = Vector2.ZERO
		for other in enemies:
			if other.id == e.id: continue
			var delta = e.p-other.p
			var ds = delta.length_squared()
			if ds < 14.0*14.0:
				if ds < .00001: sep += Vector2.RIGHT if e.id%2 == 0 else Vector2.LEFT
				else: sep += delta.normalized()*(14.0-sqrt(ds))/14.0
		shifts.append((e.p.direction_to(CORE)*e.speed + sep.limit_length(1.3)*19.0)*dt)
	for i in range(enemies.size()-1,-1,-1):
		var e = enemies[i]
		e.p += shifts[i]
		e.flash = maxf(0.0,e.flash-dt)
		if e.p.distance_squared_to(CORE) <= 15.0*15.0:
			enemies.remove_at(i)
			shields = maxi(0,shields-1)
			emit_event("leak",CORE,shields)
			if shields == 0:
				finish("lost")
				return
		elif contact_wait <= 0 and player_pos.distance_squared_to(e.p) < 14.0*14.0:
			var away = e.p.direction_to(player_pos)
			push = (Vector2.UP if away == Vector2.ZERO else away)*60
			contact_wait = .2

extends RefCounted
## Директор выдаёт предупреждение, но не рисует и не двигает дронов.
var cfg = preload("res://data/waves.tres")
var rng = RandomNumberGenerator.new()
var next_at = 2.45
var group = 0
var subtotal = 0
var heavies = 0
var current_phase = -2
var group_id = 0

func restart(seed_value):
	rng.seed = seed_value
	next_at = 2.45
	group = 0
	subtotal = 0
	heavies = 0
	current_phase = -2
	group_id = 0

func phase_at(t):
	for i in range(cfg.wave_starts.size()):
		if t >= cfg.wave_starts[i] and t < cfg.wave_ends[i]:
			return i
	return -1

func gate_for(phase, number):
	if phase == 0:
		return 1 if number < 3 or number % 2 == 0 else 3
	if phase == 1: return 0 if number % 2 == 0 else 2
	return cfg.entry_pattern[number % cfg.entry_pattern.size()]

func update(s, dt):
	var phase = phase_at(s.elapsed)
	if phase != current_phase:
		if current_phase != -2:
			s.emit_event("wave" if phase >= 0 else "break",s.CORE)
		current_phase = phase
		group = 0
		subtotal = 0
		heavies = 0
		s.gates_pending.clear()
		next_at = s.elapsed + (2.45 if s.elapsed < 0.1 else 0.5)
	if phase < 0: return
	for i in range(s.gates_pending.size()-1,-1,-1):
		var pending = s.gates_pending[i]
		pending.left -= dt
		if pending.left <= 0.00001:
			if s.enemies.size() < cfg.max_enemies:
				s.spawn_enemy(pending.p,pending.heavy,pending.speed)
			s.gates_pending.remove_at(i)
	if s.elapsed + .00001 < next_at: return
	next_at += rng.randf_range(cfg.gap_min[phase], cfg.gap_max[phase])
	if s.elapsed + cfg.warning_seconds >= cfg.wave_ends[phase]: return
	var n = 1 if phase == 0 else (2 if phase == 1 else 2 + group % 2)
	var gate_index = gate_for(phase,group)
	group += 1
	group_id += 1
	for j in range(n):
		if s.enemies.size()+s.gates_pending.size() >= cfg.max_enemies: break
		var g = gate_index
		if phase == 2 and n == 3 and j == 2: g = (g+2)%4
		var tangent = Vector2.RIGHT if g % 2 == 0 else Vector2.DOWN
		var off = 0.0 if n == 1 else (-8.0 if j == 0 else (8.0 if j == 1 else 0.0))
		var at = cfg.gates[g] + tangent * off
		subtotal += 1
		var heavy = heavies < int(floor(subtotal*cfg.heavy_share[phase]+0.0001))
		if heavy: heavies += 1
		var speed = rng.randf_range(20.0,28.0) if heavy else rng.randf_range(26.0,38.0)
		s.gates_pending.append({"p":at,"gate":g,"left":cfg.warning_seconds,"heavy":heavy,"speed":speed,"group":group_id})
	s.emit_event("warning",cfg.gates[gate_index])

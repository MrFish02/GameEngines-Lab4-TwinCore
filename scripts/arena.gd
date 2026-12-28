extends Node2D
## Арена — представление. Правила попаданий и очки живут в run_model.gd.
const PLAYER = preload("res://scenes/Player.tscn")
const ENEMY = preload("res://scenes/Enemy.tscn")
const PULSE = preload("res://scenes/Pulse.tscn")
const CORE_ART = preload("res://scenes/Core.tscn")
const TEAL = Color("#52e1c0")
const AMBER = Color("#ffc25a")
const RED = Color("#ff7867")
var board
var sim
var player_art
var core_art
var villains = {}
var bullets = []
var particles = []
var rings = []
var marks = []
var rng = RandomNumberGenerator.new()
var clock = 0.0
var shake = 0.0
var core_hit = 0.0
var reduced = false
var mouse = Vector2.ZERO
var overlay
var last_motion = 0.0

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var path = "res://assets/art/arena.png"
	if ResourceLoader.exists(path): board = load(path)
	rng.seed = 28563
	core_art = CORE_ART.instantiate()
	add_child(core_art)
	player_art = PLAYER.instantiate()
	add_child(player_art)
	overlay = Node2D.new()
	add_child(overlay)
	overlay.z_index = 5
	overlay.draw.connect(_draw_overlay)

func reset():
	particles.clear()
	rings.clear()
	marks.clear()
	shake = 0
	core_hit = 0
	position = Vector2.ZERO

func notice(kind,at,amount):
	match kind:
		"fire": _spark(at,3,Color("#c5ffdb"),45,.075)
		"hit": _spark(at,3,Color("#fff5d5"),46,.08)
		"burst":
			_spark(at,8,RED,43,.30)
			rings.append({"p":at,"s":.0,"max":.26,"r":36.0,"c":RED})
			if amount > 1: marks.append({"p":at+Vector2(5,-11),"s":0.0,"t":"×"+str(amount)})
			shake = maxf(shake,.08)
		"leak":
			_spark(at,10,AMBER,53,.28)
			rings.append({"p":at,"s":.0,"max":.36,"r":30.0,"c":AMBER})
			core_hit = .28
			shake = .24
		"start": reset()

func _spark(at,n,c,speed,life):
	for i in range(n):
		if particles.size() >= 128: break
		var v = Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(speed*.4,speed)
		particles.append({"p":at,"v":v,"s":life,"max":life,"c":c})

func sync(s,dt,advancing,reduced_motion,aim):
	sim = s
	reduced = reduced_motion
	mouse = aim
	if advancing:
		clock += dt
		core_hit = maxf(0,core_hit-dt)
		shake = maxf(0,shake-dt)
		for i in range(particles.size()-1,-1,-1):
			var a = particles[i]
			a.s -= dt
			if a.s <= 0: particles.remove_at(i)
			else:
				a.p += a.v*dt
				a.v *= exp(-4.0*dt)
		for i in range(rings.size()-1,-1,-1):
			var a = rings[i]
			a.s += dt
			if a.s >= a.max: rings.remove_at(i)
		for i in range(marks.size()-1,-1,-1):
			marks[i].s += dt
			if marks[i].s >= .5: marks.remove_at(i)
		if not reduced and shake > 0:
			var size = mini(2,ceili(shake*7))
			position = Vector2(rng.randi_range(-size,size),rng.randi_range(-size,size))
		else: position = Vector2.ZERO
	if reduced: position = Vector2.ZERO
	core_art.position = s.CORE
	core_art.charge = s.shields
	core_art.timer = clock
	core_art.flash = core_hit
	core_art.scale = Vector2.ONE*(1.0-minf(.14,core_hit*.48))
	core_art.queue_redraw()
	player_art.position = s.player_pos.round()
	player_art.rotation = s.facing.angle()
	player_art.visible = s.state != "menu"
	var present = {}
	for e in s.enemies:
		present[e.id] = true
		if not villains.has(e.id):
			var actor = ENEMY.instantiate()
			add_child(actor)
			villains[e.id] = actor
		var item = villains[e.id]
		item.position = e.p.round()
		item.rotation = e.p.direction_to(s.CORE).angle()
		item.kind = "tank" if e.heavy else "scout"
		item.flash = e.flash
		item.modulate.a = clampf((s.elapsed-e.born)/.15,.42,1.0)
		item.queue_redraw()
	for id in villains.keys():
		if not present.has(id):
			villains[id].queue_free()
			villains.erase(id)
	while bullets.size() < s.shots.size():
		var b = PULSE.instantiate()
		add_child(b)
		bullets.append(b)
	while bullets.size() > s.shots.size(): bullets.pop_back().queue_free()
	for i in range(bullets.size()):
		bullets[i].position = s.shots[i].p.round()
		bullets[i].rotation = s.shots[i].v.angle()
	queue_redraw()
	overlay.queue_redraw()

func _draw():
	draw_rect(Rect2(0,0,640,360),Color("#0c131e"))
	if board:
		draw_texture(board,Vector2.ZERO)
	else:
		for x in range(19,630,16):
			for y in range(40,340,16): draw_rect(Rect2(x,y,1,1),Color("#263440"))
		draw_rect(Rect2(27,32,586,308),Color("#344450"),false,1)
		for g in [Vector2(320,37),Vector2(605,190),Vector2(320,333),Vector2(35,190)]:
			draw_arc(g,14,0,TAU,16,Color("#526069"),1)
	if not sim: return
	var alerted = {}
	for request in sim.gates_pending:
		var g = request.gate
		if alerted.has(g): continue
		alerted[g] = true
		var pos = sim.director.cfg.gates[g]
		var inward = pos.direction_to(sim.CORE)
		var side = inward.orthogonal()
		var t = 1.0-request.left/sim.director.cfg.warning_seconds
		for j in range(2):
			var p = pos + inward*(6+j*5+floor(t*3))
			draw_polyline(PackedVector2Array([p+side*5-inward*3,p,p-side*5-inward*3]),AMBER if j==0 else RED,2)
		draw_line(pos+side*13,pos+side*13+inward*(3+t*6),RED,1)
		draw_line(pos-side*13,pos-side*13+inward*(3+t*6),RED,1)

func _draw_overlay():
	for a in rings:
		var t = a.s/a.max
		var c = a.c
		c.a = (1-t)*.73
		overlay.draw_arc(a.p,2+a.r*t,0,TAU,24,c,1)
	for a in particles:
		var c = a.c
		c.a = minf(1.0,a.s/a.max*1.6)
		overlay.draw_rect(Rect2(a.p.round(),Vector2(2,2)),c)
	for a in marks:
		var p = a.p + Vector2.UP*a.s*14
		overlay.draw_string(ThemeDB.fallback_font,p.round(),a.t,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#ffc25a"))
	if sim and sim.state == "playing" and Rect2(24,33,592,306).has_point(mouse):
		var p = mouse.round()
		for v in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			overlay.draw_line(p+v*3,p+v*6,Color("#c4eee5"),1)
		overlay.draw_rect(Rect2(p,Vector2.ONE),Color("#ffc25a"))

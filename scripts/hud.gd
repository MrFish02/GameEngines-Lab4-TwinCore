extends Control
## Простой терминал: одно активное окно. Мышь и клавиатура вызывают одни команды.
signal command(action, value)
const WHITE = Color("#e0eee9")
const FOG = Color("#a5bac0")
const DIM = Color("#74909a")
const TEAL = Color("#52e1c0")
const GOLD = Color("#ffc25a")
const RED = Color("#ff7867")
const PLATE = Color("#14222f")
const EDGE = Color("#344b58")
const BG = Color("#0d1722")
var sim
var profile
var mode = "menu"
var settings_origin = "menu"
var focus_idx = 0
var hovered = -1
var options = []
var hero
var banner = ""
var banner_left = 0.0
var stamp = 0.0
var final_record = false
var mouse_local = Vector2(-1,-1)

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var p = "res://assets/art/core.png"
	if ResourceLoader.exists(p): hero = load(p)
	switch("menu")

func attach(s,p):
	sim = s
	profile = p
	s.event.connect(notice)
	queue_redraw()

func switch(next):
	mode = next
	focus_idx = 0
	hovered = -1
	options.clear()
	match mode:
		"menu":
			_add("Начать смену","start",Rect2(87,212,190,27))
			_add("Настройки","settings",Rect2(87,247,100,23))
			_add("Выход","exit",Rect2(195,247,82,23))
		"paused":
			_add("Продолжить","resume",Rect2(191,157,258,25))
			_add("Начать заново","restart",Rect2(191,190,258,23))
			_add("Настройки","settings",Rect2(191,220,124,23))
			_add("В меню","menu",Rect2(325,220,124,23))
		"result":
			_add("Ещё раз","restart",Rect2(184,216,139,27))
			_add("В меню","menu",Rect2(335,216,119,27))
		"settings":
			for i in range(5):
				_add(["Общая громкость","Музыка","Эффекты","Полный экран","Меньше движения"][i],["master","music","fx","fullscreen","reduced"][i],Rect2(168,94+i*30,304,24))
			_add("Назад","back",Rect2(168,253,304,23))
	queue_redraw()

func _add(name_,key,r):
	options.append({"name":name_,"key":key,"r":r})

func notice(kind,at,amount):
	match kind:
		"start":
			final_record = false
			banner_left = 0
		"wave":
			banner = "НОВАЯ ВОЛНА"
			banner_left = 1.0
		"leak":
			banner = "ПОТЕРЯ ЗАРЯДА"
			banner_left = 1.1

func tick(dt):
	if mode == "play":
		if sim and sim.state == "playing": banner_left = maxf(0,banner_left-dt)
	if mode != "paused" and mode != "settings": stamp += dt
	queue_redraw()

func _activate(index,axis=1,mouse_x=-1.0):
	if index < 0 or index >= options.size(): return
	focus_idx = index
	var opt = options[index]
	var value = 0.0
	if opt.key in ["master","music","fx"]:
		if mouse_x >= 0:
			if mouse_x >= 324: value=clampf(roundf((mouse_x-325)/111.0*20)/20.0,0,1.0)
			else: value=clampf(profile.get(opt.key)+.05*axis,0,1.0)
		else: value=clampf(profile.get(opt.key)+.05*axis,0,1.0)
	command.emit(opt.key,value)

func route_input(ev):
	if mode == "play": return false
	if ev is InputEventMouseMotion or ev is InputEventMouseButton:
		mouse_local = get_local_mouse_position()
		var hit = -1
		for i in range(options.size()):
			if options[i].r.has_point(mouse_local): hit=i
		if ev is InputEventMouseMotion:
			hovered = hit
			if hit != -1: focus_idx = hit
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and hit != -1:
			_activate(hit,1,mouse_local.x)
			return true
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if options.is_empty(): return false
		match ev.keycode:
			KEY_DOWN,KEY_S,KEY_TAB:
				focus_idx = posmod(focus_idx+(-1 if ev.shift_pressed else 1),options.size())
				hovered=-1
				return true
			KEY_UP,KEY_W:
				focus_idx = posmod(focus_idx-1,options.size())
				hovered=-1
				return true
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				_activate(focus_idx)
				return true
			KEY_LEFT,KEY_RIGHT:
				if options[focus_idx].key in ["master","music","fx"]:
					_activate(focus_idx,-1 if ev.keycode == KEY_LEFT else 1)
				else: focus_idx = posmod(focus_idx+(-1 if ev.keycode==KEY_LEFT else 1),options.size())
				return true
	return false

func label(x,y,string_,size_=12,col=WHITE,align=HORIZONTAL_ALIGNMENT_LEFT,w=-1):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),str(string_),align,w,size_,col)

func fill(r,c):
	draw_rect(r,c)

func edge(r,c=EDGE):
	draw_rect(r,c,false,1)

func line(a,b,c,width=1):
	draw_line(a,b,c,width)

func tag(x,y,length_,c):
	for i in range(length_):
		draw_line(Vector2(x+i*5,y),Vector2(x+i*5+2,y-3),c,1)

func frame(r):
	fill(Rect2(r.position+Vector2(4,4),r.size),Color(0,0,0,.4))
	fill(r,BG)
	edge(r,EDGE)
	line(r.position,r.position+Vector2(43,0),TEAL,2)
	line(r.end-Vector2(43,0),r.end,EDGE,2)

func _draw():
	if sim == null or profile == null: return
	if mode in ["play","paused"] or (mode=="settings" and settings_origin=="paused"):
		_hud()
	if mode == "play": return
	fill(Rect2(0,0,640,360),Color(.015,.033,.052,.74))
	match mode:
		"menu": _menu()
		"paused":
			frame(Rect2(170,80,300,189))
			label(191,106,"ПРОТОКОЛ  /  II",10,TEAL)
			label(191,137,"Пауза",26,WHITE)
			_buttons()
		"settings": _settings()
		"result": _result()

func _menu():
	frame(Rect2(64,43,512,274))
	fill(Rect2(65,44,511,20),PLATE)
	label(80,57,"СЕКТОР 04    /    ПУЛЬТ ОПЕРАТОРА",9,FOG)
	label(430,57,"СВЯЗЬ  •  СТАБИЛЬНА",9,TEAL,HORIZONTAL_ALIGNMENT_RIGHT,131)
	label(85,108,"NEON",38,WHITE)
	label(85,146,"DEFENSE",38,TEAL)
	label(88,171,"Не дай дронам добраться до ядра.",13,WHITE)
	label(88,189,"Близкие дроны взрываются цепочкой.",11,FOG)
	# Схема справа — реальный игровой спрайт, не иллюстрация иного стиля.
	fill(Rect2(322,82,230,188),Color("#101e29"))
	edge(Rect2(322,82,230,188),EDGE)
	for x in range(332,550,12):
		for y in range(91,267,12): fill(Rect2(x,y,1,1),EDGE)
	var center=Vector2(436,170)
	for j in range(3): draw_arc(center,24+j*16,0,TAU,32,Color("#294554"),1)
	for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		line(center+v*45,center+v*58,TEAL,1)
	if hero: draw_texture_rect(hero,Rect2(center-Vector2(37,37),Vector2(74,74)),false)
	else: draw_circle(center,14,TEAL)
	label(332,98,"ЯДРО / 04",9,FOG)
	label(332,257,"КОНТУР АКТИВЕН",9,TEAL)
	tag(518,256,5,GOLD)
	line(Vector2(82,281),Vector2(557,281),EDGE)
	label(87,302,"WASD  ход     •     ЛКМ  огонь     •     Esc  пауза",10,FOG)
	_buttons()

func _buttons():
	for i in range(options.size()):
		var opt=options[i]
		var r=opt.r
		var sel=(i==focus_idx)
		fill(r,Color("#31504f") if sel else PLATE)
		edge(r,TEAL if sel else EDGE)
		if sel: fill(Rect2(r.position.x,r.position.y,3,r.size.y),TEAL)
		label(r.position.x+9,r.position.y+floor(r.size.y/2)+4,opt.name,12 if r.size.y>=25 else 11,WHITE if sel else FOG)
		if sel: label(r.end.x-19,r.position.y+floor(r.size.y/2)+4,"›",13,TEAL)

func _settings():
	frame(Rect2(151,47,338,254))
	label(168,76,"Настройки",22,WHITE)
	label(357,73,"КОНФИГУРАЦИЯ",9,TEAL,HORIZONTAL_ALIGNMENT_RIGHT,113)
	for i in range(options.size()):
		var o=options[i]
		var r=o.r
		var selected=i==focus_idx
		fill(r,Color("#223841") if selected else PLATE)
		edge(r,TEAL if selected else EDGE)
		label(r.position.x+9,r.position.y+16,o.name,11,WHITE)
		if i<3:
			var v=profile.get(o.key)
			fill(Rect2(325,r.position.y+10,110,4),EDGE)
			fill(Rect2(325,r.position.y+10,110*v,4),TEAL)
			fill(Rect2(324+110*v,r.position.y+7,2,10),WHITE)
			label(437,r.position.y+16,str(roundi(v*100)),10,FOG,HORIZONTAL_ALIGNMENT_RIGHT,27)
		elif i<5:
			var enabled=profile.get(o.key)
			label(387,r.position.y+16,"ВКЛ" if enabled else "ВЫКЛ",10,TEAL if enabled else DIM,HORIZONTAL_ALIGNMENT_RIGHT,75)
	label(168,292,"← →  громкость      Enter  выбрать      Esc  назад",9,DIM)

func _hud():
	fill(Rect2(0,0,640,28),Color("#101c29"))
	line(Vector2(0,27),Vector2(640,27),EDGE)
	fill(Rect2(9,8,2,10),TEAL)
	label(15,18,"ЯДРО",10,FOG)
	for i in range(4):
		var r=Rect2(49+i*10,8,7,10)
		fill(r,TEAL if i<sim.shields else EDGE)
	label(93,18,str(sim.shields)+"/4",10,WHITE)
	var phase = sim.director.phase_at(sim.elapsed)
	var phase_text = "ВОЛНА  "+str(phase+1)+"/3" if phase>=0 else "ПЕРЕДЫШКА"
	label(220,18,phase_text,11,WHITE,HORIZONTAL_ALIGNMENT_RIGHT,95)
	var remain = maxi(0,ceili(130-sim.elapsed-.000001))
	if phase < 0 and sim.elapsed < 130:
		remain = maxi(0,ceili((45 if sim.elapsed<45 else 90)-sim.elapsed-.000001))
		label(328,18,"0:0"+str(remain),12,GOLD)
	else: label(328,18,"%d:%02d" %[floori(remain/60.0),remain%60],12,GOLD)
	label(474,18,"СЧЁТ",9,FOG,HORIZONTAL_ALIGNMENT_RIGHT,67)
	label(548,18,"%06d"%sim.score,13,GOLD,HORIZONTAL_ALIGNMENT_RIGHT,78)
	if mode=="play":
		if banner_left>0:
			label(112,355,banner,10,GOLD,HORIZONTAL_ALIGNMENT_CENTER,416)
		elif sim.elapsed<10:
			label(64,355,"WASD  двигайся    ·    ЛКМ  огонь    ·    Защити ядро",10,FOG,HORIZONTAL_ALIGNMENT_CENTER,512)

func _result():
	var won=sim.state=="won"
	frame(Rect2(160,77,320,191))
	label(184,103,"СМЕНА ЗАВЕРШЕНА     /     04",9,TEAL if won else RED)
	label(183,139,"Ядро защищено" if won else "Ядро погасло",26,WHITE)
	label(185,162,"СЧЁТ",10,FOG)
	label(327,162,"РЕКОРД",10,FOG)
	label(184,190,"%06d"%sim.score,20,GOLD)
	label(326,190,"%06d"%profile.best,20,TEAL if final_record else WHITE)
	_buttons()

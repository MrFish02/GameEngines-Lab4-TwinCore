extends "res://scripts/hud.gd"
var lobby_operator=0
var role_art={}
var no_energy_time=0.0
var last_delivery=0.0

func _ready():
	super._ready()
	for key in ["operator","courier","battery","role_operator","role_courier"]:
		var path="res://assets/art/"+key+".png"
		if ResourceLoader.exists(path):role_art[key]=load(path)

func switch(next):
	super.switch(next)
	match next:
		"menu":
			options.clear()
			_add("Собрать экипаж","start",Rect2(87,212,190,27))
			_add("Настройки","settings",Rect2(87,247,100,23))
			_add("Выход","exit",Rect2(195,247,82,23))
		"roles":
			options.clear()
			_add("Начать смену","begin",Rect2(101,245,145,27))
			_add("Поменять роли","swap_choice",Rect2(257,245,158,27))
			_add("Назад","menu",Rect2(426,245,110,27))
		"settings":
			options.clear()
			for i in range(6):
				_add(["Общая громкость","Музыка","Эффекты","Полный экран","Меньше движения","Клавиши"][i],["master","music","fx","fullscreen","reduced","alternate"][i],Rect2(168,82+i*27,304,22))
			_add("Назад","back",Rect2(168,252,304,23))

func notice(kind,at,amount):
	super.notice(kind,at,amount)
	match kind:
		"start":
			no_energy_time=0
			last_delivery=0
		"empty":no_energy_time=.95
		"charge":last_delivery=.6
		"swap":
			banner="РОЛИ ОБМЕНЕНЫ"
			banner_left=1.6

func tick(dt):
	super.tick(dt)
	if mode=="play":
		no_energy_time=maxf(0,no_energy_time-dt)
		last_delivery=maxf(0,last_delivery-dt)

func _draw():
	if mode!="roles":
		super._draw()
		return
	if sim==null or profile==null:return
	fill(Rect2(0,0,640,360),Color(.015,.033,.052,.77))
	frame(Rect2(81,43,478,259))
	label(101,67,"КОМАНДНЫЙ ПРОТОКОЛ  /  04",9,TEAL)
	label(100,96,"Распределите роли",24,WHITE)
	for i in range(2):
		var x=102+i*224
		var oper=i==lobby_operator
		var color_=TEAL if i==0 else GOLD
		fill(Rect2(x,111,205,116),PLATE)
		edge(Rect2(x,111,205,116),EDGE)
		label(x+8,128,"P%d   •   %s"%[i+1,layout_text(i)],10,color_)
		var k="operator" if oper else "courier"
		if role_art.has(k):draw_texture_rect(role_art[k],Rect2(x+9,141,37,37),false)
		label(x+53,162,"ОПЕРАТОР" if oper else "КУРЬЕР",15,WHITE)
		label(x+9,190,"Огонь по стрелке: 1 энергия." if oper else "Подбери до двух капсул.",10,FOG)
		label(x+9,211,("Действие: "+act_key(i)+" / огонь") if oper else ("К ядру: сдача. "+act_key(i)+" / рывок"),10,color_)
	_buttons()
	label(101,291,"В передышке добивайте дронов. Для обмена каждый нажимает свою кнопку.",9,FOG)

func act_key(i):
	return ("Space" if i==0 else "U") if profile and profile.alternate else ("F" if i==0 else "Enter")

func layout_text(i):
	if profile and profile.alternate:return "WASD + Space" if i==0 else "IJKL + U"
	return "WASD + F" if i==0 else "Стрелки + Enter"

func _menu():
	frame(Rect2(64,43,512,274))
	fill(Rect2(65,44,511,20),PLATE)
	label(80,57,"СЕКТОР 04    /    ПАРНЫЙ ДОПУСК",9,FOG)
	label(434,57,"2 МЕСТА  •  ЛОКАЛЬНО",9,TEAL,HORIZONTAL_ALIGNMENT_RIGHT,127)
	label(85,109,"TWIN",38,WHITE)
	label(85,147,"CORE",38,TEAL)
	label(87,173,"Один заряжает. Другой держит оборону.",11,WHITE)
	label(87,190,"Два игрока за одной клавиатурой.",11,FOG)
	fill(Rect2(329,83,222,184),Color("#101e29"))
	edge(Rect2(329,83,222,184),EDGE)
	var center=Vector2(440,170)
	for j in range(3):draw_arc(center,24+j*15,0,TAU,32,Color("#294554"),1)
	line(Vector2(351,170),Vector2(527,170),EDGE)
	if hero:draw_texture_rect(hero,Rect2(center-Vector2(25,25),Vector2(50,50)),false)
	if role_art.has("operator"): draw_texture_rect(role_art.operator,Rect2(348,156,29,29),false)
	if role_art.has("courier"): draw_texture_rect(role_art.courier,Rect2(501,156,29,29),false)
	label(340,101,"ОДНО ЯДРО",9,FOG)
	label(340,253,"СИНХРОНИЗАЦИЯ   •   2/2",9,TEAL)
	line(Vector2(82,281),Vector2(558,281),EDGE)
	label(88,302,"Три волны   /   130 секунд   /   один общий результат",10,FOG)
	_buttons()

func _settings():
	frame(Rect2(151,38,338,267))
	label(168,66,"Настройки",22,WHITE)
	for i in range(options.size()):
		var o=options[i]
		var r=o.r
		var selected=i==focus_idx
		fill(r,Color("#223841") if selected else PLATE)
		edge(r,TEAL if selected else EDGE)
		label(r.position.x+9,r.position.y+15,o.name,11,WHITE)
		if i<3:
			var v=profile.get(o.key)
			fill(Rect2(325,r.position.y+9,110,4),EDGE)
			fill(Rect2(325,r.position.y+9,110*v,4),TEAL)
			fill(Rect2(324+110*v,r.position.y+6,2,10),WHITE)
			label(438,r.position.y+15,str(roundi(v*100)),10,FOG,HORIZONTAL_ALIGNMENT_RIGHT,26)
		elif i<5:
			var enabled=profile.get(o.key)
			label(383,r.position.y+15,"ВКЛ" if enabled else "ВЫКЛ",10,TEAL if enabled else DIM,HORIZONTAL_ALIGNMENT_RIGHT,80)
		elif i==5:label(311,r.position.y+15,"РЕЗЕРВ" if profile.alternate else "ОСНОВНЫЕ",10,TEAL,HORIZONTAL_ALIGNMENT_RIGHT,152)
	label(168,293,"← →  громкость      Enter  выбрать      Esc  назад",9,DIM)

func _hud():
	fill(Rect2(0,0,640,29),Color("#101c29"))
	line(Vector2(0,28),Vector2(640,28),EDGE)
	label(10,12,"ЯДРО",9,FOG)
	for i in range(4):fill(Rect2(47+i*9,4,6,7),TEAL if i<sim.shields else EDGE)
	label(90,12,str(sim.shields)+"/4",9,WHITE)
	label(10,24,"БАНК",9,FOG)
	for i in range(8):fill(Rect2(47+i*6,17,4,6),GOLD if i<sim.energy else EDGE)
	label(101,24,str(sim.energy)+"/8",9,GOLD)
	var phase=sim.director.phase_at(sim.elapsed)
	var remain=maxi(0,ceili(130-sim.elapsed-.000001))
	if phase<0 and sim.elapsed<130:
		remain=maxi(0,ceili((45 if sim.elapsed<45 else 90)-sim.elapsed-.000001))
		label(226,18,"ПЕРЕДЫШКА",11,WHITE,HORIZONTAL_ALIGNMENT_RIGHT,93)
	else:label(226,18,"ВОЛНА  %s/3"%[str(phase+1)],11,WHITE,HORIZONTAL_ALIGNMENT_RIGHT,93)
	label(329,18,"%d:%02d"%[floori(remain/60.0),remain%60],12,GOLD)
	label(486,18,"СЧЁТ",9,FOG,HORIZONTAL_ALIGNMENT_RIGHT,52)
	label(544,18,"%06d"%sim.score,13,GOLD,HORIZONTAL_ALIGNMENT_RIGHT,82)
	fill(Rect2(0,341,640,19),Color("#101c29"))
	line(Vector2(0,341),Vector2(640,341),EDGE)
	for i in range(2):
		var x=10 if i==0 else 448
		var c=TEAL if i==0 else GOLD
		var oper=i==sim.operator_id
		var k="role_operator" if oper else "role_courier"
		if i==0:draw_arc(Vector2(x+4,350),4,0,TAU,12,c,1)
		else:draw_polyline(PackedVector2Array([Vector2(x+4,345),Vector2(x+9,350),Vector2(x+4,355),Vector2(x-1,350),Vector2(x+4,345)]),c,1)
		label(x+14,354,"P%d"%(i+1),10,c)
		if role_art.has(k):draw_texture(role_art[k],Vector2(x+34,344))
		label(x+50,354,"ОПЕРАТОР" if oper else "КУРЬЕР",9,WHITE)
		if oper:
			var look=sim.partners[i].look if sim.partners.size()==2 else Vector2.RIGHT
			var a="→" if look==Vector2.RIGHT else ("←" if look==Vector2.LEFT else ("↑" if look==Vector2.UP else "↓"))
			label(x+105,355,a,13,c)
			fill(Rect2(x+122,349,25,3),EDGE)
			fill(Rect2(x+122,349,25*(1-clampf(sim.cooldown/.35,0,1)),3),c)
		else:
			for j in range(2):
				draw_arc(Vector2(x+106+j*12,351),4,0,TAU,12,GOLD if j<sim.cargo else DIM,1)
				if j<sim.cargo:draw_circle(Vector2(x+106+j*12,351),2,GOLD)
	if phase<0 and sim.elapsed<130:
		var message=("РОЛИ ОБМЕНЕНЫ" if sim.swap_done else (act_key(0)+" + "+act_key(1)+": обмен  P1 "+("✓" if sim.swap_ready[0] else "·")+"   P2 "+("✓" if sim.swap_ready[1] else "·")))
		label(181,354,message,10,TEAL,HORIZONTAL_ALIGNMENT_CENTER,255)
	elif no_energy_time>0 or sim.energy==0:
		label(183,354,"НУЖНА ЭНЕРГИЯ",10,RED,HORIZONTAL_ALIGNMENT_CENTER,249)
	elif last_delivery>0:
		label(178,354,"+3   ЗАРЯД ДОСТАВЛЕН",10,GOLD,HORIZONTAL_ALIGNMENT_CENTER,257)
	elif sim.elapsed<8:
		label(167,354,"Капсулы с площадок → к ядру",9,FOG,HORIZONTAL_ALIGNMENT_CENTER,275)

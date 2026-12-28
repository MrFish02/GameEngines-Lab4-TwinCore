extends "res://scripts/arena.gd"
var other_art
var cargo_texture
var role_textures={}
var supply_glow=0.0
var trade_glow=0.0
var last_depot=Vector2(218,161)

func _ready():
	super._ready()
	other_art=PLAYER.instantiate()
	add_child(other_art)
	other_art.visible=false
	for key in ["battery","role_operator","role_courier"]:
		var path="res://assets/art/"+key+".png"
		if ResourceLoader.exists(path):role_textures[key]=load(path)
	cargo_texture=role_textures.get("battery")

func reset():
	super.reset()
	supply_glow=0
	trade_glow=0

func notice(kind,at,amount):
	super.notice(kind,at,amount)
	match kind:
		"pickup":
			last_depot=at
			_spark(at,5,AMBER,26,.22)
		"charge":
			trade_glow=.48
			rings.append({"p":at,"s":0.0,"max":.4,"r":27.0,"c":TEAL})
		"swap":
			supply_glow=.5
			_spark(at,7,TEAL,34,.3)
		"dash": _spark(at,4,AMBER,30,.19)
		"empty": _spark(at,3,RED,13,.12)

func sync(s,dt,advancing,reduced_motion,_aim):
	super.sync(s,dt,advancing,reduced_motion,Vector2(-30,-30))
	if advancing:
		trade_glow=maxf(0,trade_glow-dt)
		supply_glow=maxf(0,supply_glow-dt)
	if s.partners.size()!=2 or s.state=="menu":
		player_art.visible=false
		other_art.visible=false
		return
	player_art.visible=true
	other_art.visible=true
	var operator=s.partners[s.operator_id]
	var courier=s.partners[s.courier_id()]
	player_art.kind="operator"
	player_art.contrast=operator.p.distance_to(s.CORE)<32 or operator.p.distance_to(courier.p)<22
	player_art.position=operator.p.round()
	player_art.rotation=operator.look.angle()
	player_art.queue_redraw()
	other_art.kind="courier"
	other_art.contrast=courier.p.distance_to(s.CORE)<32 or operator.p.distance_to(courier.p)<22
	other_art.position=courier.p.round()
	other_art.rotation=courier.look.angle()
	other_art.queue_redraw()

func _draw():
	super._draw()
	if not sim or sim.state=="menu":return
	for i in range(2):
		var pos=sim.DEPOTS[i]
		var bend=Vector2(pos.x,sim.CORE.y)
		var c=Color("#334f50")
		draw_line(pos,bend,c,1)
		draw_line(bend,sim.CORE,c,1)
		draw_rect(Rect2(pos-Vector2(12,9),Vector2(24,18)),Color("#233740"))
		draw_rect(Rect2(pos-Vector2(12,9),Vector2(24,18)),Color("#927c54"),false,1)
		for j in range(3):
			draw_line(pos+Vector2(-8+j*4,7),pos+Vector2(-6+j*4,5),Color("#b28f58"),1)
		draw_string(ThemeDB.fallback_font,pos+Vector2(-11,-12),"A" if i==0 else "B",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("#a69d86"))
	if trade_glow>0:
		var ratio=1-trade_glow/.48
		var point=last_depot.lerp(sim.CORE,ratio)
		draw_rect(Rect2(point.round()-Vector2(2,2),Vector2(4,4)),AMBER)
	for item in sim.batteries:
		var p=item.p.round()
		var bob=0 if reduced else floori(.5+sin(clock*3.0+item.uid)*1.2)
		if cargo_texture:draw_texture(cargo_texture,p-Vector2(7,7+bob))
		else:draw_rect(Rect2(p-Vector2(4,6),Vector2(8,12)),AMBER)
		if item.loose:draw_arc(p,10,0,TAU,12,AMBER,1)

func _draw_overlay():
	super._draw_overlay()
	if not sim or sim.state=="menu" or sim.partners.size()!=2:return
	for i in range(2):
		var guy=sim.partners[i]
		var pos=guy.p.round()
		var c=TEAL if i==0 else AMBER
		if i==0:
			overlay.draw_arc(pos,14,-.2,1.3,9,c,1)
			overlay.draw_arc(pos,14,2.4,4.0,9,c,1)
			overlay.draw_arc(pos,14,4.6,5.7,7,c,1)
		else:
			var diamond=PackedVector2Array([pos+Vector2(0,-14),pos+Vector2(14,0),pos+Vector2(0,14),pos+Vector2(-14,0),pos+Vector2(0,-14)])
			overlay.draw_polyline(diamond,Color(c.r,c.g,c.b,.76),1)
		var close=pos.distance_to(sim.partners[1-i].p)<30.0
		var bdelta=Vector2(-29,-22) if i==0 else Vector2(18,-16)
		if not close:bdelta=Vector2(-19,-18) if i==0 else Vector2(10,-17)
		var badge=(pos+bdelta).clamp(Vector2(2,30),Vector2(627,329))
		if close:
			var anchor=badge+Vector2(5,6)
			var direction=pos.direction_to(anchor)
			overlay.draw_line(pos+direction*11,anchor,c,1)
		overlay.draw_rect(Rect2(badge,Vector2(11,12)),Color("#0d1722"))
		overlay.draw_rect(Rect2(badge,Vector2(11,12)),c,false,1)
		overlay.draw_string(ThemeDB.fallback_font,badge+Vector2(2,9),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,10,c)
		if i==sim.operator_id:
			var direction=guy.look
			var tip=(pos+direction*22).clamp(Vector2(4,31),Vector2(636,337))
			overlay.draw_polyline(PackedVector2Array([tip-direction*4+direction.orthogonal()*3,tip,tip-direction*4-direction.orthogonal()*3]),Color("#edf7ed"),1)
		else:
			for j in range(sim.cargo):
				var back=pos-guy.look*6+guy.look.orthogonal()*(j*5-2)
				overlay.draw_rect(Rect2(back.round()-Vector2(1,2),Vector2(3,4)),Color("#fff6c1"))

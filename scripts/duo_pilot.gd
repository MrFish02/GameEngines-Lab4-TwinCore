extends RefCounted
## Два искусственных ввода для повторяемых проверок. В обычной игре не используется.
var tick=0
func step(s,dt,has_courier=true,allow_fire=true):
	tick+=1
	var op=s.operator_id
	var co=s.courier_id()
	var gun=s.partners[op]
	var courier=s.partners[co]
	var inputs=[Vector2.ZERO,Vector2.ZERO]
	var acts=[false,false]
	var want=s.CORE
	var chosen=null
	var best=1e12
	for e in s.enemies:
		var distance=e.p.distance_to(s.CORE)
		if distance<best:
			best=distance
			chosen=e
	if chosen!=null:
		var rel=chosen.p-s.CORE
		var axis=Vector2(signf(rel.x),0) if absf(rel.x)>absf(rel.y) else Vector2(0,signf(rel.y))
		var tangent=Vector2(-axis.y,axis.x)
		# Находим свободную огневую полосу. Нажатия — те же четыре направления.
		var projection=rel.dot(tangent)*.77
		var desired=s.CORE+axis*11+tangent*projection
		var lateral=(desired-gun.p).dot(tangent)
		var front=(chosen.p-gun.p).dot(axis)
		var sight=absf((chosen.p-gun.p).dot(tangent))
		if absf(lateral)>1.3:inputs[op]=tangent*signf(lateral)
		elif gun.look!=axis:inputs[op]=axis
		elif front>4.0 and sight<6.9:
			inputs[op]=Vector2.ZERO
			acts[op]=allow_fire and s.energy>0
		else:
			var to=desired-gun.p
			inputs[op]=to.limit_length(1)
	else:
		var to=s.CORE-gun.p
		if to.length()>4:inputs[op]=to.normalized()
	if has_courier:
		var dest=s.CORE
		if s.cargo<2 and (s.cargo==0 or s.energy>=6):
			var dist=1e15
			for b in s.batteries:
				var d=courier.p.distance_to(b.p)
				if d<dist:
					dist=d
					dest=b.p
		var diff=dest-courier.p
		if diff.length()>4:
			inputs[co]=diff.normalized()
			if courier.dash_cd<=0.00001 and diff.length()>51 and tick%2==0:
				acts[co]=true
	if s._rest_at(s.elapsed)>=0:acts=[false,false]
	s.advance_duo(dt,inputs,acts)

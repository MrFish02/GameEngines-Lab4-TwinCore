extends "res://scripts/proof.gd"
var pilot=preload("res://scripts/duo_pilot.gd").new()

func _event(_key,_position,_amount):pass

func _begin():
	main.on_command("start",0)
	main.on_command("crew",0)
	main.on_command("begin",0)

func advance(dt):
	ticks+=1
	var s=main.sim
	var ok=not capture_busy and captures.is_empty()
	if kind=="proof":
		match stage:
			0:
				if ticks>10:
					queue_snap("01_menu")
					stage=1
			1:
				if ok:
					main.on_command("start",0)
					queue_snap("02_roles")
					stage=2
			2:
				if ok:
					main.on_command("begin",0)
					stage=3
			3:
				for i in range(7):
					pilot.step(s,dt)
					if s.elapsed>=12.0 and s.enemies.size()>0 and s.cargo>0 and s.partners[0].p.distance_to(s.partners[1].p)>38:break
				if (s.elapsed>=12.0 and not s.enemies.is_empty() and s.cargo>0 and s.partners[0].p.distance_to(s.partners[1].p)>38) or s.elapsed>36:
					queue_snap("03_duo_run")
					stage=4
			4:
				if ok:
					for i in range(10):
						if s.elapsed>=40.1:break
						pilot.step(s,dt)
					if s.state!="playing":
						queue_snap("06_result")
						stage=8
					elif s.elapsed>=40.1:
						s.advance_duo(dt,[Vector2.ZERO,Vector2.ZERO],[false,false])
						s.advance_duo(dt,[Vector2.ZERO,Vector2.ZERO],[true,false])
						queue_snap("04_first_ready")
						stage=5
			5:
				if ok:
					s.advance_duo(dt,[Vector2.ZERO,Vector2.ZERO],[true,true])
					queue_snap("05_roles_swapped")
					stage=6
			6:
				if ok:
					for i in range(13):
						if s.state!="playing":break
						pilot.step(s,dt)
					if s.state!="playing":
						queue_snap("06_result")
						stage=8
			8:
				if ok:
					main.on_command("menu",0)
					main.on_command("settings",0)
					queue_snap("07_settings")
					stage=9
			9:
				if ok:main.request_quit()
	elif kind=="bench":
		if stage==0:
			_begin()
			for i in range(3500):pilot.step(s,1.0/60)
			quiet_frames=0
			stage=1
		elif stage==1:pilot.step(s,dt)
		elif stage==2:main.request_quit()
	elif kind=="film":
		if stage==0:
			_begin()
			for i in range(5550):pilot.step(s,1.0/60)
			stage=1
		elif stage==1:
			pilot.step(s,dt)
			if end_delay>0:main.request_quit()
	return Vector2.ZERO

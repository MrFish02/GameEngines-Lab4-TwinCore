extends "res://scripts/synth.gd"
func _ready():
	super._ready()
	sounds["charge"]=_pair(392.0,587.33)
	sounds["swap"]=_pair(659.25,440.0)
	sounds["pickup"]=_tone([660,880,.095,.0,.22])
	sounds["empty"]=_tone([155,115,.12,.04,.24])
	sounds["dash"]=_tone([230,490,.12,.10,.20])
func _pair(f1,f2):
	var samples=PackedByteArray()
	var n=int(HZ*.30)
	samples.resize(n*2)
	for i in range(n):
		var t=float(i)/HZ
		var local=t if t<.14 else t-.16
		var v=0.0
		if local>=0.0 and local<.14:
			var env=minf(1,local*190.0)*exp(-17.0*local)*minf(1,(.14-local)*80.0)
			v=sin(TAU*(f1 if t<.14 else f2)*local)*env
		samples.encode_s16(i*2,int(8500*v))
	return _wave(samples)

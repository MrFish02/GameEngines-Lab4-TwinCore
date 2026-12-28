extends RefCounted
## Отдельный файл пользователя: рекорд и настройки, но не середина партии.
var filename = "user://profile.cfg"
var best = 0
var master = .65
var music = .35
var fx = .75
var reduced = false
var fullscreen = false

func read_profile():
	var cfg = ConfigFile.new()
	if cfg.load(filename) != OK: return
	best = maxi(0,int(cfg.get_value("play","best",0)))
	master = clampf(float(cfg.get_value("audio","master",.65)),0,1)
	music = clampf(float(cfg.get_value("audio","music",.35)),0,1)
	fx = clampf(float(cfg.get_value("audio","fx",.75)),0,1)
	reduced = bool(cfg.get_value("video","reduced",false))
	fullscreen = bool(cfg.get_value("video","fullscreen",false))

func save_profile():
	var cfg = ConfigFile.new()
	cfg.set_value("play","best",best)
	for key in ["master","music","fx"]: cfg.set_value("audio",key,get(key))
	cfg.set_value("video","reduced",reduced)
	cfg.set_value("video","fullscreen",fullscreen)
	return cfg.save(filename)

extends "res://scripts/profile.gd"
var alternate=false
func _init():filename="user://twin_core_profile.cfg"
func read_profile():
	super.read_profile()
	var c=ConfigFile.new()
	if c.load(filename)==OK:alternate=bool(c.get_value("keyboard","alternate",false))
func save_profile():
	var result=super.save_profile()
	if result!=OK:return result
	var c=ConfigFile.new()
	if c.load(filename)!=OK:return ERR_CANT_OPEN
	c.set_value("keyboard","alternate",alternate)
	return c.save(filename)

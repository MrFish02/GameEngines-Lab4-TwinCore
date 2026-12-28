extends SceneTree
# Одноразовая выгрузка уведомлений, которые содержит используемый движок.
func _init():
	var args=OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	var f=FileAccess.open(args[0],FileAccess.WRITE)
	if not f: quit(1); return
	f.store_line("GODOT ENGINE: "+Engine.get_version_info().string)
	f.store_line(Engine.get_license_text())
	f.store_line("\nCOMPONENTS AND COPYRIGHT NOTICES")
	for component in Engine.get_copyright_info():
		f.store_line(str(component.get("name","")))
		for part in component.get("parts",[]):
			f.store_line("  "+str(part.get("copyright",[])))
			f.store_line("  "+str(part.get("license","")))
	f.store_line("\nLICENSE TEXTS")
	var licenses=Engine.get_license_info()
	for key in licenses:
		f.store_line("\n"+key+"\n"+str(licenses[key]))
	f.close()
	quit()

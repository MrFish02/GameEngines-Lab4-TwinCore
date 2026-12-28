extends RefCounted
## Два независимых набора физических клавиш. Номера игроков не зависят от ролей.
const NAMES = ["up","down","left","right","act"]
const NORMAL = [[KEY_W,KEY_S,KEY_A,KEY_D,KEY_F],[KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ENTER]]
const RESERVE = [[KEY_W,KEY_S,KEY_A,KEY_D,KEY_SPACE],[KEY_I,KEY_K,KEY_J,KEY_L,KEY_U]]
var alt=false

func configure(alternate):
	alt=alternate
	var layout=RESERVE if alt else NORMAL
	for p in range(2):
		for j in range(5):
			var key="p%d_%s"%[p+1,NAMES[j]]
			if InputMap.has_action(key):InputMap.action_erase_events(key)
			else:InputMap.add_action(key)
			var ev=InputEventKey.new()
			ev.physical_keycode=layout[p][j]
			InputMap.action_add_event(key,ev)
			if not alt and p==1 and j==4:
				var keypad=InputEventKey.new()
				keypad.physical_keycode=KEY_KP_ENTER
				InputMap.action_add_event(key,keypad)

func moves():
	var result=[]
	for i in range(2):
		var pre="p%d_"%(i+1)
		result.append(Vector2(float(Input.is_action_pressed(pre+"right"))-float(Input.is_action_pressed(pre+"left")),float(Input.is_action_pressed(pre+"down"))-float(Input.is_action_pressed(pre+"up"))))
	return result

func holds():
	return [Input.is_action_pressed("p1_act"),Input.is_action_pressed("p2_act")]

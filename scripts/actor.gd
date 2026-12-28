extends Node2D
@export var kind = "player"
var flash = 0.0
var contrast = false
var charge = 4
var timer = 0.0
var phase = 0.0
var cache = {}
const TEAL = Color("#52e1c0")
const LIGHT = Color("#d8ffdf")
const RED = Color("#ff7867")
const AMBER = Color("#ffc25a")
const INK = Color("#11202c")

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for key in ["player","scout","tank","core","operator","courier"]:
		var path = "res://assets/art/"+key+".png"
		if ResourceLoader.exists(path): cache[key] = load(path)

func _draw():
	if contrast and kind in ["operator","courier"]:
		draw_circle(Vector2.ZERO,11,Color("#101b25"))
		draw_arc(Vector2.ZERO,10,0,TAU,16,Color("#49606a"),1)
	if kind == "shot":
		draw_line(Vector2(-7,0),Vector2(-2,0),Color("#39998b"),2)
		draw_line(Vector2(-3,0),Vector2(2,0),LIGHT,2)
		return
	if kind == "core":
		# Четыре дуги вокруг реактора показывают оставшийся заряд.
		for i in range(4):
			var a = -PI*.5+TAU*i/4
			var c = TEAL if i < charge else Color("#39434f")
			draw_arc(Vector2.ZERO,19+flash*6,a+.14,a+PI*.5-.14,8,c,1)
		var pulse = 0.5+.5*sin(timer*3.0)
		draw_arc(Vector2.ZERO,22,phase+timer*.22,phase+timer*.22+.75,6,Color(0.35,.86,.75,.3+.2*pulse),1)
	if cache.has(kind):
		var tex = cache[kind]
		draw_texture(tex,-tex.get_size()/2.0,Color(1.0,1.0,1.0,1))
	else:
		match kind:
			"player":
				draw_polyline(PackedVector2Array([Vector2(-6,-6),Vector2(9,0),Vector2(-6,6),Vector2(-3,0),Vector2(-6,-6)]),TEAL,2)
				draw_rect(Rect2(-4,-2,7,4),LIGHT)
			"scout":
				draw_colored_polygon(PackedVector2Array([Vector2(7,0),Vector2(-4,-6),Vector2(-2,0),Vector2(-4,6)]),RED)
			"tank":
				draw_colored_polygon(PackedVector2Array([Vector2(9,0),Vector2(2,-7),Vector2(-7,-6),Vector2(-7,6),Vector2(2,7)]),RED)
				draw_line(Vector2(-4,-3),Vector2(-4,3),AMBER,2)
			"core":
				draw_circle(Vector2.ZERO,14,INK)
				draw_arc(Vector2.ZERO,13,0,TAU,24,TEAL,2)
				draw_colored_polygon(PackedVector2Array([Vector2(0,-8),Vector2(6,0),Vector2(0,8),Vector2(-6,0)]),LIGHT)
	if flash > 0.0 and kind != "core":
		var alpha = minf(1,flash/.08)
		draw_arc(Vector2.ZERO,10+2*(1-alpha),0,TAU,12,Color(1,.93,.68,alpha),1)

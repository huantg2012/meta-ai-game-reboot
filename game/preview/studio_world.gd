extends Node2D
## Draw inside a physical 400 × 230 framebuffer. HUD and typography live outside this node.
const Interiors = preload("res://preview/studio_interiors.gd")
const Harbor = preload("res://preview/studio_harbor.gd")
const Orbit = preload("res://preview/studio_orbit.gd")
var view: Dictionary = {}
var t := 0.0
var pulse := 0.0

func _draw() -> void:
	if view.is_empty():
		return
	var level := int(view.level)
	if level < 4:
		Interiors.paint(self, level, view, t, pulse)
	elif level < 7:
		Harbor.paint(self, level, view, t, pulse)
	else:
		Orbit.paint(self, level, view, t, pulse)

func rect(x:float,y:float,w:float,h:float,c:Variant) -> void:
	if w > 0 and h > 0:
		draw_rect(Rect2(roundf(x),roundf(y),maxf(1,roundf(w)),maxf(1,roundf(h))),Color(c))

func line(x:float,y:float,x2:float,y2:float,c:Variant,width:float=1) -> void:
	draw_line(Vector2(roundf(x),roundf(y))+Vector2(0.5,0.5),Vector2(roundf(x2),roundf(y2))+Vector2(0.5,0.5),Color(c),width,false)

func dot(x:float,y:float,r:float,c:Variant) -> void:
	draw_circle(Vector2(roundf(x),roundf(y)),r,Color(c),true,-1,false)

func poly(points:PackedVector2Array,c:Variant) -> void:
	draw_colored_polygon(points,Color(c))

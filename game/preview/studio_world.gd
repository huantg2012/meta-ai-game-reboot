extends Node2D
## Draw the late-generation scenes inside the 400 × 230 framebuffer.
const Orbit = preload("res://preview/studio_orbit.gd")
const CrowdSalute = preload("res://preview/crowd_salute.gd")
const ComputeLoad = preload("res://preview/compute_load.gd")
const OrbitalInstallations = preload("res://preview/orbital_installations.gd")
var salute := CrowdSalute.new()
var compute_load := ComputeLoad.new()
var installations := OrbitalInstallations.new()
var view: Dictionary = {}:
	set(next):
		var refit: bool = view.is_empty() or view.get("level") != next.get("level")
		view = next
		compute_load.retarget(ComputeLoad.fractions(next),refit)
		installations.apply(next)
var t := 0.0
var pulse := 0.0
var payer_heads: Array[Dictionary] = []
var drawn_payer_count := 0
var funds_at := Vector2.ZERO
var payment_level := -1

func _ready() -> void:
	add_child(installations)

func _draw() -> void:
	payer_heads.clear()
	drawn_payer_count = 0
	payment_level = -1
	if view.is_empty() or int(view.level) < 7:
		return
	var level := int(view.level)
	payment_level = level
	Orbit.paint(self, level, view, t, pulse)

func record_payer(head: Vector2, pose_index := 0, human := true, district := 0) -> void:
	drawn_payer_count += 1
	if Rect2(24,23,352,193).has_point(head):
		payer_heads.append({
			"id":district+pose_index, "head":head, "human":human, "seeds":CrowdSalute.pose_seeds(pose_index),
		})

func pick_payer(previous: int) -> Dictionary:
	var count := payer_heads.size()
	if count == 0: return {}
	var index := randi_range(0,count-1)
	if count > 1 and payer_heads[index].id == previous:
		index = (index+randi_range(1,count-1))%count
	return payer_heads[index]

func rect(x:float,y:float,w:float,h:float,c:Variant) -> void:
	if w > 0 and h > 0:
		draw_rect(Rect2(roundf(x),roundf(y),maxf(1,roundf(w)),maxf(1,roundf(h))),Color(c))

func line(x:float,y:float,x2:float,y2:float,c:Variant,width:float=1) -> void:
	draw_line(Vector2(roundf(x),roundf(y))+Vector2(0.5,0.5),Vector2(roundf(x2),roundf(y2))+Vector2(0.5,0.5),Color(c),width,false)

func dot(x:float,y:float,r:float,c:Variant) -> void:
	draw_circle(Vector2(roundf(x),roundf(y)),r,Color(c),true,-1,false)

func poly(points:PackedVector2Array,c:Variant) -> void:
	draw_colored_polygon(points,Color(c))

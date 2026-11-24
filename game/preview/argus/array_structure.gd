extends RefCounted
## A single shared coupling assembly connects the active compute modules.
const Vox = preload("res://preview/argus/voxels.gd")
const DARK := Color("#344b5a")
const METAL := Color("#9db8b2")
const LIME := Color("#d3dc92")
const CYAN := Color("#77ded7")
const PURPLE := Color("#c4a5ed")

static func build(level: int, span: float) -> ArrayMesh:
	var v := Vox.new()
	var width := clampf(span, 2.5, 9.0)
	var left := -width*0.5
	if level == 4:
		# A central exposed optic is held on a single cantilever.
		v.fill(-0.125,-0.75,-0.125,0.25,0.75,0.25,METAL)
		v.fill(left,0,-0.125,width*0.5,0.25,0.25,DARK)
		v.fill(-0.25,0,-0.25,0.5,0.5,0.5,METAL)
		_diamond(v,0.0,1.125,0.75,LIME)
	elif level == 5:
		# Two optics share a bridge, leaving the space under the bridge open.
		v.fill(-0.125,-0.75,-0.125,0.25,0.75,0.25,METAL)
		v.fill(-width*0.31,0,-0.125,width*0.62,0.25,0.25,DARK)
		for x: float in [-width*0.28,width*0.28]:
			v.fill(x-0.125,0,-0.125,0.25,0.5,0.25,METAL)
			_diamond(v,x,1.0,0.625,CYAN)
	else:
		# Stepped wings and three separated field emitters.
		v.fill(-0.125,-0.75,-0.125,0.25,0.75,0.25,METAL)
		v.fill(left,0,-0.125,width,0.25,0.25,DARK)
		for x: float in [-width*0.36,0.0,width*0.36]:
			v.fill(x-0.125,0,-0.125,0.25,0.5,0.25,METAL)
			_diamond(v,x,1.0 if x != 0.0 else 1.375,0.625,PURPLE)
		for side in [-1,1]:
			for i in 4:
				var x: float = side*(width*0.33+i*0.25)
				v.fill(x,0.25+i*0.25,-0.125,0.25,0.25,0.25,METAL if i%2==0 else PURPLE)
	return v.mesh()


static func _diamond(v: Vox, center: float, height: float, radius: float, tint: Color) -> void:
	# Width changes every two voxel layers. The center stays open to read as a field.
	for row in range(-6,7):
		var y := row*0.125
		var half_width := radius-absf(y)*0.7
		if half_width <= 0.0: continue
		for side in [-1,1]:
			v.fill(center+side*half_width-0.125,height+y,-0.125,0.25,0.125,0.25,tint)

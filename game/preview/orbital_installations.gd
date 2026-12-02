extends MultiMeshInstance2D
## The authored foreground banks give each generation a close view of its
## hardware. Additional copies occupy successive terraces or orbital tracks.
const FOREGROUND := [63,73,52]
const STAGGER := 0.048
const FLIGHT := 0.54
const WAVE_SIZE := 24
const RAIL := Color("#46586a")
const BODY := Color("#719292")
const EDGE := Color("#b9cbb7")
const HOT := Color("#ffe7b6")

var level := -1
var count := 0
var installed := 0
var seated := 0
var age := 0.0
var positions: Array[Transform2D] = []

func apply(view: Dictionary) -> void:
	var stage := int(view.get("level",-1))-7
	if stage < 0:
		hide()
		level = -1
		return
	var total := int(view.get("compute_installations",0))
	var wanted := maxi(0,total-FOREGROUND[stage])
	var refit := stage != level
	if wanted == count and not refit: return
	if refit:
		level = stage
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_2D
		multimesh.use_colors = true
		multimesh.mesh = _hardware(stage)
	var previous := count
	count = wanted
	installed = total
	seated = count if refit or wanted < previous else maxi(seated,maxi(previous,count-WAVE_SIZE))
	age = 0.0
	positions.resize(count)
	if count > multimesh.instance_count: multimesh.instance_count = nearest_po2(count)
	for i in count:
		positions[i] = _berth(i)
		multimesh.set_instance_transform_2d(i,positions[i])
		multimesh.set_instance_color(i,Color.WHITE)
	multimesh.visible_instance_count = seated
	visible = count > 0

func advance(dt: float, load: Vector2) -> bool:
	if not visible or seated == count: return false
	age += dt
	var drawn := seated
	for i in range(seated,count):
		var flight := age-(i-seated)*STAGGER
		if flight < 0.0: break
		var p := clampf(flight/FLIGHT,0.0,1.0)
		multimesh.set_instance_transform_2d(i,_flight_pose(i,p))
		var charge := clampf(load.y*installed-(installed-count+i),0.0,1.0)
		var white_heat := 0.8*(1.0-smoothstep(0.03,0.22,flight-FLIGHT)) if p == 1.0 else 0.17
		multimesh.set_instance_color(i,Color.WHITE.lerp(HOT,white_heat).darkened(0.16*(1.0-charge)))
		drawn = i+1
	multimesh.visible_instance_count = drawn
	if age >= FLIGHT+(count-seated-1)*STAGGER+0.22: seated = count
	return true

func _flight_pose(index: int, progress: float) -> Transform2D:
	var at := positions[index]
	at.origin.y -= 47.0*(1.0-progress*progress)
	return at

func _berth(index: int) -> Transform2D:
	var per_row := 36 if level == 0 else 48
	var row := index/per_row
	var slot := index%per_row
	var rows := ceili(float(count)/per_row)
	var pack := maxf(1.0,float(rows)/7.0)
	if level == 0:
		var right := slot%2 != 0
		var col := slot/2
		var x := (292.0 if right else 7.0)+col*5.65
		var y := (139.0 if right else 134.0)-row*6.4/pack-sin(col*0.23)*4.0
		return Transform2D(0.0,Vector2(0.63,0.69/pack),0.0,Vector2(x,y))
	if level == 1:
		var phi := 0.08+2.98*(slot+0.25*posmod(row,3))/per_row
		var step := float(row)/pack
		var axes := Vector2(171.0+step*2.0,40.0+step*7.0)
		var at := Vector2(193,95)+(Vector2.from_angle(phi)*axes).rotated(-0.26)
		return Transform2D(-0.20+0.78*cos(phi),Vector2(0.56,0.59/pack),0.0,at)
	var phi := -0.38+2.05*(slot+0.2*posmod(row,3))/per_row
	var step := float(row)/pack
	var axes := Vector2(172.0+step*13.0,67.0+step*5.4)
	var at := Vector2(10,51)+(Vector2.from_angle(phi)*axes).rotated(-0.31)
	return Transform2D(phi-0.65,Vector2(0.53,0.77/pack),0.0,at)

static func _hardware(stage: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if stage == 0:
		_face(surface,Vector2(-3,1),Vector2(3,1),Vector2(5,-1),Vector2(-1,-1),RAIL)
		for i in 3:
			var at := Vector2(i*2-3,-i)
			_face(surface,at,at+Vector2(0,-7),at+Vector2(2,-8),at+Vector2(2,-1),BODY)
			_face(surface,at+Vector2(0,-7),at+Vector2(2,-8),at+Vector2(2,-7),at+Vector2(0,-6),EDGE)
	elif stage == 1:
		for side in [-1,1]:
			var x: float = side
			_face(surface,Vector2(x*3,0),Vector2(0,-2),Vector2(0,-8),Vector2(x*5,-7),BODY)
			_face(surface,Vector2(0,-8),Vector2(x*5,-7),Vector2(x*5,-6),Vector2(0,-7),EDGE)
		_face(surface,Vector2(-1,1),Vector2(1,1),Vector2(1,-8),Vector2(-1,-8),RAIL)
	else:
		for side in [-1,1]:
			var y: float = side
			_face(surface,Vector2(-3,0),Vector2(3,0),Vector2(5,y*6),Vector2(-5,y*6),RAIL)
			_face(surface,Vector2(-5,y*6),Vector2(5,y*6),Vector2(4,y*5),Vector2(-4,y*5),EDGE)
		_face(surface,Vector2(-1,-6),Vector2(1,-6),Vector2(1,6),Vector2(-1,6),BODY)
	return surface.commit()

static func _face(surface: SurfaceTool,a: Vector2,b: Vector2,c: Vector2,d: Vector2,color: Color) -> void:
	for point: Vector2 in [a,b,c,a,c,d]:
		surface.set_color(color)
		surface.add_vertex(Vector3(point.x,point.y,0))

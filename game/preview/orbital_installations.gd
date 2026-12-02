extends MultiMeshInstance2D
## The authored foreground banks give each generation a close view of its
## hardware. Additional copies occupy successive terraces or orbital tracks.
const Layout = preload("res://preview/totems/totem_layout.gd")
const ComputeLoad = preload("res://preview/compute_load.gd")
const EyeShader = preload("res://preview/totems/orbital_eye.gdshader")
const FOREGROUND := [63,73,52]
const STAGGER := 0.048
const FLIGHT := 0.54
const WAVE_SIZE := 24
const RAIL := Color("#46586a")
const BODY := Color("#719292")
const EDGE := Color("#b9cbb7")
const HOT := Color("#ffe7b6")
const TOTEM_BASE := Vector2(185,137)
const TOTEM_FLIGHT := 1.10
const SETTLE := 0.75
# Frontal orbital view of the eye; the depth shear still exposes the upper rows.
const EYE_VERTICAL := 0.93
const EYE_DEPTH := 0.16
const EYE_GLYPH_SCALE := [Vector2(0.38,0.205),Vector2(0.26,0.225),Vector2(0.26,0.17)]

var level := -1
var count := 0
var installed := 0
var seated := 0
var age := 0.0
var positions: Array[Transform2D] = []

# The late generations project the very same 3D socket order onto their
# orbital set. A settled formation costs no per-frame transform updates.
var totem := ""
var origins: Array[Transform2D] = []
var starts := PackedFloat32Array()
var sky := PackedByteArray()
var moving_from := 0
var zoom := 0.0
var eye_material: ShaderMaterial
var eye_load := Vector2(-1,-1)

func apply(view: Dictionary) -> void:
	var stage := int(view.get("level",-1))-7
	if stage < 0:
		hide()
		level = -1
		totem = ""
		material = null
		return
	var total := int(view.get("compute_installations",FOREGROUND[stage]))
	var next_id := str(view.get("active_totem",""))
	if not Layout.available(next_id): next_id = ""
	var wanted := total if next_id != "" else maxi(0,total-FOREGROUND[stage])
	var refit := stage != level
	var switched := next_id != totem
	if wanted == count and not refit and not switched:
		installed = total
		if totem == "eye": _set_eye_load(ComputeLoad.fractions(view))
		return
	if refit:
		level = stage
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_2D
		multimesh.use_colors = true
		multimesh.use_custom_data = true
	if refit or switched:
		multimesh.mesh = _hardware(stage,not next_id.is_empty())
		if next_id == "eye":
			if eye_material == null:
				eye_material = ShaderMaterial.new()
				eye_material.shader = EyeShader
			material = eye_material
		else:
			material = null
	if next_id != "":
		_apply_totem(next_id,wanted,refit,switched,ComputeLoad.fractions(view))
		return
	totem = ""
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
	if not visible: return false
	if totem != "": return _advance_totem(dt,load)
	if seated == count: return false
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

func _apply_totem(id: String, total: int, refit: bool, switched: bool, load: Vector2) -> void:
	var old_count := count
	var old_total := installed
	var old_id := totem
	var first := old_count
	if refit or switched or total < count:
		first = 0
		moving_from = 0
		if refit: age = 0.0
	var box := Layout.bounds(id,total)
	# Hold the same lens over successive purchases. Pull back only when a new
	# layer reaches the margin, leaving the position of earlier orders stable.
	var fit := minf(4.4,minf(235.0/maxf(1.0,maxf(box.size.x,box.size.z)),112.0/maxf(1.0,box.size.y)))
	var lens := 4.4*pow(0.92,ceili(log(fit/4.4)/log(0.92)))
	var reframe := refit or switched or not is_equal_approx(zoom,lens)
	zoom = lens
	positions.resize(total)
	origins.resize(total)
	starts.resize(total)
	sky.resize(total)
	var inverse := Layout.FRAME.inverse()
	var interval := minf(0.12,1.8/maxi(1,total-first-1))
	var start := age
	if not refit and not switched and first > moving_from:
		start = maxf(start,starts[first-1]+interval)
	var glyph_scale: Vector2 = EYE_GLYPH_SCALE[level] if id == "eye" else Vector2.ONE*0.215
	for i in range(0 if reframe else first,total):
		var local := inverse*(Layout.socket(id,i).origin-Layout.ORIGIN)
		var projected_y := local.z*EYE_DEPTH-local.y*EYE_VERTICAL if id == "eye" else local.z*0.45-local.y*0.85
		var berth := TOTEM_BASE+Vector2(local.x,projected_y)*zoom
		positions[i] = Transform2D(0,glyph_scale*zoom,0,berth)
		if i < first: continue
		var source := positions[i]
		var dropping := refit or i >= old_total
		if dropping:
			source.origin.y = -18.0
		elif old_id != "":
			source = multimesh.get_instance_transform_2d(i)
		elif i < FOREGROUND[level]:
			source = _foreground_berth(i)
		else:
			source = multimesh.get_instance_transform_2d(i-FOREGROUND[level])
		origins[i] = source
		sky[i] = int(dropping)
		starts[i] = start+(i-first)*interval
	var reallocated := total > multimesh.instance_count
	if reallocated: multimesh.instance_count = nearest_po2(total)
	if id == "eye":
		var focus := inverse*(Layout.eye_focus()-Layout.ORIGIN)
		var extent := Layout.eye_local_bounds(total).size.max(Vector3.ONE)
		eye_material.set_shader_parameter("inverse_half_extent",Vector3.ONE*2.0/extent)
		eye_material.set_shader_parameter("glyph_scale",glyph_scale/Vector2(1,EYE_VERTICAL))
		# Store physical coordinates, so a growing iris can resize via its uniform.
		# Reallocation clears the GPU buffer, including previously seated sockets.
		for i in range(0 if reallocated else first,total):
			var offset := inverse*(Layout.socket(id,i).origin-Layout.ORIGIN)-focus
			offset.y -= offset.z*EYE_DEPTH/EYE_VERTICAL
			multimesh.set_instance_custom_data(i,Color(offset.x,offset.y,offset.z,1.0))
	count = total
	installed = total
	totem = id
	multimesh.visible_instance_count = total
	moving_from = mini(moving_from,first)
	if reallocated or reframe:
		for i in moving_from:
			multimesh.set_instance_transform_2d(i,positions[i])
			multimesh.set_instance_color(i,Color.WHITE)
	for i in range(moving_from if reallocated else first,total):
		multimesh.set_instance_transform_2d(i,origins[i])
		multimesh.set_instance_color(i,Color.WHITE)
	visible = count > 0
	_advance_totem(0.0,load)

func _advance_totem(dt: float, load: Vector2) -> bool:
	var changed := _set_eye_load(load) if totem == "eye" else false
	if moving_from >= count: return changed
	age += dt
	for i in range(moving_from,count):
		var t := age-starts[i]
		if t < 0: break
		var p := clampf(t/TOTEM_FLIGHT,0.0,1.0)
		var at := positions[i]
		if p < 1.0:
			var u := p*p if sky[i] else smoothstep(0.0,1.0,p)
			at = origins[i].interpolate_with(positions[i],u)
			if not sky[i]:
				at.origin.y -= sin(p*PI)*(15.0+float(i%5)*3.0)
				at = Transform2D(sin(p*TAU)*0.22,at.get_scale(),0,at.origin)
		multimesh.set_instance_transform_2d(i,at)
		var flash := 1.0-smoothstep(TOTEM_FLIGHT,TOTEM_FLIGHT+SETTLE,t) if t >= TOTEM_FLIGHT else 0.0
		if totem == "eye":
			# The shader reads the landing flash independently of the persistent load.
			multimesh.set_instance_color(i,Color(1,1,1,1.0-flash))
		else:
			multimesh.set_instance_color(i,Color.WHITE.darkened(0.07*(1.0-load.y)).lerp(HOT,flash*0.90))
		if i == moving_from and t >= TOTEM_FLIGHT+SETTLE: moving_from += 1
	return true

func _set_eye_load(load: Vector2) -> bool:
	if eye_load.is_equal_approx(load): return false
	eye_load = load
	eye_material.set_shader_parameter("load_fractions",load)
	return true

func _foreground_berth(index: int) -> Transform2D:
	# Invert the authored slot permutations so every terrestrial, orbital or
	# stellar blade leaves from the exact socket that was drawn last frame.
	var stand: Vector2
	var size_ratio: float
	var slot := index
	if level == 0:
		var bank := index / 21
		slot = index % 21
		var x := slot / 3
		stand = [Vector2(7+x*15,170-x*3),Vector2(21+x*9,95-x*2),Vector2(297+x*9,83+x)][bank]
		size_ratio = [0.94,0.46,0.40][bank]
	elif level == 1:
		if index < 52:
			var front := index < 29
			var k := posmod((index-5)*23,32) if front else posmod((index-29-1)*8,23)
			var phase := PI*(k+0.45)/32.0 if front else PI+PI*(k+0.45)/23.0
			var point := Vector2(cos(phase)*184,sin(phase)*50).rotated(-0.26)
			return Transform2D(0,Vector2(193,93)+point)
		slot -= 52
		var x := slot / 3
		stand = Vector2(94+x*14,144-roundi(sin(x*0.43)*8))
		size_ratio = 0.66
	else:
		if index < 28:
			var phase := -0.49+2.15*posmod((index%14-4)*3,14)/13.0
			var step := (index/14)*17
			var point := Vector2(cos(phase)*(157+step),sin(phase)*(68+step)).rotated(-0.33)
			return Transform2D(0,Vector2(6,57)+point)
		slot -= 28
		var x := slot / 3
		stand = Vector2(11+x*12,151-x*2)
		size_ratio = 0.83
	var blade := slot % 3
	var width := maxi(5,roundi(13*size_ratio))
	stand += Vector2(blade*maxi(2,roundi(width/3.0)),-blade)
	return Transform2D(0,Vector2.ONE*size_ratio,0,stand)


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

static func _hardware(stage: int, luminous := false) -> ArrayMesh:
	var rail := Color("#485363") if luminous else RAIL
	var body := Color("#c5cfd2") if luminous else BODY
	var edge := Color("#ffffff") if luminous else EDGE
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if stage == 0:
		_face(surface,Vector2(-3,1),Vector2(3,1),Vector2(5,-1),Vector2(-1,-1),rail)
		for i in 3:
			var at := Vector2(i*2-3,-i)
			_face(surface,at,at+Vector2(0,-7),at+Vector2(2,-8),at+Vector2(2,-1),body)
			_face(surface,at+Vector2(0,-7),at+Vector2(2,-8),at+Vector2(2,-7),at+Vector2(0,-6),edge)
	elif stage == 1:
		for side in [-1,1]:
			var x: float = side
			_face(surface,Vector2(x*3,0),Vector2(0,-2),Vector2(0,-8),Vector2(x*5,-7),body)
			_face(surface,Vector2(0,-8),Vector2(x*5,-7),Vector2(x*5,-6),Vector2(0,-7),edge)
		_face(surface,Vector2(-1,1),Vector2(1,1),Vector2(1,-8),Vector2(-1,-8),rail)
	else:
		for side in [-1,1]:
			var y: float = side
			_face(surface,Vector2(-3,0),Vector2(3,0),Vector2(5,y*6),Vector2(-5,y*6),rail)
			_face(surface,Vector2(-5,y*6),Vector2(5,y*6),Vector2(4,y*5),Vector2(-4,y*5),edge)
		_face(surface,Vector2(-1,-6),Vector2(1,-6),Vector2(1,6),Vector2(-1,6),body)
	return surface.commit()

static func _face(surface: SurfaceTool,a: Vector2,b: Vector2,c: Vector2,d: Vector2,color: Color) -> void:
	for point: Vector2 in [a,b,c,a,c,d]:
		surface.set_color(color)
		surface.add_vertex(Vector3(point.x,point.y,0))

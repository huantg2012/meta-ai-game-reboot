extends RefCounted
## The workshop owns one dedication timeline. Each monument attaches its
## transient geometry to the same sockets that receive its machines.
const CHIME = preload("res://preview/totems/dedication.wav")
const Halo = preload("res://preview/totems/dedication_halo.gdshader")
const Pixels = preload("res://ui/menu_pixels.gd")
const Art = preload("res://ui/totem_insignia.gd")
const Scarf = preload("res://preview/totems/scarf_dedication.gd")
const Spires = preload("res://preview/totems/spire_dedication.gd")
const CLASP = preload("res://preview/totems/scarf_clasp.wav")
const BELLS = preload("res://preview/totems/spire_bells.wav")
const DURATION := 4.6
var id := ""
var title := ""
var target := 0
var age := 0.0
var _halo: MeshInstance3D
var _material: ShaderMaterial
var _body: AABB
var _scarf: Scarf
var _spires: Spires
var _crowd: Node
var _audio: AudioStreamPlayer

func start(row: Dictionary, scene) -> void:
	clear()
	id = row.id
	title = row.name
	target = row.core_target
	age = 0.0
	if DisplayServer.get_name() != "headless":
		_audio = AudioStreamPlayer.new()
		_audio.volume_db = -12.0
		_audio.stream = sound()
		scene.add_child(_audio)
		_audio.play()
	_body = scene.TotemLayout.bounds(id,target)
	if id == "penguin":
		_scarf = Scarf.new()
		scene.add_child(_scarf)
		_scarf.prepare(target)
		return
	if id == "cathedral":
		_spires = Spires.new()
		scene.add_child(_spires)
		_spires.prepare(target)
		_crowd = scene.crowd
		var source := _spires.peaks[0]
		_crowd.set_bow_wave(Vector3(source.x,source.z,1.05/maxf(1.0,scene.required_procession_radius)))
		return
	_halo = MeshInstance3D.new()
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.mesh = QuadMesh.new()
	_material = ShaderMaterial.new()
	_material.shader = Halo
	_halo.material_override = _material
	scene.add_child(_halo)
	_place_halo(scene.camera)

func advance(delta: float, scene) -> void:
	if not playing(): return
	age += delta
	if age >= DURATION:
		clear()
		return
	if is_instance_valid(_scarf):
		_scarf.pose(age,scene.camera)
		return
	if is_instance_valid(_spires):
		_spires.pose(age,scene.camera)
		return
	_material.set_shader_parameter("clock", age)
	_place_halo(scene.camera)

func _place_halo(camera: Camera3D) -> void:
	var focus := _body.get_center()
	var toward := camera.position.direction_to(focus)
	var depth := _body.size.dot(toward.abs()) * 0.52 + 0.5
	var right := camera.basis.x.abs()
	var up := camera.basis.y.abs()
	var diameter := maxf(_body.size.dot(right), _body.size.dot(up)) * 1.82
	if camera.projection == Camera3D.PROJECTION_PERSPECTIVE:
		diameter *= 1.0 + depth/maxf(1.0,camera.position.distance_to(focus))
	_halo.transform = Transform3D(camera.basis.scaled(Vector3.ONE * diameter),focus+toward*depth)

func playing() -> bool:
	return not id.is_empty()

func crowd_age() -> float:
	return maxf(0.0,age-float(Spires.STRIKES[1])) if id == "cathedral" else age

func sound() -> AudioStream:
	if id == "penguin": return CLASP
	if id == "cathedral": return BELLS
	return CHIME

func clear() -> void:
	id = ""
	if is_instance_valid(_audio):
		_audio.stop()
		_audio.queue_free()
	_audio = null
	if is_instance_valid(_crowd): _crowd.set_bow_wave(Vector3.ZERO)
	_crowd = null
	for node: MeshInstance3D in [_halo,_scarf,_spires]:
		if is_instance_valid(node):
			node.hide()
			node.queue_free()
	_scarf = null
	_spires = null
	_halo = null
	_material = null

func draw(canvas: Control, font: Font, scale: float, scene, project: Callable) -> void:
	if id in ["penguin","cathedral"]:
		_draw_monument_plate(canvas,font,scale,scene)
		return
	var focus := _body.get_center()
	var center := Vector3(focus.x,0.2,focus.z)
	var radius: float = scene.required_procession_radius
	var wave := clampf(age / 1.7,0.0,1.0)
	if wave < 1.0:
		var reach := radius * lerpf(0.15,1.25,1.0 - (1.0-wave)*(1.0-wave))
		var last := Vector2.INF
		for i in 73:
			var a := TAU * i / 72.0
			var tip: Vector2 = project.call(center + Vector3(cos(a),0,sin(a))*reach)
			if tip.is_finite() and last.is_finite():
				canvas.draw_line(last,tip,Color(Art.GOLD,(1.0-wave)*0.80),2*scale,true)
			last = tip
	# Pinpricks kindle around the procession and climb towards the crown.
	for i in 36:
		var seed := fposmod(0.618034*i,1.0)
		var t := (age-0.24-seed*0.85)/1.45
		if t <= 0.0 or t >= 1.0: continue
		var bearing := TAU*float(i)/36.0
		var start_point := center+Vector3(cos(bearing),0,sin(bearing))*radius*(0.75+0.20*seed)
		var end_point := focus+Vector3.UP*_body.size.y*(0.25+0.32*seed)
		var point := start_point.lerp(end_point,t*t)
		point.y += sin(PI*t)*_body.size.y*(0.15+seed*0.22)
		var at: Vector2 = project.call(point)
		if not at.is_finite(): continue
		var light := Color(Art.LIGHT,sin(PI*t))
		canvas.draw_rect(Rect2(at-Vector2(scale,scale),Vector2.ONE*2*scale),light)
		if i%3 == 0: canvas.draw_line(at-Vector2.UP*3*scale,at+Vector2.UP*3*scale,light,scale)

	var opacity := smoothstep(0.48,0.90,age)*(1.0-smoothstep(3.78,DURATION,age))
	if opacity <= 0.0: return
	var logical := canvas.size/scale
	var reveal := smoothstep(0.48,0.98,age)
	var anchor := Vector2(logical.x*0.5,logical.y*0.80 + 8*(1.0-reveal))
	canvas.draw_set_transform(anchor.round(),0,Vector2.ONE*scale)
	_inscription(canvas,font,minf(logical.x*0.39,184.0),opacity,reveal)
	canvas.draw_set_transform(Vector2.ZERO)

func _inscription(c: Control, font: Font, half: float, alpha: float, reveal: float) -> void:
	var gold := Color(Art.GOLD,alpha)
	var ivory := Color(Art.IVORY,alpha)
	var wing := half*reveal
	# Shadow, dark enamel, stamped brass lip, and stepped circuit wings.
	Art.cut_plate(c,Rect2(-half,-21,2*half,69),13,Color(Art.BRONZE,alpha))
	Art.cut_plate(c,Rect2(-half+2,-20,2*half-4,66),12,Color(Art.FACE,alpha*0.98))
	for side in [-1,1]:
		var s := float(side)
		c.draw_line(Vector2(s*23,-21),Vector2(s*(half-17),-21),gold,2)
		c.draw_line(Vector2(s*21,-27),Vector2(s*(22+wing*0.48),-27),gold,1)
		c.draw_line(Vector2(s*(22+wing*0.48),-27),Vector2(s*(29+wing*0.48),-21),gold,1)
		# The stepped traces echo the light rays on the monument.
		for j in 3:
			var edge := s*(half-6)
			var y := -5.0+j*6.0
			var tip := s*(half-22-j*6)
			c.draw_polyline(PackedVector2Array([Vector2(edge,y),Vector2(tip+s*7,y),
				Vector2(tip,y+5),Vector2(tip-s*6,y+5)]),Color(Art.BRONZE,alpha),1)
		c.draw_string(Pixels.font(),Vector2(s*45-13,-5),"落" if side < 0 else "成",
			HORIZONTAL_ALIGNMENT_CENTER,26,12,gold)
		c.draw_line(Vector2(s*32,44),Vector2(s*(half-16),44),Color(Art.BRONZE,alpha),1)
	Art.seal(c,id,Vector2(0,-23),21,alpha)
	c.draw_string(Pixels.font(),Vector2(-half,23),title,HORIZONTAL_ALIGNMENT_CENTER,half*2,28,ivory)
	c.draw_string(font,Vector2(-half,40),"%d 台主设备就位　·　完整增益生效" % target,HORIZONTAL_ALIGNMENT_CENTER,half*2,12,gold)

func _draw_monument_plate(c: Control,font: Font,scale: float,scene) -> void:
	var scarf := id == "penguin"
	var onset := 1.15 if scarf else float(Spires.STRIKES[1])
	var reveal := smoothstep(onset,onset+0.48,age)
	var alpha := reveal*(1.0-smoothstep(3.86,DURATION,age))
	if alpha <= 0: return
	var half := minf(c.size.x/scale*0.36,166)
	var center := c.size*Vector2(0.5,0.81)
	if scarf:
		var side := signf(_scarf.outward.dot(scene.camera.basis.x))
		center.x += side*(1.0-reveal)*half*scale
	c.draw_set_transform(center.round(),0,Vector2.ONE*scale)
	if scarf:
		var hem := Color(Scarf.SELVEDGE,alpha)
		# Folded swallowtail ends and a stitched label share the cloth's palette.
		for side in [-1,1]:
			var s := float(side)
			c.draw_colored_polygon(PackedVector2Array([Vector2(s*(half-12),-12),
				Vector2(s*(half+21),-12),Vector2(s*(half+12),4),Vector2(s*(half+21),20),
				Vector2(s*(half-12),20)]),Color(Scarf.FOLD,alpha))
		Art.cut_plate(c,Rect2(-half,-25,half*2,65),4,Color("#792e3c",alpha))
		for y in [-21,35]:
			c.draw_dashed_line(Vector2(-half+5,y),Vector2(half-5,y),hem,1,4)
		Art.seal(c,id,Vector2(-half+32,6),20,alpha)
		c.draw_string(Pixels.font(),Vector2(-half+61,5),title+" · 授带",HORIZONTAL_ALIGNMENT_LEFT,2*half-67,24,Color(Art.IVORY,alpha))
		c.draw_string(font,Vector2(-half+61,25),"%d 台落成　·　围巾扩建开启" % target,HORIZONTAL_ALIGNMENT_LEFT,2*half-67,12,hem)
	else:
		# Two stone tablets travel independently, then lock under the twin seal.
		for side in [-1,1]:
			var shift := float(side)*(1.0-reveal)*40.0
			var x := (-half if side < 0 else 0.0)+shift
			Art.cut_plate(c,Rect2(x,-25,half,67),8,Color("#aaa8ce",alpha))
			Art.cut_plate(c,Rect2(x+1,-24,half-2,65),7,Color("#202539",alpha))
			c.draw_line(Vector2(x+9,-21),Vector2(x+half-9,-21),Color("#c4c1ef",alpha),1)
		var lettering := alpha*smoothstep(0.60,1.0,reveal)
		Art.seal(c,id,Vector2(0,-24),16,lettering)
		c.draw_string(Pixels.font(),Vector2(-half,16),title+" · 对鸣",HORIZONTAL_ALIGNMENT_CENTER,half*2,23,Color(Art.IVORY,lettering))
		c.draw_string(font,Vector2(-half,34),"%d 台就位　·　双塔落成" % target,HORIZONTAL_ALIGNMENT_CENTER,half*2,12,Color("#d5d3fa",lettering))
	c.draw_set_transform(Vector2.ZERO)

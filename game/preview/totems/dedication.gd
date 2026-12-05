extends RefCounted
## The aureole sits behind the actual machines. The seal and inscription
## stay readable from both the overview and a worshipper's eye level.
const CHIME = preload("res://preview/totems/dedication.wav")
const Halo = preload("res://preview/totems/dedication_halo.gdshader")
const Pixels = preload("res://ui/menu_pixels.gd")
const Art = preload("res://ui/totem_insignia.gd")
const DURATION := 4.6
var id := ""
var title := ""
var target := 0
var age := 0.0
var _halo: MeshInstance3D
var _material: ShaderMaterial
var _body: AABB

func start(row: Dictionary, scene) -> void:
	clear()
	id = row.id
	title = row.name
	target = row.core_target
	age = 0.0
	_body = scene.TotemLayout.bounds(id,target)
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

func clear() -> void:
	id = ""
	if is_instance_valid(_halo):
		_halo.hide()
		_halo.queue_free()
	_halo = null
	_material = null

func draw(canvas: Control, font: Font, scale: float, scene, project: Callable) -> void:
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

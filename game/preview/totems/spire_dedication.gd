extends "res://preview/totems/dedication_geometry.gd"

# The two bell strikes in spire_bells.wav coincide with the arrival of the traces.
const STRIKES := [0.96,1.78]
const PERIODS := [0.58,0.48]
const SoundWave = preload("res://preview/totems/spire_sound_wave.gdshader")
const COLORS := [Color("#bda4ff"),Color("#a7e6ff")]
var ridges: Array[Curve3D] = []
var peaks := PackedVector3Array()
var height: float
var emitters: Array[MeshInstance3D] = []

func prepare(count: int) -> void:
	var box := Layout.bounds("cathedral",count)
	height = box.size.y
	var middle := box.get_center().x
	var slots: Array[PackedVector3Array] = [PackedVector3Array(),PackedVector3Array()]
	peaks = PackedVector3Array([box.position,box.position])
	for i in count:
		var p := Layout.socket("cathedral",i).origin
		var side := int(p.x >= middle)
		slots[side].append(p)
		if p.y > peaks[side].y: peaks[side] = p
	for side in 2:
		var tiers := {}
		var inner_x := lerpf(peaks[side].x,middle,0.42)
		for p: Vector3 in slots[side]:
			# Follow exposed front stones, favouring the edge facing the nave.
			var best: Vector3 = tiers.get(p.y,p)
			if p.z-absf(p.x-inner_x) >= best.z-absf(best.x-inner_x): tiers[p.y] = p
		var levels := tiers.keys()
		levels.sort()
		var ridge := Curve3D.new()
		for level: float in levels:
			var edge: Vector3 = tiers[level]
			ridge.add_point(edge+Vector3(0,0.8,1.15))
		peaks[side] += Vector3.UP*Layout.MACHINE.size.y
		ridge.add_point(peaks[side])
		ridges.append(ridge)

	# A view-facing section of each spherical wavefront keeps the circles
	# readable from the crowd as well as from above. Their origins stay in 3D.
	var disc := QuadMesh.new()
	var radius := peaks[0].distance_to(peaks[1]) * 1.48
	disc.size = Vector2.ONE * 2.0 * radius
	for side in 2:
		var emitter := MeshInstance3D.new()
		var material := ShaderMaterial.new()
		material.shader = SoundWave
		material.render_priority = 1
		material.set_shader_parameter("bell_color",COLORS[side])
		material.set_shader_parameter("periods",Vector2(PERIODS[side],PERIODS[1-side]))
		material.set_shader_parameter("inverse_radius",1.0/radius)
		emitter.mesh = disc
		emitter.material_override = material
		emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		emitter.position = peaks[side]
		emitter.hide()
		add_child(emitter)
		emitters.append(emitter)

func pose(age: float,camera: Camera3D) -> void:
	surface.clear_surfaces()
	var fade := 1.0-smoothstep(3.85,4.42,age)
	for side in 2:
		var elapsed := age-float(STRIKES[side])
		var emitter := emitters[side]
		emitter.visible = elapsed >= 0.0 and fade > 0.0
		if emitter.visible:
			emitter.basis = camera.basis.orthonormalized()
			var material := emitter.material_override as ShaderMaterial
			material.set_shader_parameter("other_tip",emitters[1-side].global_position)
			material.set_shader_parameter("clocks",Vector2(elapsed,age-float(STRIKES[1-side])))
			material.set_shader_parameter("tail",fade)
	if fade <= 0.0: return
	surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	for side in 2:
		var strike: float = STRIKES[side]
		var t := clampf((age-(0.0 if side == 0 else 1.00))/(strike if side == 0 else strike-1.00),0,1)
		if side == 0 or t > 0.0: _trace(side,t,age,camera)
	surface.surface_end()

func _trace(side: int,t: float,age: float,camera: Camera3D) -> void:
	var ridge := ridges[side]
	var reach := ridge.get_baked_length()*t*(1.0-smoothstep(3.20,4.42,age))
	var p := ridge.get_point_position(0)
	var width := camera.basis.x * height*0.016
	for i in range(1,31):
		var q := ridge.sample_baked(reach*i/30.0)
		band(p,q,width,width,COLORS[side],COLORS[side])
		band(p,q,width*0.39,width*0.39,Color.WHITE,Color.WHITE)
		p = q

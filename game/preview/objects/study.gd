extends Control
## A common-lighting, same-angle board for reviewing the editable voxel assets.

const Models = preload("res://preview/objects/models.gd")
const OrbitCamera = preload("res://preview/argus/orbit_camera.gd")
const Finish = preload("res://preview/argus/pixel_finish.gdshader")

const BOARD := Vector2i(1680, 1040)
const LEFT := 138.0
const RIGHT := 29.0
const TOP := 150.0
const BOTTOM := 984.0
const PIXELS_PER_UNIT := 54.0
const STAGES := ["ECHO", "HERMES", "ARGUS", "PROMETHEUS", "TALOS", "HYDRA", "THEMIS"]
const FAMILIES := ["算力设备", "智能设备", "资金设备", "用户"]
const FEES := ["薄票", "袖口终端", "亮起结算片"]
const FEE_LABELS := [["薄票"], ["袖口终端"], ["结算片"]]
const SWATCHES := [Color("#96d9bd"), Color("#d9b7e6"), Color("#edb875"), Color("#bdcbbe")]
const FORMS := [
	["旧机风冷", "开放插卡", "开放冷板", "镂空冷却芯", "翼式冷却", "双核耦合", "三极场核"],
	["滴形晶管", "三管挂匣", "双窗底片比对台", "对钳聚束器", "闭环存储器", "双路光学分工器", "体全息母版库"],
	["现金托盘", "打包票箱", "资金压缩柜", "高密度储备芯", "磁约束金库", "双核财富库", "场约束财富库"],
	["近 / 远景人类", "近 / 远景人类", "近 / 远景人类", "近 / 远景人类", "人类 · A1", "人类 · A1 · A2", "人类 · A1 · A2"],
]
const BG := Color("#13232e")
const RULE := Color("#2b434b")
const TEXT := Color("#eee0be")
const MUTED := Color("#99b0ae")

var views: Array[SubViewport] = []
var plates: Array[TextureRect] = []
var cameras: Array[Camera3D] = []
var distances: Array[float] = []
var targets: Array[Vector3] = []
var surface := StandardMaterial3D.new()
var contact := ShaderMaterial.new()
var body := SystemFont.new()
var heading := SystemFont.new()
var mono := SystemFont.new()

var models: Array[Node3D] = []
var focus := Vector2i(-1,-1)
var hover := Vector2i(-1,-1)
var fee_board := false
var crystal_sheet := false
var fee_grade := 1
var orbit := OrbitCamera.HOME
var press_point := Vector2.INF
var moved := false


func _ready() -> void:
	get_window().title = "%s · 体素对象样板" % ProjectSettings.get_setting("application/config/name")
	get_window().content_scale_size = BOARD
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	body.font_names = PackedStringArray(["Hiragino Sans GB", "Noto Sans CJK SC", "Microsoft YaHei", "PingFang SC"])
	heading.font_names = body.font_names
	heading.font_weight = 600
	mono.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono"])

	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.vertex_color_use_as_albedo = true
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	contact.shader = Shader.new()
	contact.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	float d = length((UV - vec2(0.5)) * 2.0);
	ALBEDO = vec3(0.018, 0.035, 0.048);
	ALPHA = 0.72 * (1.0 - smoothstep(0.1, 0.97, d));
}
"""
	var args := OS.get_cmdline_user_args()
	var inspect_kind := Models.INTELLIGENCE if args.has("--inspect-intelligence") else Models.COMPUTE
	var inspect := args.find("--inspect-intelligence" if inspect_kind == Models.INTELLIGENCE else "--inspect-compute")
	var capture := args.find("--capture-object-study")
	if capture < 0 and inspect >= 0 and inspect + 1 < args.size():
		var generation := args[inspect + 1].to_int()
		if generation >= 1 and generation <= STAGES.size():
			focus = Vector2i(generation - 1, inspect_kind)
	_build_board()
	if capture >= 0 and capture + 1 < args.size():
		_capture.call_deferred(args[capture + 1])


func _build_board() -> void:
	for i in views.size():
		remove_child(plates[i])
		plates[i].queue_free()
		remove_child(views[i])
		views[i].queue_free()
	views.clear()
	plates.clear()
	cameras.clear()
	distances.clear()
	targets.clear()
	models.clear()
	if crystal_sheet:
		for stage in STAGES.size():
			_add_model(Models.INTELLIGENCE,stage,fee_grade,_crystal_tile(stage),2.4,false)
	elif focus.x >= 0:
		var kind := Models.USERS if fee_board else focus.y
		var grade := focus.y if fee_board else fee_grade
		var magnification := 4.8 if kind in [Models.COMPUTE, Models.INTELLIGENCE] else 2.9
		_add_model(kind,focus.x,grade,Rect2(75,210,1530,730),magnification,not fee_board)
	else:
		for row in _row_count():
			for stage in STAGES.size():
				var kind := Models.USERS if fee_board else row
				var grade := row if fee_board else fee_grade
				var tile := _tile(stage,row)
				var shot := Rect2(tile.position+Vector2(2,2),tile.size-Vector2(4,32 if not fee_board else 4))
				var magnification := 1.25 if fee_board else 0.93
				if kind == Models.INTELLIGENCE:
					magnification = 0.82
				_add_model(kind,stage,grade,shot,magnification,not fee_board)
	_refresh_view()


func _add_model(kind: int, stage: int, grade: int, rect: Rect2, magnification: float, include_agents: bool) -> void:
	var frame := SubViewport.new()
	frame.size = Vector2i(rect.size.round())
	frame.own_world_3d = true
	frame.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(frame)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("#14202b")
	frame.add_child(environment)
	var include_fixture := not crystal_sheet and focus.x < 0
	var model := Models.build(kind,stage+1,grade,surface,include_agents,include_fixture)
	var bounds := AABB()
	for child: MeshInstance3D in model.get_children():
		var box := child.transform * child.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var ground := MeshInstance3D.new()
	var shadow := PlaneMesh.new()
	shadow.size = Vector2(bounds.size.x+0.5,bounds.size.z+0.42)
	ground.mesh = shadow
	ground.material_override = contact
	ground.position = Vector3(bounds.get_center().x,bounds.position.y-0.035,bounds.get_center().z)
	model.add_child(ground)
	frame.add_child(model)
	var camera := Camera3D.new()
	OrbitCamera.configure(camera)
	frame.add_child(camera)
	camera.make_current()
	var finish := ColorRect.new()
	var filter := ShaderMaterial.new()
	filter.shader = Finish
	finish.material = filter
	finish.size = Vector2(frame.size)
	frame.add_child(finish)
	var plate := TextureRect.new()
	plate.texture = frame.get_texture()
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.position = rect.position.round()
	plate.size = Vector2(frame.size)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	views.append(frame)
	plates.append(plate)
	cameras.append(camera)
	targets.append(bounds.get_center())
	distances.append(frame.size.y/(2.0*tan(deg_to_rad(OrbitCamera.FOV*0.5))*PIXELS_PER_UNIT*magnification))
	models.append(model)


func _refresh_view() -> void:
	for i in cameras.size():
		OrbitCamera.place(cameras[i],targets[i],orbit,distances[i])
		views[i].render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _row_count() -> int:
	return FEES.size() if fee_board else FAMILIES.size()


func _tile(stage: int, row: int) -> Rect2:
	var width := (BOARD.x-LEFT-RIGHT)/STAGES.size()
	var height := (BOTTOM-TOP)/_row_count()
	return Rect2(LEFT+width*stage,TOP+height*row,width,height)


func _crystal_tile(stage: int) -> Rect2:
	var left := 34.0 if stage < 4 else 238.0
	return Rect2(left + (stage % 4) * 406, 122 + (stage / 4) * 450, 392, 355)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,Vector2(BOARD)),BG)
	if crystal_sheet:
		draw_rect(Rect2(28,30,4,53),SWATCHES[Models.INTELLIGENCE])
		draw_string(heading,Vector2(47,55),"智能晶管 · 七代存储设备",HORIZONTAL_ALIGNMENT_LEFT,-1,33,TEXT)
		draw_string(body,Vector2(48,82),"ARGUS 34° 透视 · 每组管内均存有七个知识载体",HORIZONTAL_ALIGNMENT_LEFT,-1,17,MUTED)
		for stage in STAGES.size():
			var tile := _crystal_tile(stage)
			_center(mono,tile.get_center().x,tile.end.y+26,"L%02d / %s" % [stage+1,STAGES[stage]],18,MUTED)
			_center(heading,tile.get_center().x,tile.end.y+57,FORMS[Models.INTELLIGENCE][stage],25,SWATCHES[Models.INTELLIGENCE])
		return
	draw_rect(Rect2(28,30,4,53),SWATCHES[0])
	draw_string(heading,Vector2(47,55),"推理工场 · "+("订户付费装置" if fee_board else "体素对象样板"),HORIZONTAL_ALIGNMENT_LEFT,-1,33,TEXT)
	draw_string(body,Vector2(48,82),"ARGUS 34° 透视 · 默认方位 32° / 俯角 30°",HORIZONTAL_ALIGNMENT_LEFT,-1,17,MUTED)
	_right(body,Vector2(BOARD.x-29,55),"F  "+("返回四类对象" if fee_board else "看订户费率对照"),17,SWATCHES[0])
	_right(body,Vector2(BOARD.x-29,81),"单击放大    拖动旋转    Home 复位",15,MUTED)
	draw_line(Vector2(28,106),Vector2(BOARD.x-29,106),RULE)
	if focus.x >= 0:
		draw_string(mono,Vector2(42,154),"L%02d / %s" % [focus.x+1,STAGES[focus.x]],HORIZONTAL_ALIGNMENT_LEFT,-1,22,TEXT)
		var caption: String = FEES[focus.y] if fee_board else FAMILIES[focus.y]+" · "+FORMS[focus.y][focus.x]
		draw_string(body,Vector2(42,188),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,21,SWATCHES[Models.USERS if fee_board else focus.y])
		_right(body,Vector2(BOARD.x-29,154),"Esc 或再次单击返回",16,MUTED)
		return
	for stage in STAGES.size():
		var tile := _tile(stage,0)
		_center(mono,tile.get_center().x,130,"L%02d / %s" % [stage+1,STAGES[stage]],16,TEXT)
		draw_line(tile.position,Vector2(tile.position.x,BOTTOM),Color("#263b45"))
	for row in _row_count():
		var band := _tile(0,row)
		var accent: Color = SWATCHES[Models.USERS if fee_board else row]
		draw_line(Vector2(28,band.position.y),Vector2(BOARD.x-29,band.position.y),RULE)
		draw_rect(Rect2(29,band.get_center().y-19,3,29),accent)
		var labels: Array = FEE_LABELS[row] if fee_board else [FAMILIES[row]]
		for i in labels.size():
			var y := band.get_center().y+1+(i-(labels.size()-1)*0.5)*22
			draw_string(heading,Vector2(42,y),labels[i],HORIZONTAL_ALIGNMENT_LEFT,91,17,accent)
		for stage in STAGES.size():
			var tile := _tile(stage,row)
			if hover == Vector2i(stage,row):
				draw_rect(tile.grow(-3),Color("#1b3540"))
			if not fee_board:
				_center(body,tile.get_center().x,tile.end.y-15,FORMS[row][stage],16,accent)
	draw_line(Vector2(28,BOTTOM),Vector2(BOARD.x-29,BOTTOM),RULE)
	if not fee_board:
		draw_string(body,Vector2(28,1015),"1–3  切换订户费率样板   ·   当前："+FEES[fee_grade],HORIZONTAL_ALIGNMENT_LEFT,-1,15,MUTED)


func _center(font: Font, x: float, y: float, value: String, pixels: int, tint: Color) -> void:
	var text_width := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	draw_string(font,Vector2(x-text_width*0.5,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,tint)


func _right(font: Font, at: Vector2, value: String, pixels: int, tint: Color) -> void:
	var text_width := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	draw_string(font,at-Vector2(text_width,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,tint)


func _cell_at(point: Vector2) -> Vector2i:
	if not Rect2(LEFT,TOP,BOARD.x-LEFT-RIGHT,BOTTOM-TOP).has_point(point):
		return Vector2i(-1,-1)
	var cell_size := _tile(0,0).size
	return Vector2i(floori((point.x-LEFT)/cell_size.x),floori((point.y-TOP)/cell_size.y))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press_point = event.position
			moved = false
		elif not moved:
			var hit := _cell_at(event.position)
			if focus.x >= 0 or hit.x >= 0:
				focus = Vector2i(-1,-1) if focus.x >= 0 else hit
				_build_board()
		accept_event()
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT and (moved or event.position.distance_to(press_point)>4.0):
			moved = true
			orbit.x -= event.relative.x*.38
			orbit.y = clampf(orbit.y+event.relative.y*.34,12,70)
			_refresh_view()
		elif focus.x < 0:
			var hit := _cell_at(event.position)
			if hit != hover:
				hover = hit
				queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F:
			fee_board = not fee_board
			focus = Vector2i(-1,-1)
			_build_board()
		KEY_ESCAPE:
			if focus.x >= 0:
				focus = Vector2i(-1,-1)
				_build_board()
		KEY_HOME:
			orbit = OrbitCamera.HOME
			_refresh_view()
		KEY_1, KEY_2, KEY_3:
			if not fee_board:
				fee_grade = event.keycode-KEY_1
				_build_board()


func _capture(path: String) -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Object study capture requires a graphical renderer")
		get_tree().quit(1)
		return
	get_window().size = BOARD
	DirAccess.make_dir_recursive_absolute(path)
	var error := await _save(path.path_join("seven-generations.png"))
	if error == OK:
		crystal_sheet = true
		_build_board()
		error = await _save(path.path_join("intelligence-valves.png"))
		crystal_sheet = false
	if error == OK:
		fee_board = true
		_build_board()
		error = await _save(path.path_join("subscriber-fees.png"))
	get_tree().quit(0 if error == OK else 1)


func _save(path: String) -> Error:
	for i in 3:
		await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image().save_png(path)

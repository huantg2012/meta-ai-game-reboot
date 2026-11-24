extends Control
## A common-lighting, same-angle board for reviewing the editable voxel assets.

const Models = preload("res://preview/objects/models.gd")

const BOARD := Vector2i(1680, 1040)
const LEFT := 138.0
const RIGHT := 29.0
const TOP := 150.0
const BOTTOM := 984.0
const PIXELS_PER_UNIT := 54.0
const STAGES := ["ECHO", "HERMES", "ARGUS", "PROMETHEUS", "TALOS", "HYDRA", "THEMIS"]
const FAMILIES := ["算力设备", "智力设备", "资金设备", "用户"]
const FEES := ["薄票", "读卡器与厚票", "展开终端与结算片"]
const FEE_LABELS := [["薄票"], ["读卡器", "厚票"], ["展开终端", "结算片"]]
const SWATCHES := [Color("#96d9bd"), Color("#d9b7e6"), Color("#edb875"), Color("#bdcbbe")]
const FORMS := [
	["回收板架", "快拆卡匣", "冷板机柜", "双循环液冷", "悬架光导", "双列对接", "三联光学背板"],
	["手压样片", "双柱定位", "成组扫描", "双列透明叠片", "光学介质", "双路读头", "三列并行校准"],
	["机械出票", "滚轮压束", "回单与结算匣", "敞开分拣轨", "磁托结算片", "悬浮入库", "多位同步结算"],
	["纸票订户", "插卡订户", "便携扫描", "分体读卡", "人类 · A1", "人类 · A1 · A2", "人类 · A1 · A2"],
]
const BG := Color("#13232e")
const RULE := Color("#2b434b")
const TEXT := Color("#eee0be")
const MUTED := Color("#99b0ae")

var viewport_3d := SubViewport.new()
var plate := TextureRect.new()
var world := Node3D.new()
var surface := StandardMaterial3D.new()
var contact := ShaderMaterial.new()
var body := SystemFont.new()
var heading := SystemFont.new()
var mono := SystemFont.new()

var models: Array[Node3D] = []
var focus := Vector2i(-1,-1)
var hover := Vector2i(-1,-1)
var fee_board := false
var fee_grade := 1
var board_yaw := -34.0
var board_pitch := 20.0
var press_point := Vector2.INF
var moved := false


func _ready() -> void:
	get_window().title = "模型公司 · 体素对象样板"
	get_window().content_scale_size = BOARD
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	body.font_names = PackedStringArray(["PingFang SC", "Noto Sans CJK SC", "Microsoft YaHei"])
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
	viewport_3d.size = BOARD / 2
	viewport_3d.transparent_bg = true
	viewport_3d.own_world_3d = true
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport_3d)
	viewport_3d.add_child(world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = BOARD.y / PIXELS_PER_UNIT
	camera.far = 200
	camera.position.z = 60
	world.add_child(camera)
	camera.make_current()

	plate.texture = viewport_3d.get_texture()
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.size = Vector2(BOARD)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	_build_board()
	var args := OS.get_cmdline_user_args()
	var capture := args.find("--capture-object-study")
	if capture >= 0 and capture + 1 < args.size():
		_capture.call_deferred(args[capture + 1])


func _build_board() -> void:
	for model in models:
		world.remove_child(model)
		model.queue_free()
	models.clear()
	if focus.x >= 0:
		var kind := Models.USERS if fee_board else focus.y
		var grade := focus.y if fee_board else fee_grade
		_add_model(kind,focus.x,grade,Vector2(BOARD.x*0.5,560),2.9,not fee_board)
	else:
		for row in _row_count():
			for stage in STAGES.size():
				var kind := Models.USERS if fee_board else row
				var grade := row if fee_board else fee_grade
				var tile := _tile(stage,row)
				var center := tile.get_center() - Vector2(0,14)
				_add_model(kind,stage,grade,center,1.95 if fee_board else (1.23 if kind == Models.USERS else 0.92),not fee_board)
	_refresh_view()


func _add_model(kind: int, stage: int, grade: int, center: Vector2, magnification: float, include_agents: bool) -> void:
	var model := Models.build(kind,stage+1,grade,surface,include_agents)
	var bounds := AABB()
	for child: MeshInstance3D in model.get_children():
		var box := child.transform * child.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var ground := MeshInstance3D.new()
	var shadow := PlaneMesh.new()
	shadow.size = Vector2(bounds.size.x + 0.72,bounds.size.z + 0.61)
	ground.mesh = shadow
	ground.material_override = contact
	ground.position = Vector3(bounds.get_center().x,bounds.position.y-0.035,bounds.get_center().z)
	model.add_child(ground)
	model.position = -bounds.get_center()
	var pivot := Node3D.new()
	pivot.position = Vector3((center.x-BOARD.x*0.5)/PIXELS_PER_UNIT,(BOARD.y*0.5-center.y)/PIXELS_PER_UNIT,0)
	pivot.scale = Vector3.ONE*magnification
	pivot.add_child(model)
	world.add_child(pivot)
	models.append(pivot)


func _refresh_view() -> void:
	for model in models:
		model.rotation = Vector3(deg_to_rad(board_pitch),deg_to_rad(board_yaw),0)
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _row_count() -> int:
	return FEES.size() if fee_board else FAMILIES.size()


func _tile(stage: int, row: int) -> Rect2:
	var width := (BOARD.x-LEFT-RIGHT)/STAGES.size()
	var height := (BOTTOM-TOP)/_row_count()
	return Rect2(LEFT+width*stage,TOP+height*row,width,height)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,Vector2(BOARD)),BG)
	draw_rect(Rect2(28,30,4,53),SWATCHES[0])
	draw_string(heading,Vector2(47,55),"推理工场 · "+("订户付费装置" if fee_board else "体素对象样板"),HORIZONTAL_ALIGNMENT_LEFT,-1,33,TEXT)
	draw_string(body,Vector2(48,82),"相同机位 · 可拖动查看三维结构",HORIZONTAL_ALIGNMENT_LEFT,-1,17,MUTED)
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
			board_yaw += event.relative.x*.42
			board_pitch = clampf(board_pitch+event.relative.y*.35,5,55)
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
			board_yaw = -34
			board_pitch = 20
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
		fee_board = true
		_build_board()
		error = await _save(path.path_join("subscriber-fees.png"))
	get_tree().quit(0 if error == OK else 1)


func _save(path: String) -> Error:
	for i in 3:
		await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image().save_png(path)

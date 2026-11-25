extends Control
## The full ARGUS exchange renders fixed-equipment comparison and population stress cases.
const Exchange = preload("res://preview/argus/exchange.gd")
const Crowd = preload("res://preview/argus/crowd.gd")
const SIZE := Vector2i(1680,1160)
const FRAME := Vector2i(784,433)
const HARDWARE_SIZE := Vector2i(1680,1968)
const HARDWARE_FRAME := Vector2i(784,425)
const SILHOUETTE_SIZE := Vector2i(2128, 832)
const SILHOUETTE_VIEW := Vector2i(1008, 648)
const CROP := Vector2i(252, 162)
const WORK_MODES := ["单管独立", "三管共座", "图文底片比对", "聚束写入", "闭环回读", "单束分光", "体全息读写"]
const HIGH_IQ := 2_700.0
const STAGES := ["ECHO","HERMES","ARGUS","PROMETHEUS","TALOS","HYDRA","THEMIS"]
const CASES := [
	{"title":"L01 ECHO", "level":0, "humans":300, "a1":0, "a2":0, "waiting":35},
	{"title":"L03 ARGUS", "level":2, "humans":150_000, "a1":0, "a2":0, "waiting":72_000},
	{"title":"L07 THEMIS · 分流", "level":6, "humans":1_050_000_000, "a1":660_000_000, "a2":415_000_000, "waiting":75_000_000},
	{"title":"L07 THEMIS · 300 亿压力样本", "level":6, "humans":30_000_000_000, "a1":3_200_000_000, "a2":2_000_000_000, "waiting":680_000_000},
]
const PAPER := Color("#efe2c3")
const MINT := Color("#a2d7c5")
const SOFT := Color("#9bb2b6")
var body := SystemFont.new()
var heavy := SystemFont.new()
var scenes: Array[Node3D] = []
var cases: Array = CASES
var hardware_only := false
var silhouettes := false
var context_texture: ImageTexture
var crop_textures: Array[ImageTexture] = []
var crop_region := Rect2i()
var sample_carriers := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	silhouettes = "--intelligence-silhouettes" in args
	hardware_only = "--hardware-range" in args
	if hardware_only:
		cases = []
		for level in STAGES.size():
			cases.append({"title":"L%02d %s" % [level+1,STAGES[level]],"level":level,
				"humans":Crowd.SEATS_PER_UNIT[level]*650,"a1":0,"a2":0,"waiting":0})
	get_window().title = "%s · 工场尺度验证" % ProjectSettings.get_setting("application/config/name")
	get_window().content_scale_size = _board_size()
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	body.font_names = PackedStringArray(["PingFang SC","Noto Sans CJK SC","Microsoft YaHei"])
	heavy.font_names = body.font_names
	heavy.font_weight = 640
	if silhouettes:
		if DisplayServer.get_name() == "headless":
			get_tree().quit(1)
			return
		var sequence := args.find("--capture-intelligence-frames")
		var directory := args[sequence + 1] if sequence >= 0 and sequence + 1 < args.size() else ""
		if sequence >= 0 and not DirAccess.dir_exists_absolute(directory):
			push_error("The intelligence frame output directory must exist")
			get_tree().quit(1)
			return
		var error := await _sample_silhouettes("--resource-high" in args, directory)
		if sequence >= 0 or error != OK:
			get_tree().quit(0 if error == OK else 1)
			return
		var output := args.find("--capture-crowd-range")
		if output >= 0 and output + 1 < args.size():
			await _capture(args[output + 1])
		return
	for i in cases.size():
		var frame := SubViewport.new()
		frame.size = HARDWARE_FRAME if hardware_only else FRAME
		frame.own_world_3d = true
		frame.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(frame)
		var art := Exchange.new()
		frame.add_child(art)
		art.resize_view(frame.size)
		art.apply(presentation_state(cases[i]))
		if "--angled" in args:
			art.target_orbit = Vector2(-28, 23)
		for step in 90:
			art.advance(1.0/45.0)
		scenes.append(art)
		var plate := TextureRect.new()
		plate.texture = frame.get_texture()
		plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		plate.position = _origin(i)
		plate.size = Vector2(frame.size)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(plate)
	var capture := args.find("--capture-crowd-range")
	if capture >= 0 and capture+1 < args.size():
		_capture.call_deferred(args[capture+1])


func _board_size() -> Vector2i:
	if silhouettes:
		return SILHOUETTE_SIZE
	return HARDWARE_SIZE if hardware_only else SIZE


func _sample_silhouettes(high_stock: bool, sequence_dir: String) -> Error:
	var frame := SubViewport.new()
	frame.size = SILHOUETTE_VIEW
	frame.own_world_3d = true
	frame.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(frame)
	var art := Exchange.new()
	frame.add_child(art)
	art.resize_view(frame.size)
	var state := presentation_state({"level":2, "humans":26_000, "a1":0, "a2":0, "waiting":0}, false)
	state.iq = HIGH_IQ if high_stock else state.base_iq
	sample_carriers = art._plate_count(state)
	art.apply(state)
	for step in 90:
		art.advance(1.0/45.0)
	var center := art.camera.unproject_position(Exchange.INTELLIGENCE + Vector3(0, -0.98, 0.36))
	crop_region = Rect2i(Vector2i(center.round()) - CROP/2, CROP)
	for stage in STAGES.size():
		art.install_archive_generation(stage + 1)
		art.advance(0.0)
		if not sequence_dir.is_empty():
			if stage + 1 in [3, 6, 7]:
				var error := await _save_operating_cycle(frame, art, stage + 1, sequence_dir)
				if error != OK:
					frame.queue_free()
					return error
			continue
		frame.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var shot := frame.get_texture().get_image()
		if stage == 2:
			context_texture = ImageTexture.create_from_image(shot)
		crop_textures.append(ImageTexture.create_from_image(shot.get_region(crop_region)))
	frame.queue_free()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()
	return OK


func _save_operating_cycle(frame: SubViewport, art: Exchange, stage: int, directory: String) -> Error:
	for step in 48:
		# Sample two periods at 24 frames per period; the camera, cash and crowd stay frozen.
		art.knowledge.animate(step / (24.0 * Exchange.KnowledgeBay.SIGNAL_HZ), true, stage == 3, 0.0, 0)
		frame.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var crop := frame.get_texture().get_image().get_region(crop_region)
		var error := crop.save_png(directory.path_join("L%02d-%02d.png" % [stage,step]))
		if error != OK:
			return error
	return OK


static func presentation_state(row: Dictionary, use_capture_options := true) -> Dictionary:
	var args := OS.get_cmdline_user_args() if use_capture_options else PackedStringArray()
	var demo_capacity := 430_000.0
	if "--sparse" in args: demo_capacity = 8_000.0
	if "--dense" in args: demo_capacity = 8_000_000.0
	var cash := 8_250_000.0
	var iq := 1_690.0
	if "--resource-low" in args:
		cash = 20_000.0
		iq = 1_300.0
	if "--resource-high" in args:
		cash = 1_000_000_000.0
		iq = HIGH_IQ
	return {
		"level":row.level, "humans":row.humans, "pending":row.waiting,
		"agent_counts":[row.a1,row.a2], "paused":false, "fee":12.0,
		"capacity":demo_capacity, "cash":cash, "used":demo_capacity*0.67, "locked":0.0,
		"iq":iq, "base_iq":1_300.0, "revenue":75_000.0,
		"running":false, "job":{}, "purchases":[], "product_learned":false, "spending":false,
	}


func _origin(index: int) -> Vector2:
	if hardware_only:
		return Vector2(42+(index%2)*812,125+floori(index*0.5)*451)
	return Vector2(42+(index%2)*812,118+floori(index*0.5)*514)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,Vector2(_board_size())),Color("#13232e"))
	if silhouettes:
		_draw_silhouettes()
		return
	draw_rect(Rect2(42,31,4,48),MINT)
	var title := "七代设备 · 游戏镜头实渲" if hardware_only else "同一座工场如何容纳 300 到 300 亿人"
	draw_string(heavy,Vector2(58,59),title,HORIZONTAL_ALIGNMENT_LEFT,-1,32,PAPER)
	var subtitle := "同等存量 · 同等用户模型数量 · 固定 ARGUS 机位" if hardware_only else "设备存量固定 · ARGUS 34° 透视 · 各格使用游戏的自动取景"
	var args := OS.get_cmdline_user_args()
	if hardware_only and "--sparse" in args: subtitle = "少量算力设备 · 8,000 算力 · 同等用户模型数量"
	if hardware_only and "--dense" in args: subtitle = "密集扩容 · 8,000,000 算力 · 同等用户模型数量"
	if hardware_only and "--resource-low" in args: subtitle = "智能 1,300 / 基础智能 1,300 · 资金 20,000 · 相同算力和用户模型数量"
	if hardware_only and "--resource-high" in args: subtitle = "智能 2,700 / 基础智能 1,300 · 资金 10 亿 · 相同算力和用户模型数量"
	draw_string(body,Vector2(58,84),subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,17,SOFT)
	for i in cases.size():
		var row: Dictionary = cases[i]
		var at := _origin(i)
		draw_string(heavy,at+Vector2(0,-8),row.title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,PAPER)
		if hardware_only: continue
		var plan := Crowd.sample(row.level,row.humans,row.a1,row.a2,row.waiting)
		var humans_shown: int = plan.near+plan.far[0]
		var head := "%s 人类席位  /  %s 人类模型" % [_number(row.humans),_number(humans_shown)]
		if row.a1>0 or row.a2>0:
			head += "     A1 / A2 模型  %s / %s" % [_number(plan.far[1]),_number(plan.far[2])]
		draw_string(body,at+Vector2(0,457),head,HORIZONTAL_ALIGNMENT_LEFT,-1,17,MINT)
		var detail := "人类每模约 %s 席    ·    近景 %s / 远景 %s / 候补 %s 个模型" % [
			_number(roundi(float(row.humans)/maxi(1,humans_shown))),_number(plan.near),
			_number(plan.paid-plan.near),_number(plan.waiting),
		]
		draw_string(body,at+Vector2(0,480),detail,HORIZONTAL_ALIGNMENT_LEFT,-1,15,SOFT)


func _draw_silhouettes() -> void:
	draw_string(heavy,Vector2(28,47),"智能设备 · 七代工场对照",HORIZONTAL_ALIGNMENT_LEFT,-1,30,PAPER)
	draw_string(body,Vector2(28,77),"固定 ARGUS 工场与玩家机位　·　每代共装入 %d 个知识载体　·　同位置实机裁切，原图像素放大 2 倍" % sample_carriers,HORIZONTAL_ALIGNMENT_LEFT,-1,17,SOFT)
	if not context_texture:
		return
	for i in crop_textures.size() + 1:
		var at := Vector2(28 + (i % 4) * 522, 124 + (i / 4) * 367)
		var tile := Rect2(at, Vector2(CROP * 2))
		if i == 0:
			draw_string(heavy,at - Vector2(0,9),"ARGUS / 全景定位",HORIZONTAL_ALIGNMENT_LEFT,-1,19,MINT)
			draw_texture_rect(context_texture,tile,false)
			var ratio := tile.size / Vector2(SILHOUETTE_VIEW)
			draw_rect(Rect2(at + Vector2(crop_region.position) * ratio,Vector2(CROP) * ratio),PAPER,false,1.5)
		else:
			draw_string(heavy,at - Vector2(0,9),"L%02d / %s　·　%s" % [i,STAGES[i-1],WORK_MODES[i-1]],HORIZONTAL_ALIGNMENT_LEFT,-1,19,PAPER)
			draw_texture_rect(crop_textures[i-1],tile,false)


func _number(value: int) -> String:
	var digits := str(value)
	var result := ""
	for i in digits.length():
		if i>0 and (digits.length()-i)%3==0: result += ","
		result += digits[i]
	return result


func _capture(filename: String) -> void:
	if DisplayServer.get_name() == "headless":
		get_tree().quit(1)
		return
	get_window().size = _board_size()
	for i in 4:
		await RenderingServer.frame_post_draw
	var error := get_viewport().get_texture().get_image().save_png(filename)
	get_tree().quit(0 if error == OK else 1)

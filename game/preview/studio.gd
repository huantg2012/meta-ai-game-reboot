extends Control
## Emitted at the start of each crowd performance for the future sound player.
signal crowd_salute_started(purchase_id: String, model_level: int)

const Session = preload("res://preview/studio_session.gd")
const Argus = preload("res://preview/argus/exchange.gd")
const ArgusCapture = preload("res://preview/argus/replay.gd")
const World = preload("res://preview/studio_world.gd")
const Icons = preload("res://preview/studio_icons.gd")
const Sampler = preload("res://preview/studio_sampling.gd")
const Type = preload("res://preview/studio_type.gd")

const DESIGN := Vector2i(1152,648)
const COMPACT_DESK := Vector2i(944,560)
const DETAIL_PT := 16
const PIXEL_SCENE := Vector2i(400,230)
const SCENE_REFERENCE := Vector2(800,460)
const ARGUS_RENDER_LIMIT := 2560.0
const BG := Color("#16242b")
const DECK := Color("#24363b")
const EDGE := Color("#46616a")
const PALE := Color("#eee2c6")
const SOFT := Color("#a7bab6")
const MINT := Color("#88d9ba")
const GOLD := Color("#f2be73")
const LILAC := Color("#ccb1ce")
const CLAY := Color("#e99c7f")
const PAPER := Color("#d3c29e")
const PRINT := Color("#263638")
const DIM_INK := Color("#475556")
const RESEARCH_ACTION := Color("#c7aac9")
const EVOLVE_ACTION := Color("#dfb77e")
const SPEEDS := [1,10,60,600,3600]
const FACILITY_NAME := "共享推理工场"
const LATE_PLACES := ["大陆档案井","地球轨道","恒星透镜"]
const FOCUS_BUYS := ["market","egg","strike","meter","agent1","agent2","charter","audit","census","agent5"]
const REASONS := {"cash":"余额不足","capacity":"算力不足","intelligence":"智力不足","learned":"已完成","slot_busy":"实验席占用","purchase_cap":"事件次数用尽","policy_active":"恢复中"}
const ROW_H := 113
const ORDER_AREA := Rect2(844,148,285,380)
const ROW_ACTION_TOP := 61.0
const ROW_ACTION_BOTTOM := 94.0
const ORDER_SHORTCUTS := 9
const PLAYTEST_ROW_HEIGHT := 31
const PAYOUT_INTERVAL := 2.0
const PAYOUT_LIFETIME := 1.46
const PAYOUT_POP := 0.37
const PAYOUT_ARRIVAL := 1.20

var session := Session.new()
var world := World.new()
var frame := SubViewport.new()
var live: Dictionary = {}
var models: Array = []
var rows: Array = []
var current_order_count := 0
var research_tab := false
var order_scroll := ScrollContainer.new()
var order_content := Control.new()
var speed := 0
var clock := 0.0
var since_draw := 0.0
var effect := 0.0
var event_kind := ""
var visual_event := 0
var visual_item := ""
var argus: Node3D
var spending := false
var receipt := ""
var receipt_life := 0.0
var shutter := 0.0
var is_capturing := false
var pointer := ""
var buttons: Dictionary = {}
var model_menu := PopupMenu.new()
var main_font := SystemFont.new()
var heavy := SystemFont.new()
var mono := SystemFont.new()
var world_view: Dictionary = {}
var image := TextureRect.new()
var camera_hint := PanelContainer.new()
var overlay := Control.new()
var button_areas: Dictionary = {}
var scene_area := Rect2()
var prior_world: Dictionary = {}
var payout_age := 0.0
var payout := 0.0
var payout_source: Variant
var last_payer := -1
var pending_income := 0.0
var next_payout := 0.0
var popup := ""
var shared_voxel := false
var game_query: Callable
var game_submit: Callable
var toggle_mode: Callable
var opened_game: Dictionary
var playtest_stages: Array = []
var playtest_presets: Array = []
var playtest_preset := ""
var restart_dialog: ConfirmationDialog
var details_dialog: AcceptDialog
var host_window: Window
# Anchors for the three late-generation scenes, in their native 400 × 230 camera.
const TILLS := [Vector2(144,188),Vector2(124,186),Vector2(123,184)]
const LABS := [Vector2(322,145),Vector2(331,150),Vector2(343,144)]
const COMPUTE := [Vector2(65,158),Vector2(144,132),Vector2(78,129)]
const AGENT_DESKS := [Vector2(239,151),Vector2(278,166),Vector2(210,153)]

func configure_game(query: Callable, submit: Callable, opened: Dictionary, toggle: Callable) -> void:
	game_query = query
	game_submit = submit
	opened_game = opened
	toggle_mode = toggle
	var playtest: Dictionary = opened.get("playtest",{})
	playtest_stages = playtest.get("stages",[])
	playtest_presets = playtest.get("presets",[])
	if not playtest_presets.is_empty():
		playtest_preset = playtest_presets[0].id

func show_notice(text: String) -> void:
	receipt = text
	receipt_life = 6.0
	queue_redraw()

func _submit(request: Dictionary) -> Dictionary:
	return game_submit.call(request) if game_submit.is_valid() else session.submit(request)

func _ready() -> void:
	get_window().title = "模型公司 · 夜班营业所"
	get_window().content_scale_size = DESIGN
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_window().min_size = Vector2i(800, 500)
	var args := OS.get_cmdline_user_args()
	shared_voxel = game_query.is_valid() or "--shared-voxel" in args
	if DisplayServer.get_name() == "headless" or "--capture-studio" in args or "--capture-layouts" in args or "--capture-shift" in args or "--capture-workplaces" in args or "--capture-argus" in args:
		get_window().size = DESIGN
	elif get_window().size == Vector2i(980,760):
		var desired := Vector2i((Vector2(DESIGN)*_display_ui_scale()).round())
		var available := DisplayServer.screen_get_usable_rect(get_window().current_screen).size-Vector2i(64,96)
		get_window().size = desired.min(available.max(get_window().min_size))
	_sync_window_scale()
	host_window = get_window()
	host_window.size_changed.connect(_sync_window_scale)
	host_window.dpi_changed.connect(_sync_window_scale)
	main_font.font_names = PackedStringArray(["PingFang SC","Noto Sans CJK SC","Microsoft YaHei","sans-serif"])
	heavy.font_names = main_font.font_names
	heavy.font_weight = 720
	mono.font_names = PackedStringArray(["Menlo","Consolas","DejaVu Sans Mono","monospace"])
	if game_query.is_valid():
		models = playtest_stages
	else:
		if not session.open():
			push_error("无法载入评审样机的本地经济数据")
			get_tree().quit(1)
			return
		models=session.model_list()
	frame.size = PIXEL_SCENE
	frame.own_world_3d = true
	frame.render_target_update_mode = SubViewport.UPDATE_ONCE
	frame.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(frame)
	frame.add_child(world)
	world.salute.started.connect(func(id: String) -> void: crowd_salute_started.emit(id,int(live.level)+1))
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.texture = frame.get_texture()
	image.gui_input.connect(_view_input)
	add_child(image)
	_build_camera_hint()
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.clip_contents=true
	add_child(overlay)
	overlay.draw.connect(_on_overlay_draw)
	_controls()
	resized.connect(_layout)
	_layout()
	_refresh()
	if game_query.is_valid():
		if float(opened_game.get("offline_seconds",0.0)) >= 1.0:
			show_notice("离线 %s，订阅到账 ¥%s" % [_duration(opened_game.offline_seconds),_n(opened_game.offline_income)])
		elif opened_game.get("recovered",false):
			show_notice("已从有效的本地备份恢复")
		return
	if "--argus" in args:
		_open_argus_shift()
	for mode in ["--capture-studio","--capture-layouts","--capture-shift","--capture-workplaces","--capture-argus"]:
		var index := args.find(mode)
		if index >= 0 and index + 1 < args.size():
			is_capturing = true
			_capture.call_deferred(mode, args[index + 1])
			break

func _exit_tree() -> void:
	if is_instance_valid(host_window) and host_window.size_changed.is_connected(_sync_window_scale):
		host_window.size_changed.disconnect(_sync_window_scale)
		host_window.dpi_changed.disconnect(_sync_window_scale)

func _controls() -> void:
	_hit("model",Rect2(12,5,176,66),_select_model,"代际、模型说明、Agent 明细和重开" if game_query.is_valid() else "选择观测代际（← →），返回时保留本次操作。")
	_hit("buytab",Rect2(843,99,124,39),_tab.bind(false),"浏览本代购买项")
	_hit("labtab",Rect2(971,99,125,39),_tab.bind(true),"浏览本代能力研究")
	_build_order_scroll()
	if game_query.is_valid():
		if not playtest_stages.is_empty():
			_hit("speed",Rect2(835,548,145,33),_change_speed,"切换独立试玩存档的速度")
			for level in playtest_stages.size():
				_hit("playtest_level_%d" % level,Rect2(),_jump.bind(level),
					"载入 %s 的所选预设，覆盖当前试玩进度" % playtest_stages[level].name)
			for index in playtest_presets.size():
				var preset: Dictionary = playtest_presets[index]
				_hit("playtest_preset_"+str(preset.id),Rect2(),_select_playtest_preset.bind(preset.id),
					"载入当前模型的「%s」预设，覆盖当前试玩进度" % preset.label)
		var mode_x := 985 if not playtest_stages.is_empty() else 835
		_hit("mode",Rect2(mode_x,548,1134-mode_x,33),toggle_mode,"在正常存档和独立试玩存档间切换")
	else:
		_hit("speed",Rect2(842,548,287,32),_change_speed,"切换本次试演的时间倍率")
	_hit("admission",Rect2(692,552,124,29),_admission,"暂停或恢复新用户接入")
	_hit("research",Rect2(),_quick_research,"开始当前课题；其余课题在研究页")
	_hit("evolve",Rect2(),_evolve,"提交当前代进化研究")
	add_child(model_menu)
	for i in models.size():
		var model:Dictionary = models[i]
		var gloss: String = model.get("gloss","")
		model_menu.add_item("%02d   %s" % [i+1,model.name] if gloss.is_empty() else "%02d   %s  ·  %s" % [i+1,model.name,gloss],i)
	if game_query.is_valid():
		if not playtest_stages.is_empty():
			model_menu.add_separator("跳代将覆盖独立试玩存档")
		model_menu.add_item("模型说明",100)
		model_menu.add_item("付费 Agent 明细",101)
		model_menu.add_item("重开游戏…",102)
	model_menu.id_pressed.connect(_select_menu_item)

func _build_order_scroll() -> void:
	order_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	order_scroll.follow_focus = true
	order_scroll.clip_contents = true
	order_scroll.add_theme_constant_override("separation",0)
	order_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_content.mouse_filter = Control.MOUSE_FILTER_PASS
	order_content.draw.connect(_draw_orders)
	add_child(order_scroll)
	order_scroll.add_child(order_content)
	var bar := order_scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll",_scroll_style(Color("#b8a789")))
	bar.add_theme_stylebox_override("scroll_focus",_scroll_style(Color("#b8a789")))
	bar.add_theme_stylebox_override("grabber",_scroll_style(Color("#716d5d")))
	bar.add_theme_stylebox_override("grabber_highlight",_scroll_style(PRINT))
	bar.add_theme_stylebox_override("grabber_pressed",_scroll_style(PRINT))
	bar.value_changed.connect(func(_value: float) -> void: order_content.queue_redraw())

func _build_camera_hint() -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#203137dc")
	panel.set_corner_radius_all(3)
	panel.corner_detail = 1
	panel.set_content_margin(SIDE_LEFT,10)
	panel.set_content_margin(SIDE_RIGHT,10)
	panel.set_content_margin(SIDE_TOP,4)
	panel.set_content_margin(SIDE_BOTTOM,4)
	camera_hint.add_theme_stylebox_override("panel",panel)
	camera_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camera_hint.hide()
	add_child(camera_hint)
	var label := Label.new()
	label.text = "拖动旋转  ·  滚轮缩放  ·  中键复位"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font",main_font)
	label.add_theme_font_size_override("font_size",DETAIL_PT)
	label.add_theme_color_override("font_color",SOFT)
	camera_hint.add_child(label)

func _scroll_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_content_margin(SIDE_LEFT,4.0)
	style.set_content_margin(SIDE_RIGHT,4.0)
	style.set_content_margin(SIDE_TOP,9.0)
	style.set_content_margin(SIDE_BOTTOM,9.0)
	return style

func _hit(id:String, area:Rect2, fn:Callable, tip:String, parent: Control=null) -> Button:
	var b := Button.new()
	b.flat = true
	b.modulate = Color(1,1,1,0)
	b.position = area.position
	b.size = area.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = tip
	b.pressed.connect(fn)
	b.mouse_entered.connect(_hover.bind(id))
	b.mouse_exited.connect(_hover.bind(""))
	b.focus_entered.connect(queue_redraw)
	b.focus_exited.connect(queue_redraw)
	if parent == null:
		add_child(b)
		button_areas[id]=area
	else:
		parent.add_child(b)
	buttons[id]=b
	return b

func _display_ui_scale() -> float:
	# Use screen density in high-DPI mode while leaving space for the miniature.
	return maxf(1.0,DisplayServer.screen_get_scale(get_window().current_screen)*0.8)

# The desk reflows down to its compact layout before uniformly fitting smaller windows.
func _sync_window_scale() -> void:
	var client := Vector2(get_window().size)
	var fit := minf(_display_ui_scale(),minf(client.x/COMPACT_DESK.x,client.y/COMPACT_DESK.y))
	if fit > 0:
		var target := Vector2i((client / fit).ceil())
		if get_window().content_scale_size != target:
			get_window().content_scale_size = target

func _layout() -> void:
	if buttons.is_empty(): return
	var extra := size - Vector2(DESIGN)
	var playtest_inset := 0 if playtest_stages.is_empty() else PLAYTEST_ROW_HEIGHT
	scene_area = Rect2(Vector2(16,89+playtest_inset),SCENE_REFERENCE+extra-Vector2(0,playtest_inset))
	order_scroll.position = ORDER_AREA.position+Vector2(extra.x,0)
	order_scroll.size = ORDER_AREA.size+Vector2(0,extra.y)
	var evolve_width := clampf(roundf(size.x*0.36),312.0,437.0)
	var evolve_x := size.x-20.0-evolve_width
	var research_width := clampf(roundf(size.x*0.135),132.0,176.0)
	var research_x := minf(491.0+roundf(maxf(0.0,extra.x)*0.55),evolve_x-research_width-18.0)
	button_areas.evolve = Rect2(evolve_x,597,evolve_width,41)
	button_areas.research = Rect2(research_x,597,research_width,41)
	_layout_playtest_row()
	for id: String in button_areas:
		var area: Rect2 = button_areas[id]
		var offset := Vector2.ZERO
		if id in ["admission","speed","mode"]:
			offset = extra
		elif id in ["research","evolve"]:
			offset.y = extra.y
		elif id != "model" and not id.begins_with("playtest_"):
			offset.x = extra.x
		var button: Button = buttons[id]
		button.position = area.position + offset
		button.size = area.size
	if not live.is_empty(): _refresh()

func _layout_playtest_row() -> void:
	if playtest_stages.is_empty(): return
	var left := scene_area.position.x
	var preset_space := 48.0+playtest_presets.size()*78.0
	var step := minf(49.0,floorf((scene_area.size.x-preset_space)/playtest_stages.size()))
	for level in playtest_stages.size():
		button_areas["playtest_level_%d" % level] = Rect2(left+level*step,86,step-4.0,26)
	var presets_left := left+playtest_stages.size()*step+48.0
	for index in playtest_presets.size():
		var id := "playtest_preset_"+str(playtest_presets[index].id)
		button_areas[id] = Rect2(presets_left+index*78.0,86,74,26)

func _hover(id:String) -> void:
	pointer=id
	queue_redraw()
	order_content.queue_redraw()

func _select_model() -> void:
	var factor := get_screen_transform()
	model_menu.position = Vector2i(factor * Vector2(14,68))
	model_menu.popup()

func _select_menu_item(id: int) -> void:
	match id:
		100: _show_details("模型说明", "%s · %s\n\n%s\n\n%s\n\n%s" % [
			live.model.name,live.model.meaning.gloss,live.model.capability,live.model.meaning.connection,live.model.power])
		101: _show_agents()
		102: _confirm_restart()
		_: _jump(id)

func _show_details(title: String, text: String) -> void:
	if details_dialog == null:
		details_dialog = AcceptDialog.new()
		details_dialog.ok_button_text = "返回"
		details_dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(details_dialog)
	details_dialog.title = title
	details_dialog.dialog_text = text
	details_dialog.reset_size()
	details_dialog.popup_centered(Vector2i(560,180))

func _show_agents() -> void:
	var lines := PackedStringArray()
	for agent: Dictionary in live.agents:
		if not agent.unlocked: continue
		lines.append("A%d · %s   |   付费 %s   |   派生比 %s\n单席算力 %s   |   任务收入 %s − 成本 %s − 会费 %s = 留存 %s 钱/分" % [
			agent.generation,agent.work,_n(agent.count),_n(agent.ratio),_n(agent.load),
			_n(agent.earnings),_n(agent.operating),_n(agent.subscription),_n(agent.retained)])
	_show_details("付费 Agent 明细","TALOS 开放第一代派生协议。" if lines.is_empty() else "\n\n".join(lines))

func _confirm_restart() -> void:
	if restart_dialog == null:
		restart_dialog = ConfirmationDialog.new()
		restart_dialog.title = "重开游戏"
		restart_dialog.dialog_text = "当前存档将清除进度，从 ECHO 重新开始。"
		restart_dialog.ok_button_text = "确认重开"
		restart_dialog.cancel_button_text = "取消"
		restart_dialog.confirmed.connect(_restart)
		add_child(restart_dialog)
	restart_dialog.popup_centered()
	restart_dialog.get_cancel_button().grab_focus()

func _restart() -> void:
	var result := _submit({"type":"restart"})
	if result.ok:
		if not playtest_presets.is_empty():
			playtest_preset = playtest_presets[0].id
		_reset_view()
		_refresh()
		show_notice("已重开，从 ECHO 开始")
	else:
		show_notice("重开失败 · 无法保存新的游戏进度")

func _jump(level:int) -> void:
	if level<0 or level>=models.size(): return
	if game_query.is_valid():
		_load_playtest_level(level,playtest_preset)
	elif level != int(live.level) and session.visit(level):
		_reset_view()
		_refresh()

func _select_playtest_preset(preset: String) -> void:
	_load_playtest_level(int(live.level),preset)

func _load_playtest_level(level: int, preset: String) -> void:
	var result := _submit({"type":"playtest_jump","id":models[level].id,"preset":preset})
	if not result.ok:
		show_notice("无法载入试玩预设")
		return
	playtest_preset = preset
	_reset_view()
	_refresh()

func _reset_view() -> void:
	world.salute.clear()
	world.view = {}
	order_scroll.scroll_vertical=0
	research_tab=false
	effect=0.0
	shutter=0.0
	receipt_life=0.0
	event_kind=""
	spending=false
	popup=""
	payout=0
	payout_age=0
	payout_source=null
	last_payer=-1
	next_payout=0
	pending_income=0
	if argus != null:
		argus.clear()
		argus.home()

func _tab(research:bool) -> void:
	if research_tab == research: return
	research_tab=research
	order_scroll.scroll_vertical=0
	_refresh()

func _open_argus_shift() -> void:
	_jump(2)
	# The opening media campaign runs through the live catalog before the player takes over.
	session._prepare("market")
	session._wait_for("strike")
	_refresh()

func _change_speed() -> void:
	if game_query.is_valid() and playtest_stages.is_empty(): return
	speed=(speed+1)%SPEEDS.size()
	if game_query.is_valid():
		_submit({"type":"playtest_set_speed","speed":SPEEDS[speed]})
		_refresh()
	queue_redraw()

func _admission() -> void:
	var previous := int(live.humans)
	_submit({"type":"set_admission_paused","paused":not live.paused})
	_refresh()
	if argus == null or not argus.visible: return
	var joined := int(live.humans)-previous
	effect = 1.0
	event_kind = "market"
	popup = "新接入已暂停" if live.paused else ("新付费  +"+_n(joined) if joined>0 else "已恢复接入")
	receipt = popup
	receipt_life = 3.5
	_refresh()

func _quick_item() -> Dictionary:
	for item:Dictionary in live.research:
		if str(item.id).ends_with("/product") and not item.learned: return item
	for item:Dictionary in live.research:
		if not item.learned: return item
	return {}

func _quick_research() -> void:
	var item:=_quick_item()
	if not item.is_empty() and item.available: _act(item,"research")

func _evolve() -> void:
	if not live.evolution.is_empty() and live.evolution.available: _act(live.evolution,"evolve")

func _order(index:int) -> void:
	if index>=0 and index<current_order_count and rows[index].available:
		_act(rows[index],"research" if research_tab else "purchase")

func _first_order_shortcut() -> int:
	return maxi(0,ceili((order_scroll.scroll_vertical-ROW_ACTION_TOP)/ROW_H))

func _order_shortcut(index: int) -> int:
	if index>=current_order_count: return 0
	var slot := index-_first_order_shortcut()
	var bottom := index*ROW_H+ROW_ACTION_BOTTOM-order_scroll.scroll_vertical
	return slot+1 if slot>=0 and slot<ORDER_SHORTCUTS and bottom<=order_scroll.size.y else 0

func _act(item:Dictionary,kind:String) -> void:
	var before:=live
	var result:=_submit({"type":kind,"id":item.id})
	if not result.ok:
		_refresh()
		if game_query.is_valid():
			show_notice("操作未执行 · "+REASONS.get(result.get("reason",""),"当前不可用"))
		return
	event_kind=_item_kind(item) if kind=="purchase" else "research"
	visual_event+=1
	visual_item=str(item.id).get_slice("/",2)
	spending=true
	effect=1
	receipt_life=4
	_refresh()
	if kind == "purchase" and World.CrowdSalute.applies_to(item):
		world.salute.enqueue(str(item.id))
	var change:=float(live.revenue)-float(before.revenue)
	var new_agents:=int(live.subscribers-live.humans)-int(before.subscribers-before.humans)
	var gained:=int(live.humans)-int(before.humans)
	var details:=PackedStringArray(["−"+_n(item.cash)])
	if live.capacity>before.capacity: details.append("算力 +"+_n(live.capacity-before.capacity))
	if gained!=0: details.append("付费人类 "+("+" if gained>0 else "")+_n(gained))
	if live.pending>before.pending: details.append("候补 +"+_n(live.pending-before.pending))
	if new_agents>0: details.append("Agent +"+_n(new_agents))
	if absf(change)>0.01: details.append("收入 %s%s/分" % ["+" if change>0 else "",_n(change)])
	if kind!="purchase": details.append("锁定 "+_n(live.locked)+" 算力")
	if details.size()==1: details.append(str(item.name))
	receipt="   ·   ".join(details)
	if new_agents>0:
		var growth:PackedStringArray=[]
		for i in live.agents.size():
			var delta:=int(live.agents[i].count)-int(before.agents[i].count)
			if delta>0: growth.append("A%d +%s" % [i+1,_n(delta)])
		popup=growth[0] if growth.size()==1 else "付费 Agent  +"+_n(new_agents)
	elif gained>0: popup="新付费  +"+_n(gained)
	elif gained<0: popup="暂时停付  "+_n(-gained)
	elif live.pending>before.pending: popup="新增候补  +"+_n(live.pending-before.pending)
	elif live.capacity>before.capacity: popup="算力  +"+_n(live.capacity-before.capacity)
	elif kind!="purchase": popup="实验开工  ·  锁定 "+_n(live.locked)
	elif absf(change)>0.01: popup="收入  "+("+" if change>0 else "")+_n(change)+"/分"
	else: popup=str(item.name)
	overlay.queue_redraw()
	queue_redraw()

func _process(delta:float) -> void:
	if live.is_empty() or is_capturing: return
	_advance_argus(delta)
	clock+=delta
	since_draw+=delta
	if since_draw<1.0/15.0: return
	var elapsed:=since_draw
	since_draw=0
	_tick(elapsed)

func _tick(elapsed:float) -> void:
	var before:=live
	var old_world:=world_view
	effect=maxf(0,effect-elapsed/1.35)
	shutter=maxf(0,shutter-elapsed/1.3)
	receipt_life=maxf(0,receipt_life-elapsed)
	if not game_query.is_valid():
		session.advance(elapsed*SPEEDS[speed])
	_refresh()
	next_payout+=elapsed
	pending_income+=maxf(0,live.cash-before.cash)
	if before.level != live.level:
		world.salute.clear()
		payout_age=0.0
		last_payer=-1
		event_kind="evolve"
		visual_event+=1
		visual_item=""
		spending=false
		# Early releases refit the existing floor plan. The cut marks the change of scene at L08.
		shutter=1 if int(live.level)>=7 else 0
		prior_world=old_world
		popup="发布  "+str(live.model.name)
		order_scroll.scroll_vertical=0
		receipt="发布成功    "+live.model.name+" · "+live.model.meaning.gloss
		receipt_life=5
		effect=1
		_refresh()
	elif not before.job.is_empty() and live.job.is_empty():
		event_kind="research"
		visual_event+=1
		visual_item=""
		spending=false
		popup="研究完成  ·  智力 "+_n(live.iq)
		receipt="%s完成   ·   智力 %s → %s   ·   释放算力 %s" % [before.job.name,_n(before.iq),_n(live.iq),_n(before.locked)]
		effect=1
		receipt_life=5
		_refresh()

	if next_payout>=PAYOUT_INTERVAL and shutter<=0.0:
		next_payout=0.0
		_launch_payout()

func _launch_payout() -> void:
	if pending_income<=0.0: return
	var payer: Dictionary
	if argus != null and argus.visible:
		payer = argus.pick_payer(last_payer)
	elif world.payment_level == int(live.level):
		payer = world.pick_payer(last_payer)
	if payer.is_empty(): return
	last_payer = payer.id
	payout_source = payer.head
	payout = pending_income
	pending_income = 0.0
	payout_age = PAYOUT_LIFETIME

func _refresh() -> void:
	live=game_query.call() if game_query.is_valid() else session.query()
	if live.has("playtest_speed"):
		speed = SPEEDS.find(live.playtest_speed)
	var source:Array=live.research if research_tab else live.purchases
	rows=[]
	var focus:Array=["product","signal","reason"] if research_tab else ["stellar" if live.level==9 else "rack",FOCUS_BUYS[int(live.level)],"fee"]
	for key:String in focus:
		for row:Dictionary in source:
			if str(row.id).ends_with("/"+key) and not rows.has(row): rows.append(row)
	for row:Dictionary in source:
		if not rows.has(row): rows.append(row)
	current_order_count = rows.size()
	var locked_orders: Dictionary = live.get("locked_orders",{})
	rows.append_array(locked_orders.get("research" if research_tab else "purchase",[]))
	_sync_order_buttons()
	var quick:=_quick_item()
	buttons.research.disabled=quick.is_empty() or not quick.available
	buttons.evolve.disabled=live.evolution.is_empty() or not live.evolution.available
	var counts:=PackedInt64Array()
	for a:Dictionary in live.agents: counts.append(int(a.count))
	world_view=live.duplicate(false)
	world_view["agents"]=int(live.subscribers-live.humans)
	world_view["agent_counts"]=Array(counts)
	world_view["running"]=not live.job.is_empty()
	world_view["product_learned"]=false
	for study:Dictionary in live.research:
		if str(study.id).ends_with("/product"):
			world_view["product_learned"]=study.learned
			break
	world_view["pulse_kind"]=event_kind
	world_view["spending"]=spending and effect>0
	world_view["visual_event"]=visual_event
	world_view["visual_item"]=visual_item
	var racks:=0
	for row:Dictionary in live.purchases:
		if _adds_capacity(row): racks+=int(row.count)
	world_view["racks"]=racks
	world.view=prior_world if shutter>0.5 and not prior_world.is_empty() else world_view
	world.t=clock
	world.pulse=effect
	world.queue_redraw()
	_refresh_argus()
	overlay.queue_redraw()
	queue_redraw()

func _sync_order_buttons() -> void:
	for index in range(order_content.get_child_count(),current_order_count):
		var area := Rect2(0,index*ROW_H,277,ROW_H-6)
		var button := _hit("row"+str(index),area,_order.bind(index),"",order_content)
		button.focus_entered.connect(order_content.queue_redraw)
		button.focus_exited.connect(order_content.queue_redraw)
	for index in order_content.get_child_count():
		var button := order_content.get_child(index) as Button
		button.visible = index<current_order_count
		if button.visible:
			var item: Dictionary = rows[index]
			button.disabled = not item.available
			button.tooltip_text = str(item.description)+"  "+_reason(item)
	order_content.custom_minimum_size.y = rows.size()*ROW_H
	order_content.queue_redraw()

func _refresh_argus() -> void:
	var displayed_level := int(world.view.level)
	var active := displayed_level == 2 or (shared_voxel and displayed_level < 7)
	var zoom := minf(scene_area.size.x/SCENE_REFERENCE.x,scene_area.size.y/SCENE_REFERENCE.y)
	if zoom <= 0.0: return
	image.size = scene_area.size if active else (SCENE_REFERENCE*zoom).floor()
	image.position = scene_area.position if active else (scene_area.get_center()-image.size/2.0).round()
	camera_hint.visible = active
	if active:
		camera_hint.position = Vector2(scene_area.position.x+12,scene_area.end.y-14-camera_hint.get_combined_minimum_size().y)
	overlay.position = image.position
	overlay.scale = Vector2.ONE*zoom
	overlay.size = image.size/zoom
	var render_size := PIXEL_SCENE
	if active:
		var fit := minf(1.0,ARGUS_RENDER_LIMIT/maxf(image.size.x,image.size.y))
		render_size = Vector2i((image.size*fit).round())
	if frame.size != render_size:
		frame.size = render_size
	world.visible = not active
	image.mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
	image.mouse_default_cursor_shape = Control.CURSOR_DRAG if active else Control.CURSOR_ARROW
	frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_ONCE
	if active:
		if argus == null:
			argus = Argus.new()
			argus.use_live_resource_scale = game_query.is_valid()
			frame.add_child(argus)
		argus.show_view(true)
		argus.apply(world.view)
		argus.resize_view(render_size)
	elif argus != null and argus.visible:
		argus.show_view(false)
		argus.clear()
		# The legacy pixel art spans the frame when another observation scale is active.
		frame.render_target_update_mode = SubViewport.UPDATE_ONCE

func _advance_argus(delta: float) -> void:
	if payout_age>0.0:
		payout_age=maxf(0,payout_age-delta)
		overlay.queue_redraw()
	var was_saluting := world.salute.age >= 0.0
	world.salute.advance(delta)
	var power_changed := world.compute_load.advance(delta)
	if argus != null and argus.visible:
		argus.advance(delta,world.salute.age,world.salute.variation)
		overlay.queue_redraw()
	elif was_saluting or power_changed:
		world.queue_redraw()
		frame.render_target_update_mode = SubViewport.UPDATE_ONCE

func _view_input(event: InputEvent) -> void:
	if argus == null or not argus.visible: return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		argus.drag(event.relative/overlay.scale.x)
		image.accept_event()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: argus.zoom(1)
			MOUSE_BUTTON_WHEEL_DOWN: argus.zoom(-1)
			MOUSE_BUTTON_MIDDLE: argus.home()
			_: return
		image.accept_event()

func _adds_capacity(item: Dictionary) -> bool:
	for effect_row: Dictionary in item.effects:
		if effect_row.op == "capacity_packs": return true
	return false

func _item_kind(item:Dictionary) -> String:
	var key:=str(item.id).get_slice("/",2)
	if key.begins_with("agent"): return "agent"
	if _adds_capacity(item): return "rack"
	if key in ["market","civic","census"]: return "market"
	if key in ["fee","wholesale"]: return "fee"
	return "tool"

func _reason(q:Dictionary) -> String:
	return str(REASONS.get(q.get("reason",""),""))

func _input(event:InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or live.is_empty() or model_menu.visible: return
	if (restart_dialog != null and restart_dialog.visible) or (details_dialog != null and details_dialog.visible): return
	match event.keycode:
		KEY_LEFT: _jump(int(live.level)-1)
		KEY_RIGHT: _jump(int(live.level)+1)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			var index := _first_order_shortcut()+int(event.keycode)-KEY_1
			if _order_shortcut(index)>0: _order(index)
		KEY_R: _quick_research()
		KEY_T: _change_speed()
		KEY_HOME:
			if argus != null and argus.visible: argus.home()
		_: return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if live.is_empty(): return
	var extra := size - Vector2(DESIGN)
	_p(0,0,size.x,size.y,BG)
	_header()
	if not playtest_stages.is_empty():
		_draw_playtest_row()
	draw_rect(scene_area.grow(3), Color("#09191e"))
	draw_rect(scene_area.grow(1), EDGE)
	draw_rect(scene_area, Color("#122027"))
	draw_set_transform(Vector2(0,extra.y),0.0)
	_status()
	_lab()
	draw_set_transform(Vector2(extra.x,0),0.0)
	_shop()
	draw_set_transform(Vector2.ZERO,0.0)

func _header() -> void:
	var rank:=int(live.level)
	if pointer == "model" or buttons.model.has_focus():
		_step_panel(self,Rect2(15,10,174,66),DECK)
	var type_scale:=4 if Type.width(live.model.name,4)<159 else 2
	Type.paint(self,22,13,live.model.name,type_scale,PALE)
	_text(22,61,"%02d/10  %s ▾" % [rank+1,live.model.meaning.gloss],15,MINT,158)
	for index in 10:
		var color := MINT if index == rank else (MINT.darkened(0.42) if index < rank else EDGE.darkened(0.23))
		_p(22+index*14,68,11,2,color)
	var columns: Array = [
		[199,173,"账户余额",live.cash,PALE,"wallet",GOLD],
		[382,177,"订阅收入 / 分",live.revenue,GOLD,"income",GOLD],
		[567,128,"付费人类",live.humans,PALE,"market",PALE],
		[701,165,"付费 Agent",int(live.subscribers-live.humans),LILAC,"agent",LILAC],
		[876,256,"空闲 / 总算力",0,MINT,"rack",MINT],
	]
	var stretch := (size.x-199.0)/(DESIGN.x-199.0)
	for i in columns.size():
		var col:Array=columns[i]
		var x := 199 + roundi((col[0]-199)*stretch)
		var width := roundi(col[1]*stretch)
		var tint: Color = col[6]
		Icons.stamp(self,Vector2(x+2,21),col[5],1,tint.darkened(0.25),EDGE,tint)
		_text(x+22,33,col[2],17,SOFT,width-22)
		var value:=_n(floorf(col[3]) if i==0 else col[3])
		if i==1: value="+"+value
		if i==4: value=_n(live.free)+" / "+_n(live.capacity)
		_counter(x+3,40,value,width-6,col[4])
	_p(14,78,size.x-29,1,EDGE)

func _draw_playtest_row() -> void:
	for level in playtest_stages.size():
		_playtest_plate("playtest_level_%d" % level,"L%02d" % (level+1),level == int(live.level))
	var last_level: Rect2 = button_areas["playtest_level_%d" % (playtest_stages.size()-1)]
	_text(last_level.end.x+16,105,"预设",DETAIL_PT,SOFT,34)
	for preset: Dictionary in playtest_presets:
		_playtest_plate("playtest_preset_"+str(preset.id),preset.label,preset.id == playtest_preset)

func _playtest_plate(id: String, label: String, selected: bool) -> void:
	var area: Rect2 = button_areas[id]
	_plate(id,area,label,15,MINT.darkened(0.05) if selected else DECK,PRINT if selected else SOFT)

func _status() -> void:
	var rank := int(live.level)
	var message: String = FACILITY_NAME if rank < 7 else LATE_PLACES[rank-7]
	if rank == 2: message = "百眼校证所"
	var detail: String
	if live.get("save_error",OK) != OK: detail="存档失败 · 游戏会定期重试"
	elif receipt_life>0 and receipt.begins_with("存档失败"): detail=receipt
	elif live.pending>0: detail="候补 "+_n(live.pending)+(" 人  ·  已暂停，恢复接入" if live.paused else " 人  ·  算力不足，扩容可接入")
	elif receipt_life>0: detail=receipt
	elif live.paused: detail="已暂停新接入，现有订阅继续结算"
	else: detail="营业中   ·   候补 0"
	_p(16,551,scene_area.size.x,31,DECK)
	_text(25,573,message,15,PALE,110,heavy)
	var status_color := MINT
	if live.get("save_error",OK) != OK or live.paused: status_color = CLAY
	elif live.pending>0 or receipt_life>0: status_color = GOLD
	_p(138,563,6,6,status_color)
	_text(152,573,detail,DETAIL_PT,GOLD if receipt_life>0 else (CLAY if live.pending>0 else SOFT),533+size.x-DESIGN.x)
	_plate("admission",Rect2(692+size.x-DESIGN.x,552,124,29),"恢复接入" if live.paused else "暂停新接入",15,MINT if live.paused else BG,PRINT if live.paused else SOFT)

func _shop() -> void:
	var extra := size.y - DESIGN.y
	_p(830,87,309,454+extra,Color("#0e1d22"))
	_p(834,89,303,448+extra,Color("#718481"))
	_p(837,92,297,442+extra,PAPER)
	# Fold & edge of the bound order pad.
	_p(837,92,5,442+extra,Color("#a59375"))
	_p(1130,94,2,437+extra,Color("#a39375"))
	var active:=Rect2(844 if not research_tab else 973,100,121,33)
	_p(845,100,247,34,Color("#bdad90"))
	draw_rect(active,PRINT)
	_text(852,123,"采购单",19,PALE if not research_tab else DIM_INK,105,heavy)
	_text(982,123,"研究单",19,PALE if research_tab else DIM_INK,105,heavy)
	for rivet_y in [102,125]:
		_p(1115,rivet_y,7,3,Color("#796f5d"))
		_p(1115,rivet_y,5,1,Color("#f1e0c0"))
	_p(844,141,278,2,DIM_INK)
	if game_query.is_valid():
		if not playtest_stages.is_empty():
			_plate("speed",Rect2(835,548+extra,145,33),"试玩速度 ×%d ▸" % SPEEDS[speed],15,DECK,SOFT)
			_plate("mode",Rect2(985,548+extra,149,33),"返回正常玩法",15,DECK,SOFT)
		else:
			_plate("mode",Rect2(835,548+extra,299,33),"试玩测试",15,DECK,SOFT)
	else:
		_plate("speed",Rect2(835,548+extra,299,33),"试演速度     ×%d     ▸" % SPEEDS[speed],15,DECK,SOFT)

func _draw_orders() -> void:
	var first := floori(float(order_scroll.scroll_vertical)/ROW_H)
	var end := ceili((order_scroll.scroll_vertical+order_scroll.size.y)/ROW_H)
	for index in range(first,mini(rows.size(),end)):
		_draw_order(index,rows[index])
	order_content.draw_set_transform(Vector2.ZERO,0.0)

func _draw_order(index:int, item:Dictionary) -> void:
	order_content.draw_set_transform(Vector2(2,3+index*ROW_H),0.0)
	if index>=current_order_count:
		_draw_locked_order(item)
	else:
		_draw_current_order(index,item)
	for px in range(2,274,8): order_content.draw_rect(Rect2(px,104,4,1),Color("#ae9f82"))

func _draw_locked_order(item: Dictionary) -> void:
	order_content.draw_rect(Rect2(3,8,40,39),Color("#b4aa93"))
	Icons.stamp(order_content,Vector2(7,18),"lock",2,DIM_INK,Color("#87816e"),PAPER)
	_text(49,26,item.name,19,DIM_INK,226,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	_text(49,48,str(item.description).get_slice("。",0),15,DIM_INK,226,null,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	order_content.draw_rect(Rect2(49,58,226,32),Color("#bdaf94"))
	_text(57,80,"未解锁",15,DIM_INK,50,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	var requirement := "需 L%02d %s" % [item.required_level,item.required_model]
	_text(111,80,requirement,DETAIL_PT,DIM_INK,156,heavy,HORIZONTAL_ALIGNMENT_RIGHT,order_content)

func _draw_current_order(index: int, item: Dictionary) -> void:
	var active:bool=item.available
	var id:="row"+str(index)
	var over:bool=pointer==id or buttons[id].has_focus()
	if active and over: order_content.draw_rect(Rect2(-2,-3,279,107),Color("#e6d6b5"))
	var kind:="research" if research_tab else _item_kind(item)
	var tint:=Color("#88afa3") if kind=="rack" else (Color("#bc9cae") if kind in ["research","agent"] else Color("#d9a568"))
	order_content.draw_rect(Rect2(1,10,42,40),Color("#b1a283"))
	order_content.draw_rect(Rect2(3,8,40,39),tint)
	Icons.stamp(order_content,Vector2(7,14),kind,2,PRINT,Color("#667770"),Color("#efe0bd"))
	_text(49,26,item.name,19,PRINT,229,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	var info:=_item_info(item)
	_text(49,48,info,15,DIM_INK,226,null,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	var shortcut := _order_shortcut(index)
	if shortcut>0:
		_text(4,80,"[%d]" % shortcut,15,DIM_INK,35,mono,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	var amount:="¥ "+_n(item.cash)
	var fill:=PRINT if active else Color("#bdaf94")
	var recommended:bool=active and not research_tab and ((kind=="rack" and live.pending>0 and not live.paused and live.pending_reason=="capacity") or (kind=="agent" and item.count==0))
	if recommended: fill=Color("#f0bb72")
	order_content.draw_rect(Rect2(49,58,226,32),fill)
	order_content.draw_rect(Rect2(49,89,226,2),Color("#867c66"))
	_text(57,80,amount,18,PRINT if recommended else (PALE if active else DIM_INK),126,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	_text(178,80,("开工" if research_tab else "购入") if active else _reason(item),DETAIL_PT,
		PRINT if recommended else (MINT if active else DIM_INK),89,heavy,HORIZONTAL_ALIGNMENT_RIGHT,order_content)
	if active and over: order_content.draw_rect(Rect2(49,89,226,2),GOLD)

func _item_info(item:Dictionary) -> String:
	if research_tab: return "锁定 %s 算力 · %s" % [_n(item.capacity),_duration(item.duration)]
	var key:=str(item.id).get_slice("/",2)
	if item.effects.size()==1:
		var op:Dictionary=item.effects[0]
		if op.op=="capacity_packs": return "算力 +"+_n(ceilf(live.pack*op.value))
		if op.op=="multiply" and op.field=="fee": return "每席订阅费 ×"+_n(op.value)
		if op.op=="agent_ratio": return "A%d 派生比例 +%s" % [int(op.generation),_n(op.value)]
	if key=="market": return "招募本代候补用户"
	return str(item.description).get_slice("。",0)

func _lab() -> void:
	var research_area: Rect2 = button_areas.research
	var evolve_area: Rect2 = button_areas.evolve
	const LAB_LEFT := 165.0
	var lab_width := minf(420.0,research_area.position.x-LAB_LEFT-12.0)
	_p(0,588,size.x,60,Color("#1c2c32"))
	_p(16,590,size.x-33,1,EDGE)
	Icons.stamp(self,Vector2(21,604),"research",2,LILAC,Color("#776581"),PALE)
	_text(54,612,"智力",DETAIL_PT,SOFT,91)
	_text(54,634,_n(live.iq),21,LILAC,91,heavy)
	var item:=_quick_item()
	var busy:bool=not live.job.is_empty()
	var name:=str(live.job.name) if busy else str(item.get("name","本代研究已完成"))
	var terms:="研究席空闲"
	if busy: terms="运行中 · 锁定 %s 算力" % _n(live.locked)
	elif not item.is_empty(): terms="¥%s · 需 %s 算力" % [_n(item.cash),_n(item.capacity)]
	_text(LAB_LEFT,613,terms,DETAIL_PT,LILAC,lab_width,heavy)
	_text(LAB_LEFT,635,name,20,PALE,lab_width,heavy)
	var lab_state:="已完成"
	if busy:
		lab_state="剩余  "+_duration(live.job.ends-live.time)
		var progress:float=(live.time-live.job.started)/(live.job.ends-live.job.started)
		_p(LAB_LEFT,640,lab_width,3,EDGE)
		_p(LAB_LEFT,640,lab_width*clampf(progress,0,1),3,LILAC)
	elif not item.is_empty():
		lab_state="开工" if item.available else _reason(item)
	var research_ready: bool = not buttons.research.disabled
	_plate("research",research_area,lab_state,18,RESEARCH_ACTION if research_ready else DECK,PRINT if research_ready else LILAC)
	var evo:Dictionary=live.evolution
	var label:="终代 · 持续经营" if evo.is_empty() else "进化   "+str(evo.next.name)
	var gate:=""
	if not evo.is_empty():
		gate="可以发布研究" if evo.available else _reason(evo)
		if evo.reason=="intelligence": gate="需智力 "+_n(evo.min_iq)
		if evo.reason=="cash": gate="需 ¥"+_n(evo.cash)
		if evo.reason=="capacity": gate="需总算力 "+_n(evo.required_capacity)
	var evolution_ready: bool = not buttons.evolve.disabled
	var end_color := PRINT if evolution_ready else SOFT
	_plate("evolve",evolve_area,"",18,EVOLVE_ACTION if evolution_ready else DECK,end_color)
	var left := evolve_area.position.x+(12.0 if evo.is_empty() else 32.0)
	var right := evolve_area.end.x-12.0
	var width := right-left
	var label_fit := ceilf(heavy.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)
	var gate_fit := ceilf(heavy.get_string_size(gate,HORIZONTAL_ALIGNMENT_LEFT,-1,DETAIL_PT).x)
	var inline := gate.is_empty() or (evolve_area.size.x>=380.0 and label_fit+gate_fit+12.0<=width)
	if not evo.is_empty():
		Icons.stamp(self,Vector2(evolve_area.position.x+9,609 if inline else 603),"evolve",1,
			end_color,EDGE,PRINT if evolution_ready else GOLD)
	var gate_color := PRINT if evolution_ready else PALE
	if inline:
		var label_width := width if gate.is_empty() else label_fit
		_text(left,624,label,18,end_color,label_width,heavy)
		if not gate.is_empty():
			_text_right(left+label_width+12.0,624,gate,DETAIL_PT,gate_color,width-label_width-12.0,heavy)
	else:
		_text(left,614,label,18,end_color,width,heavy)
		_text_right(left,633,gate,DETAIL_PT,gate_color,width,heavy)

func _plate(id:String, area:Rect2, text:String, pt:int, fill:Color, ink:Color) -> void:
	var hover:bool=(pointer==id or buttons[id].has_focus()) and not buttons[id].disabled
	_step_panel(self,area,fill.lightened(0.10) if hover else fill)
	if hover: _p(area.position.x+4,area.end.y-2,area.size.x-8,2,ink)
	if not text.is_empty(): _text_center(area.position.x,area.get_center().y+pt*.35,text,pt,ink,area.size.x)

func _step_panel(canvas: CanvasItem, area: Rect2, fill: Color) -> void:
	canvas.draw_rect(Rect2(area.position+Vector2(2,0),Vector2(area.size.x-4,area.size.y)),fill)
	canvas.draw_rect(Rect2(area.position+Vector2(0,2),Vector2(2,area.size.y-4)),fill)
	canvas.draw_rect(Rect2(Vector2(area.end.x-2,area.position.y+2),Vector2(2,area.size.y-4)),fill)

func _p(x:float,y:float,w:float,h:float,col:Color) -> void:
	draw_rect(Rect2(x,y,w,h),col)

func _text(x:float, baseline:float, value:String, pt:int, col:Color, w:float, font:Font=null, align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT, canvas:CanvasItem=null) -> void:
	var f:=font if font else main_font
	while pt>14 and f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
		pt-=1
	var rendered:=value
	if f.get_string_size(rendered,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
		while rendered.length()>1 and f.get_string_size(rendered+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
			rendered=rendered.left(-1)
		rendered+="…"
	var target := canvas if canvas != null else self
	target.draw_string(f,Vector2(x,baseline),rendered,align,w,pt,col)

func _text_center(x:float,y:float,value:String,pt:int,col:Color,w:float) -> void:
	_text(x,y,value,pt,col,w,null,HORIZONTAL_ALIGNMENT_CENTER)

func _text_right(x:float,y:float,value:String,pt:int,col:Color,w:float,font:Font=null) -> void:
	_text(x,y,value,pt,col,w,font,HORIZONTAL_ALIGNMENT_RIGHT)

func _n(value:float) -> String:
	var units:=[[1e16,"京"],[1e12,"万亿"],[1e8,"亿"],[1e4,"万"]]
	for u:Array in units:
		if absf(value)>=float(u[0]): return _decimal(value/float(u[0]))+str(u[1])
	return _decimal(value)

func _decimal(value:float) -> String:
	var result:="%.2f" % value
	return result.trim_suffix("0").trim_suffix("0").trim_suffix(".")

func _counter(x:int,y:int,value:String,w:int,color:Color) -> void:
	var step:=3
	var chars:=value.length()
	var han:=0
	for ch in value:
		if ch in ["亿","万","京"]: han+=1
	if Type.width(value,step)+han*3>w: step=2
	for i in chars:
		var ch:=value[i]
		if ch in ["亿","万","京"]:
			draw_string(heavy,Vector2(x,y+7*step-1),ch,HORIZONTAL_ALIGNMENT_LEFT,-1,step*6,color)
			x+=step*6+1
		else:
			Type.paint(self,x,y,ch,step,color)
			x+=(3 if ch=="." else (3 if ch==" " else 6))*step

func _on_overlay_draw() -> void:
	if live.is_empty(): return
	if shutter>0:
		var cover:=1.0-absf(2.0*shutter-1.0)
		var h := ceilf(cover*overlay.size.y*0.5)
		overlay.draw_rect(Rect2(0,0,overlay.size.x,h),BG)
		overlay.draw_rect(Rect2(0,overlay.size.y-h,overlay.size.x,h),BG)
		if cover>0.66:
			overlay.draw_string(heavy,Vector2(0,overlay.size.y*0.5-5),"发布  "+str(live.model.name),HORIZONTAL_ALIGNMENT_CENTER,overlay.size.x,27,PALE)
		return
	if payout_age>0.0: _draw_payout()
	if effect<=0 or popup.is_empty(): return
	var ink:=GOLD if event_kind in ["fee","market"] else (LILAC if event_kind in ["agent","research"] else MINT)
	var rank := int(live.level)
	var place := _feedback_anchor(rank,event_kind)*overlay.size/Vector2(PIXEL_SCENE)
	var drift:=1.0-effect
	const FONT_SIZE := 18
	var width := ceilf(heavy.get_string_size(popup,HORIZONTAL_ALIGNMENT_LEFT,-1,FONT_SIZE).x)+22
	var height := place.y - 30 - drift * 15
	if rank < 7:
		# Keep the miniature's equipment visible while reporting the result of an action.
		height = 28 - drift * 10
	var corner:=Vector2(clampf(place.x-width/2,4,overlay.size.x-5-width),clampf(height,5,overlay.size.y-36)).round()
	var alpha := smoothstep(0.0,0.24,effect)
	Icons.stamp(overlay,corner+Vector2(0,8),event_kind,1,Color(PALE,alpha),Color(BG,alpha),Color(ink,alpha))
	_float_text(popup,corner+Vector2(22,FONT_SIZE+2),FONT_SIZE,Color(ink,alpha))

func _float_text(value: String, baseline: Vector2, font_size: int, ink: Color) -> void:
	overlay.draw_string_outline(heavy,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color("#101a22",ink.a))
	overlay.draw_string(heavy,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,ink)

func _draw_payout() -> void:
	var from: Vector2
	var to: Vector2
	var projection_scale := overlay.size/Vector2(PIXEL_SCENE)
	if payout_source is Vector3 and argus != null and argus.visible:
		if argus.camera.is_position_behind(payout_source): return
		from = argus.project(payout_source)*projection_scale
		to = argus.project(argus.funds_point())*projection_scale
	elif payout_source is Vector2:
		from = payout_source*projection_scale
		to = world.funds_at*projection_scale
	else:
		return
	var elapsed := PAYOUT_LIFETIME-payout_age
	if elapsed >= PAYOUT_ARRIVAL:
		var fade := inverse_lerp(PAYOUT_ARRIVAL,PAYOUT_LIFETIME,elapsed)
		for i in 7:
			var ray := Vector2.from_angle(PI+i*PI/6.0)*Vector2(1.0,0.62)
			var glint := (to+ray*(4.0+fade*19.0)).round()
			overlay.draw_rect(Rect2(glint,Vector2(3,3)),Color(GOLD,1.0-fade))
		return
	var center := _payout_position(from,to,elapsed)
	if elapsed <= PAYOUT_POP:
		var lift_fade := 1.0-smoothstep(0.10,PAYOUT_POP,elapsed)
		var glint := from.round()
		overlay.draw_rect(Rect2(glint-Vector2.ONE,Vector2(3,3)),Color(PALE,lift_fade))
		var spark := glint.lerp(center,0.44).round()
		overlay.draw_rect(Rect2(spark,Vector2(2,2)),Color(GOLD,0.76*lift_fade))
	else:
		for i in range(1,5):
			var crumb := _payout_position(from,to,elapsed-float(i)*0.045).round()
			overlay.draw_rect(Rect2(crumb-Vector2.ONE,Vector2.ONE*(5-i)),Color(GOLD,0.85-float(i)*0.15))
	var gather := smoothstep(PAYOUT_ARRIVAL-0.25,PAYOUT_ARRIVAL,elapsed)
	var fade_in := lerpf(0.6,1.0,smoothstep(0.0,0.12,elapsed))
	var label := "+¥"+_n(payout)
	var font_size := roundi(lerpf(22.0,12.0,gather))
	var width := ceilf(heavy.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)
	var baseline := (center-Vector2(width*0.5,7)).round()
	var alpha := fade_in*(1.0-gather)
	_float_text(label,baseline,font_size,Color(GOLD,alpha))

func _payout_position(from: Vector2, to: Vector2, elapsed: float) -> Vector2:
	var launch := from-Vector2(0,25)
	if elapsed <= PAYOUT_POP:
		var lift := 1.0-pow(1.0-clampf(elapsed/0.19,0.0,1.0),3.0)
		return from.lerp(launch,lift)
	var travel := smoothstep(PAYOUT_POP,PAYOUT_ARRIVAL,elapsed)
	var arc := clampf(from.distance_to(to)*0.18,16.0,56.0)
	return launch.lerp(to,travel)-Vector2(0,sin(PI*travel)*arc)

func _feedback_anchor(rank: int, kind: String) -> Vector2:
	if argus != null and argus.visible:
		return argus.anchor(kind)
	if rank < 7:
		match kind:
			"research": return World.Facility.RESEARCH
			"agent": return World.Facility.AGENTS
			"rack": return World.Facility.COMPUTE
			"evolve": return World.Facility.INTELLIGENCE
			_: return World.Facility.CASHIER
	match kind:
		"research": return LABS[rank-7]
		"agent": return AGENT_DESKS[rank-7]
		"rack": return COMPUTE[rank-7]
		_: return TILLS[rank-7]

func _duration(seconds:float) -> String:
	var n:=maxi(0,ceili(seconds))
	if n<60: return "%d秒"%n
	if n<3600: return "%d分%02d秒"%[n/60,n%60]
	return "%d时%02d分"%[n/3600,(n%3600)/60]

func _capture(mode: String, path: String) -> void:
	var sampler := Sampler.new()
	var ok := false
	match mode:
		"--capture-studio": ok = await sampler.capture(self, path)
		"--capture-layouts": ok = await sampler.capture_layouts(self, path)
		"--capture-workplaces": ok = await sampler.capture_workplaces(self, path)
		"--capture-argus": ok = await ArgusCapture.new().capture(self, path)
		"--capture-shift":
			await _capture_shift(path)
			return
	get_tree().quit(0 if ok else 1)

func _save_frame(path:String) -> bool:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var screenshot:=get_viewport().get_texture().get_image()
	if screenshot.is_empty() or screenshot.save_png(path)!=OK:
		push_error("无法导出原画 "+path)
		get_tree().quit(1)
		return false
	return true

func _capture_shift(path:String) -> void:
	if DirAccess.make_dir_recursive_absolute(path)!=OK:
		get_tree().quit(1)
		return
	for n in 108:
		if n==15: buttons.row0.pressed.emit()
		if n==47:
			buttons.research.pressed.emit()
			_change_speed()
		clock+=0.1
		_tick(0.1)
		_advance_argus(0.1)
		if not await _save_frame(path.path_join("%03d.png" % n)): return
	print("Captured ECHO admission, research and completion at 10 frames per second.")
	get_tree().quit()

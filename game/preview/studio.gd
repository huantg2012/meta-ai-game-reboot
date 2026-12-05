extends Control

## Emitted at the start of each crowd performance for the future sound player.
signal crowd_salute_started(action_id: String, model_level: int)
signal company_setup_finished

const Session = preload("res://preview/studio_session.gd")
const Opening = preload("res://opening/opening.gd")
const StudioMenu = preload("res://ui/studio_menu.gd")
const WorldEffectStrip = preload("res://ui/world_effect_strip.gd")
const Dedication = preload("res://preview/totems/dedication.gd")
const TotemEffectStrip = preload("res://ui/totem_effect_strip.gd")
const TotemMenu = preload("res://ui/totem_menu.gd")
const Argus = preload("res://preview/argus/exchange.gd")
const ArgusCapture = preload("res://preview/argus/replay.gd")
const World = preload("res://preview/studio_world.gd")
const Icons = preload("res://preview/studio_icons.gd")
const Sampler = preload("res://preview/studio_sampling.gd")
const Type = preload("res://preview/studio_type.gd")
const Murmurs = preload("res://preview/crowd_murmurs.gd")
const Dialogue = preload("res://preview/crowd_dialogue.gd")
const Release = preload("res://preview/model_release.gd")
const ReleaseFilter = preload("res://preview/model_release.gdshader")
const ReleaseSound = preload("res://preview/model_release_sound.gd")
const Startup = preload("res://preview/workshop_startup.gd")
const StartupFilter = preload("res://preview/workshop_startup.gdshader")
const OrderSheet = preload("res://preview/order_sheet.gd")
const EventFeed = preload("res://preview/event_feed.gd")
const EventStrip = preload("res://preview/event_strip.gd")
const EventText = preload("res://core/world_event_text.gd")
const AdmissionText = preload("res://ui/admission_text.gd")
const MenuPixels = preload("res://ui/menu_pixels.gd")

const DESIGN := Vector2i(1152,648)
const COMPACT_DESK := Vector2i(944,560)
const DETAIL_PT := 16
const PIXEL_SCENE := Vector2i(400,230)
const SCENE_REFERENCE := Vector2(800,460)
const ARGUS_RENDER_LIMIT := 2560.0
const BG := Color("#16242b")
const DECK := Color("#24363b")
const EDGE := Color("#46616a")
const CONSOLE_RECESS := Color("#101c23")
const CONSOLE_FACE := Color("#263b41")
const CONSOLE_RIM := Color("#425960")
const NUMBER_UNITS := [[1e16,"京"],[1e12,"万亿"],[1e8,"亿"],[1e4,"万"]]
const PALE := Color("#eee2c6")
const SOFT := Color("#a7bab6")
const MINT := Color("#88d9ba")
const GOLD := Color("#f2be73")
const LILAC := Color("#ccb1ce")
const CLAY := Color("#e99c7f")
const PAPER := Color("#d3c29e")
const PRINT := Color("#263638")
const DIM_INK := Color("#475556")
const BENEFIT_INK := Color("#31574c")
const DOWNSIDE_INK := Color("#864235")
const RESEARCH_ACTION := Color("#c7aac9")
const EVOLVE_ACTION := Color("#dfb77e")
const SPEEDS := [1,10,60,600,3600]
const FOCUS_BUYS := ["market","egg","strike","meter","agent1","agent2","charter","audit","census","agent5"]
const REASONS := {"cash":"余额不足","capacity":"算力不足","intelligence":"智能不足","learned":"已完成","slot_busy":"实验席占用","purchase_cap":"事件次数用尽","project_cap":"本代配额已用完","requires_totem":"需拥有企鹅帝国","policy_active":"恢复或退订处理中","evolution_started":"进化已启动","permit_floor":"已达本代减免上限","world_quote_changed":"条款刚刚更新，请核对报价后再操作","world_unavailable":"窗口已结束","world_condition":"条件尚未满足"}
const UI_MARGIN := 14.0
const PANEL_GAP := 8.0
const PANEL_RIM := 3.0
const HEADER_HEIGHT := 65.0
const BODY_TOP := UI_MARGIN+HEADER_HEIGHT+PANEL_GAP
const SHOP_WIDTH := 278.0
const UTILITY_HEIGHT := 25.0
const BACKPLATE_PATH := "res://ui/art/workshop-hud.webp"
const ACTION_MARKER_SIZE := Vector2(256,88)
const ACTION_BUTTON_SIZE := Vector2(132,28)
const ORDER_INSET := Vector2(8,44)
const ORDER_END_PADDING := Vector2(9,8)
const ORDER_SCROLLBAR_WIDTH := 8.0
const ORDER_CONTENT_WIDTH := SHOP_WIDTH-ORDER_INSET.x-ORDER_END_PADDING.x-ORDER_SCROLLBAR_WIDTH
const ROW_H := 96
const ROW_INSET := Vector2(2,3)
const ROW_ACTION := Rect2(42,52,ORDER_CONTENT_WIDTH-46,27)
const PURCHASE_ACTION := Rect2(42,61,ORDER_CONTENT_WIDTH-46,25)
const RATE_LABELS := {
	"fee":"全体单客订阅费","human_fee":"人类单客订阅费","agent_fee":"Agent 单客订阅费",
	"audit_fee":"A3 单客订阅费","audit_load":"A3 单客算力","efficiency":"全体单客算力",
	"permit":"本代进化要求",
}
const ORDER_SHORTCUTS := 9
const PLAYTEST_ROW_HEIGHT := UTILITY_HEIGHT+PANEL_GAP
const PAYOUT_INTERVAL := 2.0
const PAYOUT_LIFETIME := 1.92
const PAYOUT_ARRIVAL := 0.48
const PAYOUT_TAG := "入账"
const PAYOUT_TAG_PT := 16
const PAYOUT_AMOUNT_PT := 28
const PAYOUT_GAP := 8.0
const PAYOUT_INK := Color("#ffe564")
const PAYOUT_TAG_INK := Color("#ffc986")
const MURMUR_MIN_QUIET := 4.0
const MURMUR_MAX_QUIET := 6.0
const MURMUR_HALF_RATE_MODELS := 160.0
const MURMUR_MAX_RATE := 2.5
const MURMUR_FULL_CROWD := Argus.Crowd.MAX_PAID + Argus.Crowd.MAX_DISTANT
const MURMUR_LIFETIME := 3.15
const SPEECH_PT := 20
const SPEECH_LINE_WIDTH := 240.0
const SPEECH_INK := Color("#9fffe1")
const ENTRANCE_INK := Color("#ffd98a")
const SALUTE_INK := Color("#f2d0ff")
const JUMP_LAUNCH := 0.15
const JUMP_LAND := 0.35
const JUMP_START_SCALE := 0.62
const JUMP_SCALE := 1.22
const JUMP_START := 13.0
const JUMP_APEX := 15.0
const JUMP_REBOUND := 10.0
const JUMP_DRIFT := 12.0
const JUMP_STROKE := 3
const JUMP_SHADOW := Vector2(0,2)
const JUMP_EDGE := Color("#101725")

static var _backplate: Texture2D

var session := Session.new()
var world := World.new()
var frame := SubViewport.new()
var live: Dictionary = {}
var models: Array = []
var rows: Array = []
var current_order_count := 0
var research_tab := false
var order_scroll := ScrollContainer.new()
var order_content := OrderSheet.new()
var crowd_speed_scale := Argus.DEFAULT_CROWD_SPEED_SCALE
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
var is_capturing := false
var keyboard_navigation := false
var buttons: Dictionary = {}
var model_menu := StudioMenu.new()
var effect_layer := Control.new()
var world_effects := WorldEffectStrip.new()
var dedication := Dedication.new()
var active_monument: Dictionary
var totem_effects := TotemEffectStrip.new()
var totem_menu := TotemMenu.new()
var main_font := SystemFont.new()
var heavy := SystemFont.new()
var jump_font := FontVariation.new()
var world_view: Dictionary = {}
var image := TextureRect.new()
var camera_hint := PanelContainer.new()
var camera_hint_text := Label.new()
var scene_actions := Control.new()
var overlay := Control.new()
var view_scale := 1.0
var button_areas: Dictionary = {}
var header_panel := Rect2()
var scene_panel := Rect2()
var scene_area := Rect2()
var shop_area := Rect2()
var status_panel := Rect2()
var status_area := Rect2()
var research_marker := Rect2()
var evolve_marker := Rect2()
var prior_world: Dictionary = {}
var release := Release.new()
var release_layer := Control.new()
var release_filter := ShaderMaterial.new()
var release_sound := AudioStreamPlayer.new()
var release_source := Vector2.ZERO
var startup_age := -1.0
var startup_delay := 0.0
var startup_filter := ShaderMaterial.new()
var entrance_lines: Array[String] = []
var entrance_line: Dictionary = {}
var entrance_speaker := -1
var entrance_next_line := 0.0
var event_feed := EventFeed.new()
var event_strip := EventStrip.new()
var world_tab := "active"
var world_revision := -1
var world_calendar_key := ""
var payout_age := 0.0
var payout := 0.0
var payout_source: Variant
var payout_text := ""
var payout_size := Vector2.ZERO
var payout_tag_width := 0.0
var payout_occupied := Rect2()
var last_payer := -1
var pending_income := 0.0
var next_payout := 0.0
var murmur_pool := Murmurs.new()
var murmur: Dictionary = {}
var previous_murmur: Dictionary = {}
var last_murmur_speaker := -1
# Time until the next attempt, measured at a single speaker’s pace.
var murmur_quiet_left := randf_range(MURMUR_MIN_QUIET,MURMUR_MAX_QUIET)
var dialogue := Dialogue.new()
var popup := ""
var game_query: Callable
var game_submit: Callable
var toggle_mode: Callable
var opened_game: Dictionary
var playtest_stages: Array = []
var playtest_presets: Array = []
var playtest_preset := ""
var host_window: Window
# Anchors for the three late-generation scenes, in their native 400 × 230 camera.
const TILLS := [Vector2(144,188),Vector2(124,186),Vector2(123,184)]
const LABS := [Vector2(322,145),Vector2(331,150),Vector2(343,144)]
const COMPUTE := [Vector2(65,158),Vector2(144,132),Vector2(78,129)]
const AGENT_DESKS := [Vector2(239,151),Vector2(278,166),Vector2(210,153)]
const LATE_MODEL_MARKERS := [World.Orbit.MIMIR_FOCUS,World.Orbit.ATLAS_FOCUS,World.Orbit.ALEPH_FOCUS]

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
	if company_starting(): return {"ok":false,"reason":"company_starting"}
	return game_submit.call(request) if game_submit.is_valid() else session.submit(request)

func begin_company_setup() -> void:
	startup_age = 0.0
	startup_delay = 0.0
	entrance_line.clear()
	entrance_lines.clear()
	entrance_speaker = -1
	if is_node_ready():
		_reset_view()
		_sync_company_controls()
		_refresh()
		_advance_company_setup(0.0)

func prime_company_setup() -> void:
	if argus == null: return
	argus.advance(0.0,-1.0,0.0,crowd_speed_scale)
	argus.prime_startup_effects()
	image.material = startup_filter
	ReleaseSound.clip(true,false)

func company_starting() -> bool:
	return startup_age >= 0.0

static func configure_window(window: Window) -> void:
	window.title = ProjectSettings.get_setting("application/config/name")
	window.content_scale_size = DESIGN
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.min_size = Vector2i(800, 500)
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or "--capture-studio" in args or "--capture-layouts" in args or "--capture-shift" in args or "--capture-workplaces" in args or "--capture-argus" in args:
		window.size = DESIGN
	elif window.size == Vector2i(980,760):
		var desired := Vector2i((Vector2(DESIGN)*_display_ui_scale(window)).round())
		var available := DisplayServer.screen_get_usable_rect(window.current_screen).size-Vector2i(64,96)
		window.size = desired.min(available.max(window.min_size))

func _ready() -> void:
	configure_window(get_window())
	_load_backplate()
	var args := OS.get_cmdline_user_args()
	_sync_window_scale()
	host_window = get_window()
	host_window.size_changed.connect(_sync_window_scale)
	host_window.dpi_changed.connect(_sync_window_scale)
	main_font.font_names = PackedStringArray(["PingFang SC","Noto Sans CJK SC","Microsoft YaHei","sans-serif"])
	heavy.font_names = main_font.font_names
	heavy.font_weight = 720
	jump_font.base_font = MenuPixels.font()
	jump_font.variation_embolden = 0.9
	jump_font.fallbacks = [heavy]
	payout_tag_width = ceilf(jump_font.get_string_size(PAYOUT_TAG,HORIZONTAL_ALIGNMENT_LEFT,-1,PAYOUT_TAG_PT).x)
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
	frame.render_target_update_mode = SubViewport.UPDATE_DISABLED
	frame.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(frame)
	world.hide()
	frame.add_child(world)
	world.salute.started.connect(_on_crowd_salute_started)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.texture = frame.get_texture()
	image.gui_input.connect(_view_input)
	add_child(image)
	_build_camera_hint()
	scene_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_actions.clip_contents = true
	scene_actions.draw.connect(_draw_scene_actions)
	add_child(scene_actions)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.clip_contents=true
	add_child(overlay)
	overlay.draw.connect(_on_overlay_draw)
	release_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	release_layer.clip_contents = true
	release_layer.draw.connect(_draw_release)
	add_child(release_layer)
	release_filter.shader = ReleaseFilter
	startup_filter.shader = StartupFilter
	release_sound.volume_db = -12.0
	add_child(release_sound)
	_controls()
	effect_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(effect_layer)
	move_child(effect_layer,model_menu.get_index())
	effect_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_effects.build(heavy)
	world_effects.make_tooltip = order_content._make_custom_tooltip
	effect_layer.add_child(world_effects)
	totem_effects.text_font = main_font
	totem_effects.display_font = heavy
	totem_effects.make_tooltip = order_content._make_custom_tooltip
	effect_layer.add_child(totem_effects)
	_sync_company_controls()
	add_child(event_strip)
	move_child(event_strip,model_menu.get_index())
	event_strip.build(main_font,heavy)
	event_strip.layout_changed.connect(_notice_geometry_changed)
	event_strip.choice_requested.connect(_world_choice)
	resized.connect(_layout)
	visibility_changed.connect(_sync_viewport_activity)
	_layout()
	_refresh()
	if game_query.is_valid():
		show_load_notice()
		return
	if "--argus" in args:
		_open_argus_shift()
	for mode in ["--capture-studio","--capture-layouts","--capture-shift","--capture-workplaces","--capture-argus"]:
		var index := args.find(mode)
		if index >= 0 and index + 1 < args.size():
			is_capturing = true
			_capture.call_deferred(mode, args[index + 1])
			break

func show_load_notice() -> void:
	if float(opened_game.get("offline_seconds",0.0)) >= 1.0:
		var world_results := int(opened_game.get("offline_world_results",0))
		var notice := "离线 %s，%s ¥%s" % [_duration(opened_game.offline_seconds),
			"合计到账" if world_results > 0 else "订阅到账",_n(opened_game.offline_income)]
		if world_results > 0: notice += " · 行业结算 %d 条" % world_results
		show_notice(notice)
	elif opened_game.get("recovered",false):
		show_notice("已从有效的本地备份恢复")

func _exit_tree() -> void:
	if is_instance_valid(host_window) and host_window.size_changed.is_connected(_sync_window_scale):
		host_window.size_changed.disconnect(_sync_window_scale)
		host_window.dpi_changed.disconnect(_sync_window_scale)

func _controls() -> void:
	# The workshop's custom tooltip card already paints its own background.
	var tooltip_theme := Theme.new()
	tooltip_theme.set_stylebox("panel", "TooltipPanel", StyleBoxEmpty.new())
	theme = tooltip_theme
	var model_hint := "选择观测代际（← →），返回时保留本次操作。"
	if game_query.is_valid():
		model_hint = "模型档案、付费 Agent 明细、事件和试玩选项"
	_hit("model",Rect2(UI_MARGIN,UI_MARGIN+2,176,60),_select_model,model_hint)
	_hit("buytab",Rect2(),_tab.bind(false),"浏览本代购买项")
	_hit("labtab",Rect2(),_tab.bind(true),"浏览本代能力研究")
	_build_order_scroll()
	if game_query.is_valid():
		if not playtest_stages.is_empty():
			_hit("speed",Rect2(),_change_speed,"切换独立试玩存档的速度")
			for level in playtest_stages.size():
				_hit("playtest_level_%d" % level,Rect2(),_jump.bind(level),
					"载入 %s 的所选预设，覆盖当前试玩进度" % playtest_stages[level].name)
			for index in playtest_presets.size():
				var preset: Dictionary = playtest_presets[index]
				_hit("playtest_preset_"+str(preset.id),Rect2(),_select_playtest_preset.bind(preset.id),
					"载入当前模型的「%s」预设，覆盖当前试玩进度" % preset.label)
	else:
		_hit("speed",Rect2(),_change_speed,"切换本次试演的时间倍率")
	_hit("admission",Rect2(),_admission,"")
	_hit("totems",Rect2(),_show_totems,"打开硅基崇拜，查看、购买、激活或关闭图腾。")
	_hit("research",Rect2(),_quick_research,"")
	_hit("evolve",Rect2(),_evolve,"")
	for id in ["research","evolve"]:
		buttons[id].focus_entered.connect(scene_actions.queue_redraw)
		buttons[id].focus_exited.connect(scene_actions.queue_redraw)
	add_child(model_menu)
	model_menu.setup(main_font, heavy)
	model_menu.selected.connect(_select_menu_item)
	add_child(totem_menu)
	totem_menu.build(main_font,heavy,_n,_duration)
	totem_menu.ordered.connect(_totem_order)

func _build_order_scroll() -> void:
	order_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	order_scroll.follow_focus = true
	order_scroll.clip_contents = true
	order_scroll.add_theme_constant_override("separation",0)
	order_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_content.mouse_filter = Control.MOUSE_FILTER_PASS
	order_content.describe = _order_tooltip
	order_content.tooltip_font = main_font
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
	camera_hint_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camera_hint_text.add_theme_font_override("font",main_font)
	camera_hint_text.add_theme_font_size_override("font_size",DETAIL_PT)
	camera_hint_text.add_theme_color_override("font_color",SOFT)
	camera_hint.add_child(camera_hint_text)
	_update_camera_hint()

func _scroll_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_content_margin(SIDE_LEFT,ORDER_SCROLLBAR_WIDTH*0.5)
	style.set_content_margin(SIDE_RIGHT,ORDER_SCROLLBAR_WIDTH*0.5)
	style.set_content_margin(SIDE_TOP,9.0)
	style.set_content_margin(SIDE_BOTTOM,9.0)
	return style

func _hit(id:String, area:Rect2, fn:Callable, tip:String, parent: Control=null) -> Button:
	var b := OrderSheet.TooltipButton.new()
	b.make_tooltip = order_content._make_custom_tooltip
	b.flat = true
	b.modulate = Color(1,1,1,0)
	b.position = area.position
	b.size = area.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = tip
	b.pressed.connect(fn)
	b.mouse_entered.connect(_redraw_controls)
	b.mouse_exited.connect(_redraw_controls)
	b.focus_entered.connect(_redraw_controls)
	b.focus_exited.connect(_redraw_controls)
	if parent == null:
		add_child(b)
		button_areas[id]=area
	else:
		parent.add_child(b)
	buttons[id]=b
	return b

static func _display_ui_scale(window: Window) -> float:
	# Use screen density in high-DPI mode while leaving space for the miniature.
	return maxf(1.0,DisplayServer.screen_get_scale(window.current_screen)*0.8)

# The desk reflows down to its compact layout before uniformly fitting smaller windows.
func _sync_window_scale() -> void:
	var client := Vector2(get_window().size)
	var fit := minf(_display_ui_scale(get_window()),minf(client.x/COMPACT_DESK.x,client.y/COMPACT_DESK.y))
	if fit > 0:
		var target := Vector2i((client / fit).ceil())
		if get_window().content_scale_size != target:
			get_window().content_scale_size = target

func _layout() -> void:
	if buttons.is_empty() or size.x < SHOP_WIDTH+200.0 or size.y < 300.0: return
	var edge := size.floor()-Vector2(UI_MARGIN,0)
	var shop_x := edge.x-SHOP_WIDTH
	var bottom := edge.y-UI_MARGIN
	var status_top := bottom-UTILITY_HEIGHT-2.0*PANEL_RIM
	var preview_only := not game_query.is_valid()
	var playtest_inset := 0.0 if playtest_stages.is_empty() else PLAYTEST_ROW_HEIGHT
	var scene_top := BODY_TOP+playtest_inset
	header_panel = Rect2(UI_MARGIN,UI_MARGIN,edge.x-UI_MARGIN,HEADER_HEIGHT)
	var scene_width := shop_x-PANEL_GAP-UI_MARGIN
	scene_panel = Rect2(UI_MARGIN,scene_top,scene_width,status_top-PANEL_GAP-scene_top)
	scene_area = scene_panel.grow(-PANEL_RIM)
	event_strip.layout(scene_area)
	totem_effects.layout(scene_area)
	var shop_bottom := status_top-PANEL_GAP if preview_only else bottom
	shop_area = Rect2(shop_x,scene_top,SHOP_WIDTH,shop_bottom-scene_top)
	status_panel = Rect2(UI_MARGIN,status_top,scene_width,bottom-status_top)
	status_area = status_panel.grow(-PANEL_RIM)
	order_scroll.position = shop_area.position+ORDER_INSET
	order_scroll.size = shop_area.size-ORDER_INSET-ORDER_END_PADDING
	var tabs_x := order_scroll.position.x
	button_areas.buytab = Rect2(tabs_x,scene_top+7,112,28)
	button_areas.labtab = Rect2(tabs_x+112,scene_top+7,112,28)
	if buttons.has("speed"):
		button_areas.speed = Rect2(shop_x,status_area.position.y if preview_only else BODY_TOP,SHOP_WIDTH,UTILITY_HEIGHT)
	button_areas.admission = Rect2(status_area.end.x-112,status_area.position.y,112,UTILITY_HEIGHT)
	button_areas.totems = Rect2(button_areas.admission.position.x-144,status_area.position.y,139,UTILITY_HEIGHT)
	_layout_playtest_row()
	for id: String in button_areas:
		var area: Rect2 = button_areas[id]
		var button: Button = buttons[id]
		button.position = area.position
		button.size = area.size
	if not live.is_empty(): _refresh()

func _layout_playtest_row() -> void:
	if playtest_stages.is_empty(): return
	var left := scene_panel.position.x
	var preset_space := 48.0+playtest_presets.size()*78.0
	var step := minf(49.0,floorf((scene_panel.size.x-preset_space)/playtest_stages.size()))
	for level in playtest_stages.size():
		button_areas["playtest_level_%d" % level] = Rect2(left+level*step,BODY_TOP,step-4.0,UTILITY_HEIGHT)
	var presets_left := left+playtest_stages.size()*step+48.0
	for index in playtest_presets.size():
		var id := "playtest_preset_"+str(playtest_presets[index].id)
		button_areas[id] = Rect2(presets_left+index*78.0,BODY_TOP,74,UTILITY_HEIGHT)

func _redraw_controls() -> void:
	queue_redraw()
	scene_actions.queue_redraw()
	order_content.queue_redraw()

func _button_highlighted(button: Button) -> bool:
	return button.is_visible_in_tree() and not button.disabled \
		and (button.is_hovered() or (keyboard_navigation and button.has_focus()))

func _select_model() -> void:
	var mode_caption := ""
	if toggle_mode.is_valid():
		mode_caption = "试玩测试" if playtest_stages.is_empty() else "返回正常玩法"
	var origin := Vector2(header_panel.position.x,header_panel.end.y+PANEL_GAP)
	model_menu.show_models(live.model.name,int(live.level),models,origin,game_query.is_valid(),mode_caption,live.has("world"))

func _show_totems() -> void:
	if not company_starting(): totem_menu.open(live,buttons.totems)

func _totem_order(kind: String, id: String) -> void:
	var result := _submit({"type":kind,"id":id})
	var activated: bool = result.ok and kind == "activate_totem"
	if result.ok and kind != "buy_totem": totem_menu.dismiss()
	_refresh()
	if activated: _set_ground_view(true)
	if not result.ok:
		totem_menu.show_error(str(result.get("reason","")))

func _show_world(tab: String) -> void:
	if company_starting() or not live.has("world"): return
	world_tab = tab
	world_revision = int(live.world.revision)
	world_calendar_key = live.world.calendar_key
	model_menu.show_world(live.world,tab,float(live.time),_show_world,_trigger_test_event)

func _trigger_test_event(id: String) -> void:
	var result := _submit({"type":"playtest_world_event","id":id})
	_refresh()
	if result.ok:
		_show_world("active")
	else:
		show_notice("事件操作未执行 · "+str(REASONS.get(result.reason,"条件尚未满足")))

func _world_choice(event: String, option: String, from_purchase := false) -> void:
	var result := _submit({"type":"world_choice","id":event,"choice":option})
	_refresh()
	if not result.ok:
		var message := "事件操作未执行 · "+str(REASONS.get(result.reason,"条件尚未满足"))
		show_notice(message)
		if not from_purchase: event_strip.show_choice_error(event, message)

func _replay_preview() -> void:
	if is_visible_in_tree():
		Opening.new().mount(get_parent(),self,true)

func _select_menu_item(id: int) -> void:
	match id:
		100: _show_details("模型说明", "%s · %s\n\n%s\n\n%s\n\n%s" % [
			live.model.name,live.model.meaning.gloss,live.model.capability,live.model.meaning.connection,live.model.power])
		101: _show_agents()
		103:
			if not game_query.is_valid(): _replay_preview.call_deferred()
		StudioMenu.WORLD_EVENTS:
			_show_world("active")
		StudioMenu.SWITCH_MODE:
			if toggle_mode.is_valid(): toggle_mode.call_deferred()
		_: _jump(id)

func _show_details(title: String, text: String) -> void:
	model_menu.show_record(title, text, "%02d / %s" % [int(live.level) + 1, live.model.name])

func _show_agents() -> void:
	model_menu.show_agents(live.agents, _n, "%02d / %s" % [int(live.level) + 1, live.model.name])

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
	dedication.clear()
	if totem_menu.visible: totem_menu.dismiss()
	event_feed.clear()
	event_strip.sync(event_feed,float(live.get("time",0.0)),int(live.get("level",0)) < 7)
	world.salute.clear()
	dialogue.clear()
	last_murmur_speaker = -1
	_reset_murmur()
	world.view = {}
	order_scroll.scroll_vertical=0
	research_tab=false
	effect=0.0
	release.clear()
	prior_world = {}
	release_sound.stop()
	image.material = null
	release_layer.queue_redraw()
	receipt_life=0.0
	event_kind=""
	spending=false
	popup=""
	payout=0
	payout_age=0
	payout_source=null
	payout_occupied = Rect2()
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
	popup = "新增付费用户 %s 人" % _n(joined) if joined>0 else AdmissionText.status(live.paused)
	receipt = popup if joined>0 else ""
	receipt_life = 3.5 if joined>0 else 0.0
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
	if index < 0 or index >= current_order_count: return
	var item: Dictionary = rows[index]
	if not item.available: return
	if item.has("event_purchase"):
		_world_choice(item.event_key, item.event_purchase.id, true)
	else:
		_act(item, "research" if research_tab else "purchase")

func _order_level(item: Dictionary) -> int:
	return int(item.learned) if research_tab else int(item.count)

func _first_order_shortcut() -> int:
	var action := ROW_ACTION if research_tab else PURCHASE_ACTION
	return maxi(0,ceili((order_scroll.scroll_vertical-ROW_INSET.y-action.position.y)/ROW_H))

func _order_shortcut(index: int) -> int:
	if index>=current_order_count: return 0
	var slot := index-_first_order_shortcut()
	var action := ROW_ACTION if research_tab else PURCHASE_ACTION
	var bottom := index*ROW_H+ROW_INSET.y+action.end.y-order_scroll.scroll_vertical
	return slot+1 if slot>=0 and slot<ORDER_SHORTCUTS and bottom<=order_scroll.size.y else 0

func _act(item:Dictionary,kind:String) -> void:
	var before:=live
	var result:=_submit({"type":kind,"id":item.id,"quote":item.get("world_quote")})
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
	var capacity_text := "扩容 %s" % _n(live.capacity-before.capacity) if live.capacity>before.capacity else ""
	var pending_text := "新增候补 %s 人" % _n(live.pending-before.pending) if live.pending>before.pending else ""
	var user_text := "新增付费用户 %s 人" % _n(gained) if gained>0 else ""
	if gained<0: user_text = "暂时停付 %s 人" % _n(-gained)
	var agent_text := "新增付费 Agent %s 个" % _n(new_agents) if new_agents>0 else ""
	var income_text := ""
	if absf(change)>0.01:
		income_text = "订阅收入%s ¥%s/分" % ["增加" if change>0 else "减少",_n(absf(change))]
	var details := PackedStringArray(["测试档免扣款" if live.get("unlimited_cash", false) else "支出 ¥%s" % _n(item.cash)])
	var delivered := int(live.compute_installations)-int(before.compute_installations)
	if delivered > 0 and not str(live.active_totem).is_empty():
		details.append("图腾交付 %d 台主设备" % delivered)
	for text in [capacity_text,user_text,pending_text,agent_text,income_text]:
		if not text.is_empty(): details.append(text)
	if kind!="purchase": details.append("锁定 %s 算力" % _n(live.locked))
	if details.size()==1: details.append(str(item.name))
	receipt="   ·   ".join(details)
	if kind!="purchase":
		popup=""
	elif new_agents>0:
		var growth:PackedStringArray=[]
		for i in live.agents.size():
			var delta:=int(live.agents[i].count)-int(before.agents[i].count)
			if delta>0: growth.append("新增 A%d 付费席位 %s" % [i+1,_n(delta)])
		popup=growth[0] if growth.size()==1 else agent_text
	else:
		popup=str(item.name)
		for text in [user_text,pending_text,capacity_text,income_text]:
			if text.is_empty(): continue
			popup=text
			break
	overlay.queue_redraw()
	queue_redraw()

func _process(delta:float) -> void:
	if live.is_empty() or is_capturing: return
	if company_starting():
		# A slow first render must still show the empty set and the first impacts.
		_advance_company_setup(minf(delta,0.05))
		return
	_advance_argus(delta)
	clock+=delta
	since_draw+=delta
	if since_draw<1.0/15.0: return
	var elapsed:=since_draw
	since_draw=0
	_tick(elapsed)

func _tick(elapsed:float) -> void:
	var before:=live
	effect=maxf(0,effect-elapsed/1.35)
	receipt_life=maxf(0,receipt_life-elapsed)
	if not game_query.is_valid():
		session.advance(elapsed*SPEEDS[speed])
	_refresh()
	next_payout+=elapsed
	pending_income+=maxf(0,live.cash-before.cash)
	if next_payout>=PAYOUT_INTERVAL and not release.active():
		next_payout=0.0
		_launch_payout()

func _launch_payout() -> void:
	if pending_income<=0.0: return
	var payer := _pick_scene_payer(last_payer)
	if payer.is_empty(): return
	last_payer = payer.id
	payout_source = payer.head
	payout = pending_income
	payout_text = "¥"+_n(payout)
	var amount_width := ceilf(jump_font.get_string_size(payout_text,HORIZONTAL_ALIGNMENT_LEFT,-1,PAYOUT_AMOUNT_PT).x)
	payout_size = Vector2(payout_tag_width+PAYOUT_GAP+amount_width,ceilf(jump_font.get_height(PAYOUT_AMOUNT_PT)))
	payout_occupied = Rect2()
	pending_income = 0.0
	payout_age = PAYOUT_LIFETIME

func _pick_scene_payer(previous: int) -> Dictionary:
	if argus != null and argus.visible:
		return argus.pick_payer(previous)
	if world.payment_level == int(live.level):
		return world.pick_payer(previous)
	return {}

func _on_crowd_salute_started(id: String) -> void:
	_reset_murmur()
	dialogue.enqueue(int(live.level),world.salute.is_release,world.salute.variation)
	crowd_salute_started.emit(id,int(live.level)+1)

func _reset_murmur() -> void:
	murmur.clear()
	previous_murmur.clear()
	murmur_quiet_left = randf_range(MURMUR_MIN_QUIET,MURMUR_MAX_QUIET)
	overlay.queue_redraw()

func _murmur_crowd_size() -> int:
	if argus != null and argus.visible:
		return argus.murmur_crowd_size()
	if world.payment_level != int(live.level) or world.payer_heads.is_empty(): return 0
	return world.drawn_payer_count

func _murmur_clock_rate(models: int) -> float:
	if models <= 0: return 0.0
	if int(live.level) < 7:
		var others := float(mini(models, MURMUR_FULL_CROWD) - 1)
		return 1.0 + (MURMUR_MAX_RATE - 1.0) * others / (others + MURMUR_HALF_RATE_MODELS)
	return 1.0 + clampf(float(models-1)/float(MURMUR_FULL_CROWD-1),0.0,1.0)

func _advance_murmur(delta: float) -> void:
	if release.active() or world.salute.age >= 0.0: return
	var workshop := int(live.level) < 7
	if not previous_murmur.is_empty(): _age_murmur(previous_murmur, delta)
	if not murmur.is_empty():
		_age_murmur(murmur, delta)
		if not workshop: return
	var count := _murmur_crowd_size()
	if count == 0: return
	murmur_quiet_left -= delta * _murmur_clock_rate(count)
	if murmur_quiet_left > 0.0 or not previous_murmur.is_empty(): return
	# Try again once the crowd or camera has moved if no head has room for the line.
	if _launch_murmur():
		murmur_quiet_left = randf_range(MURMUR_MIN_QUIET,MURMUR_MAX_QUIET)
	else:
		murmur_quiet_left = 1.2 if workshop else 2.0

func _age_murmur(line: Dictionary, delta: float) -> void:
	line.age += delta
	if line.age >= MURMUR_LIFETIME: line.clear()
	overlay.queue_redraw()

func _launch_murmur() -> bool:
	var value := murmur_pool.peek(int(live.level))
	var layout := _speech_layout(value)
	var occupied: Array[Rect2] = []
	if payout_age > 0.0 and payout_occupied.has_area(): occupied.append(payout_occupied.grow(4))
	if not murmur.is_empty():
		var bounds := _speech_bounds(_scene_pixel(murmur.head), murmur.layout.size, murmur.offset)
		if bounds.position.is_finite(): occupied.append(_jump_reservation(bounds).grow(4))
	var placement := _murmur_placement(layout.size,occupied,_speech_payers(-1,true),last_murmur_speaker,murmur.is_empty())
	if placement.is_empty(): return false
	previous_murmur = murmur
	murmur = {"head":placement.head,"offset":placement.offset,"text":value,"layout":layout,"age":0.0}
	last_murmur_speaker = placement.id
	murmur_pool.consume()
	overlay.queue_redraw()
	return true

func _speech_payers(actor: int, across_crowd := false) -> Array[Dictionary]:
	if argus != null and argus.visible:
		return argus.speech_payers(actor,across_crowd)
	if world.payment_level != int(live.level): return []
	var candidates := world.payer_heads.duplicate()
	candidates.shuffle()
	return candidates

func _murmur_placement(size: Vector2, occupied: Array[Rect2], candidates: Array[Dictionary], previous: int, allow_repeat := true) -> Dictionary:
	var offsets := _speech_offsets(size)
	var fallback := {}
	for i in mini(48,candidates.size()):
		var speaker := candidates[i]
		if not allow_repeat and speaker.id == previous: continue
		var head := _scene_pixel(speaker.head)
		for offset in offsets:
			var bounds := _speech_bounds(head,size,offset)
			if not _speech_fits(bounds,occupied): continue
			var placement := {"id":speaker.id,"head":speaker.head,"offset":offset}
			if speaker.id != previous: return placement
			fallback = placement
			break
	return fallback

func _place_salute_line(cue: Dictionary, actor: int, used: Array) -> Dictionary:
	var candidates := _speech_payers(actor)
	var layout := _speech_layout(cue.text)
	var offsets := _speech_offsets(layout.size)
	offsets.append(Vector2(0,76.0))
	var occupied: Array[Rect2] = []
	if payout_age > 0.0 and payout_occupied.has_area(): occupied.append(payout_occupied.grow(4))
	for line: Dictionary in dialogue.lines:
		var bounds := _speech_bounds(_scene_pixel(line.head),line.layout.size,line.offset)
		if bounds.position.is_finite(): occupied.append(_jump_reservation(bounds).grow(4))
	var best := {}
	var best_score := -INF
	for speaker: Dictionary in candidates:
		if (actor >= 0 and speaker.id != actor) or (actor < 0 and speaker.id in used): continue
		var head := _scene_pixel(speaker.head)
		if not head.is_finite(): continue
		var depth := head.y/maxf(1.0,overlay.size.y)
		var score := 2.0 if speaker.human else 0.0
		if cue.position == "near": score += depth
		elif cue.position == "far": score -= depth
		for offset in offsets:
			if not _speech_fits(_speech_bounds(head,layout.size,offset),occupied): continue
			var candidate_score: float = score-offset.length()/120.0
			if candidate_score > best_score:
				best_score = candidate_score
				best = {"id":speaker.id,"head":speaker.head,"seeds":speaker.seeds,
					"text":"“%s”" % cue.text,"layout":layout,"offset":offset}
			break
	return best

func _speech_layout(value: String) -> Dictionary:
	var unwrapped := jump_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,SPEECH_PT).x
	var width := unwrapped
	if unwrapped > SPEECH_LINE_WIDTH:
		# Prefer a spoken pause near the middle over a single character on the next line.
		width = minf(SPEECH_LINE_WIDTH,unwrapped*0.64)
		var middle := value.length()*0.5
		var split := 0
		for index in range(2,value.length()-2):
			if value[index-1] in "，。？！；" and absf(index-middle) < absf(split-middle):
				split = index
		if split > 0:
			var first := value.left(split)
			var rest := value.substr(split)
			var wider := maxf(jump_font.get_string_size(first,HORIZONTAL_ALIGNMENT_LEFT,-1,SPEECH_PT).x,
				jump_font.get_string_size(rest,HORIZONTAL_ALIGNMENT_LEFT,-1,SPEECH_PT).x)
			if wider <= SPEECH_LINE_WIDTH:
				value = first+"\n"+rest
				width = wider
	var paragraph := TextParagraph.new()
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.alignment = HORIZONTAL_ALIGNMENT_CENTER
	paragraph.width = ceilf(width)
	paragraph.add_string(value,jump_font,SPEECH_PT)
	return {"paragraph":paragraph,"size":Vector2(paragraph.width,ceilf(paragraph.get_size().y))}

static func _speech_offsets(size: Vector2) -> Array[Vector2]:
	var side := clampf(size.x*0.38,24.0,72.0)
	return [Vector2.ZERO,Vector2(0,24),Vector2(side,0),Vector2(-side,0),
		Vector2(0,-size.y-23),Vector2(0,47)]

func _speech_bounds(head: Vector2, text_size: Vector2, offset := Vector2.ZERO) -> Rect2:
	if not head.is_finite(): return Rect2(Vector2.INF,Vector2.ZERO)
	var margin := ceilf((text_size.x*(JUMP_SCALE-1.0)*0.5)+JUMP_STROKE*JUMP_SCALE)+6.0
	var right := maxf(margin,overlay.size.x-text_size.x-margin)
	var x := clampf(head.x+offset.x-text_size.x*0.5,margin,right)
	return Rect2(Vector2(x,head.y-text_size.y-10.0-offset.y).round(),text_size)

func _speech_fits(bounds: Rect2, occupied: Array[Rect2]) -> bool:
	var reservation := _jump_reservation(bounds)
	return _callout_fits(reservation) and not occupied.any(func(other: Rect2): return other.intersects(reservation))

static func _jump_reservation(bounds: Rect2) -> Rect2:
	if not bounds.position.is_finite(): return bounds
	# Within each phase, scale and height share the same easing weight.
	# The endpoint rectangles enclose the ink throughout the jump.
	var peak := _jump_ink_bounds(bounds,JUMP_SCALE,-JUMP_APEX)
	var start := _jump_ink_bounds(bounds,JUMP_START_SCALE,JUMP_START)
	var land := _jump_ink_bounds(bounds,1.0,JUMP_REBOUND-JUMP_APEX)
	var end := _jump_ink_bounds(bounds,1.0,JUMP_REBOUND-JUMP_APEX-JUMP_DRIFT)
	return peak.merge(start).merge(land).merge(end).grow(1.0)

static func _jump_ink_bounds(bounds: Rect2, scale: float, lift: float) -> Rect2:
	var size := bounds.size*scale
	var ink := Rect2(bounds.get_center()+Vector2(0,lift)-size*0.5,size)
	return ink.grow(JUMP_STROKE*scale).grow_side(SIDE_BOTTOM,JUMP_SHADOW.y*scale)

static func _jump_pose(age: float, lifetime: float) -> Vector3:
	var progress := clampf(age/JUMP_LAUNCH,0.0,1.0)
	var launch := progress*(2.0-progress)
	var land := smoothstep(JUMP_LAUNCH,JUMP_LAND,age)
	var drift := smoothstep(JUMP_LAND,lifetime,age)
	var lift := lerpf(JUMP_START,-JUMP_APEX,launch)+JUMP_REBOUND*land-JUMP_DRIFT*drift
	var scale := lerpf(JUMP_START_SCALE,JUMP_SCALE,launch)-(JUMP_SCALE-1.0)*land
	var alpha := smoothstep(0.0,0.055,age)*(1.0-smoothstep(lifetime-0.30,lifetime,age))
	return Vector3(scale,lift,alpha)

func _callout_fits(bounds: Rect2) -> bool:
	if not bounds.position.is_finite() or not Rect2(Vector2.ZERO,overlay.size).grow(-4).encloses(bounds):
		return false
	var screen := Rect2(overlay.position+bounds.position,bounds.size)
	if screen.intersects(event_strip.occupied_rect()): return false
	if effect_layer.visible:
		var local_screen := Rect2(screen.position-effect_layer.position,screen.size)
		if totem_effects.visible and local_screen.intersects(totem_effects.get_rect()): return false
		if world_effects.visible and local_screen.intersects(world_effects.get_rect()): return false
	if scene_actions.visible and (screen.intersects(research_marker) or screen.intersects(evolve_marker)): return false
	return not camera_hint.visible or not screen.intersects(camera_hint.get_rect())

func _scene_pixel(source: Variant) -> Vector2:
	var point: Vector2
	if source is Vector3:
		if argus == null or not argus.visible or argus.camera.is_position_behind(source): return Vector2.INF
		point = argus.project(source)
	elif source is Vector2:
		point = source
	else: return Vector2.INF
	return point*overlay.size/Vector2(PIXEL_SCENE)

func _refresh() -> void:
	var previous := live
	live=game_query.call() if game_query.is_valid() else session.query()
	active_monument = {}
	if int(live.level) < 7 and not str(live.active_totem).is_empty():
		for row: Dictionary in live.totems:
			if row.active:
				active_monument = row
				break
	if dedication.id != str(active_monument.get("id", "")) or live.level != previous.get("level", -1):
		dedication.clear()
	totem_effects.sync(active_monument, int(live.compute_installations))
	var active_events: Array = live.get("world", {}).get("active", []) if int(live.level) < 7 else []
	world_effects.sync(active_events, float(live.time), scene_area, totem_effects.size.y + 5 if totem_effects.visible else 0.0)
	if totem_menu.visible: totem_menu.sync(live)
	if model_menu.page == "world" and live.has("world"):
		if int(live.world.revision) != world_revision or world_tab == "calendar" and live.world.calendar_key != world_calendar_key:
			_show_world(world_tab)
		else:
			model_menu.update_world(live.world, world_tab, float(live.time))
	buttons.admission.tooltip_text = AdmissionText.hint(live.paused)
	var completions: Array[Dictionary] = []
	event_strip.visible = not company_starting()
	if not company_starting():
		completions = event_feed.sync(live,_n)
		event_strip.sync(event_feed,float(live.time),int(live.level) < 7)
	# A command or resize can be the first query to observe a completed evolution.
	# Loading a profile or a test preset clears world.view before refreshing.
	var released: bool = not world.view.is_empty() and int(live.level) == int(previous.level)+1
	if released:
		world.salute.clear()
		dialogue.clear()
		last_murmur_speaker = -1
		_reset_murmur()
		payout_age=0.0
		last_payer=-1
		event_kind="evolve"
		visual_event+=1
		visual_item=""
		spending=false
		_begin_release()
		popup=""
		order_scroll.scroll_vertical=0
		receipt_life=0
		effect=1
	elif not world.view.is_empty() and previous.level == live.level:
		for completion: Dictionary in completions:
			if completion.details.action != "research": continue
			event_kind="research"
			visual_event+=1
			visual_item=""
			spending=false
			popup=""
			receipt_life=0
			effect=1
	if live.has("playtest_speed"):
		speed = SPEEDS.find(live.playtest_speed)
	var source:Array=live.research if research_tab else live.purchases
	rows=[]
	var focus:Array=["product","signal","reason"] if research_tab else ["penguin_works","stellar" if live.level==9 else "rack",FOCUS_BUYS[int(live.level)],"fee"]
	for key:String in focus:
		for row:Dictionary in source:
			if str(row.id).ends_with("/"+key) and not rows.has(row): rows.append(row)
	for row:Dictionary in source:
		if not rows.has(row): rows.append(row)
	if not research_tab:
		_pin_limited_orders()
	current_order_count = rows.size()
	var locked_orders: Dictionary = live.get("locked_orders",{})
	rows.append_array(locked_orders.get("research" if research_tab else "purchase",[]))
	_sync_order_buttons()
	_sync_scene_button("research",_quick_item())
	_sync_scene_button("evolve",live.evolution)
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
	_display_world()
	if released:
		world.salute.enqueue(str(previous.evolution.id),true)
	_position_scene_actions()
	scene_actions.queue_redraw()
	overlay.queue_redraw()
	queue_redraw()

func _display_world() -> void:
	world.view=world_view if release.destination_visible() else prior_world
	world.t=clock
	world.pulse=effect
	world.queue_redraw()
	_refresh_argus()
	world.salute.paused = release.waiting_for_startup()
	_sync_release_effects()

func _begin_release() -> void:
	release.begin(int(live.level))
	prior_world = world_view.duplicate()
	prior_world["running"] = false
	prior_world["spending"] = false
	prior_world["pulse_kind"] = ""
	if release.orbital():
		var anchor := Vector2(199,115)
		if argus != null and argus.visible:
			anchor = argus.anchor("research").clamp(Vector2(35,35),Vector2(365,193))
		release_source = release.old_anchor(anchor)
	_play_release_sound(false)

func _advance_release(delta: float) -> void:
	if not release.active(): return
	var arrived := release.destination_visible()
	var waiting := release.waiting_for_startup()
	var boot_at := Release.ORBIT_BOOT if release.orbital() else Release.WORKSHOP_BOOT
	if release.age < boot_at and release.age+delta >= boot_at:
		_play_release_sound(true)
	release.advance(delta)
	if not arrived and release.destination_visible():
		_display_world()
	else:
		_sync_release_effects()
	if waiting and not release.waiting_for_startup():
		world.salute.paused = false
		_position_scene_actions()
	if not release.active(): prior_world = {}
	release_layer.queue_redraw()
	overlay.queue_redraw()

func _play_release_sound(startup: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	release_sound.stream = ReleaseSound.clip(startup,release.orbital())
	release_sound.play()

func _release_optics() -> Dictionary:
	var anchor := release.new_anchor() if release.destination_visible() else release_source
	return release.optics(image.get_rect(),scene_area,anchor)

func _sync_release_effects() -> void:
	var has_optics := release.active() and release.orbital() and image.size.x > 0.0
	image.material = release_filter if has_optics else (startup_filter if company_starting() else null)
	if has_optics:
		var optics := _release_optics()
		release_filter.set_shader_parameter("source",optics.source)
		release_filter.set_shader_parameter("pivot",optics.center)
		release_filter.set_shader_parameter("zoom",optics.zoom)
		release_filter.set_shader_parameter("aspect",image.size.x/maxf(1.0,image.size.y))
		release_filter.set_shader_parameter("aperture",optics.aperture)
		release_filter.set_shader_parameter("cover",optics.cover)
	if argus != null and argus.visible:
		var at := release.age if release.active() and release.age < Release.WORKSHOP_BOOT+0.62 else -1.0
		if has_optics: at = minf(at,Release.WORKSHOP_SWAP-0.001)
		argus.set_release_pose(at,release.boot_strength() if release.active() and not has_optics else 0.0)
	world.compute_load.release_flash = release.boot_strength() if has_optics else 0.0
	world.compute_load.release_power = smoothstep(Release.ORBIT_BOOT-0.05,Release.ORBIT_BOOT+0.14,release.age) \
		if has_optics and release.destination_visible() else 1.0
	if world.visible and release.active():
		world.queue_redraw()
		frame.render_target_update_mode = SubViewport.UPDATE_ONCE

func _pin_limited_orders() -> void:
	var pinned: Array[Dictionary] = []
	for event: Dictionary in live.get("world", {}).get("active", []):
		var purchase: Dictionary = event.purchase
		if purchase.is_empty() or event.remaining <= 0.0: continue
		pinned.append({"id":"event:%s/%s" % [event.key, purchase.id], "name":purchase.title,
			"cash":purchase.cost, "available":purchase.available, "event_purchase":purchase,
			"event_key":event.key, "event_title":event.title, "limited_until":float(live.time)+float(event.remaining)})
	var standard: Array = []
	for row: Dictionary in rows:
		if row.has("world_terms") and row.reason not in ["purchase_cap", "project_cap", "requires_totem", "permit_floor", "evolution_started"]:
			var until := INF
			for term: Dictionary in row.world_terms:
				until = minf(until, float(term.until))
			if until > float(live.time):
				var limited := row.duplicate()
				limited.limited_until = until
				pinned.append(limited)
				continue
		standard.append(row)
	rows = pinned + standard


func _sync_order_buttons() -> void:
	for index in range(order_content.get_child_count(),current_order_count):
		var area := Rect2(0,index*ROW_H,ORDER_CONTENT_WIDTH,ROW_H-5)
		var button := _hit("row"+str(index),area,_activate_order_row.bind(index),"",order_content)
		button.button_down.connect(_capture_order_row.bind(index, button))
		button.focus_entered.connect(order_content.queue_redraw)
		button.focus_exited.connect(order_content.queue_redraw)
	for index in order_content.get_child_count():
		var button := order_content.get_child(index) as Button
		button.visible = index<current_order_count
		if button.visible:
			var item: Dictionary = rows[index]
			button.disabled = not item.available
			button.tooltip_text = _order_tooltip(Vector2(0.0,index*ROW_H))
	order_content.custom_minimum_size.y = rows.size()*ROW_H
	order_content.queue_redraw()


func _capture_order_row(index: int, button: Button) -> void:
	if index < current_order_count:
		button.set_meta("pressed_order", [rows[index].id, rows[index].get("world_quote", "")])


func _activate_order_row(index: int) -> void:
	var button: Button = buttons["row"+str(index)]
	var pressed_order: Array = button.get_meta("pressed_order", [])
	if button.has_meta("pressed_order"): button.remove_meta("pressed_order")
	if index >= current_order_count: return
	if not pressed_order.is_empty() and pressed_order != [rows[index].id, rows[index].get("world_quote", "")]:
		show_notice("报价已更新，请重新选择")
		return
	_order(index)

func _order_tooltip(at_position: Vector2) -> String:
	var index := floori(at_position.y/ROW_H)
	if index < 0 or index >= rows.size(): return ""
	var item: Dictionary = rows[index]
	if item.has("event_purchase"):
		var purchase: Dictionary = item.event_purchase
		var tooltip := "%s\n%s · 剩余 %s\n支出 ¥%s\n%s" % [item.name, item.event_title,
			EventText.clock(item.limited_until-float(live.time)), _n(item.cash), purchase.effects]
		if not purchase.missing.is_empty(): tooltip += "\n未满足 · "+str(purchase.missing)
		return tooltip
	var lines := PackedStringArray([str(item.description)])
	if item.has("devices") and item.has("cap"):
		lines.append("本代还可采购 %d 批" % maxi(0,int(item.cap)-int(item.count)))
	var note := _reason(item)
	if item.reason == "model_locked":
		note = "需 L%02d %s 解锁" % [item.required_level,item.required_model]
	elif research_tab:
		lines.append("锁定 %s 算力 · %s" % [_n(item.capacity),_duration(item.duration)])
		lines.append("项目期间总占用 %s · 完工后现有订阅占用 %s" % [
			_n(item.running_capacity),_n(item.migration_capacity),
		])
		if item.reason == "capacity":
			lines.append(_job_capacity_requirement(item))
			note = "当前总算力 %s · 还差 %s 算力" % [_n(live.capacity),_job_capacity_gap(item)]
	elif item.reason != "purchase_cap":
		var capacity_gain := 0.0
		for effect: Dictionary in item.effects:
			if effect.op == "capacity_packs": capacity_gain += float(effect.amount)
		if capacity_gain > 0.0:
			var has_delivery: bool = item.get("world_terms", []).any(func(offer: Dictionary) -> bool: return offer.op == "delay")
			lines.append("%s总算力 %s → %s" % ["到货后" if has_delivery else "购入后",_n(live.capacity),_n(live.capacity+capacity_gain)])
	if not note.is_empty(): lines.append(note)
	if item.has("world_terms"): lines.append(_world_quote_note(item))
	return "\n".join(lines)

func _world_quote_note(item: Dictionary) -> String:
	var lines := PackedStringArray()
	for term: Dictionary in item.get("world_terms", []):
		var detail := "剩余 "+_duration(maxf(0.0,float(term.until)-float(live.time)))
		if term.op == "delay": detail += " · 交付等待 "+_duration(term.value)
		if term.op == "price" and float(term.value) > 1.0 and term.has("uses"):
			detail += " · 还有 %d 笔加价" % int(term.remaining)
		lines.append("受「%s」影响 · %s" % [term.title,detail])
	if not lines.is_empty() and not item.get("price_overflow", false) and float(item.base_cash) != float(item.cash):
		lines.append("原价 ¥%s · 当前 ¥%s" % [_n(item.base_cash),_n(item.cash)])
	return "\n".join(lines)

func _refresh_argus() -> void:
	var displayed_level := int(world.view.level)
	var active := Startup.supports_level(displayed_level)
	var zoom := minf(scene_area.size.x/SCENE_REFERENCE.x,scene_area.size.y/SCENE_REFERENCE.y)
	if zoom <= 0.0: return
	image.size = scene_area.size if active else (SCENE_REFERENCE*zoom).floor()
	image.position = scene_area.position if active else (scene_area.get_center()-image.size/2.0).round()
	if company_starting(): _position_setup_view()
	camera_hint.visible = active and not company_starting()
	if active:
		_update_camera_hint()
	overlay.position = image.position
	overlay.size = image.size
	view_scale = zoom
	release_layer.position = scene_area.position
	release_layer.size = scene_area.size
	var render_size := PIXEL_SCENE
	if active:
		var fit := minf(1.0,ARGUS_RENDER_LIMIT/maxf(image.size.x,image.size.y))
		render_size = Vector2i((image.size*fit).round())
	if frame.size != render_size:
		frame.size = render_size
	world.visible = not active
	image.mouse_filter = Control.MOUSE_FILTER_STOP if active and not company_starting() else Control.MOUSE_FILTER_IGNORE
	image.mouse_default_cursor_shape = Control.CURSOR_DRAG if active else Control.CURSOR_ARROW
	if active:
		if argus == null:
			argus = Argus.new()
			argus.use_live_resource_scale = game_query.is_valid()
			frame.add_child(argus)
		argus.apply(world.view)
		argus.resize_view(render_size)
		if company_starting():
			startup_delay = Startup.customer_delay(argus.active_slots)
			argus.present_company_setup(startup_age,startup_age)
		argus.show_view(true)
	elif argus != null and argus.visible:
		argus.show_view(false)
		argus.clear()
	_sync_viewport_activity()

func _sync_viewport_activity() -> void:
	if not is_visible_in_tree():
		frame.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif argus != null and argus.visible:
		frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		frame.render_target_update_mode = SubViewport.UPDATE_ONCE

func _sync_company_controls() -> void:
	var ready := not company_starting()
	_present_console(ready,0.0)
	effect_layer.modulate.a = 1.0 if ready else 0.0
	effect_layer.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if ready else Control.MOUSE_BEHAVIOR_DISABLED
	order_scroll.process_mode = Node.PROCESS_MODE_INHERIT if ready else Node.PROCESS_MODE_DISABLED
	for id in ["model","buytab","labtab","admission","totems"]:
		if buttons.has(id): buttons[id].visible = ready

func _present_console(revealed: bool, slide_x: float) -> void:
	order_scroll.visible = revealed
	order_scroll.position.x = shop_area.position.x+ORDER_INSET.x+slide_x
	effect_layer.visible = revealed
	effect_layer.position.x = slide_x

func _setup_panel_offset() -> Vector2:
	var travel := Vector2(shop_area.end.x-scene_panel.end.x,size.floor().y-status_panel.position.y)
	return (travel*(1.0-Startup.console_fraction(startup_age-startup_delay))).round()

func _setup_scene_growth(offset: Vector2) -> Vector2:
	return Vector2(offset.x,minf(offset.y,status_panel.end.y-scene_panel.end.y))

func _position_setup_view() -> void:
	var offset := _setup_panel_offset()
	var growth := _setup_scene_growth(offset)
	# Keep the render target at its final size while the surrounding panel closes in.
	image.position = scene_area.position+(growth*0.5).round()
	overlay.position = image.position
	_present_console(startup_age > Startup.CONSOLE_REVEAL+startup_delay,offset.x)
	effect_layer.modulate.a = Startup.console_fraction(startup_age-startup_delay)
	# Blend both axes while the fixed render is surrounded by a wider frame.
	startup_filter.set_shader_parameter("feather",Vector2(smoothstep(0.0,16.0,growth.x),smoothstep(0.0,12.0,growth.y)))

func _advance_company_setup(delta: float) -> void:
	if argus == null or not argus.visible: return
	var previous := startup_age
	var ready := Startup.READY+startup_delay
	var customers := Startup.CUSTOMERS+startup_delay
	startup_age = minf(ready,startup_age+delta)
	if previous < customers and startup_age >= customers:
		argus.crowd.start_entrance(argus.time+customers-previous)
		var total: int = argus.crowd.live_sample.paid
		if total > 0:
			entrance_lines.assign(Startup.REACTIONS)
			entrance_lines.shuffle()
			entrance_lines.resize(1 if total <= 3 else (2 if total < 100 else 3))
			entrance_next_line = customers+Startup.REACTION_DELAY
	argus.advance(delta,-1.0,0.0,crowd_speed_scale)
	argus.present_company_setup(previous,startup_age)
	_position_setup_view()
	_advance_entrance_speech()
	var first_contact := Startup.rack_contact(0,argus.active_slots)
	if previous < first_contact and startup_age >= first_contact:
		_play_release_sound(true)
	if startup_age >= ready:
		startup_age = -1.0
		entrance_line.clear()
		entrance_lines.clear()
		overlay.queue_redraw()
		_sync_company_controls()
		_refresh()
		company_setup_finished.emit()
	else:
		queue_redraw()

func _advance_entrance_speech() -> void:
	if not entrance_line.is_empty():
		var age := startup_age-float(entrance_line.started)
		var speaker: Dictionary = argus.crowd.payer_by_id(entrance_speaker)
		if age >= Startup.REACTION_DURATION or speaker.is_empty():
			entrance_line.clear()
		else:
			entrance_line.head = speaker.head
		overlay.queue_redraw()
	if not entrance_lines.is_empty() and startup_age >= entrance_next_line and startup_age < Startup.COUNTERS+startup_delay:
		entrance_next_line = startup_age+0.12
		var candidates: Array[Dictionary] = argus.speech_payers(-1,true,true)
		if candidates.is_empty(): return
		var value: String = entrance_lines.back()
		var layout := _speech_layout(value)
		var placement := _murmur_placement(layout.size,[],candidates,entrance_speaker)
		if placement.is_empty(): return
		entrance_lines.pop_back()
		entrance_speaker = placement.id
		entrance_line = {"started":startup_age,"head":placement.head,"offset":placement.offset,"layout":layout,"text":value}
		entrance_next_line = startup_age+Startup.REACTION_DURATION+Startup.REACTION_GAP
		overlay.queue_redraw()

func _advance_argus(delta: float) -> void:
	var publishing := release.active()
	if payout_age>0.0:
		payout_age=maxf(0,payout_age-delta)
		if payout_age == 0.0: payout_occupied = Rect2()
		overlay.queue_redraw()
	var was_saluting := world.salute.age >= 0.0
	var was_speaking := dialogue.busy()
	world.salute.advance(delta)
	_advance_release(delta)
	var power_changed := world.compute_load.advance(delta)
	var installing := world.installations.advance(delta,world.compute_load.target)
	if argus != null and argus.visible:
		var salute_age := dedication.age if dedication.playing() else world.salute.age
		argus.advance(delta,salute_age,world.salute.variation,crowd_speed_scale,_ground_movement())
		if not publishing: _advance_dedication(delta)
		_position_scene_actions()
		overlay.queue_redraw()
	elif was_saluting or power_changed or installing:
		world.queue_redraw()
		frame.render_target_update_mode = SubViewport.UPDATE_ONCE
	dialogue.advance(delta,_place_salute_line)
	if was_speaking or dialogue.busy(): overlay.queue_redraw()
	if not publishing and not was_saluting and not was_speaking and not dialogue.busy(): _advance_murmur(delta)

func _advance_dedication(delta: float) -> void:
	dedication.advance(delta, argus)
	if not active_monument.get("awaits_dedication", false) or handles_menu_escape(): return
	if not argus.monument_seated(active_monument.id, active_monument.core_target): return
	if _submit({"type":"dedicate_totem", "id":active_monument.id}).ok:
		active_monument.awaits_dedication = false
		dedication.start(active_monument, argus)
		if DisplayServer.get_name() != "headless":
			release_sound.stream = Dedication.CHIME
			release_sound.play()

func _notice_geometry_changed() -> void:
	if not is_node_ready() or live.is_empty() or image.size.x <= 0.0: return
	_position_camera_hint()
	_position_scene_actions()
	overlay.queue_redraw()
	release_layer.queue_redraw()

func _position_camera_hint() -> void:
	if not camera_hint.visible: return
	var hint_size := camera_hint.size.max(camera_hint.get_combined_minimum_size())
	var corner := Vector2(scene_area.position.x+12,scene_area.end.y-14-hint_size.y)
	var notice_area := event_strip.occupied_rect()
	if Rect2(corner,hint_size).intersects(notice_area):
		corner.x = minf(notice_area.end.x+8,scene_area.end.x-hint_size.x-12)
	camera_hint.position = corner

func _update_camera_hint() -> void:
	var caption := "上帝 · 拖动旋转 · 滚轮缩放 · 中键复位 · 0 切凡人"
	if argus != null and argus.ground_camera.active:
		caption = "凡人 · WASD 移动 · 拖动转头 · 0 切上帝"
	if camera_hint_text.text != caption:
		camera_hint_text.text = caption
		camera_hint.reset_size()
	_position_camera_hint()

func _set_ground_view(enabled: bool) -> void:
	if argus == null or not argus.visible: return
	argus.set_ground_view(enabled)
	_update_camera_hint()

func _home_camera() -> void:
	_set_ground_view(false)
	argus.home()

func _ground_movement() -> Vector2:
	if not argus.ground_camera.active or handles_menu_escape() or not get_window().has_focus():
		return Vector2.ZERO
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))

func _position_scene_actions() -> void:
	var field := image.get_rect().grow(-12)
	if release.active() and release.title_strength() > 0.0:
		field = field.grow_side(SIDE_TOP,-43.0)
	var enough_room := field.size.x >= ACTION_MARKER_SIZE.x and field.size.y >= ACTION_MARKER_SIZE.y
	var show_actions := enough_room and not company_starting() and not release.waiting_for_startup() and not dedication.playing()
	scene_actions.visible = show_actions
	buttons.research.visible = show_actions
	buttons.evolve.visible = show_actions
	if not show_actions: return
	scene_actions.position = image.position
	scene_actions.size = image.size
	var lab_point := Vector2.INF
	var model_point := Vector2.INF
	var rank := int(live.level)
	if argus != null and argus.visible:
		lab_point = argus.action_anchor(true)
		model_point = argus.action_anchor(false)
	elif rank >= 7:
		lab_point = LABS[rank-7]
		model_point = LATE_MODEL_MARKERS[rank-7]-Vector2(0,31)
	var scale_to_image := image.size/Vector2(PIXEL_SCENE)
	var notice_area := event_strip.occupied_rect()
	var lab_dock := field.end-ACTION_MARKER_SIZE
	if camera_hint.visible and Rect2(lab_dock,ACTION_MARKER_SIZE).intersects(camera_hint.get_rect()):
		lab_dock.y = maxf(field.position.y,camera_hint.position.y-ACTION_MARKER_SIZE.y-6)
	var effect_area := totem_effects.get_rect().grow(5) if totem_effects.visible else Rect2()
	if world_effects.visible:
		var timed_area := world_effects.get_rect().grow(5)
		effect_area = effect_area.merge(timed_area) if totem_effects.visible else timed_area
	var evolve_dock := Vector2(lab_dock.x,field.position.y)
	if Rect2(evolve_dock,ACTION_MARKER_SIZE).intersects(effect_area):
		evolve_dock.y = effect_area.end.y
	if Rect2(evolve_dock,ACTION_MARKER_SIZE).grow(6).intersects(notice_area):
		evolve_dock.y = minf(notice_area.end.y+10,lab_dock.y-ACTION_MARKER_SIZE.y-6)
	var lab_offset := Vector2(-39,22) if rank < 7 else Vector2(-160,25)
	var next_lab := _scene_marker(image.position+lab_point*scale_to_image,field,lab_offset,lab_dock)
	var next_evolve := _scene_marker(image.position+model_point*scale_to_image,field,Vector2(-32,-ACTION_MARKER_SIZE.y-7),evolve_dock)
	if (camera_hint.visible and next_evolve.intersects(camera_hint.get_rect())) \
			or next_evolve.intersects(notice_area) or next_evolve.intersects(effect_area):
		next_evolve.position = evolve_dock
	if next_lab.grow(5).intersects(next_evolve) or (camera_hint.visible and next_lab.intersects(camera_hint.get_rect())) \
			or next_lab.intersects(notice_area) or next_lab.intersects(effect_area):
		next_lab.position = lab_dock
	if next_lab.grow(5).intersects(next_evolve):
		next_evolve.position = evolve_dock
	if next_lab == research_marker and next_evolve == evolve_marker: return
	research_marker = next_lab
	evolve_marker = next_evolve
	button_areas.research = Rect2(research_marker.position,ACTION_BUTTON_SIZE)
	button_areas.evolve = Rect2(evolve_marker.position,ACTION_BUTTON_SIZE)
	for id in ["research","evolve"]:
		var area: Rect2 = button_areas[id]
		buttons[id].position = area.position
		buttons[id].size = area.size
	scene_actions.queue_redraw()

func _scene_marker(anchor: Vector2, field: Rect2, offset: Vector2, dock: Vector2) -> Rect2:
	if not anchor.is_finite() or not field.has_point(anchor): return Rect2(dock,ACTION_MARKER_SIZE)
	var position := (anchor+offset).clamp(field.position,field.end-ACTION_MARKER_SIZE).round()
	return Rect2(position,ACTION_MARKER_SIZE)

func _view_input(event: InputEvent) -> void:
	if argus == null or not argus.visible or release.waiting_for_startup(): return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		argus.drag(event.relative/view_scale)
		image.accept_event()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: argus.zoom(1)
			MOUSE_BUTTON_WHEEL_DOWN: argus.zoom(-1)
			MOUSE_BUTTON_MIDDLE: _home_camera()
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

func handles_menu_escape() -> bool:
	return model_menu.is_visible_in_tree() or totem_menu.is_visible_in_tree()

static func _camera_zoom_step(event: InputEventKey) -> int:
	if event.ctrl_pressed or event.meta_pressed or event.alt_pressed: return 0
	match event.unicode:
		0x2b, 0xff0b: return 1 # + or full-width plus
		0x2d, 0x2014, 0x2212, 0xff0d: return -1 # hyphen, long dash or minus
	match event.keycode:
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: return 1
		KEY_MINUS, KEY_KP_SUBTRACT: return -1
	return 0

func _input(event:InputEvent) -> void:
	var from_key: bool = event is InputEventKey and event.pressed and not event.echo
	var from_pointer := event is InputEventMouseButton or event is InputEventScreenTouch
	if (from_key or from_pointer) and keyboard_navigation != from_key:
		keyboard_navigation = from_key
		_redraw_controls()
	if company_starting() or not event is InputEventKey or not event.pressed or live.is_empty(): return
	if argus != null and argus.visible and not event.echo and event.keycode in [KEY_0,KEY_KP_0] \
			and not (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
		_set_ground_view(not argus.ground_camera.active)
		get_viewport().set_input_as_handled()
		return
	if handles_menu_escape(): return
	if argus != null and argus.visible and not release.waiting_for_startup():
		var step := _camera_zoom_step(event)
		if step != 0:
			argus.zoom(step)
			get_viewport().set_input_as_handled()
			return
	if event.echo: return
	match event.keycode:
		KEY_LEFT: _jump(int(live.level)-1)
		KEY_RIGHT: _jump(int(live.level)+1)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			var index := _first_order_shortcut()+int(event.keycode)-KEY_1
			if _order_shortcut(index)>0: _order(index)
		KEY_R: _quick_research()
		KEY_T: _change_speed()
		KEY_HOME:
			if argus != null and argus.visible: _home_camera()
		_: return
	get_viewport().set_input_as_handled()

static func _load_backplate() -> void:
	if _backplate != null: return
	if FileAccess.file_exists(BACKPLATE_PATH):
		var picture := Image.new()
		if picture.load_webp_from_buffer(FileAccess.get_file_as_bytes(BACKPLATE_PATH)) == OK:
			_backplate = ImageTexture.create_from_image(picture)
	elif ResourceLoader.exists(BACKPLATE_PATH):
		_backplate = load(BACKPLATE_PATH) as Texture2D

func _draw_backplate(area: Rect2, band: Vector2, strength: float) -> void:
	if _backplate == null or not area.has_area() or size.x <= 0.0 or size.y <= 0.0: return
	var texture_size := _backplate.get_size()
	var horizontal := minf(texture_size.x/size.x,texture_size.y/size.y)
	var left := (texture_size.x-size.x*horizontal)*0.5+area.position.x*horizontal
	var crop := Rect2(left,texture_size.y*band.x,area.size.x*horizontal,texture_size.y*band.y)
	draw_texture_rect_region(_backplate,area,crop,Color(1,1,1,strength))

func _draw_console_panel(area: Rect2, face: Color) -> void:
	draw_rect(area,CONSOLE_RECESS)
	draw_rect(area.grow(-1),CONSOLE_RIM)
	draw_rect(area.grow(-2),face)

func _draw_console_rail(area: Rect2, band: Vector2) -> void:
	_draw_console_panel(area,CONSOLE_FACE)
	_draw_backplate(area.grow(-PANEL_RIM-1.0),band,0.42)

func _draw() -> void:
	if live.is_empty(): return
	draw_rect(Rect2(Vector2.ZERO,size),BG)
	_draw_backplate(Rect2(Vector2.ZERO,size),Vector2(0,1),0.28)
	_draw_console_rail(header_panel,Vector2(0.025,0.15))
	_header()
	if not playtest_stages.is_empty():
		_draw_playtest_row()
	var opening := company_starting()
	var offset := _setup_panel_offset() if opening else Vector2.ZERO
	var field := Rect2(scene_panel.position,scene_panel.size+_setup_scene_growth(offset))
	_draw_console_panel(field,Color("#14202b") if opening else Color("#122027"))
	if order_scroll.visible:
		draw_set_transform(Vector2(0,offset.y),0.0)
		_draw_console_rail(status_panel.grow_side(SIDE_RIGHT,offset.x),Vector2(0.84,0.11))
		_status(offset.x)
		draw_set_transform(Vector2(offset.x,0),0.0)
		_shop()
		draw_set_transform(Vector2.ZERO,0.0)

func _header() -> void:
	var rank:=int(live.level)
	var top := roundi(header_panel.position.y)
	var left := roundi(header_panel.position.x)+8
	if _button_highlighted(buttons.model):
		_step_panel(self,button_areas.model,DECK)
	var type_scale:=4 if Type.width(live.model.name,4)<159 else 2
	Type.paint(self,left,top+6,live.model.name,type_scale,PALE)
	_text(left,top+50,"%02d/10  %s%s" % [rank+1,live.model.meaning.gloss,"" if company_starting() else " ▾"],15,MINT,158)
	for index in 10:
		var color := MINT if index == rank else (MINT.darkened(0.42) if index < rank else EDGE.darkened(0.23))
		_p(left+index*14,top+57,11,2,color)
	var fraction := Startup.count_fraction(startup_age-startup_delay) if company_starting() else 1.0
	var columns: Array = [
		[128,"账户余额",["∞" if live.get("unlimited_cash",false) else floorf(live.cash)],PALE,"wallet",GOLD],
		[133,"订阅收入 / 分",[live.revenue],GOLD,"income",GOLD],
		[100,"付费人类",[live.humans],PALE,"market",PALE],
		[103,"付费 Agent",[live.subscribers-live.humans],LILAC,"agent",LILAC],
		[177,"空闲 / 总算力",[live.free,live.capacity],MINT,"rack",MINT],
		[79,"智能",[live.iq],LILAC,"research",LILAC],
	]
	var start: float = button_areas.model.end.x+2.0
	var stretch := (header_panel.end.x-start)/720.0
	for i in columns.size():
		var col:Array=columns[i]
		var x := roundi(start)
		var width := roundi(col[0]*stretch)
		var tint: Color = col[5]
		if i == 0 or i == 2 or i == 4:
			_p(x-5,top+11,1,46,CONSOLE_RIM)
		Icons.stamp(self,Vector2(x+2,top+12),col[4],1,tint.darkened(0.25),EDGE,tint)
		_text(x+20,top+24,col[1],16,SOFT,width-20)
		var current := _header_value(col[2],fraction)
		var reserve := _header_value(col[2],1.0,true)
		_counter(x+3,top+30,current,width-8,col[3],reserve)
		start += col[0]*stretch

func _header_value(values: Array, fraction: float, measure := false) -> String:
	if values[0] is String: return values[0]
	var value := _n(values[0],fraction,measure)
	if values.size() > 1: return value+" / "+_n(values[1],fraction,measure)
	return value

func _draw_playtest_row() -> void:
	for level in playtest_stages.size():
		_playtest_plate("playtest_level_%d" % level,"L%02d" % (level+1),level == int(live.level))
	var last_level: Rect2 = button_areas["playtest_level_%d" % (playtest_stages.size()-1)]
	_text(last_level.end.x+16,_center_baseline(last_level,DETAIL_PT,main_font),"预设",DETAIL_PT,SOFT,34)
	for preset: Dictionary in playtest_presets:
		_playtest_plate("playtest_preset_"+str(preset.id),preset.label,preset.id == playtest_preset)

func _playtest_plate(id: String, label: String, selected: bool) -> void:
	var area: Rect2 = button_areas[id]
	_plate(id,area,label,15,MINT.darkened(0.05) if selected else DECK,PRINT if selected else SOFT)

func _status_text() -> String:
	var detail: String
	if live.get("save_error",OK) != OK: detail="存档失败 · 游戏会定期重试"
	elif receipt_life>0 and (receipt.begins_with("存档失败") or receipt.begins_with("事件操作未执行")
			or receipt.begins_with("报价已更新")): detail=receipt
	elif live.pending>0:
		detail="候补 "+_n(live.pending)+" 人"
		detail+="  ·  现有订阅照常结算" if live.paused else "  ·  算力不足，扩容可接入"
	elif receipt_life>0: detail=receipt
	elif live.paused: detail="现有订阅照常结算"
	else: detail="候补 0"
	return AdmissionText.status(live.paused)+"  ·  "+detail

func _status(offset: float) -> void:
	var admission: Rect2 = button_areas.admission
	admission.position.x += offset
	var totems: Rect2 = button_areas.totems
	totems.position.x += offset
	var baseline := _center_baseline(status_area,DETAIL_PT,main_font)
	var status_color := MINT
	if live.get("save_error",OK) != OK or live.paused: status_color = CLAY
	elif live.pending>0 or receipt_life>0: status_color = GOLD
	_p(status_area.position.x+9,floorf(status_area.get_center().y)-2,5,5,status_color)
	var detail_x := status_area.position.x+21
	var detail_ink := GOLD if receipt_life>0 else (CLAY if live.pending>0 else SOFT)
	_text(detail_x,baseline,_status_text(),DETAIL_PT,detail_ink,totems.position.x-detail_x-9)
	var caption := "硅基崇拜  ▸"
	for row: Dictionary in live.get("totems",[]):
		if row.active:
			caption = "图腾 · "+str(row.name)
			break
	_plate("totems",totems,caption,15,Color("#443f36"),GOLD)
	var fill := Color("#50443b") if live.paused else Color("#37494a")
	var ink := Color("#ecd0a6") if live.paused else Color("#d6dfd7")
	_plate("admission",admission,AdmissionText.action(live.paused),15,fill,ink)

func _shop() -> void:
	var paper := shop_area.grow(-4)
	_draw_console_panel(shop_area,Color("#718481"))
	draw_rect(paper,PAPER)
	# Fold & edge of the bound order pad.
	_p(paper.position.x,paper.position.y,3,paper.size.y,Color("#a59375"))
	_p(paper.end.x-2,paper.position.y+2,2,paper.size.y-4,Color("#a39375"))
	var buytab: Rect2 = button_areas.buytab
	var labtab: Rect2 = button_areas.labtab
	draw_rect(buytab.merge(labtab),Color("#bdad90"))
	draw_rect(labtab if research_tab else buytab,PRINT)
	var baseline := _center_baseline(buytab,18,heavy)
	_text(buytab.position.x+8,baseline,"采购单",18,PALE if not research_tab else DIM_INK,buytab.size.x-16,heavy)
	_text(labtab.position.x+8,baseline,"研究单",18,PALE if research_tab else DIM_INK,labtab.size.x-16,heavy)
	for rivet_y in [buytab.position.y+3,buytab.end.y-6]:
		_p(paper.end.x-14,rivet_y,7,3,Color("#796f5d"))
		_p(paper.end.x-14,rivet_y,5,1,Color("#f1e0c0"))
	var order_origin := shop_area.position+ORDER_INSET
	_p(order_origin.x,order_origin.y-5,order_scroll.size.x,2,DIM_INK)
	if buttons.has("speed"):
		var label := "试玩速度" if game_query.is_valid() else "试演速度"
		_plate("speed",button_areas.speed,"%s ×%d ▸" % [label,SPEEDS[speed]],15,DECK,SOFT)

func _draw_orders() -> void:
	var first := floori(float(order_scroll.scroll_vertical)/ROW_H)
	var end := ceili((order_scroll.scroll_vertical+order_scroll.size.y)/ROW_H)
	for index in range(first,mini(rows.size(),end)):
		_draw_order(index,rows[index])
	order_content.draw_set_transform(Vector2.ZERO,0.0)

func _draw_order(index:int, item:Dictionary) -> void:
	order_content.draw_set_transform(ROW_INSET+Vector2(0,index*ROW_H),0.0)
	if index>=current_order_count:
		_draw_locked_order(item)
	else:
		_draw_current_order(index,item)
	for px in range(2,int(ORDER_CONTENT_WIDTH)-4,8):
		order_content.draw_rect(Rect2(px,ROW_H-9,4,1),Color("#ae9f82"))

func _draw_locked_order(item: Dictionary) -> void:
	var action := ROW_ACTION if research_tab else PURCHASE_ACTION
	order_content.draw_rect(Rect2(3,7,34,34),Color("#b4aa93"))
	Icons.stamp(order_content,Vector2(4,15),"lock",2,DIM_INK,Color("#87816e"),PAPER)
	_text(action.position.x,24,item.name,18,DIM_INK,action.size.x,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	if research_tab:
		_text(action.position.x,44,str(item.description).get_slice("。",0),15,DIM_INK,action.size.x,null,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	else:
		_draw_purchase_effects(item,true)
	order_content.draw_rect(action,Color("#bdaf94"))
	var baseline := _center_baseline(action,DETAIL_PT,heavy)
	_text(action.position.x+8,baseline,"未解锁",15,DIM_INK,49,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	var requirement := "需 L%02d %s" % [item.required_level,item.required_model]
	_text(action.position.x+58,baseline,requirement,DETAIL_PT,DIM_INK,action.size.x-66,heavy,HORIZONTAL_ALIGNMENT_RIGHT,order_content)

func _draw_current_order(index: int, item: Dictionary) -> void:
	var action := ROW_ACTION if research_tab else PURCHASE_ACTION
	var active:bool=item.available
	var id:="row"+str(index)
	var over := _button_highlighted(buttons[id])
	if item.has("event_purchase"):
		_draw_event_order(item, over)
		return
	if active and over: order_content.draw_rect(Rect2(-ROW_INSET,Vector2(ORDER_CONTENT_WIDTH,ROW_H-5)),Color("#e6d6b5"))
	var title_width := action.size.x
	if item.has("limited_until"):
		title_width -= _draw_limited_badge(item, action, over)
	var kind:="research" if research_tab else _item_kind(item)
	var tint:=Color("#88afa3") if kind=="rack" else (Color("#bc9cae") if kind in ["research","agent"] else Color("#d9a568"))
	order_content.draw_rect(Rect2(1,9,36,35),Color("#b1a283"))
	order_content.draw_rect(Rect2(3,7,34,34),tint)
	Icons.stamp(order_content,Vector2(5,10),kind,2,PRINT,Color("#667770"),Color("#efe0bd"))
	_text(action.position.x,24,item.name,18,PRINT,title_width,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	if research_tab:
		var info := "锁定 %s 算力 · %s" % [_n(item.capacity),_duration(item.duration)]
		if item.reason == "capacity": info = _job_capacity_requirement(item)
		_text(action.position.x,44,info,15,DIM_INK,action.size.x,null,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	else:
		_draw_purchase_effects(item,false)
	var level := _order_level(item)
	var level_text := "%d/%d" % [item.count,item.cap] if item.has("devices") else "%d级" % level
	var level_width := ceilf(heavy.get_string_size(level_text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
	# Large levels can borrow space from the price row without moving the effects.
	var extra_width := maxf(0.0,level_width+8.0-action.position.x)
	action.position.x += extra_width
	action.size.x -= extra_width
	var baseline := _center_baseline(action,18,heavy)
	_text(1,baseline,level_text,14,PRINT if level>0 else DIM_INK,action.position.x-6,
		heavy,HORIZONTAL_ALIGNMENT_CENTER,order_content)
	var amount := "超出计价范围" if item.get("price_overflow", false) else "¥ "+_n(item.cash)
	if research_tab and item.has("world_terms"): amount += "  ·  临时"
	var fill:=PRINT if active else Color("#bdaf94")
	var recommended:bool=active and not research_tab and not item.has("devices") and ((kind=="rack" and live.pending>0 and not live.paused and live.pending_reason=="capacity") or (kind=="agent" and item.count==0))
	if recommended: fill=Color("#f0bb72")
	order_content.draw_rect(action,fill)
	order_content.draw_rect(Rect2(action.position.x,action.end.y-2,action.size.x,2),GOLD if active and over else Color("#867c66"))
	var state := ("研究" if research_tab else "购入") if active else _reason(item)
	if research_tab and item.reason == "capacity": state = "还差 %s 算力" % _job_capacity_gap(item)
	var state_width := ceilf(heavy.get_string_size(state,HORIZONTAL_ALIGNMENT_LEFT,-1,DETAIL_PT).x)
	_text(action.position.x+8,baseline,amount,18,PRINT if recommended else (PALE if active else DIM_INK),
		action.size.x-state_width-26,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	_text(action.end.x-8-state_width,baseline,state,DETAIL_PT,
		PRINT if recommended else (MINT if active else DIM_INK),state_width,heavy,HORIZONTAL_ALIGNMENT_RIGHT,order_content)


func _draw_limited_badge(item: Dictionary, action: Rect2, over: bool) -> float:
	var caption := "限时 " + EventText.clock(item.limited_until-float(live.time))
	var width := ceilf(heavy.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x) + 12
	order_content.draw_rect(Rect2(-2,0,ORDER_CONTENT_WIDTH,ROW_H-6),Color("#edcc96") if over else Color("#e5c692"))
	order_content.draw_rect(Rect2(-2,0,3,ROW_H-6),Color("#9b5727"))
	order_content.draw_rect(Rect2(action.end.x-width,7,width,21),Color("#77401f"))
	_text(action.end.x-width+6,22,caption,13,Color("#fff0d0"),width-12,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	return width + 7


func _draw_event_order(item: Dictionary, over: bool) -> void:
	var action := PURCHASE_ACTION
	var badge := _draw_limited_badge(item, action, over)
	order_content.draw_rect(Rect2(3,7,34,34),Color("#b78752"))
	Icons.stamp(order_content,Vector2(5,10),"system",2,PRINT,Color("#886c4f"),Color("#efe0bd"))
	_text(action.position.x,24,item.event_title,14,DIM_INK,action.size.x-badge,null,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	_text(action.position.x,40,item.name,16,PRINT,action.size.x,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	_text(action.position.x,57,item.event_purchase.summary,14,BENEFIT_INK,action.size.x,main_font,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	var available: bool = item.available
	order_content.draw_rect(action,Color("#304a4d") if available else Color("#bdaf94"))
	var baseline := _center_baseline(action,18,heavy)
	var caption := "购入" if available else ("余额不足" if str(item.event_purchase.missing).contains("余额不足") else "条件未满足")
	var width := ceilf(heavy.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,DETAIL_PT).x)
	_text(action.position.x+8,baseline,"¥ "+_n(item.cash),18,PALE if available else DIM_INK,
		action.size.x-width-25,heavy,HORIZONTAL_ALIGNMENT_LEFT,order_content)
	_text(action.end.x-width-8,baseline,caption,DETAIL_PT,MINT if available else DIM_INK,width,heavy,HORIZONTAL_ALIGNMENT_RIGHT,order_content)

func _draw_purchase_effects(item: Dictionary, locked: bool) -> void:
	var effects := _purchase_effects(item)
	for index in mini(effects.size(),2):
		var effect: Array = effects[index]
		var baseline := 46 if effects.size()==1 else 40+16*index
		var width := ceilf(heavy.get_string_size(effect[1],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)
		var ink := DIM_INK if locked else (DOWNSIDE_INK if effect[2] else BENEFIT_INK)
		_text(PURCHASE_ACTION.position.x,baseline,effect[0],15,DIM_INK,
			PURCHASE_ACTION.size.x-width-7,null,HORIZONTAL_ALIGNMENT_LEFT,order_content)
		_text(PURCHASE_ACTION.end.x-width,baseline,effect[1],15,ink,
			width,heavy,HORIZONTAL_ALIGNMENT_RIGHT,order_content)

func _purchase_effects(item: Dictionary) -> Array:
	var output := []
	for effect: Dictionary in item.get("effects",[]):
		match effect.op:
			"capacity_packs":
				output.append(["扩容",_n(effect.amount),false])
				if item.has("devices"): output.append(["交付主设备","%d 台" % item.devices,false])
			"demand_fraction":
				var amount := "%s 人" % _n(effect.amount) if effect.has("amount") else "基数的 "+_decimal(effect.value*100.0)+"%"
				output.append(["招募候补",amount,false])
			"demand_batch":
				output.append(["招募候补","%s 人" % _n(effect.value),false])
			"multiply":
				var lower_is_better: bool = effect.field in ["permit","efficiency","audit_load"]
				output.append([RATE_LABELS[effect.field],_rate_change(effect.value),
					float(effect.value)>1.0 if lower_is_better else float(effect.value)<1.0])
			"agent_ratio":
				output.append(["A%d 派生比" % int(effect.generation),"提高 "+_decimal(effect.value),false])
			"recovery":
				var duration := _duration(effect.seconds).trim_suffix("00秒").trim_suffix("00分")
				output.append(["人类暂时停付","约 "+_decimal(effect.fraction*100.0)+"%",true])
				output.append([duration+"后全体单客费",_rate_change(effect.fee),effect.fee<1.0])
	return output

func _rate_change(multiplier: float) -> String:
	if is_equal_approx(multiplier,1.0): return "不变"
	return "%s %s%%" % ["降低" if multiplier < 1.0 else "提高",_decimal(absf(multiplier-1.0)*100.0)]

func _draw_scene_actions() -> void:
	if live.is_empty() or release.waiting_for_startup(): return
	var job: Dictionary = live.job
	_draw_scene_action("research",_quick_item(),job,RESEARCH_ACTION)
	_draw_scene_action("evolve",live.evolution,job,EVOLVE_ACTION)

func _sync_scene_button(id: String, quote: Dictionary) -> void:
	var button: Button = buttons[id]
	button.disabled = quote.is_empty() or not quote.available
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE if button.disabled else Control.MOUSE_FILTER_STOP
	button.tooltip_text = ""
	if button.disabled: return
	button.tooltip_text = "耗时 %s · 需总算力 %s" % [_duration(quote.duration),_n(quote.required_capacity)]
	if id == "evolve":
		button.tooltip_text += " · 需智能 %s" % _n(quote.min_iq)
	if quote.has("world_terms"): button.tooltip_text += "\n"+_world_quote_note(quote)

func _draw_scene_action(id: String, quote: Dictionary, job: Dictionary, accent: Color) -> void:
	var research := id == "research"
	var running: bool = job.get("kind","") == id
	var action := "研究" if research else "进化"
	var label := action
	var title := "本代研究已完成" if research else "持续经营"
	var terms := ""
	var blocker := ""
	var progress := 0.0
	if not quote.is_empty():
		title = str(quote.name) if research else str(quote.next.name)
	if running:
		if research: title = str(job.name)
		progress = _action_progress(job)
		label = "%s中 %d%%" % [action,floori(progress*100.0)]
		terms = "剩余 %s · 锁定 %s 算力" % [_duration(job.ends-live.time),_n(job.capacity)]
	elif quote.is_empty():
		label = "已完成" if research else "终代"
	else:
		terms = "¥%s · 需锁定 %s 算力" % [_n(quote.cash),_n(quote.capacity)]
		if quote.has("world_terms"): label += " · 临时条款"
		if not quote.available: blocker = _scene_action_blocker(quote)
	_draw_scene_button(id,label,accent,progress)
	var area: Rect2 = button_areas[id]
	var left := area.position-scene_actions.position
	_text(left.x,left.y+47,title,16,PALE,ACTION_MARKER_SIZE.x,heavy,HORIZONTAL_ALIGNMENT_LEFT,scene_actions,5)
	if not terms.is_empty():
		_text(left.x,left.y+65,terms,14,PALE,ACTION_MARKER_SIZE.x,heavy,HORIZONTAL_ALIGNMENT_LEFT,scene_actions,5)
	if not blocker.is_empty():
		_text(left.x,left.y+83,blocker,14,SOFT.lerp(PALE,0.35),ACTION_MARKER_SIZE.x,heavy,HORIZONTAL_ALIGNMENT_LEFT,scene_actions,5)

func _scene_action_blocker(quote: Dictionary) -> String:
	match quote.reason:
		"intelligence": return "智能不足 · 需 %s" % _n(quote.min_iq)
		"capacity": return "%s · 差 %s" % [_job_capacity_requirement(quote),_job_capacity_gap(quote)]
	return _reason(quote)

func _job_capacity_requirement(quote: Dictionary) -> String:
	var phase := "完工" if quote.migration_capacity > quote.running_capacity else "开工"
	return "%s需总算力 %s" % [phase,_n(quote.required_capacity)]

func _job_capacity_gap(quote: Dictionary) -> String:
	return _n(ceilf(maxf(0.0,float(quote.required_capacity)-float(live.capacity))))

func _action_progress(job: Dictionary) -> float:
	if job.is_empty(): return 0.0
	if job.has("progress"): return float(job.progress)
	return clampf(inverse_lerp(float(job.started),float(job.ends),float(live.time)),0.0,1.0)

func _draw_scene_button(id: String, label: String, accent: Color, progress: float) -> void:
	var area: Rect2 = button_areas[id]
	area.position -= scene_actions.position
	var button: Button = buttons[id]
	var ready := not button.disabled
	var active := _button_highlighted(button)
	var fill := accent if ready else Color("#253139ec")
	_step_panel(scene_actions,area,fill.lightened(0.14) if active else fill)
	if progress > 0.0:
		var inner := area.grow(-2)
		inner.size.x = roundf(inner.size.x*progress)
		scene_actions.draw_rect(inner,accent.darkened(0.42))
	_text(area.position.x+7,_center_baseline(area,16,heavy),label,16,PRINT if ready else PALE,area.size.x-14,heavy,HORIZONTAL_ALIGNMENT_CENTER,scene_actions)

func _plate(id:String, area:Rect2, text:String, pt:int, fill:Color, ink:Color) -> void:
	_step_panel(self,area,fill.lightened(0.10) if _button_highlighted(buttons[id]) else fill)
	if not text.is_empty(): _text_center(area.position.x+5,_center_baseline(area,pt,main_font),text,pt,ink,area.size.x-10)

func _center_baseline(area: Rect2, pt: int, font: Font) -> float:
	return roundf(area.get_center().y+(font.get_ascent(pt)-font.get_descent(pt))*0.5)

func _step_panel(canvas: CanvasItem, area: Rect2, fill: Color) -> void:
	canvas.draw_rect(Rect2(area.position+Vector2(2,0),Vector2(area.size.x-4,area.size.y)),fill)
	canvas.draw_rect(Rect2(area.position+Vector2(0,2),Vector2(2,area.size.y-4)),fill)
	canvas.draw_rect(Rect2(Vector2(area.end.x-2,area.position.y+2),Vector2(2,area.size.y-4)),fill)

func _p(x:float,y:float,w:float,h:float,col:Color) -> void:
	draw_rect(Rect2(x,y,w,h),col)

func _text(x:float, baseline:float, value:String, pt:int, col:Color, w:float, font:Font=null, align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT, canvas:CanvasItem=null, outline:=0) -> void:
	var f:=font if font else main_font
	while pt>14 and f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
		pt-=1
	var rendered:=value
	if f.get_string_size(rendered,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
		while rendered.length()>1 and f.get_string_size(rendered+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
			rendered=rendered.left(-1)
		rendered+="…"
	var target := canvas if canvas != null else self
	if outline > 0:
		target.draw_string_outline(f,Vector2(x,baseline),rendered,align,w,pt,outline,Color("#101a22"))
	target.draw_string(f,Vector2(x,baseline),rendered,align,w,pt,col)

func _text_center(x:float,y:float,value:String,pt:int,col:Color,w:float) -> void:
	_text(x,y,value,pt,col,w,null,HORIZONTAL_ALIGNMENT_CENTER)

func _text_right(x:float,y:float,value:String,pt:int,col:Color,w:float,font:Font=null) -> void:
	_text(x,y,value,pt,col,w,font,HORIZONTAL_ALIGNMENT_RIGHT)

func _n(value:float, fraction := 1.0, measure := false) -> String:
	for unit: Array in NUMBER_UNITS:
		if absf(value) >= float(unit[0]):
			var normal := value/float(unit[0])
			var formatted := "%.2f" % normal if measure else _count_decimal(normal,fraction,2)
			return formatted+str(unit[1])
	return _count_decimal(value,fraction)

func _count_decimal(value: float, fraction: float, min_decimals := 0) -> String:
	var target := _decimal(value)
	if fraction >= 1.0: return target
	# Match the final precision so the count-up never grows a wider temporary label.
	var point := target.find(".")
	var decimals := maxi(target.length()-point-1 if point >= 0 else 0,min_decimals)
	var places := pow(10.0,decimals)
	return _decimal(floorf(value*fraction*places)/places)

func _decimal(value:float) -> String:
	var result:="%.2f" % value
	return result.trim_suffix("0").trim_suffix("0").trim_suffix(".")

func _counter(x:int,y:int,value:String,w:int,color:Color,target:String) -> void:
	if value == "∞":
		_text(x,y+20,value,29,color,w,heavy)
		return
	var step:=3
	var chars:=value.length()
	var han:=0
	for ch in target:
		if ch in ["亿","万","京"]: han+=1
	if Type.width(target,step)+han*3>w: step=2
	if Type.width(target,step)+han*3>w:
		_text(x,y+16,value,17,color,w,heavy)
		return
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
	if release.waiting_for_startup(): return
	var occupied: Array[Rect2] = []
	if company_starting():
		if not entrance_line.is_empty():
			_draw_speech(entrance_line,startup_age-entrance_line.started,Startup.REACTION_DURATION,ENTRANCE_INK,occupied)
		return
	if dedication.playing():
		dedication.draw(overlay, heavy, view_scale, argus, _scene_pixel)
		return
	if not previous_murmur.is_empty():
		_draw_speech(previous_murmur,previous_murmur.age,MURMUR_LIFETIME,SPEECH_INK,occupied)
	if not murmur.is_empty():
		_draw_speech(murmur,murmur.age,MURMUR_LIFETIME,SPEECH_INK,occupied)
	for line: Dictionary in dialogue.lines:
		_draw_speech(line,dialogue.elapsed(line),Dialogue.READ_TIME,SALUTE_INK,occupied)
	if payout_age>0.0: _draw_payout(occupied)
	if effect<=0 or popup.is_empty(): return
	var ink:=GOLD if event_kind in ["fee","market"] else (LILAC if event_kind in ["agent","research"] else MINT)
	var rank := int(live.level)
	var logical_size := overlay.size/view_scale
	var place := _feedback_anchor(rank,event_kind)*logical_size/Vector2(PIXEL_SCENE)
	var drift:=1.0-effect
	const FONT_SIZE := 18
	var width := ceilf(heavy.get_string_size(popup,HORIZONTAL_ALIGNMENT_LEFT,-1,FONT_SIZE).x)+22
	var height := place.y - 30 - drift * 15
	if rank < 7:
		# Keep the miniature's equipment visible while reporting the result of an action.
		height = 28 - drift * 10
	var corner:=Vector2(clampf(place.x-width/2,4,logical_size.x-5-width),clampf(height,5,logical_size.y-36)).round()
	var notice_area := event_strip.occupied_rect()
	var popup_area := Rect2(overlay.position+corner*view_scale,Vector2(width,FONT_SIZE+6)*view_scale)
	if popup_area.intersects(notice_area):
		var right := (notice_area.end.x-overlay.position.x)/view_scale+6
		if right+width <= logical_size.x-4:
			corner.x = right
		else:
			corner.y = minf(logical_size.y-36,(notice_area.end.y-overlay.position.y)/view_scale+6)
	var alpha := smoothstep(0.0,0.24,effect)
	overlay.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*view_scale)
	Icons.stamp(overlay,corner+Vector2(0,8),event_kind,1,Color(PALE,alpha),Color(BG,alpha),Color(ink,alpha))
	_float_text(popup,corner+Vector2(22,FONT_SIZE+2),FONT_SIZE,Color(ink,alpha))
	overlay.draw_set_transform(Vector2.ZERO)

func _draw_speech(line: Dictionary, age: float, lifetime: float, ink: Color, occupied: Array[Rect2]) -> void:
	var head := _scene_pixel(line.head)
	var bounds := _speech_bounds(head,line.layout.size,line.get("offset",Vector2.ZERO))
	if not _speech_fits(bounds,occupied):
		for offset in _speech_offsets(line.layout.size):
			bounds = _speech_bounds(head,line.layout.size,offset)
			if _speech_fits(bounds,occupied):
				line.offset = offset
				break
		if not _speech_fits(bounds,occupied): return
	occupied.append(_jump_reservation(bounds).grow(4))
	var pose := _jump_pose(age,lifetime)
	_set_jump_transform(bounds,pose)
	var paragraph: TextParagraph = line.layout.paragraph
	var canvas := overlay.get_canvas_item()
	paragraph.draw_outline(canvas,JUMP_SHADOW,JUMP_STROKE,Color(JUMP_EDGE,pose.z*0.75))
	paragraph.draw_outline(canvas,Vector2.ZERO,JUMP_STROKE,Color(JUMP_EDGE,pose.z))
	paragraph.draw(canvas,Vector2.ZERO,Color(ink,pose.z))
	overlay.draw_set_transform(Vector2.ZERO)

func _draw_release() -> void:
	if not release.active() or release_layer.size.x <= 0.0: return
	if release.orbital():
		release.draw_orbit(release_layer,_release_optics(),image.size/Vector2(PIXEL_SCENE))
	elif argus != null and argus.visible:
		var dim := smoothstep(0.08,0.67,release.age)*(1.0-smoothstep(1.88,2.14,release.age))
		release_layer.draw_rect(Rect2(Vector2.ZERO,release_layer.size),Color(0.031,0.05,0.08,dim*0.52))
		var path := _release_pixels(argus.release_path())
		var wave := _release_pixels(argus.release_wave(release.age)) if release.boot_strength() > 0.0 else PackedVector2Array()
		release.draw_workshop(release_layer,path,wave)
	var title := release.title_strength()
	if title > 0.0:
		var label := str(live.model.name)+" · "+str(live.model.meaning.gloss)
		var start := Vector2(24.0,42.0)
		if event_strip.visible:
			var right := event_strip.occupied_rect().end-scene_area.position
			var label_width := heavy.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
			if right.x+24.0+label_width <= scene_area.size.x:
				start.x = right.x+12.0
			else:
				start.y = right.y+34.0
		release_layer.draw_string_outline(heavy,start,label,HORIZONTAL_ALIGNMENT_LEFT,-1,26,6,Color(BG,title))
		release_layer.draw_string(heavy,start,label,HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color(PALE,title))

func _release_pixels(points: PackedVector2Array) -> PackedVector2Array:
	for i in points.size():
		points[i] = image.position-scene_area.position+points[i]*image.size/Vector2(PIXEL_SCENE)
	return points

func _float_text(value: String, baseline: Vector2, font_size: int, ink: Color) -> void:
	overlay.draw_string_outline(heavy,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color("#101a22",ink.a))
	overlay.draw_string(heavy,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,ink)

func _set_jump_transform(bounds: Rect2, pose: Vector3) -> void:
	var origin := bounds.get_center()+Vector2(0,pose.y)-bounds.size*(pose.x*0.5)
	overlay.draw_set_transform(origin.round(),0.0,Vector2.ONE*pose.x)

func _draw_payout_word(value: String, baseline: Vector2, font_size: int, ink: Color) -> void:
	overlay.draw_string_outline(jump_font,baseline+JUMP_SHADOW,value,HORIZONTAL_ALIGNMENT_LEFT,-1,
		font_size,JUMP_STROKE,Color(JUMP_EDGE,ink.a*0.75))
	overlay.draw_string_outline(jump_font,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,-1,
		font_size,JUMP_STROKE,Color(JUMP_EDGE,ink.a))
	overlay.draw_string(jump_font,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,ink)

func _draw_payout(occupied: Array[Rect2]) -> void:
	var to := _scene_pixel(argus.funds_point()) if argus != null and argus.visible else _scene_pixel(world.funds_at)
	var elapsed := PAYOUT_LIFETIME-payout_age
	if elapsed < PAYOUT_ARRIVAL:
		var from := _scene_pixel(payout_source)
		if not from.is_finite() or not to.is_finite(): return
		var progress := elapsed/PAYOUT_ARRIVAL
		var arc := clampf(from.distance_to(to)*0.16,14.0,44.0)
		for i in range(3,-1,-1):
			var at := clampf(progress-i*0.075,0.0,1.0)
			var center := (from.lerp(to,smoothstep(0.0,1.0,at))-Vector2(0,sin(PI*at)*arc)).round()
			var extent := Vector2.ONE*(4-i)
			overlay.draw_rect(Rect2(center-extent*0.5,extent),Color(PALE if i == 0 else GOLD,1.0-i*0.21))
		return
	var settled := elapsed-PAYOUT_ARRIVAL
	if settled < 0.18 and to.is_finite():
		var fade := settled/0.18
		for i in 5:
			var ray := Vector2.from_angle(PI+i*PI/4.0)*Vector2(1.0,0.62)
			var glint := (to+ray*(4.0+fade*13.0)).round()
			overlay.draw_rect(Rect2(glint,Vector2(2,2)),Color(GOLD,1.0-fade))
	var bounds := _payout_bounds(to,payout_size,occupied)
	payout_occupied = _jump_reservation(bounds) if bounds.has_area() else Rect2()
	if not bounds.has_area(): return
	var pose := _jump_pose(settled,PAYOUT_LIFETIME-PAYOUT_ARRIVAL)
	_set_jump_transform(bounds,pose)
	var local_box := Rect2(Vector2.ZERO,payout_size)
	_draw_payout_word(PAYOUT_TAG,Vector2(0,_center_baseline(local_box,PAYOUT_TAG_PT,jump_font)),
		PAYOUT_TAG_PT,Color(PAYOUT_TAG_INK,pose.z))
	_draw_payout_word(payout_text,Vector2(payout_tag_width+PAYOUT_GAP,_center_baseline(local_box,PAYOUT_AMOUNT_PT,jump_font)),
		PAYOUT_AMOUNT_PT,Color(PAYOUT_INK,pose.z))
	overlay.draw_set_transform(Vector2.ZERO)

func _payout_bounds(anchor: Vector2, text_size: Vector2, occupied: Array[Rect2]) -> Rect2:
	var field := Rect2(Vector2.ZERO,overlay.size).grow(-8)
	var reservation := _jump_reservation(Rect2(Vector2.ZERO,text_size))
	var first := field.position-reservation.position
	var last := field.end-reservation.end
	if first.x > last.x or first.y > last.y: return Rect2()
	var corners: Array[Vector2] = []
	if anchor.is_finite():
		corners.append_array([
			anchor+Vector2(-text_size.x*0.5,-text_size.y-10),
			anchor+Vector2(14,-text_size.y-14),anchor+Vector2(-text_size.x-14,-text_size.y-14),
			anchor+Vector2(14,8),anchor+Vector2(-text_size.x-14,8),
			anchor+Vector2(14,-text_size.y-45),anchor+Vector2(-text_size.x-14,-text_size.y-45),
		])
	corners.append_array([
		last,Vector2(last.x,first.y),Vector2(first.x,last.y),first,
	])
	for corner: Vector2 in corners:
		var bounds := Rect2(corner.clamp(first,last).round(),text_size)
		var reserved := Rect2(bounds.position+reservation.position,reservation.size)
		if _callout_fits(reserved) and not occupied.any(func(other: Rect2): return other.intersects(reserved)):
			return bounds
	return Rect2()

func _feedback_anchor(rank: int, kind: String) -> Vector2:
	if argus != null and argus.visible:
		return argus.anchor(kind)
	if rank < 7:
		return Vector2(PIXEL_SCENE)*0.5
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

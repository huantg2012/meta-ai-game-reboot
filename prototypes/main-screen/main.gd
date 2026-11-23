extends Control

const Terrain := preload("res://terrain.gd")
const Incarnation := preload("res://incarnation.gd")
const Authority := preload("res://authority.gd")
const Hud := preload("res://hud.gd")
const ROUTE_KEYS := ["terrain", "incarnation", "authority"]

var _scales: Array
var _painters := [Terrain.new(), Incarnation.new(), Authority.new()]
var _hud := Hud.new()
var _route := 0
var _target := 0
var _clock := 0.0
var _idle := 0.0
var _action := -1
var _age := 0.0
var _playback: Dictionary
var _archive := false
var _capture_path := ""


func _ready() -> void:
	var loaded: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://samples.json"))
	if not loaded is Array or loaded.size() != 10:
		push_error("Run node prototypes/main-screen/build-samples.mjs")
		get_tree().quit(1)
		return
	_scales = loaded
	mouse_filter = Control.MOUSE_FILTER_STOP
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--capture":
		_capture_path = args[1]
		_capture.call_deferred()


func _process(delta: float) -> void:
	if not _capture_path.is_empty():
		return
	_clock += delta
	if _action == -1:
		_idle += delta
	else:
		_age += delta
		if _age > 3.0:
			_idle += delta
	queue_redraw()


func _draw() -> void:
	if _scales.is_empty():
		return
	var shot: Dictionary = _scales[_target]["base"] if _playback.is_empty() else _playback["before" if _age < Hud.impact(_action) else "after"]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2,2))
	var baseline: Dictionary = _scales[int(shot["level"])]["actions"][0]["before"]
	_painters[_route].render(self, shot, baseline, _clock, _action, _age)
	if _action == 4 and _age < 2.5:
		_transition(shot)
	draw_set_transform(Vector2.ZERO)
	_hud.fixtures = _scales
	_hud.shot = shot
	_hud.playback = _playback
	_hud.rank = int(shot["level"])
	_hud.route = _route
	_hud.action = _action
	_hud.age = _age
	_hud.float_cash = _idle * float(shot["revenue"]) / 60
	_hud.archive = _archive
	_hud.paint(self)


func _transition(shot: Dictionary) -> void:
	var t := clampf(_age / 2.5,0,1)
	var slit := 1-absf(_age-1.0)
	var speed := clampf(slit,0,1)
	var tone: Color = Hud.ROUTE_COLORS[_route]
	match _route:
		0:
			for i in range(18):
				var origin := Vector2(320,196)
				var edge := origin + Vector2.from_angle(TAU*i/18)*461
				draw_line(origin.lerp(edge,0.15+t*0.45),origin.lerp(edge,minf(1,0.49+t*0.5)),Color(tone,speed*0.63),2,false)
			draw_rect(Rect2(0,59,640,272),Color(tone,pow(speed,8)*0.72))
		1:
			var r := 265.0*(1.0-pow(speed,3))+6
			for i in range(4):
				draw_circle(Vector2(320,196),r+9*i,Color(tone,speed*(0.92-i*0.19)),false,2,false)
			draw_rect(Rect2(0,59,640,272),Color(tone,pow(speed,9)*0.62))
		_:
			var w := 320*pow(speed,4)
			draw_rect(Rect2(0,59,w,272),Color("#351a29"))
			draw_rect(Rect2(640-w,59,w,272),Color("#351a29"))
			draw_rect(Rect2(w,59,2,272),Color(tone,speed))
			draw_rect(Rect2(638-w,59,2,272),Color(tone,speed))
	if _age > 1.02:
		var accent := Color(tone,clampf((2.5-_age)*1.7,0,1))
		var nameplate: String = "L%02d    %s" % [int(shot["level"])+1,_scales[_target]["name"]]
		draw_rect(Rect2(178,76,284,35),Color("#101421dc"))
		draw_string(ThemeDB.fallback_font,Vector2(185,101),nameplate,HORIZONTAL_ALIGNMENT_CENTER,270,20,accent)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.keycode
	if key >= KEY_F1 and key <= KEY_F3:
		_switch(key-KEY_F1,_target)
	elif key >= KEY_1 and key <= KEY_5:
		_command(key-KEY_1)
	elif key == KEY_LEFT or key == KEY_RIGHT:
		_switch(_route,clampi(_target+(-1 if key==KEY_LEFT else 1),0,_scales.size()-1))
	elif key == KEY_TAB:
		_archive = not _archive
	elif key == KEY_ESCAPE:
		_archive = false


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	var p: Vector2 = event.position
	if Rect2(1000,665,280,35).has_point(p):
		_archive = not _archive
	elif Rect2(849,703,390,37).has_point(p):
		_switch(clampi(floori((p.x-849)/130),0,2),_target)
	elif Rect2(26,703,795,37).has_point(p):
		_command(clampi(floori((p.x-26)/159),0,4))
	elif Rect2(26,751,1230,49).has_point(p):
		_switch(_route,clampi(roundi((p.x-48)*9/1184),0,9))


func _get_tooltip(p: Vector2) -> String:
	if not _scales.is_empty() and Rect2(26,751,1230,49).has_point(p):
		var level := clampi(roundi((p.x-48)*9/1184),0,9)
		var model: Dictionary = _scales[level]
		return "L%02d  %s · %s" % [level+1,model["name"],model["meaning"]["gloss"]]
	return ""


func _switch(route: int, target: int) -> void:
	_route = route
	_target = target
	_action = -1
	_age = 0
	_idle = 0
	_playback = {}
	queue_redraw()


func _command(operation: int) -> void:
	if _archive:
		_archive = false
	if operation == 4:
		if _target+1 < _scales.size():
			_play(4,_target+1)
	else:
		_play(operation,_target)


func _play(operation: int, target: int) -> void:
	_target = target
	_action = operation
	_idle = 0
	_age = 0
	_playback = _scales[target]["release"] if operation == 4 else _scales[target]["actions"][operation]
	queue_redraw()


func _capture() -> void:
	if DirAccess.make_dir_recursive_absolute(_capture_path) != OK:
		get_tree().quit(1)
		return
	var examples := [[0,0,"expand"],[5,1,"derive"],[7,3,"research"],[9,4,"release"]]
	for route in range(ROUTE_KEYS.size()):
		for rank in range(_scales.size()):
			_clock = 1.21
			_switch(route,rank)
			if not await _save_frame("%s-%02d.png" % [ROUTE_KEYS[route],rank+1]):
				get_tree().quit(1)
				return
		for example: Array in examples:
			var folder := "%s-%s" % [ROUTE_KEYS[route],example[2]]
			if DirAccess.make_dir_recursive_absolute(_capture_path.path_join(folder)) != OK:
				get_tree().quit(1)
				return
			_play(example[1],example[0])
			for frame in range(24):
				_age = frame / 9.0
				_clock = 1.21 + _age
				queue_redraw()
				if not await _save_frame("%s/%02d.png" % [folder,frame]):
					get_tree().quit(1)
					return
	print("Captured 30 model scenes and 12 motion sequences.")
	get_tree().quit()


func _save_frame(file: String) -> bool:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	return not frame.is_empty() and frame.save_png(_capture_path.path_join(file)) == OK

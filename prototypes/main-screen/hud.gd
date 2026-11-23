extends RefCounted

const LIGHT := Color("#f7f0e1")
const QUIET := Color("#adb7c7")
const GROUND := Color("#101421")
const BLUE := Color("#85e8de")
const VIOLET := Color("#efbaff")
const GOLD := Color("#ffc787")
const RUST := Color("#f0937f")

const ROUTES := ["信号入世", "十相机神", "控制权易手"]
const ROUTE_COLORS := [BLUE, VIOLET, RUST]
const LABELS := ["余额", "收入 / 分钟", "付费人类", "付费 Agent", "智力", "总算力"]
const KEYS := ["cash", "revenue", "humans", "agents", "iq", "capacity"]
const POSITIONS := [251, 430, 612, 765, 914, 1069]
const ACTIONS := ["扩容", "接入", "增收", "研究", "进化"]
const ACTION_COLORS := [BLUE, VIOLET, GOLD, LIGHT, BLUE]

var canvas: Control
var fixtures: Array
var shot: Dictionary
var playback: Dictionary
var rank: int
var route: int
var action: int
var age: float
var float_cash: float
var archive: bool

var font: Font


func paint(surface: Control) -> void:
	canvas = surface
	if font == null:
		font = ThemeDB.fallback_font
	_header()
	_dock()
	if not playback.is_empty() and age < 3.7:
		_receipt()
	if archive:
		_dossier()


func _header() -> void:
	var tone: Color = ROUTE_COLORS[route]
	_box(0,0,1280,114,GROUND)
	_box(24,15,3,78,tone)
	_text(38,31,"L%02d   /   %s" % [rank+1, fixtures[rank]["meaning"]["gloss"]],15,tone)
	_text(35,67,fixtures[rank]["name"],31,LIGHT)
	_text(38,91,fixtures[rank]["scale"],16,QUIET)
	_box(224,24,1,64,Color("#394354"))
	for i in range(KEYS.size()):
		var key: String = KEYS[i]
		var x: int = POSITIONS[i]
		var value := _value(key)
		var color := [LIGHT,GOLD,BLUE,VIOLET,LIGHT,LIGHT][i] as Color
		_text(x,33,LABELS[i],15,QUIET)
		var delta := _delta(key)
		if absf(delta) > 0.01 and age > impact(action) and age < 2.1:
			color = (RUST if delta < 0 else GOLD).lerp(color,clampf((age-impact(action))/1.3,0,1)*0.74)
		_text(x,68,compact(value),25,color)
	_text(612,92,"候补  "+compact(float(shot["pending"])),14,QUIET)
	_text(1069,91,"空闲  "+compact(float(shot["free"])),14,BLUE)
	_text(914,91,"研究锁定  "+compact(float(shot["locked"])),14,GOLD if float(shot["locked"]) > 0 else QUIET)
	_compute_strip(1069,98,164,4)
	_box(0,113,1280,1,tone.darkened(0.54))
	_box(0,114,1280,4,GROUND)


func _compute_strip(x: float, y: float, w: float, h: float) -> void:
	var capacity := maxf(1,float(shot["capacity"]))
	var used := clampf(float(shot["used"])/capacity,0,1) * w
	var used_locked := clampf((float(shot["used"])+float(shot["locked"]))/capacity,0,1) * w
	_box(x,y,w,h,Color("#40586a"))
	_box(x,y,used,h,Color("#777eaf"))
	_box(x+used,y,used_locked-used,h,GOLD)


func _dock() -> void:
	var tone: Color = ROUTE_COLORS[route]
	_box(0,662,1280,138,GROUND)
	_box(0,662,1280,1,tone.darkened(0.61))
	_polygon([Vector2(0,656),Vector2(33,656),Vector2(42,662),Vector2(159,662),Vector2(159,664),Vector2(0,664)],tone)
	var blurb_key: String = ["terrain","body","power"][route]
	_text(26,690,fixtures[rank][blurb_key],16,LIGHT)
	_text(1015,690,"[TAB] 代号与完整读数",15,QUIET)
	for i in range(5):
		var x := 26+i*159.0
		var color: Color = ACTION_COLORS[i]
		var enabled := i != 4 or rank < fixtures.size()-1 or action == 4
		if not enabled:
			color = QUIET.darkened(0.50)
		var caption: String = ACTIONS[i]
		if i == 1 and rank >= 4:
			caption = "派生"
		_bracket(Rect2(x,703,150,37),color,enabled and action==i and age<3.7)
		_text(x+12,727,str(i+1),15,color)
		_text(x+37,728,caption,19,LIGHT if enabled else QUIET.darkened(0.50))
	for i in range(3):
		var x := 849 + 130.0 * i
		var color: Color = ROUTE_COLORS[i] if route == i else QUIET
		_notch(Rect2(x,704,124,36),color,route==i)
		_text(x+8,727,"F%d %s" % [i+1,ROUTES[i]],14,color)
	_box(26,755,1228,1,Color("#354054"))
	_box(48,769,1184,1,Color("#47536a"))
	for i in range(fixtures.size()):
		var x: float = 48+i*1184.0/(fixtures.size()-1)
		var primary := i == rank
		var color := tone if primary else QUIET.darkened(0.32)
		_box(x-3,766,7,7,color)
		if primary:
			_box(x-8,763,17,1,tone)
		_text(x-9,790,"%02d" % (i+1),14,color)


func _receipt() -> void:
	var settled := age >= impact(action)
	var color: Color = ACTION_COLORS[action]
	var x := 25.0
	var y := 595.0
	var text: String = playback["label"]
	_polygon([Vector2(x,y),Vector2(x+535,y),Vector2(x+554,y+18),Vector2(x+554,y+49),Vector2(x,y+49)],Color("#101421ed"))
	_box(x,y,3,49,color)
	_text(x+13,y+20,text,17,LIGHT)
	var details := PackedStringArray()
	if settled:
		for entry in [["capacity","算力"],["humans","人类"],["agents","Agent"],["pending","候补"],["revenue","收入/分"],["iq","智力"]]:
			var delta := _delta(entry[0])
			if absf(delta)>0.01 and details.size()<3:
				details.append("%s %s%s" % [entry[1],"+" if delta>0 else "−",compact(absf(delta))])
		if action == 3:
			details.append("研究算力已释放")
	else:
		details.append("研究占用算力" if action==3 else "结算中")
	_text(x+13,y+40,"  ·  ".join(details),14,color)


func _dossier() -> void:
	var model: Dictionary = fixtures[rank]
	var tone: Color = ROUTE_COLORS[route]
	_box(0,118,1280,544,Color("#0d111be8"))
	_box(251,150,777,474,GROUND)
	_box(251,150,777,3,tone)
	_text(278,180,"模型档案　L%02d　%s　%s" % [rank+1,model["name"],model["meaning"]["gloss"]],24,LIGHT)
	_text(278,220,model["meaning"]["origin"],17,QUIET)
	_text(278,247,model["meaning"]["connection"],17,LIGHT)
	_text(278,284,model["capability"],17,tone)
	_text(278,313,model["role"],17,QUIET)
	_text(278,340,model["power"],16,RUST)
	_box(278,358,722,1,Color("#444e63"))
	var entries := [["cash","余额"],["revenue","收入 / 分钟"],["humans","付费人类"],["agents","付费 Agent"],["pending","候补"],
		["capacity","总算力"],["used","服务占用"],["free","空闲算力"],["locked","研究锁定"],["iq","智力"]]
	for i in range(entries.size()):
		var x := 278 + (i%2)*373
		var y := 389+floori(i/2.0)*34
		var key: String = entries[i][0]
		_text(x,y,entries[i][1],15,QUIET)
		var n := _value(key)
		_text(x+108,y,"%.0f" % n if key in ["humans","agents","pending"] else "%.2f" % n,17,LIGHT)
	_text(278,561,"本代可达人口   "+compact(float(model["market"])),15,QUIET)
	_text(278,591,"[TAB] 返回　　[← / →] 切换代际",15,tone)


func _value(key: String) -> float:
	if key == "cash":
		return float(shot[key]) + float_cash
	return get_stat(shot,key)


func _delta(key: String) -> float:
	if playback.is_empty():
		return 0
	return get_stat(playback["after"],key)-get_stat(playback["before"],key)


static func get_stat(data: Dictionary, key: String) -> float:
	if key != "agents":
		return float(data[key])
	var value := 0.0
	for n: float in data["agents"]:
		value += n
	return value


static func impact(kind: int) -> float:
	return 1.0 if kind == 4 else 0.55 if kind == 3 else 0.24


static func compact(n: float) -> String:
	if n >= 1e16:
		return "%.2f 京" % (n / 1e16)
	if n >= 1e12:
		return "%.2f 万亿" % (n / 1e12)
	if n >= 1e8:
		return "%.2f 亿" % (n / 1e8)
	if n >= 1e4:
		return "%.2f 万" % (n / 1e4)
	return "%.0f" % n if is_equal_approx(n,roundf(n)) else "%.2f" % n


func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	canvas.draw_rect(Rect2(x,y,w,h),color)


func _text(x: float, y: float, caption: String, size: int, color: Color) -> void:
	canvas.draw_string(font, Vector2(x,y), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _polygon(points: Array[Vector2],color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array(points),color)


func _bracket(r: Rect2, color: Color, active: bool) -> void:
	var a := r.position
	var b := r.end
	_polygon([a,Vector2(b.x-10,a.y),Vector2(b.x,a.y+10),b,Vector2(a.x+9,b.y),Vector2(a.x,b.y-9)],color.darkened(0.77) if active else Color("#222a39"))
	_box(a.x,a.y,2,27,color)
	_box(b.x-16,b.y-2,16,2,color)


func _notch(r: Rect2, color: Color, active: bool) -> void:
	_box(r.position.x,r.position.y,r.size.x,r.size.y,color.darkened(0.80) if active else Color("#181e2b"))
	_box(r.position.x,r.end.y-2,r.size.x,2,color.darkened(0.11 if active else 0.47))

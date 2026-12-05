extends Control
## Two sizes of the same plated instrument. Only the displayed construction
## percentage is truncated; effect percentages still use their economic precision.
const Art = preload("res://ui/totem_insignia.gd")
const Pixels = preload("res://ui/menu_pixels.gd")
const Totems = preload("res://core/totems.gd")
var detailed := false
var _regular: Font
var _bold: Font
var _id := ""
var _count := -1
var _target := 0
var _strength := ""
var _active := false
var _percent := ""
var _phase := ""

func configure(expanded: bool, regular: Font, bold: Font) -> void:
	detailed = expanded
	_regular = regular
	_bold = bold
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0,79) if detailed else Vector2(138,36)

func present(row: Dictionary, count: int) -> void:
	if _id == row.id and count == _count and _active == row.active and _target == int(row.core_target): return
	_id = row.id
	_count = count
	_active = row.active
	_target = int(row.core_target)
	_strength = Totems.percent(row.strength)
	@warning_ignore("integer_division")
	_percent = "%d%%" % ((_count * 100) / _target)
	_phase = "主体构建" if _count < _target else ("主体落成" if _count == _target else "图腾扩建")
	tooltip_text = "%s · %s\n主设备 %d / %d 台　·　增益发挥 %s\n主体落成后可继续扩建，额外增益最高为额定增益的两成。" % [row.name,_phase,count,_target,_strength]
	queue_redraw()

func _draw() -> void:
	if _id.is_empty(): return
	var box := Rect2(Vector2.ZERO,size)
	Art.cut_plate(self,box,5,Art.BRONZE)
	Art.cut_plate(self,box.grow(-1),4,Art.FACE)
	var ink := Art.LIGHT if _count < _target else Art.VERDIGRIS
	var width := size.x
	if detailed:
		Art.seal(self,_id,Vector2(29,27),19)
		_text(Vector2(58,21),_phase if _active else "激活后进度",13,Art.GOLD,width-161)
		_text(Vector2(58,41),"%d / %d 台" % [_count,_target],15,Art.IVORY,width-151)
		_text(Vector2(width*0.52,39),_percent,30,ink,width*0.48-12,true)
		_scale_track(Rect2(11,50,width-22,6),24,ink)
		var stock := "距落成 %d 台" % (_target-_count) if _count < _target else "已扩建 %d 台" % (_count-_target)
		_text(Vector2(11,72),stock,12,Art.LIGHT,width*0.5-12)
		_text(Vector2(width*0.5,72),"增益发挥 "+_strength,12,Art.VERDIGRIS,width*0.5-11,true)
	else:
		Art.seal(self,_id,Vector2(19,18),14)
		_text(Vector2(39,18),"构建" if _count < _target else "扩建" if _count > _target else "落成",12,Art.GOLD,33)
		_text(Vector2(70,21),_percent,20,ink,width-77,true)
		_scale_track(Rect2(39,26,width-47,4),12,ink)

func _text(pos: Vector2, value: String, points: int, color: Color, width: float, right := false) -> void:
	var font := _bold if points >= 15 else _regular
	if points >= 20: font = Pixels.font()
	if font == null: font = get_theme_default_font()
	var pt := points
	while pt > 9 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x > width: pt -= 1
	draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT,width,pt,color)

func _scale_track(box: Rect2, divisions: int, ink: Color) -> void:
	var filled := clampf(float(_count)/_target,0,1)*divisions
	for i in divisions:
		var left := roundf(box.position.x+i*box.size.x/divisions)
		var right := roundf(box.position.x+(i+1)*box.size.x/divisions)-1
		var cell := Rect2(left,box.position.y,right-left,box.size.y)
		draw_rect(cell,Art.INSET)
		cell.size.x *= clampf(filled-i,0.0,1.0)
		if cell.size.x > 0.0:
			draw_rect(cell,ink.darkened(0.21))
			draw_rect(Rect2(cell.position,Vector2(cell.size.x,1)),ink)

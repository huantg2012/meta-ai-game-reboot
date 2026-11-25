extends Control
## Title, pause and save menus share a set of physical keys and keyboard navigation.

signal action(id: String)
signal slot_chosen(slot_id: String)
signal confirmed

const Key = preload("res://ui/menu_key.gd")
const BACKDROP := "res://ui/art/title-observatory.webp"
const PAPER := Color("#f0e5c8")
const BRASS := Color("#deb878")
const ENAMEL := Color("#182b30")

var _page := ""
var _title_background := true
var _art: Texture2D
var _sans := SystemFont.new()
var _display := SystemFont.new()
var _stack := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _archives := VBoxContainer.new()
var _message := Label.new()
var _notice := Label.new()
var _heading := ""
var _panel := Rect2()
var _wordmark := Vector2.ZERO
var _letter_unit := 5.0
var _keys: Array[Button] = []
var _preferred: Button


func _ready() -> void:
	name = "CompanyMenu"
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_sans.font_names = PackedStringArray(["PingFang SC","Microsoft YaHei","Noto Sans CJK SC","sans-serif"])
	_sans.font_weight = 550
	_display.font_names = PackedStringArray(["Songti SC","Noto Serif CJK SC","Source Han Serif SC","SimSun","serif"])
	_display.font_weight = 800
	_art = _load_cover()
	add_child(_stack)
	_stack.mouse_filter = MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.focus_mode = FOCUS_NONE
	add_child(_scroll)
	_scroll.add_child(_archives)
	_archives.size_flags_horizontal = SIZE_EXPAND_FILL
	_archives.add_theme_constant_override("separation",5)
	Key.style_scrollbar(_scroll.get_v_scroll_bar())
	for caption in [_message,_notice]:
		add_child(caption)
		caption.mouse_filter = MOUSE_FILTER_IGNORE
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.add_theme_font_override("font",_sans)
		caption.add_theme_font_size_override("font_size",17)
		caption.add_theme_color_override("font_color",PAPER)
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var notice_style := StyleBoxFlat.new()
	notice_style.bg_color = Color("#23383c")
	notice_style.border_color = BRASS
	notice_style.border_width_bottom = 2
	_notice.add_theme_stylebox_override("normal",notice_style)
	_notice.hide()
	resized.connect(_layout)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_layout()
	)


func _load_cover() -> Texture2D:
	if FileAccess.file_exists(BACKDROP):
		var picture := Image.new()
		if picture.load_webp_from_buffer(FileAccess.get_file_as_bytes(BACKDROP)) == OK:
			return ImageTexture.create_from_image(picture)
	if ResourceLoader.exists(BACKDROP):
		return load(BACKDROP) as Texture2D
	return null


func show_title(can_continue: bool, can_load := true) -> void:
	_title_background = true
	_begin("title","Model or Die")
	if can_continue:
		_add_action("continue","继续游戏")
	_add_action("new","新游戏")
	if not can_continue:
		_add_action("continue","继续游戏",false)
	_add_action("load","读取存档",can_load)
	_add_action("quit","退出游戏")
	_finish_layout()


func show_pause(can_save := true, can_load := true) -> void:
	_title_background = false
	_begin("pause","游戏暂停")
	_add_action("resume","继续游戏")
	_add_action("save","保存游戏",can_save)
	_add_action("load","读取存档",can_load)
	_add_action("title","返回标题")
	_add_action("quit","退出游戏")
	_finish_layout()


func show_choices(title: String, slots: Array) -> void:
	_title_background = false
	show_slots(title, slots)


func show_overlay_confirm(title: String, message: String, confirm_label: String) -> void:
	_title_background = false
	show_confirm(title, message, confirm_label)


func show_slots(title: String, slots: Array) -> void:
	_begin("slots",title)
	for item: Dictionary in slots:
		var slot_id := str(item.id)
		var row := _key(_archives, str(item.get("glyph","slot")), str(item.title), not bool(item.get("disabled",false)), str(item.get("detail","")))
		row.name = "Slot_" + slot_id
		row.pressed.connect(func() -> void: slot_chosen.emit(slot_id))
		row.custom_minimum_size.y = 65
	if slots.is_empty():
		_message.text = "还没有存档"
		_message.show()
	_add_action("back","返回")
	_finish_layout()


func show_confirm(title: String, message: String, confirm_label: String) -> void:
	_begin("confirm",title)
	_message.text = message
	_message.show()
	var accept := _key(_stack,"confirm",confirm_label,true)
	accept.pressed.connect(func() -> void: confirmed.emit())
	_preferred = _add_action("back","取消")
	_finish_layout()


func show_notice(message: String) -> void:
	_notice.text = message
	_notice.visible = not message.is_empty()
	_layout()


func _begin(page: String, heading: String) -> void:
	show()
	_page = page
	_heading = heading
	_keys.clear()
	_preferred = null
	for box in [_archives,_stack]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_scroll.visible = page == "slots"
	_scroll.scroll_vertical = 0
	_message.hide()
	_notice.hide()


func _add_action(id: String, caption: String, enabled := true) -> Button:
	var button := _key(_stack,id,caption,enabled)
	button.pressed.connect(func() -> void: action.emit(id))
	return button


func _key(box: VBoxContainer, id: String, caption: String, enabled: bool, detail := "") -> Button:
	var button := Key.new()
	button.name = id.to_pascal_case()
	button.clip_text = true
	box.add_child(button)
	button.setup(id,caption,_sans,detail)
	button.disabled = not enabled
	if enabled:
		_keys.append(button)
		if _preferred == null:
			_preferred = button
	else:
		button.focus_mode = FOCUS_NONE
		button.mouse_default_cursor_shape = CURSOR_ARROW
	return button


func _finish_layout() -> void:
	_layout()
	for i in _keys.size():
		var prev := _keys[i].get_path_to(_keys[posmod(i-1,_keys.size())])
		var next := _keys[i].get_path_to(_keys[(i+1)%_keys.size()])
		_keys[i].focus_neighbor_top = prev
		_keys[i].focus_previous = prev
		_keys[i].focus_neighbor_bottom = next
		_keys[i].focus_next = next
	if _preferred != null:
		_preferred.grab_focus()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _page.is_empty():
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		get_viewport().set_input_as_handled()
		if not event.echo and _page != "title":
			action.emit("back")


func _layout() -> void:
	if not is_node_ready() or _page.is_empty():
		return
	var w := size.x
	var h := size.y
	var compact := h < 580
	var key_height := 40.0 if compact else 47.0
	var gap := 5.0 if compact else 6.0
	_stack.add_theme_constant_override("separation",int(gap))
	for button in _stack.get_children():
		button.custom_minimum_size.y = key_height
		button.compact = compact
	var stack_h := key_height*_stack.get_child_count()+gap*maxi(0,_stack.get_child_count()-1)
	if _page == "title":
		var left := roundf(clampf(w*0.071,30.0,140.0))
		var key_width := roundf(clampf(w*0.222,208.0,294.0))
		_letter_unit = clampf(minf(w*0.00455,h*0.008),3.4,6.0)
		var heading_h := 26.0*_letter_unit + (21.0 if compact else 33.0)
		var top := roundf((h-heading_h-stack_h)*0.48)
		_wordmark = Vector2(left,top)
		_stack.position = Vector2(left,roundf(top+heading_h))
		_stack.size = Vector2(key_width,stack_h)
	else:
		var width := minf(w-40.0,328.0 if _page == "pause" else 508.0)
		var inset := 26.0 if compact else 33.0
		var head_h := 69.0 if compact else 87.0
		var body_h := stack_h
		if _page == "slots":
			body_h += minf(maxf(_archives.get_child_count()*70.0,65.0),h-2*inset-head_h-stack_h-55.0) + 16.0
		elif _page == "confirm":
			body_h += 72
		var height := head_h+body_h+inset
		_panel = Rect2(((size-Vector2(width,height))*0.5).round(),Vector2(width,height))
		var body := _panel.position+Vector2(inset,head_h)
		var body_width := width-2*inset
		var body_top_h := body_h-stack_h
		_scroll.position = body
		_scroll.size = Vector2(body_width,maxf(0.0,body_top_h-16.0))
		_message.position = body
		_message.size = Vector2(body_width,body_top_h-3)
		_stack.position = body+Vector2(0,body_top_h)
		_stack.size = Vector2(body_width,stack_h)
	var notice_width := minf(w-40,480)
	_notice.position = Vector2(roundf((w-notice_width)*0.5),8)
	_notice.size = Vector2(notice_width,36)
	queue_redraw()


func _draw() -> void:
	if _page.is_empty():
		return
	if _title_background:
		_draw_cover()
	if _page == "title":
		_wordmark_draw()
	else:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#081419b9" if _title_background else "#081419b0"))
		_draw_panel()


func _draw_cover() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#1d3139"))
	if _art != null:
		# Keep the broad right-hand subject in frame on a narrower desktop.
		var source := _art.get_size()
		var factor := maxf(size.x/source.x,size.y/source.y)
		var region_size := size/factor
		var region := Rect2((source-region_size)*Vector2(0.80,0.48),region_size)
		draw_texture_rect_region(_art,Rect2(Vector2.ZERO,size),region)
	var edge := size.x * 0.59
	var wash := Color("#0a171ed9")
	var clear := Color(wash,0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(edge,0),Vector2(edge,size.y),Vector2(0,size.y)]),PackedColorArray([wash,clear,clear,wash]))


# Broad faces and a few stepped shoulders keep the lockup legible even before
# the eye picks up the copper depth. Each mask is a single cast letter.
const LETTERS := {
	"M": ["##.........##","###.......###","####.....####","#####...#####","######.######","###.#####.###","###..###..###","###...#...###","###.......###","###.......###","###.......###","###.......###"],
	"O": ["..#######..",".#########.","###########","###.....###","###.....###","###.....###","###.....###","###.....###","###.....###","###########",".#########.","..#######.."],
	"D": ["########...","#########..","##########.","###....####","###.....###","###.....###","###.....###","###.....###","###....####","##########.","#########..","########..."],
	"E": ["##########","##########","###.......","###.......","###.......","########..","########..","###.......","###.......","###.......","##########","##########"],
	"L": ["###.....","###.....","###.....","###.....","###.....","###.....","###.....","###.....","###.....","###.....","########","########"],
	"I": ["#######","#######","..###..","..###..","..###..","..###..","..###..","..###..","..###..","..###..","#######","#######"],
}


func _wordmark_draw() -> void:
	draw_set_transform(_wordmark,0,Vector2.ONE*_letter_unit)
	_cast_word("MODEL",Vector2.ZERO)
	_cast_word("DIE",Vector2(17.0,14.2))
	# The conjunction sits on a small copper package between the two outcomes.
	var package := Rect2(0,16.8,13.4,7.6)
	for column in 4:
		var pin_x := 1.7+column*2.8
		draw_rect(Rect2(pin_x,package.position.y-0.7,1.4,9.0),Color("#c2aa82"))
	draw_rect(Rect2(package.position+Vector2(0.4,0.5),package.size),Color("#574836"))
	draw_rect(package,Color("#b58250"))
	draw_rect(Rect2(package.position+Vector2(0.35,0.35),package.size-Vector2(0.7,0.7)),Color("#d6ac71"))
	var origin := package.position+Vector2(2.2,2.0)
	var mask := [".##..#.##","#..#.##..","#..#.#...","#..#.#...",".##..#..."]
	for y in mask.size():
		for x in mask[y].length():
			if mask[y][x] == "#":
				draw_rect(Rect2(origin+Vector2(x*0.96,y*0.82),Vector2(1.0,0.85)),ENAMEL)
	draw_set_transform(Vector2.ZERO)


func _cast_word(word: String, origin: Vector2) -> void:
	var depth := Vector2(0.5,0.78)
	for offset in [depth, depth*0.48, Vector2.ZERO]:
		var offset_v: Vector2 = offset
		var ink := Color("#806951") if offset_v == depth else Color("#b89e75")
		if offset_v == Vector2.ZERO:
			ink = PAPER
		var x := origin.x+offset_v.x
		for letter in word:
			var rows: Array = LETTERS[letter]
			for y in rows.size():
				var row: String = rows[y]
				var col := 0
				while col < row.length():
					var a := row.find("#",col)
					if a < 0:
						break
					var b := row.find(".",a)
					if b < 0:
						b = row.length()
					draw_rect(Rect2(x+a,origin.y+offset_v.y+y,b-a,1.01),ink)
					col = b
			x += rows[0].length()+1.55


func _draw_panel() -> void:
	var a := _panel.position
	var b := _panel.end
	Key.draw_plate(self,_panel)
	var inset := _stack.position.x-a.x
	var pt := 29 if size.y < 580 else 32
	draw_string(_display,Vector2(a.x+inset,a.y+17+_display.get_ascent(pt)),_heading,HORIZONTAL_ALIGNMENT_LEFT,_panel.size.x-2*inset,pt,PAPER)
	var rule_y := a.y+(55 if size.y < 580 else 70)
	draw_line(Vector2(a.x+inset,rule_y),Vector2(b.x-inset,rule_y),Color("#4b6263"))

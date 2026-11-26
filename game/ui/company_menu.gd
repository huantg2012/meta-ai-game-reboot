extends Control
## Title, pause and save views share one pixel grid and the same keyboard navigation.

signal action(id: String)
signal slot_chosen(slot_id: String)
signal confirmed

const Key = preload("res://ui/menu_key.gd")
const Pixels = preload("res://ui/menu_pixels.gd")
const BACKDROP := "res://ui/art/title-observatory.webp"
const PAPER := Color("#f0e5c8")
const BRASS := Color("#deb878")
const PANEL := Color("#102328")
const FRAME := Color("#526863")
const ARCHIVE_ROW_HEIGHT := 64
const ARCHIVE_ROW_GAP := 8
const ARCHIVE_FOOTER_GAP := 16

var _page := ""
var _title_background := true
var _art: Texture2D
var _typeface: Font
var _stack := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _archives := VBoxContainer.new()
var _message := Label.new()
var _notice := Label.new()
var _heading := ""
var _panel := Rect2()
var _wordmark := Vector2.ZERO
var _letter_unit := 4.0
var _keys: Array[Button] = []
var _preferred: Button


func _ready() -> void:
	name = "CompanyMenu"
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_typeface = Pixels.font()
	_art = _load_cover()
	add_child(_stack)
	_stack.mouse_filter = MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.focus_mode = FOCUS_NONE
	add_child(_scroll)
	_scroll.add_child(_archives)
	_archives.size_flags_horizontal = SIZE_EXPAND_FILL
	_archives.add_theme_constant_override("separation",ARCHIVE_ROW_GAP)
	Key.style_scrollbar(_scroll.get_v_scroll_bar())
	for caption in [_message,_notice]:
		add_child(caption)
		caption.mouse_filter = MOUSE_FILTER_IGNORE
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.add_theme_font_override("font",_typeface)
		caption.add_theme_font_size_override("font_size",Pixels.BODY_SIZE)
		caption.add_theme_color_override("font_color",PAPER)
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var notice_style := StyleBoxFlat.new()
	notice_style.bg_color = PANEL
	notice_style.anti_aliasing = false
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


func show_pause(can_load: bool, can_use_session_actions: bool, playtest: bool) -> void:
	_title_background = false
	_begin("pause","游戏暂停")
	_add_action("resume","继续游戏")
	_add_action("save","保存游戏")
	_add_action("load","读取存档",can_load)
	_add_action("opening","重看开场",can_use_session_actions)
	_add_action("restart","重开试玩" if playtest else "重开游戏",can_use_session_actions)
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
		row.custom_minimum_size.y = ARCHIVE_ROW_HEIGHT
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
	button.setup(id,caption,_typeface,detail)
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
	var compact := h < 620
	var pause_menu := _page == "pause"
	var row_h := 44 if compact else 46
	var gap := (12 if compact else 14) if pause_menu else (8 if compact else 10)
	_stack.add_theme_constant_override("separation",gap)
	for button in _stack.get_children():
		button.custom_minimum_size.y = row_h
		button.compact = compact
	var stack_h := row_h*_stack.get_child_count()+gap*maxi(0,_stack.get_child_count()-1)
	if _page == "title":
		var left := Pixels.snap(clampf(w*0.071,32.0,140.0))
		var width := Pixels.snap(clampf(w*0.21,200.0,280.0))
		_letter_unit = Pixels.GRID * (3 if w >= 1540 and h >= 800 else 2)
		var heading_h := 27*_letter_unit+(32 if compact else 36)
		# In a taller crop the lit console moves under the lower title line.
		var top := Pixels.snap(minf((h-heading_h-stack_h)*0.46,w*0.17))
		_wordmark = Vector2(left,top)
		_stack.position = Vector2(left,top+heading_h)
		_stack.size = Vector2(width,stack_h)
	else:
		var width := Pixels.snap(minf(w-32,328 if pause_menu else 480))
		var inset := 24 if pause_menu else 22
		var head_h := 72 if pause_menu else 64
		var body_width := width-2*inset
		var content_h := 0.0
		if _page == "slots":
			var row_count := _archives.get_child_count()
			var natural := maxf(44.0,ARCHIVE_ROW_HEIGHT*row_count+ARCHIVE_ROW_GAP*maxi(0,row_count-1))
			var available := h-head_h-stack_h-inset-ARCHIVE_FOOTER_GAP-48.0
			content_h = Pixels.snap(minf(natural,maxf(0.0,available)))+ARCHIVE_FOOTER_GAP
		elif _page == "confirm":
			var bounds := _typeface.get_multiline_string_size(_message.text,HORIZONTAL_ALIGNMENT_LEFT,body_width,Pixels.BODY_SIZE)
			content_h = Pixels.snap(maxf(bounds.y,32)+16)
		var extent := Vector2(width,head_h+content_h+stack_h+inset)
		_panel = Rect2(Pixels.point((size-extent)*0.5),extent)
		var body := _panel.position+Vector2(inset,head_h)
		_scroll.position = body
		_scroll.size = Vector2(body_width,maxf(0,content_h-ARCHIVE_FOOTER_GAP))
		_message.position = body
		_message.size = Vector2(body_width,maxf(0,content_h-4))
		_stack.position = body+Vector2(0,content_h)
		_stack.size = Vector2(body_width,stack_h)
	var notice_width := Pixels.snap(minf(w-32,600))
	_notice.position = Vector2(Pixels.snap((w-notice_width)*0.5),8)
	_notice.size = Vector2(notice_width,52)
	queue_redraw()


func _draw() -> void:
	if _page.is_empty():
		return
	if _title_background:
		_draw_cover()
	if _page == "title":
		_wordmark_draw()
	else:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#081419a8" if _title_background else "#08141999"))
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

# The counters and spacing are cut directly into the letter masks. The only
# scale choices are integer multiples of the same pixel used by a focused row.
const LETTERS := {
	"M": ["###.......###", "####.....####", "#####...#####", "##.###.###.##",
		"##..#####..##", "##...###...##", "##....#....##", "##.........##",
		"##.........##", "##.........##", "##.........##", "##.........##"],
	"O": ["..#######..", ".#########.", "###.....###", "##.......##",
		"##.......##", "##.......##", "##.......##", "##.......##",
		"##.......##", "###.....###", ".#########.", "..#######.."],
	"D": ["########...", "#########..", "##.....###.", "##......###",
		"##.......##", "##.......##", "##.......##", "##.......##",
		"##......###", "##.....###.", "#########..", "########..."],
	"E": ["##########", "##########", "##........", "##........",
		"##........", "########..", "########..", "##........",
		"##........", "##........", "##########", "##########"],
	"L": ["##.......", "##.......", "##.......", "##.......",
		"##.......", "##.......", "##.......", "##.......",
		"##.......", "##.......", "#########", "#########"],
	"I": ["######", "######", "..##..", "..##..", "..##..", "..##..",
		"..##..", "..##..", "..##..", "..##..", "######", "######"],
	"o": [".###.", "##.##", "#...#", "#...#", "##.##", ".###."],
	"r": ["#.###", "###..", "##...", "#....", "#....", "#...."],
}


func _wordmark_draw() -> void:
	_word("MODEL",Vector2i.ZERO,3,PAPER)
	_word("or",Vector2i(0,18),2,BRASS)
	# The D in DIE shares the O's column on the first line.
	_word("DIE",Vector2i(16,15),3,PAPER)


func _word(word: String, start: Vector2i, gap: int, ink: Color) -> void:
	var left := start.x
	for ch in word:
		var rows: Array = LETTERS[ch]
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
				var pos := _wordmark+Vector2(left+a,start.y+y)*_letter_unit
				draw_rect(Rect2(pos,Vector2(b-a,1)*_letter_unit),ink)
				col = b
		left += rows[0].length()+gap


func _draw_panel() -> void:
	var a := _panel.position
	var b := _panel.end
	draw_rect(Rect2(a+Vector2(4,0),_panel.size-Vector2(8,0)),PANEL)
	draw_rect(Rect2(a+Vector2(0,4),_panel.size-Vector2(0,8)),PANEL)
	draw_rect(Rect2(a+Vector2(4,0),Vector2(_panel.size.x-8,Pixels.GRID)),FRAME)

	var icon := a+Vector2(24,24)
	var text_x := a.x+50
	match _page:
		"pause":
			draw_rect(Rect2(icon,Vector2(4,16)),BRASS)
			draw_rect(Rect2(icon+Vector2(8,0),Vector2(4,16)),BRASS)
		"slots":
			draw_rect(Rect2(icon,Vector2(16,4)),BRASS)
			draw_rect(Rect2(icon+Vector2(0,8),Vector2(12,4)),BRASS)
		"confirm":
			draw_rect(Rect2(icon+Vector2(4,0),Vector2(4,10)),BRASS)
			draw_rect(Rect2(icon+Vector2(4,14),Vector2(4,4)),BRASS)
	var width := b.x-text_x-12
	var point_size := Pixels.LABEL_SIZE
	if _typeface.get_string_size(_heading,HORIZONTAL_ALIGNMENT_LEFT,-1,point_size).x > width:
		point_size = Pixels.BODY_SIZE
	var baseline := Pixels.snap(a.y+16+_typeface.get_ascent(point_size))
	draw_string(_typeface,Vector2(text_x,baseline),_heading,HORIZONTAL_ALIGNMENT_LEFT,width,point_size,PAPER)

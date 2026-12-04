extends Control
## Collapsible event list within the workshop viewport.

signal layout_changed
signal choice_requested(event: String, choice: String)

const Feed = preload("res://preview/event_feed.gd")
const EventText = preload("res://core/world_event_text.gd")
const Icons = preload("res://preview/studio_icons.gd")
const Palette = preload("res://ui/event_palette.gd")
const Impact = Palette.World.Impact
const CARD_FACE := Color("#1b3039")
const CARD_COPY := Color("#dedfd8")
const CARD_TITLE := Color("#f4ecd9")
const CLOCK_INK := Color("#e0ded1")
const INDICATOR_SIZE := 25
const INDICATOR_GAP := 7
const GLYPHS := ["research", "evolve", "system", "system"]
const WORLD_GLYPHS := ["system", "income", "event_risk", "research", "event_clock"]
const MARGIN := 12.0
const TAG_SIZE := Vector2(136, 26)
const CARD_GAP := 6.0
const URGENT_SECONDS := 45.0

class CardFlash extends Control:
	var ink: Color
	var animation: Tween
	var phase := 1.0:
		set(value):
			phase = value
			queue_redraw()

	func strike(color: Color, duration: float) -> void:
		if animation != null: animation.kill()
		ink = color
		phase = 0.0
		show()
		animation = create_tween()
		animation.tween_property(self, "phase", 1.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		animation.tween_callback(hide)

	func _draw() -> void:
		var strength := 1.0 - smoothstep(0.15, 1.0, phase)
		var edge := Color(ink, strength*0.95)
		var sweep := roundf(lerpf(0.0, size.x, phase))
		draw_rect(Rect2(0, 0, size.x, size.y), Color(ink, strength*0.19))
		draw_rect(Rect2(maxf(0, sweep-18), 0, minf(sweep,18), size.y), Color(ink, strength*0.34))
		draw_rect(Rect2(minf(sweep, size.x-2), 0, 2, size.y), edge)
		for corner: Vector2 in [Vector2.ZERO, Vector2(size.x-19, size.y-2)]:
			draw_rect(Rect2(corner, Vector2(19,2)), edge)

var _toggle := Button.new()
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _font: Font
var _heavy: Font
var _expanded := true
var _occupied := Rect2()
var _revision := -1
var _generation := -1
var _actions_only := true
var _game_time := 0.0
var _cards: Dictionary = {}
var _open_card := ""
var _ending: Array[PanelContainer] = []
var _header_flash := CardFlash.new()
var _effect_inset := StyleBoxEmpty.new()


func build(font: Font, heavy: Font) -> void:
	_font = _card_font(font)
	_heavy = _card_font(heavy)
	_effect_inset.set_content_margin(SIDE_LEFT, INDICATOR_SIZE+INDICATOR_GAP)
	mouse_filter = MOUSE_FILTER_IGNORE
	_toggle.name = "EventListToggle"
	_toggle.text = "事件列表 0   ▾"
	_toggle.toggle_mode = true
	_toggle.set_pressed_no_signal(true)
	_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_toggle.add_theme_font_override("font", heavy)
	_toggle.add_theme_font_size_override("font_size", 14)
	_toggle.add_theme_color_override("font_color", Color("#c9d8d8"))
	_toggle.add_theme_stylebox_override("normal", _box(Color("#20343a"), Vector2(9, 3)))
	_toggle.add_theme_stylebox_override("hover", _box(Color("#294851"), Vector2(9, 3)))
	_toggle.add_theme_stylebox_override("hover_pressed", _box(Color("#29454c"), Vector2(9, 3)))
	_toggle.add_theme_stylebox_override("pressed", _box(Color("#233a41"), Vector2(9, 3)))
	_toggle.add_theme_stylebox_override("focus", _focus_box(Color("#7d9b9d")))
	_toggle.toggled.connect(_set_expanded)
	add_child(_toggle)
	_header_flash.mouse_filter = MOUSE_FILTER_IGNORE
	_toggle.add_child(_header_flash)
	_header_flash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_header_flash.hide()

	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = true
	_scroll.clip_contents = true
	add_child(_scroll)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", CARD_GAP)
	_scroll.add_child(_list)
	_list.minimum_size_changed.connect(_fit)
	var bar := _scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 5
	bar.add_theme_stylebox_override("scroll", _box(Color("#15242b"), Vector2(2, 0)))
	var handle := _box(Color("#607e7e"), Vector2(2, 5))
	for name: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(name, handle)
	visibility_changed.connect(_fit)
	hide()


func layout(field: Rect2) -> void:
	position = field.position + Vector2.ONE * MARGIN
	var available := (field.size - Vector2.ONE * MARGIN * 2.0).max(Vector2.ZERO)
	size = Vector2(floorf(minf(clampf(field.size.x * 0.3, 214.0, 222.0), available.x)), available.y)
	_fit()


func occupied_rect() -> Rect2:
	return _occupied


func card_count() -> int:
	return _cards.size()


func _set_expanded(expanded: bool) -> void:
	_expanded = expanded
	_fit()


func sync(feed: Feed, game_time: float, actions_only := true) -> void:
	if actions_only != _actions_only:
		_actions_only = actions_only
		_revision = -1
	_game_time = game_time
	var play_effects := _generation == feed.generation and is_visible_in_tree()
	if _generation != feed.generation:
		_generation = feed.generation
		_open_card = ""
		_header_flash.hide()
		for ending: PanelContainer in _ending.duplicate():
			_remove_ending(ending)
	if _revision != feed.revision:
		var bar := _scroll.get_v_scroll_bar()
		var following := _scroll.visible and bar.value >= bar.max_value - bar.page - 8.0
		var removed := _cards.keys()
		var added := false
		var focus := get_viewport().gui_get_focus_owner()
		var replaced_focus := false
		for index in feed.notices.size():
			var notice := feed.notices[index]
			var key: String = notice.key
			var entry: Dictionary = _cards.get(key, {})
			var is_new := entry.is_empty()
			var old_receipt: String = entry.get("receipt_key", "")
			var old_position := -1
			var has_timer: bool = not notice.timer.is_empty()
			if not entry.is_empty() and (entry.tone != notice.tone or entry.tags != notice.tags or entry.has("clock") != has_timer):
				if is_instance_valid(focus) and entry.panel.is_ancestor_of(focus):
					replaced_focus = true
				old_position = entry.panel.get_index()
				_remove_card(key)
				entry = {}
			if entry.is_empty():
				entry = _card(notice, feed)
				_cards[key] = entry
				_list.add_child(entry.panel)
				if old_position >= 0: _list.move_child(entry.panel, old_position)
				added = added or is_new
			removed.erase(key)
			if entry.title.text != notice.title: entry.title.text = notice.title
			if entry.detail.text != notice.detail: entry.detail.text = notice.detail
			entry.detail.visible = not notice.detail.is_empty()
			entry.timer = notice.timer
			var receipt: String = notice.world.get("receipt_key", "")
			if key == _open_card and not has_timer and not receipt.is_empty() and receipt != old_receipt:
				_open_card = ""
			if entry.has("offer"): _sync_world_card(key, entry, notice.world)
			entry.receipt_key = receipt
			if play_effects and notice.source == Feed.Source.WORLD:
				if not receipt.is_empty() and receipt != old_receipt:
					_announce(entry, false)
				elif is_new:
					_announce(entry, true)
			if _ending.is_empty() and entry.panel.get_index() != index:
				_list.move_child(entry.panel, index)
		for key: String in removed:
			if is_instance_valid(focus) and _cards[key].panel.is_ancestor_of(focus):
				replaced_focus = true
			var old: Dictionary = _cards[key]
			var retire: bool = play_effects and old.has("offer") and not old.timer.is_empty()
			var position_in_list: int = old.panel.get_index()
			var on_screen: bool = _scroll.visible and _scroll.get_global_rect().intersects(old.panel.get_global_rect())
			_remove_card(key)
			if retire: _end_card(old, position_in_list, on_screen)
			if key == _open_card: _open_card = ""
		_revision = feed.revision
		_fit()
		if replaced_focus and _toggle.is_visible_in_tree() and not is_instance_valid(get_viewport().gui_get_focus_owner()):
			_toggle.grab_focus()
		if added and following:
			_follow_latest.call_deferred()
	for entry: Dictionary in _cards.values():
		if not entry.has("clock"):
			continue
		var remaining := maxf(0.0, float(entry.timer.end) - game_time)
		var time := EventText.clock(remaining)
		if entry.clock.text != time: entry.clock.text = time
		entry.progress.visible = entry.clock.visible and entry.timer.has("start")
		if entry.progress.visible:
			var duration := maxf(0.001, float(entry.timer.end) - float(entry.timer.start))
			entry.progress.value = clampf(remaining / duration, 0.0, 1.0)
		var tint := CLOCK_INK
		if entry.clock.visible and remaining <= URGENT_SECONDS:
			var pulse := 0.15 + 0.2 * (1.0 + sin(fmod(Time.get_ticks_msec(), 1200.0) * TAU / 1200.0))
			tint = Palette.ACCENTS[Palette.Tone.WARNING].lerp(Color("#fff0cb"), pulse)
		if entry.clock.get_theme_color("font_color") != tint: entry.clock.add_theme_color_override("font_color", tint)
		if entry.has("deliveries"):
			var lines := PackedStringArray()
			for delivery: Dictionary in entry.scheduled:
				var wait := EventText.clock(float(delivery.due) - game_time)
				lines.append("%s 后 · %s" % [wait, EventText.outcome(delivery.action.op, float(delivery.amount))])
			_set_text(entry.deliveries, "待到账\n" + "\n".join(lines) if not lines.is_empty() else "")
			if not lines.is_empty():
				var next: Dictionary = entry.scheduled[0]
				_set_text(entry.brief_delivery, "待到账 · "+EventText.outcome(next.action.op, float(next.amount)))
			else:
				_set_text(entry.brief_delivery, "")
			_show_delivery(entry)


func _remove_card(key: String) -> void:
	var panel: Control = _cards[key].panel
	_list.remove_child(panel)
	panel.queue_free()
	_cards.erase(key)


func _announce(entry: Dictionary, entering: bool) -> void:
	var tone: int = entry.tone
	var ink: Color = Palette.ACCENTS[tone] if entering or tone == Palette.Tone.RISK else Color("#e9d9a6")
	_header_flash.strike(ink, 0.55)
	if not _expanded: return
	entry.flash.strike(ink, 0.48 if entering else 0.70)
	var copy: Control = entry.copy
	copy.modulate.a = 0.58 if entering else 0.70
	copy.create_tween().tween_property(copy, "modulate:a", 1.0, 0.22)


func _end_card(entry: Dictionary, index: int, on_screen: bool) -> void:
	var ink := Color("#adbec3")
	_header_flash.strike(ink, 0.50)
	if not on_screen: return
	var ending := PanelContainer.new()
	ending.mouse_filter = MOUSE_FILTER_IGNORE
	ending.add_theme_stylebox_override("panel", _card_face())
	var content := _card_body(ending)
	var heading := HBoxContainer.new()
	heading.mouse_filter = MOUSE_FILTER_IGNORE
	heading.add_theme_constant_override("separation", INDICATOR_GAP)
	heading.add_child(_indicator(entry.glyph, ink))
	content.add_child(heading)
	var captions := VBoxContainer.new()
	captions.mouse_filter = MOUSE_FILTER_IGNORE
	captions.size_flags_horizontal = SIZE_EXPAND_FILL
	captions.add_theme_constant_override("separation", 1)
	heading.add_child(captions)
	var status := _label("已结束", 11, ink, _heavy)
	var title := _label(entry.title.text, 14, CARD_COPY, _heavy)
	_limit(title, true)
	captions.add_child(status)
	captions.add_child(title)
	var flash := _make_flash(ending)
	_ending.append(ending)
	_list.add_child(ending)
	_list.move_child(ending, mini(index, _list.get_child_count()-1))
	flash.strike(ink, 0.60)
	var tween := ending.create_tween()
	tween.tween_interval(0.58)
	tween.tween_property(ending, "modulate:a", 0.0, 0.26)
	tween.tween_callback(_remove_ending.bind(ending))


func _remove_ending(ending: PanelContainer) -> void:
	if not _ending.has(ending): return
	_ending.erase(ending)
	_list.remove_child(ending)
	ending.queue_free()
	_fit()


func _fit() -> void:
	_toggle.size = Vector2(minf(TAG_SIZE.x, size.x), TAG_SIZE.y)
	var caption := "事件列表 %d   %s" % [card_count(), "▾" if _expanded else "▸"]
	if _toggle.text != caption: _toggle.text = caption
	_scroll.position = Vector2(0.0, TAG_SIZE.y + CARD_GAP)
	var available := maxf(0.0, size.y - _scroll.position.y)
	var content := _list.get_combined_minimum_size().y
	_scroll.visible = _expanded and (card_count() > 0 or not _ending.is_empty()) and available > 0.0
	_scroll.size = Vector2(size.x, minf(available, content))
	# The list can use all available height without intercepting clicks in the blank part of the scene.
	var bounds := _toggle.size
	if _scroll.visible:
		bounds = Vector2(size.x, _scroll.position.y + _scroll.size.y)
	var next := Rect2(position, bounds) if visible else Rect2()
	if next != _occupied:
		_occupied = next
		layout_changed.emit()


func _follow_latest() -> void:
	_scroll.scroll_vertical = roundi(_scroll.get_v_scroll_bar().max_value)


func _card(notice: Dictionary, feed: Feed) -> Dictionary:
	var color: Color = Palette.ACCENTS[notice.tone]
	var card := PanelContainer.new()
	card.mouse_filter = MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", _card_face())

	var body := VBoxContainer.new()
	body.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 0)
	card.add_child(body)
	var copy := _card_body(body)
	var identity := HBoxContainer.new()
	identity.mouse_filter = MOUSE_FILTER_IGNORE
	identity.add_theme_constant_override("separation", INDICATOR_GAP)
	copy.add_child(identity)
	var glyph: String = WORLD_GLYPHS[notice.tone] if notice.source == Feed.Source.WORLD else GLYPHS[notice.source]
	if notice.tags.has("待履约"): glyph = "lock"
	identity.add_child(_indicator(glyph, color))
	var captions := VBoxContainer.new()
	captions.mouse_filter = MOUSE_FILTER_IGNORE
	captions.size_flags_horizontal = SIZE_EXPAND_FILL
	captions.add_theme_constant_override("separation", 1)
	identity.add_child(captions)
	var header := HBoxContainer.new()
	header.mouse_filter = MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 4)
	captions.add_child(header)

	var tags := HBoxContainer.new()
	tags.mouse_filter = MOUSE_FILTER_IGNORE
	tags.size_flags_horizontal = SIZE_EXPAND_FILL
	tags.add_theme_constant_override("separation", 2)
	header.add_child(tags)
	for caption: String in notice.tags:
		if tags.get_child_count() > 0:
			tags.add_child(_label("·", 11, Color("#8c9d9c"), _heavy))
		tags.add_child(_label(caption, 11, Palette.ACCENTS[notice.tags[caption]], _heavy))
	var headline := HBoxContainer.new()
	headline.mouse_filter = MOUSE_FILTER_IGNORE
	headline.add_theme_constant_override("separation", 4)
	captions.add_child(headline)
	var title := _label(notice.title, 14, CARD_TITLE, _heavy)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	var detail := _label(notice.detail, 12, CARD_COPY, _font, true)
	if notice.source == Feed.Source.WORLD:
		_limit(title, true)
		_limit(detail, true)
	else:
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	headline.add_child(title)
	copy.add_child(detail)
	var entry := {"panel":card, "copy":body, "tags":notice.tags, "title":title, "detail":detail,
		"tone":notice.tone, "glyph":glyph}

	if not notice.timer.is_empty():
		var clock := _label("", 12, CLOCK_INK, _heavy)
		clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		header.add_child(clock)
		var progress := ProgressBar.new()
		progress.show_percentage = false
		progress.max_value = 1.0
		progress.step = 0.0
		progress.custom_minimum_size.y = 2.0
		progress.mouse_filter = MOUSE_FILTER_IGNORE
		progress.add_theme_stylebox_override("background", _box(Color("#344e54"), Vector2.ZERO))
		progress.add_theme_stylebox_override("fill", _box(color, Vector2.ZERO))
		body.add_child(progress)
		entry.merge({"clock":clock, "progress":progress})
	elif notice.dismissible:
		header.add_child(_dismiss_button(notice.key, color, feed))
	if notice.source == Feed.Source.WORLD:
		var losses := _label("", 12, Palette.ACCENTS[Palette.Tone.RISK], _heavy, true)
		var gains := _label("", 12, Palette.ACCENTS[Palette.Tone.OPPORTUNITY], _heavy, true)
		var story := _label("", 12, Color("#a7bab6"), _font, true)
		var action_hint := _label("", 12, CARD_COPY, _font, true)
		var guidance := _label("", 13, CARD_COPY, _font, true)
		var progress_text := _label("", 13, Color("#ffce87"), _heavy, true)
		var receipts := _label("", 13, CARD_COPY, _font, true)
		var brief_receipt := _label("", 12, Color("#e8d6a7"), _heavy)
		var deliveries := _label("", 13, Color("#b1ccdc"), _font, true)
		var brief_delivery := _label("", 12, Color("#b1ccdc"), _heavy)
		var offer := _header_button("ViewEventOffer", _toggle_details.bind(notice.key))
		var details := _header_button("ViewEventDetails", _toggle_details.bind(notice.key))
		headline.add_child(offer)
		headline.add_child(details)
		var options := VBoxContainer.new()
		options.add_theme_constant_override("separation", 6)
		var response := _label("", 13, CARD_COPY, _font, true)
		var error := _label("", 13, Palette.ACCENTS[Palette.Tone.RISK], _font, true)
		for control: Control in [action_hint, losses, gains, progress_text, brief_receipt, brief_delivery, guidance, response, options, receipts, deliveries, story, error]:
			control.hide()
			copy.add_child(control)
		entry.merge({"contract_progress":progress_text, "receipts":receipts, "deliveries":deliveries,
			"offer":offer, "details":details, "options":options, "response":response, "error":error, "choices":{}, "scheduled":[],
			"losses":losses, "gains":gains, "story":story, "action_hint":action_hint, "guidance":guidance, "preview_lines":[],
			"brief_receipt":brief_receipt, "brief_delivery":brief_delivery})
	entry.flash = _make_flash(card)
	return entry


func show_choice_error(key: String, text: String) -> void:
	if _cards.has(key) and _cards[key].has("error"):
		_set_text(_cards[key].error, text)


func _toggle_details(key: String) -> void:
	var previous := _open_card
	_open_card = "" if previous == key else key
	if _cards.has(previous): _set_card_visibility(previous, _cards[previous])
	if _cards.has(_open_card): _set_card_visibility(_open_card, _cards[_open_card])


func _set_card_visibility(key: String, entry: Dictionary) -> void:
	var expanded := _open_card == key
	entry.expanded = expanded
	var has_choices: bool = not entry.choices.is_empty()
	entry.options.visible = expanded and has_choices
	entry.offer.visible = has_choices
	entry.offer.text = "收起 ▴" if expanded else "报价 ▾"
	if _actions_only and not expanded:
		entry.offer.text = "选择方案 ▾" if entry.choices.size() > 1 else "查看报价 ▾"
	entry.details.visible = not has_choices and _has_details(entry)
	entry.details.text = "收起 ▴" if expanded else "详情 ▾"
	var brief := not expanded and not _actions_only
	var effects: Array = entry.effect_lines + entry.preview_lines if brief else entry.effect_lines
	_set_effect_group(entry.losses, "减益", effects, Impact.RISK, brief)
	_set_effect_group(entry.gains, "增益", effects, Impact.OPPORTUNITY, brief)
	_limit(entry.title, brief)
	for label: Label in [entry.detail, entry.losses, entry.gains, entry.contract_progress, entry.guidance]:
		_limit(label, brief)
	for label: Label in [entry.losses, entry.gains, entry.contract_progress]:
		if brief:
			label.add_theme_stylebox_override("normal", _effect_inset)
		else:
			label.remove_theme_stylebox_override("normal")
	entry.contract_progress.visible = (expanded or brief) and not entry.contract_progress.text.is_empty()
	entry.losses.visible = (expanded or brief) and not entry.losses.text.is_empty()
	entry.gains.visible = (expanded or brief and not entry.contract_progress.visible) and not entry.gains.text.is_empty()
	entry.detail.visible = (brief or expanded and not has_choices) and effects.is_empty() \
		and entry.receipts.text.is_empty() and not entry.detail.text.is_empty()
	entry.guidance.visible = (expanded or brief and entry.purchase_only) and not entry.guidance.text.is_empty()
	entry.action_hint.visible = _actions_only and not expanded and not entry.action_hint.text.is_empty()
	entry.story.visible = expanded and not entry.story.text.is_empty()
	entry.response.visible = expanded and not entry.response.text.is_empty() and entry.response.text != entry.guidance.text
	entry.receipts.visible = expanded and not entry.receipts.text.is_empty()
	if _actions_only and not expanded: entry.error.hide()
	_show_delivery(entry)


static func _has_details(entry: Dictionary) -> bool:
	for label: Label in [entry.story, entry.detail, entry.guidance, entry.response, entry.receipts]:
		if not label.text.is_empty(): return true
	return not entry.scheduled.is_empty() or not entry.effect_lines.is_empty()


func _show_delivery(entry: Dictionary) -> void:
	var en_route: bool = not entry.scheduled.is_empty()
	entry.deliveries.visible = entry.expanded and en_route
	entry.brief_delivery.visible = not _actions_only and not entry.expanded and en_route
	entry.brief_receipt.visible = not _actions_only and not entry.expanded and not en_route and not entry.contract_progress.visible \
		and not entry.brief_receipt.text.is_empty()


func _sync_world_card(key: String, entry: Dictionary, world: Dictionary) -> void:
	entry.purchase_only = world.get("purchase_only", false)
	if entry.has("clock"): entry.clock.visible = _actions_only or not entry.purchase_only
	_set_text(entry.contract_progress, world.get("progress", ""))
	var receipts: PackedStringArray = world.get("receipts", PackedStringArray())
	_set_text(entry.receipts, "\n".join(receipts))
	var brief := receipts[-1] if not receipts.is_empty() else ""
	var status: String = world.get("status", "")
	if not status.is_empty() and not brief.begins_with(status): brief = status+" · "+brief
	_set_text(entry.brief_receipt, brief)
	_limit(entry.brief_receipt, true)
	_limit(entry.brief_delivery, true)
	entry.scheduled = world.get("deliveries", [])
	_set_text(entry.response, world.get("response", ""))
	var story: String = world.get("story", "")
	_set_text(entry.story, "背景 · "+story if not story.is_empty() else "")
	_set_text(entry.guidance, world.get("guidance", ""))
	entry.effect_lines = world.get("effect_lines", [])
	if _actions_only and entry.purchase_only:
		entry.effect_lines = entry.effect_lines.duplicate()
		for effect: Dictionary in world.get("purchase_effects", []):
			entry.effect_lines.append({"impact":effect.impact, "text":"购入后，" + str(effect.text)})
	entry.preview_lines = []
	var options: Array = world.get("choices", [])
	var hint: String = world.get("action_hint", "")
	if entry.purchase_only: hint = "前往采购单顶部购买"
	elif options.size() == 1: hint = options[0].title
	_set_text(entry.action_hint, hint)
	var removed: Array = entry.choices.keys()
	for option: Dictionary in options:
		var id: String = option.id
		var choice: Dictionary = entry.choices.get(id, {})
		if choice.is_empty():
			var group := VBoxContainer.new()
			group.add_theme_constant_override("separation", 3)
			var rule := HSeparator.new()
			var button := _action_button("EventChoice_" + id)
			var price := _label("", 13, Color("#ffce87"), _heavy, true)
			var effects := _label("", 13, CARD_COPY, _font, true)
			var losses := _label("", 13, Palette.ACCENTS[Palette.Tone.RISK], _font, true)
			var gains := _label("", 13, Palette.ACCENTS[Palette.Tone.OPPORTUNITY], _font, true)
			var reason := _label("", 13, Palette.ACCENTS[Palette.Tone.RISK], _font, true)
			button.pressed.connect(choice_requested.emit.bind(key, id))
			for control: Control in [rule, price, losses, gains, effects, reason, button]: group.add_child(control)
			entry.options.add_child(group)
			choice = {"group":group, "button":button, "price":price, "effects":effects, "reason":reason, "losses":losses, "gains":gains}
			entry.choices[id] = choice
		removed.erase(id)
		choice.button.text = option.title
		choice.button.disabled = not option.available
		_set_text(choice.price, "支出 ¥" + EventText.quantity(option.cost) if option.cost > 0 else "免费")
		var lines: Array = option.effect_lines
		_set_effect_group(choice.losses, "减益", lines, Impact.RISK)
		_set_effect_group(choice.gains, "增益", lines, Impact.OPPORTUNITY)
		_set_text(choice.effects, EventText.effect_group(lines, Impact.NEUTRAL))
		if not _actions_only:
			var first_gain := lines.find_custom(func(line: Dictionary) -> bool: return line.impact == Impact.OPPORTUNITY)
			if first_gain >= 0:
				entry.preview_lines.append(lines[first_gain])
			for line: Dictionary in lines:
				if line.impact == Impact.RISK:
					entry.preview_lines.append(line)
		_set_text(choice.reason, "未满足 · " + option.missing if not option.missing.is_empty() else "")
	for id: String in removed:
		var group: Control = entry.choices[id].group
		entry.options.remove_child(group)
		group.queue_free()
		entry.choices.erase(id)
	_set_card_visibility(key, entry)


static func _set_effect_group(label: Label, title: String, effects: Array, impact: int, brief := false) -> void:
	var text := ""
	if brief:
		for effect: Dictionary in effects:
			if effect.impact == impact:
				text = effect.get("brief", effect.text)
				break
	else:
		text = EventText.effect_group(effects, impact)
	_set_text(label, title + " · " + text if not text.is_empty() else "")


static func _limit(label: Label, brief: bool) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_OFF if brief else TextServer.AUTOWRAP_WORD_SMART
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if brief else TextServer.OVERRUN_NO_TRIMMING


func _header_button(node_name: String, action: Callable) -> Button:
	var button := _action_button(node_name)
	button.custom_minimum_size.y = 16
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", Color("#acc2c1"))
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", _box(Color("#36565d"), Vector2.ZERO))
	button.add_theme_stylebox_override("pressed", _box(Color("#27434b"), Vector2.ZERO))
	button.pressed.connect(action)
	return button


static func _card_face() -> StyleBoxFlat:
	var face := _box(CARD_FACE, Vector2.ZERO)
	face.border_color = Color("#425960")
	face.border_width_top = 1
	face.shadow_color = Color("#071419a0")
	face.shadow_size = 2
	face.shadow_offset = Vector2(0,1)
	return face


static func _card_body(parent: Control) -> VBoxContainer:
	var inset := MarginContainer.new()
	inset.mouse_filter = MOUSE_FILTER_IGNORE
	inset.add_theme_constant_override("margin_left", 8)
	inset.add_theme_constant_override("margin_right", 8)
	inset.add_theme_constant_override("margin_top", 5)
	inset.add_theme_constant_override("margin_bottom", 5)
	parent.add_child(inset)
	var content := VBoxContainer.new()
	content.mouse_filter = MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 2)
	inset.add_child(content)
	return content


static func _indicator(glyph: String, tint: Color) -> Control:
	var lamp := Control.new()
	lamp.mouse_filter = MOUSE_FILTER_IGNORE
	lamp.custom_minimum_size = Vector2(INDICATOR_SIZE,INDICATOR_SIZE)
	lamp.size_flags_vertical = SIZE_SHRINK_CENTER
	lamp.draw.connect(func() -> void:
		lamp.draw_rect(Rect2(0,0,25,25), Color("#40565d"))
		lamp.draw_rect(Rect2(1,1,23,23), Color("#0e1e25"))
		lamp.draw_rect(Rect2(1,23,23,1), tint.darkened(0.15))
		Icons.stamp(lamp, Vector2(4,6), glyph, 1, tint, tint.darkened(0.42), tint.lightened(0.19)))
	return lamp


static func _card_font(base: Font) -> FontVariation:
	var typeface := FontVariation.new()
	typeface.base_font = base
	typeface.spacing_top = -2
	typeface.spacing_bottom = -2
	return typeface


static func _make_flash(parent: Control) -> CardFlash:
	var flash := CardFlash.new()
	flash.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(flash)
	flash.hide()
	return flash


func _action_button(node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size.y = 26
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_override("font", _heavy)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color("#ceede2"))
	button.add_theme_color_override("font_disabled_color", Color("#9faead"))
	button.add_theme_stylebox_override("normal", _box(Color("#304a4d"), Vector2(6, 4)))
	button.add_theme_stylebox_override("hover", _box(Color("#3c6061"), Vector2(6, 4)))
	button.add_theme_stylebox_override("pressed", _box(Color("#264047"), Vector2(6, 4)))
	button.add_theme_stylebox_override("disabled", _box(Color("#293b42"), Vector2(6, 4)))
	button.add_theme_stylebox_override("focus", _focus_box(Color("#9bc7bb")))
	return button


static func _set_text(label: Label, text: String) -> void:
	if label.text != text: label.text = text
	label.visible = not text.is_empty()


func _dismiss_button(key: String, color: Color, feed: Feed) -> Button:
	var button := Button.new()
	button.name = "Dismiss"
	button.text = "×"
	button.custom_minimum_size = Vector2(24, 22)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", _heavy)
	button.add_theme_font_size_override("font_size", 18)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(state, color)
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", _box(Color(color, 0.16), Vector2.ZERO))
	button.add_theme_stylebox_override("pressed", _box(Color(color, 0.25), Vector2.ZERO))
	button.add_theme_stylebox_override("focus", _focus_box(color))
	button.pressed.connect(func() -> void:
		feed.dismiss(key)
		sync(feed, _game_time, _actions_only))
	return button


static func _label(text: String, pixels: int, color: Color, font: Font, wrap := false) -> Label:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.text = text
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func _focus_box(color: Color) -> StyleBoxFlat:
	var box := _box(Color.TRANSPARENT, Vector2.ZERO)
	box.border_color = color
	box.set_border_width_all(1)
	return box


static func _box(color: Color, padding: Vector2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	box.corner_detail = 1
	box.set_content_margin(SIDE_LEFT, padding.x)
	box.set_content_margin(SIDE_RIGHT, padding.x)
	box.set_content_margin(SIDE_TOP, padding.y)
	box.set_content_margin(SIDE_BOTTOM, padding.y)
	return box

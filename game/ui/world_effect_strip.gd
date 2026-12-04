extends Control
## Finite event modifiers beneath the totem badges. Only live economic terms have HUD metadata.
const World = preload("res://core/world_events.gd")
const TotemStrip = preload("res://ui/totem_effect_strip.gd")
const Sheet = preload("res://preview/order_sheet.gd")
const GLYPHS := {
	"price":"price_tag", "duration":"research", "lock":"lock", "acquisition":"market",
	"human_revenue":"income", "agent_revenue":"agent", "agent_yield":"wallet",
	"split":"rack", "delay":"event_clock",
}
const CELL := 36
const GAP := 4
const HEADER := 20
var _heading := Label.new()
var _badges := {}
var _area := Rect2()
var _below := 0.0
var make_tooltip: Callable

func build(font: Font) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading.text = "限时事件"
	_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_heading.add_theme_font_override("font", font)
	_heading.add_theme_font_size_override("font_size", 13)
	_heading.add_theme_color_override("font_color", Color("#efc685"))
	_heading.add_theme_color_override("font_outline_color", Color("#14282d"))
	_heading.add_theme_constant_override("outline_size", 4)
	add_child(_heading)
	hide()

func sync(events: Array, now: float, area: Rect2, below: float) -> void:
	var present := {}
	var changed := false
	for event: Dictionary in events:
		for line: Dictionary in event.effect_lines:
			if not line.has("hud") or float(line.hud.until) <= now: continue
			var key := "%s/%d" % [event.key, line.hud.slot]
			present[key] = true
			var badge: TimedBadge = _badges.get(key)
			if badge == null:
				badge = TimedBadge.new()
				badge.make_tooltip = make_tooltip
				add_child(badge)
				_badges[key] = badge
				changed = true
			badge.sync(event.title, line, now)
	for key: String in _badges.keys():
		if present.has(key): continue
		var old: TimedBadge = _badges[key]
		remove_child(old)
		old.queue_free()
		_badges.erase(key)
		changed = true
	visible = not _badges.is_empty()
	if not visible: return
	# Reflow when a badge is added or removed, or when the row above moves.
	if changed or _area != area or _below != below:
		_layout(area, below)

func _layout(area: Rect2, below: float) -> void:
	var count := _badges.size()
	_area = area
	_below = below
	var columns := clampi(floori((area.size.x * 0.44 + GAP) / (CELL + GAP)), 1, count)
	var rows := ceili(float(count) / columns)
	size = Vector2(maxf(_heading.get_minimum_size().x, columns * (CELL + GAP) - GAP),
		HEADER + rows * (CELL + GAP) - GAP)
	position = Vector2(area.end.x - 12 - size.x, area.position.y + 12 + below).round()
	_heading.size = Vector2(size.x, HEADER)
	var i := 0
	for badge: TimedBadge in _badges.values():
		var in_row := mini(columns, count - (i / columns) * columns)
		badge.position = Vector2(size.x - (in_row - i % columns) * (CELL + GAP) + GAP,
			HEADER + (i / columns) * (CELL + GAP))
		i += 1

class TimedBadge extends TotemStrip.Badge:
	var _summary := ""
	var _remaining := -1
	var _tip: Sheet.TooltipCard

	func sync(source: String, line: Dictionary, now: float) -> void:
		var icon: String = GLYPHS[line.hud.op]
		var benefit: bool = line.impact == World.Impact.OPPORTUNITY
		if glyph != icon or beneficial != benefit:
			glyph = icon
			beneficial = benefit
			queue_redraw()
		var summary := "%s · %s\n%s" % [source, "限时增益" if benefit else "限时减益",
			line.hud.get("detail", line.text)]
		var seconds := ceili(float(line.hud.until) - now)
		if seconds == _remaining and _summary == summary: return
		_summary = summary
		_remaining = seconds
		if tooltip_text != source: tooltip_text = source
		if is_instance_valid(_tip): _tip.description.text = _description()

	func _description() -> String:
		return "%s\n剩余 %s" % [_summary, World.Text.clock(_remaining)]

	func _make_custom_tooltip(_for_text: String) -> Control:
		_tip = make_tooltip.call(_description())
		return _tip

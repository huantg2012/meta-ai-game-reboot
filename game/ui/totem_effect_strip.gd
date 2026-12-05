extends HBoxContainer
## Persistent workshop HUD for the economic effects of the active monument.
const Totems = preload("res://core/totems.gd")
const Icons = preload("res://preview/studio_icons.gd")

const ATTRIBUTE_ICONS := {
	"research_speed":"research", "research_price":"price_tag", "research_lock":"lock", "hardware_price":"rack",
	"recruitment_amount":"market", "recruitment_price":"price_tag", "human_revenue":"income", "event_churn":"departure",
}

var _active := ""
var _count := -1
var _readout: Label
var _area := Rect2()
var make_tooltip: Callable

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	hide()

func layout(area: Rect2) -> void:
	_area = area
	reset_size()
	position = Vector2(area.end.x - size.x - 12, area.position.y + 12).round()

func sync(row: Dictionary, count: int) -> void:
	var active := str(row.get("id", ""))
	if active == _active and count == _count: return
	if active != _active:
		for badge in get_children():
			remove_child(badge)
			badge.queue_free()
		_active = active
		visible = not row.is_empty()
		if visible:
			_readout = Label.new()
			_readout.mouse_filter = Control.MOUSE_FILTER_STOP
			_readout.add_theme_color_override("font_color", Color("#efc685"))
			_readout.add_theme_constant_override("outline_size", 4)
			add_child(_readout)
			for key: String in Totems.MODELS[active].factors:
				var badge := Badge.new()
				badge.name = key
				badge.glyph = ATTRIBUTE_ICONS[key]
				badge.beneficial = (Totems.factor(active, key) > 1.0) == (key in Totems.HIGHER_IS_BETTER)
				badge.make_tooltip = make_tooltip
				add_child(badge)
	_count = count
	if not visible: return
	var target := int(row.core_target)
	_readout.visible = target > 0
	if target > 0:
		_readout.text = ("构建 " if count < target else "落成 " if count == target else "扩建 ") + Totems.percent(float(count) / target)
		_readout.tooltip_text = "%s　%d / %d 台\n增益发挥 %s　·　代价固定" % [row.name, count, target, Totems.percent(row.strength)]
	for key: String in Totems.MODELS[active].factors:
		var badge := get_node(key) as Badge
		badge.tooltip_text = "%s · %s\n%s%s" % [row.name, "增益" if badge.beneficial else "减益",
			Totems.LABELS[key], Totems.effect_change(active, key, row.strength)]
	layout(_area)

class Badge extends Control:
	var glyph: String
	var beneficial: bool
	var make_tooltip: Callable

	func _init() -> void:
		custom_minimum_size = Vector2(36, 36)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _make_custom_tooltip(for_text: String) -> Control:
		return make_tooltip.call(for_text)

	func _draw() -> void:
		var accent := Color("#91e3c5") if beneficial else Color("#ffac94")
		var dark := Color("#152b30") if beneficial else Color("#33282c")
		var rim := dark.lerp(accent, 0.5)
		if get_viewport().gui_get_hovered_control() == self: rim = accent
		draw_rect(Rect2(0, 0, 36, 36), dark)
		draw_rect(Rect2(0, 0, 36, 36), rim, false, 1)
		Icons.stamp(self, Vector2(3, 4), glyph, 2, accent, dark.lightened(0.24), Color("#f4ead7"))
		# The corner tab marks benefit or harm even when colour is unavailable.
		draw_rect(Rect2(24, 24, 12, 12), dark)
		var tip := 25 if beneficial else 32
		var direction := 1 if beneficial else -1
		for i in 4:
			draw_rect(Rect2(29-i, tip+direction*i, 2+2*i, 1), accent)
		draw_rect(Rect2(28, 29 if beneficial else 26, 4, 3), accent)

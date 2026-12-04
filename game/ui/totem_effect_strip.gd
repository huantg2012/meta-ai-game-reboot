extends HBoxContainer
## Persistent workshop HUD for the economic effects of the active monument.
const Totems = preload("res://core/totems.gd")
const Icons = preload("res://preview/studio_icons.gd")

# Pair each economic attribute with its pictogram and the direction that benefits the player.
const ATTRIBUTES := {
	"research_speed": ["research", true],
	"research_price": ["price_tag", false],
	"research_lock": ["lock", false],
	"hardware_price": ["rack", false],
	"recruitment_amount": ["market", true],
	"recruitment_price": ["price_tag", false],
	"human_revenue": ["income", true],
	"event_churn": ["departure", false],
}

var _active := ""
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

func sync(active: String) -> void:
	if active == _active: return
	_active = active
	for badge in get_children():
		remove_child(badge)
		badge.queue_free()
	visible = Totems.MODELS.has(active)
	if not visible: return
	for key: String in Totems.MODELS[active].factors:
		var attribute: Array = ATTRIBUTES[key]
		var badge := Badge.new()
		badge.name = key
		badge.glyph = attribute[0]
		badge.beneficial = (Totems.factor(active, key) > 1.0) == bool(attribute[1])
		badge.tooltip_text = "%s · %s\n%s%s" % [Totems.MODELS[active].name,
			"增益" if badge.beneficial else "减益", Totems.LABELS[key], Totems.effect_change(active, key)]
		badge.make_tooltip = make_tooltip
		add_child(badge)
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

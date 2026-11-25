extends Control
## The scroll surface supplies details for future rows, which have no purchase button.

var describe: Callable
var tooltip_font: Font


func _get_tooltip(at_position: Vector2) -> String:
	return describe.call(at_position) if describe.is_valid() else ""


func _make_custom_tooltip(for_text: String) -> Control:
	var panel := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#20343a")
	paper.border_color = Color("#6b8b80")
	paper.border_width_left = 2
	paper.border_width_top = 1
	paper.shadow_color = Color("#09181bab")
	paper.shadow_size = 3
	paper.shadow_offset = Vector2(2, 3)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		paper.set_content_margin(side,10.0)
	panel.add_theme_stylebox_override("panel",paper)
	var description := Label.new()
	description.custom_minimum_size.x = 262.0
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_override("font",tooltip_font)
	description.add_theme_font_size_override("font_size",15)
	description.add_theme_color_override("font_color",Color("#eee2c6"))
	description.text = for_text
	panel.add_child(description)
	return panel


class TooltipButton extends Button:
	var make_tooltip: Callable

	func _make_custom_tooltip(for_text: String) -> Control:
		return make_tooltip.call(for_text)

extends RefCounted
## Pixel grid for menu artwork and shared type settings.

const GRID := 2.0
const LABEL_SIZE := 28
const BODY_SIZE := 24
const FONT_PATH := "res://ui/fonts/fusion/fusion-pixel-12px-proportional-zh_hans.otf.woff2"

static var _font: FontFile


static func font() -> FontFile:
	if _font == null:
		# A checkout can have import metadata before Godot builds the font cache.
		if FileAccess.file_exists(FONT_PATH):
			_font = FontFile.new()
			_font.data = FileAccess.get_file_as_bytes(FONT_PATH)
		else:
			_font = load(FONT_PATH) as FontFile
		# Rasterize glyphs at the window's scale to preserve one-pixel strokes.
		_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.oversampling = 0.0
		_font.keep_rounding_remainders = false
	return _font


static func snap(value: float) -> float:
	return snappedf(value, GRID)


static func point(value: Vector2) -> Vector2:
	return value.snapped(Vector2.ONE * GRID)

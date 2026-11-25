extends RefCounted
## The menu uses two layout units for each source pixel in its lettering and sprites.

const GRID := 2.0
const BODY_SIZE := 24
const FONT_PATH := "res://ui/fonts/fusion/fusion-pixel-12px-proportional-zh_hans.otf.woff2"

static var _font: FontFile


static func font() -> FontFile:
	if _font == null:
		if ResourceLoader.exists(FONT_PATH):
			_font = load(FONT_PATH) as FontFile
		else:
			# Source checkouts also run before Godot has built the import cache.
			_font = FontFile.new()
			_font.data = FileAccess.get_file_as_bytes(FONT_PATH)
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.oversampling = 1.0
		_font.keep_rounding_remainders = false
	return _font


static func snap(value: float) -> float:
	return snappedf(value, GRID)


static func point(value: Vector2) -> Vector2:
	return value.snapped(Vector2.ONE * GRID)

extends TextureRect
## Give stills and motion plates the same framing and dissolve.
var _video: VideoStreamPlayer


func _ready() -> void:
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func present(path: String) -> void:
	clear()
	# Direct launches from a source checkout may precede the editor's import pass.
	# Exported games load the imported texture or stream through ResourceLoader.
	if path.get_extension() == "webp" and FileAccess.file_exists(path):
		var source := Image.new()
		if source.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			texture = ImageTexture.create_from_image(source)
			return
	var media := ResourceLoader.load(path)
	if media is Texture2D:
		texture = media
	elif media is VideoStream:
		_video = VideoStreamPlayer.new()
		_video.expand = true
		_video.mouse_filter = MOUSE_FILTER_IGNORE
		# Only its decoded texture is drawn, through this plate.
		_video.hide()
		add_child(_video)
		_video.stream = media
		_video.play()
		texture = _video.get_video_texture()


func reserve_caption_space(view: Vector2, caption_height: float) -> void:
	# In a taller window the letterbox can hold the captions below the picture.
	if texture == null or texture.get_width() <= 0:
		offset_bottom = 0
		return
	var picture_height := view.x * texture.get_height() / texture.get_width()
	offset_bottom = -clampf(view.y - picture_height, 0.0, caption_height)


func is_motion() -> bool:
	return _video != null


func hold(on: bool) -> void:
	if _video != null:
		_video.paused = on


func clear() -> void:
	texture = null
	if _video != null:
		_video.stop()
		_video.queue_free()
		_video = null

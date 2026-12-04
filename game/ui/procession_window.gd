extends TextureRect
## These silent plates contain only the fogged silhouettes and the processional hall.
const POSTERS := preload("res://ui/art/procession/posters.res")
const POSTER_SIZE := Vector2(480, 290)
const VIEWS := {
	"eye": {
		"column": 0,
		"wide": preload("res://ui/art/procession/eye-wide.ogv"),
		"approach": preload("res://ui/art/procession/eye-approach.ogv"),
		"near": preload("res://ui/art/procession/eye-near.ogv"),
	},
	"penguin": {
		"column": 1,
		"wide": preload("res://ui/art/procession/penguin-wide.ogv"),
		"approach": preload("res://ui/art/procession/penguin-approach.ogv"),
		"near": preload("res://ui/art/procession/penguin-near.ogv"),
	},
	"twin_towers": {
		"column": 2,
		"wide": preload("res://ui/art/procession/twin_towers-wide.ogv"),
	},
	"cathedral": {
		"column": 3,
		"wide": preload("res://ui/art/procession/cathedral-wide.ogv"),
		"approach": preload("res://ui/art/procession/cathedral-approach.ogv"),
		"near": preload("res://ui/art/procession/cathedral-near.ogv"),
	},
}

var _subject := ""
var _owned := false
var player := VideoStreamPlayer.new()
var _poster := AtlasTexture.new()

func _ready() -> void:
	expand_mode = EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_poster.atlas = POSTERS
	player.expand = true
	player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(player)
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.finished.connect(_finish_approach)
	visibility_changed.connect(_on_visibility_changed)

func present(id: String, owned: bool) -> void:
	if id == _subject and owned == _owned: return
	var just_purchased := id == _subject and owned and not _owned
	_subject = id
	_owned = owned
	var views: Dictionary = VIEWS.get(id, {})
	if views.is_empty():
		clear()
	elif just_purchased and views.has("approach"):
		_play_view("approach")
	elif owned and views.has("near"):
		_play_view("near")
	else:
		_play_view("wide")

func _play_view(view: String) -> void:
	# Keep the matching fogged still on the glass while Theora swaps decoders.
	var cell := Vector2(VIEWS[_subject].column, 1 if view == "near" else 0)
	_poster.region = Rect2(cell * POSTER_SIZE, POSTER_SIZE)
	texture = _poster
	player.stream = VIEWS[_subject][view]
	player.loop = view != "approach"
	player.play()

func _finish_approach() -> void:
	if not _subject.is_empty() and _owned and player.stream == VIEWS[_subject].get("approach"):
		_play_view("near")

func _on_visibility_changed() -> void:
	if not is_visible_in_tree(): clear()

func clear() -> void:
	player.stop()
	player.stream = null
	texture = null
	_subject = ""
	_owned = false

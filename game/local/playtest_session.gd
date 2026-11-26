extends "res://local/session.gd"
## Isolated profile for inspecting balance and later generations.

const TEST_SAVE_PATH := "user://company-playtest"
const CHECKPOINTS_PATH := "res://data/playtest-checkpoints.json"
const SPEEDS := [1, 10, 60, 600, 3600]
const PRESETS := [{"id": "release", "label": "刚发布"}, {"id": "expanded", "label": "扩张后"}]

var _speed := 1
var _checkpoints: Dictionary


func open_playtest(save_path: String = TEST_SAVE_PATH) -> Dictionary:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHECKPOINTS_PATH))
	if not document is Dictionary or document.get("schema") != 2 or not document.get("presets") is Dictionary:
		return {"ok": false, "reason": "playtest_checkpoints"}
	var result := super.open(DATA_PATH, save_path)
	if not result["ok"]:
		return result
	if document.get("ruleset") != _catalog.ruleset:
		return {"ok": false, "reason": "playtest_checkpoints"}

	_checkpoints = document["presets"]
	var stages: Array[Dictionary] = []
	for stage: Dictionary in _catalog.stages:
		var id: String = stage["id"]
		for preset: Dictionary in PRESETS:
			var group: Variant = _checkpoints.get(preset.id)
			if not group is Dictionary or not group.has(id):
				return {"ok": false, "reason": "playtest_checkpoints"}
		stages.append({"id": id, "name": stage["name"]})
	_speed = 1
	result["playtest"] = {"speeds": SPEEDS.duplicate(), "stages": stages, "presets": PRESETS.duplicate(true)}
	return result


func query() -> Dictionary:
	var view := super.query()
	view["playtest_speed"] = _speed
	if view.has("world"):
		var events := []
		for event: Dictionary in _world_events.values():
			if int(view.level)+1 >= event.first and int(view.level)+1 <= event.last:
				events.append({"id":event.id, "title":event.title, "summary":event.summary})
		view.world.test_events = events
	return view


func submit(request: Dictionary) -> Dictionary:
	match request.get("type"):
		"playtest_set_speed":
			var speed: Variant = request.get("speed")
			if not speed is int or not SPEEDS.has(speed):
				return {"ok": false, "reason": "invalid_command"}
			_sync()
			_speed = speed
			return {"ok": true}
		"playtest_jump":
			var id: Variant = request.get("id")
			var preset: Variant = request.get("preset", PRESETS[0].id)
			if not id is String or not preset is String or not _checkpoints.has(preset):
				return {"ok": false, "reason": "invalid_command"}
			var group: Dictionary = _checkpoints[preset]
			if not group.has(id):
				return {"ok": false, "reason": "invalid_command"}
			var fresh := Economy.new(_catalog, 0.0, _world_events, ("%s/%s" % [id, preset]).hash())
			if not fresh.restore(group[id]) or fresh.view()["model"]["id"] != id:
				return {"ok": false, "reason": "playtest_checkpoints"}
			var error := _replace_game(fresh, _sync())
			return {"ok": true} if error == OK else {"ok": false, "reason": "playtest_save_failed"}
		"playtest_world_event":
			if _economy._world == null or not request.get("id") is String or not _world_events.has(request.id):
				return {"ok": false, "reason": "world_unavailable"}
			var ticks := _sync()
			var event: Dictionary = _world_events[request.id]
			var level := int(_economy.snapshot().level) + 1
			if level < event.first or level > event.last:
				return {"ok": false, "reason": "world_condition"}
			_economy._world.start(event, float(_economy.snapshot().time))
			_persist(ticks)
			return {"ok": true}
	return super.submit(request)


func _advance_online(seconds: float) -> void:
	super._advance_online(seconds * _speed)

extends "res://local/session.gd"
## Isolated profile for inspecting balance and later generations.

const TEST_SAVE_PATH := "user://company-playtest"
const CHECKPOINTS_PATH := "res://data/playtest-checkpoints.json"
const SPEEDS := [1, 10, 60, 600, 3600]

var _speed := 1
var _checkpoints: Dictionary


func open_playtest(save_path: String = TEST_SAVE_PATH) -> Dictionary:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHECKPOINTS_PATH))
	if not document is Dictionary or document.get("schema") != 1 or not document.get("checkpoints") is Dictionary:
		return {"ok": false, "reason": "playtest_checkpoints"}
	var result := super.open(DATA_PATH, save_path)
	if not result["ok"]:
		return result
	if document.get("ruleset") != _catalog.ruleset:
		return {"ok": false, "reason": "playtest_checkpoints"}

	_checkpoints = document["checkpoints"]
	var stages: Array[Dictionary] = []
	for stage: Dictionary in _catalog.stages:
		var id: String = stage["id"]
		if not _checkpoints.has(id):
			return {"ok": false, "reason": "playtest_checkpoints"}
		stages.append({"id": id, "name": stage["name"]})
	_speed = 1
	result["playtest"] = {"speeds": SPEEDS.duplicate(), "stages": stages}
	return result


func query() -> Dictionary:
	var view := super.query()
	view["playtest_speed"] = _speed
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
			if not id is String or not _checkpoints.has(id):
				return {"ok": false, "reason": "invalid_command"}
			var fresh := Economy.new(_catalog)
			if not fresh.restore(_checkpoints[id]) or fresh.view()["model"]["id"] != id:
				return {"ok": false, "reason": "playtest_checkpoints"}
			var error := _replace_game(fresh, _sync())
			return {"ok": true} if error == OK else {"ok": false, "reason": "playtest_save_failed"}
	return super.submit(request)


func _advance_online(seconds: float) -> void:
	super._advance_online(seconds * _speed)

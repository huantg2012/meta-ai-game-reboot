extends RefCounted
## Two complete saves, rotated only after a replacement has been written.

const FORMAT := 1

var _base_path: String
var observed_revision := -1 # -1 means neither copy exists; 0 means both were unreadable.
var _selected_slot := -1


func _init(base_path: String) -> void:
	_base_path = base_path


func load_into(economy) -> Dictionary:
	var found := false
	var candidates: Array[Dictionary] = []
	for slot in range(2):
		var path := _path(slot)
		found = found or FileAccess.file_exists(path)
		var envelope := _read(path)
		if not envelope.is_empty():
			envelope["slot"] = slot
			candidates.append(envelope)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["revision"] > b["revision"])
	observed_revision = 0 if found else -1
	_selected_slot = -1
	if not candidates.is_empty():
		observed_revision = int(candidates[0]["revision"])
	for candidate in candidates:
		var payload: Dictionary = candidate["payload"]
		if candidate["format"] != FORMAT or not economy.supports_save(payload):
			return {"ok": false, "reason": "unsupported_save"}
		if economy.restore(payload):
			_selected_slot = int(candidate["slot"])
			return {"ok": true, "wall": float(candidate["wall"]), "recovered": _selected_slot != candidates[0]["slot"] or (found and candidates.size() == 1 and FileAccess.file_exists(_path(1 - _selected_slot)))}
	if found:
		return {"ok": false, "reason": "invalid_save"}
	return {"ok": true}


func save(payload: Dictionary, wall: float) -> Error:
	# Catch an externally updated save before replacing either slot.
	var latest := -1
	for slot in range(2):
		if FileAccess.file_exists(_path(slot)):
			latest = maxi(latest, int(_read(_path(slot)).get("revision", 0)))
	if latest != observed_revision:
		return ERR_ALREADY_IN_USE
	var destination := 1 - _selected_slot if _selected_slot >= 0 else 0
	var path := _path(destination)
	var temp := "%s.%d.tmp" % [path, OS.get_process_id()]
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({
		"format": FORMAT, "revision": maxi(0, observed_revision) + 1, "wall": wall, "payload": payload,
	}, "", false, true))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(temp)
		return write_error
	var move_error := DirAccess.rename_absolute(temp, path)
	if move_error != OK:
		DirAccess.remove_absolute(temp)
		return move_error
	observed_revision = maxi(0, observed_revision) + 1
	_selected_slot = destination
	return OK


func _path(slot: int) -> String:
	return "%s.%d.json" % [_base_path, slot]


static func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return {}
	if not _number(parsed.get("format")) or not _number(parsed.get("revision")) or not _number(parsed.get("wall")):
		return {}
	if not parsed.get("payload") is Dictionary:
		return {}
	return parsed


static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= 0

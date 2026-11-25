extends RefCounted
## Local command/query adapter. The client is independent of economy, content IO and persistence.

const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")
const SaveStore = preload("res://local/save_store.gd")
const AUTOSAVE_SECONDS := 15.0
const DATA_PATH := "res://data/round-02.json"
const SAVE_PATH := "user://company"

var _catalog: Catalog
var _economy: Economy
var _store: SaveStore
var _clock_anchor: float
var _begin_ticks: int
var _last_ticks: int
var _last_save_ticks: int
var _save_error: Error = OK
var _opened := false


func open(data_path: String = DATA_PATH, save_path: String = SAVE_PATH) -> Dictionary:
	var content := FileAccess.open(data_path, FileAccess.READ)
	if content == null:
		return {"ok": false, "reason": "content_unavailable"}
	var rules := content.get_as_text()
	_catalog = Catalog.from_document(JSON.parse_string(rules))
	if _catalog == null:
		return {"ok": false, "reason": "content_invalid"}
	_economy = Economy.new(_catalog)
	_store = SaveStore.new(save_path)
	var loaded := _store.load_into(_economy)
	if not loaded["ok"]:
		return loaded
	var wall := Time.get_unix_time_from_system()
	var saved: float = loaded.get("wall", wall)
	var elapsed := maxf(0.0, wall - saved)
	var prior := float(_economy.snapshot()["cash"])
	_economy.advance(elapsed)
	_clock_anchor = maxf(wall, saved)
	_begin_ticks = Time.get_ticks_usec()
	_last_ticks = _begin_ticks
	_last_save_ticks = _begin_ticks
	_opened = true
	if elapsed > 0:
		_persist(_begin_ticks)
	return {
		"ok": true, "is_new": not loaded.has("wall"), "offline_seconds": elapsed,
		"offline_income": float(_economy.snapshot()["cash"]) - prior, "recovered": loaded.get("recovered", false),
		"rules_hash": rules.sha256_text(),
	}


func query() -> Dictionary:
	var ticks := _sync()
	if (ticks - _last_save_ticks) / 1000000.0 >= AUTOSAVE_SECONDS:
		_persist(ticks)
	var view := _economy.view()
	view["save_error"] = _save_error
	return view


func submit(request: Dictionary) -> Dictionary:
	var ticks := _sync()
	if request.get("type") == "restart":
		return _restart(ticks)
	var reply := _economy.command(request)
	if reply["ok"]:
		_persist(ticks)
	return reply


func _restart(ticks: int) -> Dictionary:
	var error := _replace_game(Economy.new(_catalog), ticks)
	return {"ok": true} if error == OK else {"ok": false, "reason": "restart_save_failed"}


func _replace_game(fresh: Economy, ticks: int) -> Error:
	var payload := fresh.export_state()
	var wall := _wall_at(ticks)
	_save_error = _store.save(payload, wall)
	if _save_error != OK:
		return _save_error

	_economy = fresh
	_last_save_ticks = ticks
	# Rotate once more so backup recovery also uses the replacement game. A failed backup write is retried by autosave.
	_save_error = _store.save(payload, wall)
	return OK


func flush() -> Error:
	return _persist(_sync()) if _opened else ERR_UNCONFIGURED


func _sync() -> int:
	var ticks := Time.get_ticks_usec()
	_advance_online((ticks - _last_ticks) / 1000000.0)
	_last_ticks = ticks
	return ticks


func _advance_online(seconds: float) -> void:
	_economy.advance(seconds)


func _persist(ticks: int) -> Error:
	_last_save_ticks = ticks
	_save_error = _store.save(_economy.export_state(), _wall_at(ticks))
	return _save_error


func _wall_at(ticks: int) -> float:
	return _clock_anchor + (ticks - _begin_ticks) / 1000000.0

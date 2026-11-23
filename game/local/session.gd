extends RefCounted
## Local command/query adapter. The client is independent of economy, content IO and persistence.

const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")
const SaveStore = preload("res://local/save_store.gd")
const AUTOSAVE_SECONDS := 15.0

var _catalog: Catalog
var _economy: Economy
var _store: SaveStore
var _clock_anchor: float
var _begin_ticks: int
var _last_ticks: int
var _last_save_ticks: int
var _save_error: Error = OK
var _opened := false


func open(data_path: String = "res://data/round-02.json", save_path: String = "user://company") -> Dictionary:
	var content := FileAccess.open(data_path, FileAccess.READ)
	if content == null:
		return {"ok": false, "reason": "content_unavailable"}
	_catalog = Catalog.from_document(JSON.parse_string(content.get_as_text()))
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
		"ok": true, "offline_seconds": elapsed,
		"offline_income": float(_economy.snapshot()["cash"]) - prior, "recovered": loaded.get("recovered", false),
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
	var fresh := Economy.new(_catalog)
	var payload := fresh.export_state()
	var wall := _wall_at(ticks)
	_save_error = _store.save(payload, wall)
	if _save_error != OK:
		return {"ok": false, "reason": "restart_save_failed"}

	_economy = fresh
	_last_save_ticks = ticks
	# The restart is committed. Rotate once more so backup recovery also
	# uses the new game. A failed backup write is retried by autosave.
	_save_error = _store.save(payload, wall)
	return {"ok": true}


func flush() -> Error:
	return _persist(_sync()) if _opened else ERR_UNCONFIGURED


func _sync() -> int:
	var ticks := Time.get_ticks_usec()
	_economy.advance((ticks - _last_ticks) / 1000000.0)
	_last_ticks = ticks
	return ticks


func _persist(ticks: int) -> Error:
	_last_save_ticks = ticks
	_save_error = _store.save(_economy.export_state(), _wall_at(ticks))
	return _save_error


func _wall_at(ticks: int) -> float:
	return _clock_anchor + (ticks - _begin_ticks) / 1000000.0

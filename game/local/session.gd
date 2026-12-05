extends RefCounted
## Local command/query adapter. The client is independent of economy, content IO and persistence.

const TotemLayout = preload("res://preview/totems/totem_layout.gd")
const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")
const SaveStore = preload("res://local/save_store.gd")
const WorldEvents = preload("res://core/world_events.gd")
const AUTOSAVE_SECONDS := 15.0
const DATA_PATH := "res://data/round-02.json"
const SAVE_PATH := "user://company"
const SLOT_COUNT := 3
const ANY_REVISION := -2
enum OpenMode { RESUME_OR_CREATE, EXISTING, NEW_GAME }

var slot_id := 0
var unlimited_cash_on_load := false
var _slot_base := SAVE_PATH
var _catalog: Catalog
var _economy: Economy
var _store: SaveStore
var _clock_anchor: float
var _begin_ticks: int
var _last_ticks: int
var _last_save_ticks: int
var _save_error: Error = OK
var _opened := false
var _clock_paused := false
var _world_events: Dictionary = {}


func open(data_path: String = DATA_PATH, save_path: String = SAVE_PATH) -> Dictionary:
	return _open_profile(data_path, save_path, OpenMode.RESUME_OR_CREATE, ANY_REVISION)


static func _slot_path(id: int, base: String) -> String:
	# The original rotating pair is slot one, including saves from earlier builds.
	return base if id == 1 else "%s-%d" % [base, id]

static func initial_view() -> Dictionary:
	var catalog: Catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)),
		TotemLayout.imported_ids(),TotemLayout.imported_stage_limits(), TotemLayout.imported_core_counts())
	return Economy.new(catalog).view() if catalog != null else {}


static func list_slots(base: String = SAVE_PATH) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	var catalog: Catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)),
		TotemLayout.imported_ids(),TotemLayout.imported_stage_limits(), TotemLayout.imported_core_counts())
	var events := WorldEvents.load_data()
	for id in range(1, SLOT_COUNT + 1):
		var store := SaveStore.new(_slot_path(id, base))
		var row := {"id": id, "occupied": false, "valid": false, "wall": 0.0, "level": 0,
			"model": "", "reason": "", "revision": -1}
		if catalog != null:
			var snapshot := Economy.new(catalog, 0.0, events, base.hash())
			# Inspect the same recoverable copy as load, without starting its clock or writing.
			var result := store.load_into(snapshot)
			row.revision = store.observed_revision
			row.occupied = row.revision >= 0
			row.reason = result.get("reason", "")
			if result.has("wall"):
				var level := int(snapshot.snapshot().level)
				row.valid = true
				row.wall = result.wall
				row.level = level + 1
				row.model = catalog.stage_at(level).name
		else:
			row.reason = "content_invalid"
		slots.append(row)
	return slots


static func latest_slot(slots: Array[Dictionary]) -> int:
	var id := 0
	var latest := -1.0
	for row in slots:
		if row.valid and row.wall > latest:
			id = row.id
			latest = row.wall
	return id


func open_slot(id: int, fresh := false, expected_revision := ANY_REVISION, base := SAVE_PATH, start_paused := false, seed_base := "") -> Dictionary:
	if id < 1 or id > SLOT_COUNT:
		return {"ok": false, "reason": "invalid_slot"}
	var mode := OpenMode.NEW_GAME if fresh else OpenMode.EXISTING
	var result := _open_profile(DATA_PATH, _slot_path(id, base), mode, expected_revision, start_paused, seed_base)
	if result.ok:
		slot_id = id
		_slot_base = base
	return result


func _open_profile(data_path: String, path: String, mode: OpenMode, expected_revision: int, start_paused := false, seed_base := "") -> Dictionary:
	var content := FileAccess.open(data_path, FileAccess.READ)
	if content == null:
		return {"ok": false, "reason": "content_unavailable"}
	var rules := content.get_as_text()
	var catalog: Catalog = Catalog.from_document(JSON.parse_string(rules),
		TotemLayout.imported_ids(),TotemLayout.imported_stage_limits(), TotemLayout.imported_core_counts())
	if catalog == null:
		return {"ok": false, "reason": "content_invalid"}
	_world_events = WorldEvents.load_data() if data_path == DATA_PATH else {}
	if data_path == DATA_PATH and _world_events.is_empty():
		return {"ok": false, "reason": "content_invalid"}
	var economy := Economy.new(catalog, 0.0, _world_events, path.hash())
	var store := SaveStore.new(path)
	var loaded := store.load_into(economy)
	var wall := Time.get_unix_time_from_system()
	if expected_revision != ANY_REVISION and expected_revision != store.observed_revision:
		return {"ok": false, "reason": "save_changed"}
	if mode == OpenMode.NEW_GAME or (not seed_base.is_empty() and loaded.ok and not loaded.has("wall")):
		economy = Economy.new(catalog, 0.0, _world_events, randi())
		if not seed_base.is_empty():
			# Import the portable save at the current time, without applying offline gains to its starting position.
			var seed := SaveStore.new(seed_base).load_into(economy)
			if not seed.ok or not seed.has("wall"):
				return {"ok": false, "reason": "test_seed_invalid"}
		var error := _write_replacement(store, economy.export_state(), wall)
		if error != OK:
			return {"ok": false, "reason": "save_changed" if error == ERR_ALREADY_IN_USE else "restart_save_failed"}
		loaded = {"ok": true}
	elif not loaded["ok"]:
		return loaded
	elif mode == OpenMode.EXISTING and not loaded.has("wall"):
		return {"ok": false, "reason": "missing_save"}
	var wallet_upgraded := unlimited_cash_on_load and economy.enable_unlimited_cash()
	_catalog = catalog
	_economy = economy
	_store = store
	_clock_paused = start_paused
	slot_id = 0
	var saved: float = loaded.get("wall", wall)
	var elapsed := maxf(0.0, wall - saved)
	var prior := float(_economy.snapshot()["cash"])
	var history_cursor := int(_economy._world.state.next_id) if _economy._world != null else 0
	_economy.advance(elapsed, false)
	var offline_results := 0
	if _economy._world != null:
		for event: Dictionary in _economy._world.state.history:
			if int(str(event.key).get_slice(":",1)) >= history_cursor:
				offline_results += 1
	_clock_anchor = maxf(wall, saved)
	_begin_ticks = Time.get_ticks_usec()
	_last_ticks = _begin_ticks
	_last_save_ticks = _begin_ticks
	_opened = true
	if elapsed > 0 or wallet_upgraded:
		_persist(_begin_ticks)
	return {
		"ok": true, "is_new": not loaded.has("wall"), "offline_seconds": elapsed,
		"offline_income": float(_economy.snapshot()["cash"]) - prior, "recovered": loaded.get("recovered", false),
		"offline_world_results": offline_results,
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
	var error := _replace_game(Economy.new(_catalog, 0.0, _world_events, randi()), ticks)
	return {"ok": true} if error == OK else {"ok": false, "reason": "restart_save_failed"}


func _replace_game(fresh: Economy, ticks: int) -> Error:
	var error := _write_replacement(_store, fresh.export_state(), _wall_at(ticks))
	if error != OK:
		return error
	_economy = fresh
	_last_save_ticks = ticks
	return OK


func _write_replacement(store: SaveStore, payload: Dictionary, wall: float) -> Error:
	_save_error = store.save(payload, wall)
	if _save_error != OK:
		return _save_error
	# Once committed, also replace the backup so recovery won't revive a different company.
	_save_error = store.save(payload, wall)
	return OK


func save_to_slot(id: int, expected_revision := ANY_REVISION) -> Error:
	if not _opened or slot_id == 0:
		return ERR_UNCONFIGURED
	if id < 1 or id > SLOT_COUNT:
		return ERR_INVALID_PARAMETER
	if id == slot_id:
		return flush()
	var target := SaveStore.new(_slot_path(id, _slot_base))
	target.load_into(Economy.new(_catalog, 0.0, _world_events, _slot_base.hash()))
	if expected_revision != ANY_REVISION and expected_revision != target.observed_revision:
		return ERR_ALREADY_IN_USE
	var ticks := _sync()
	var error := _write_replacement(target, _economy.export_state(), _wall_at(ticks))
	if error == OK:
		_store = target
		slot_id = id
		_last_save_ticks = ticks
	return error


func set_paused(paused: bool) -> void:
	if _opened and _clock_paused != paused:
		_sync()
		_clock_paused = paused


func flush() -> Error:
	return _persist(_sync()) if _opened else ERR_UNCONFIGURED


func _sync() -> int:
	var ticks := Time.get_ticks_usec()
	if not _clock_paused:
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

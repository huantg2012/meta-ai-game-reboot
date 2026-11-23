extends SceneTree

const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")
const SaveStore = preload("res://local/save_store.gd")
const Session = preload("res://local/session.gd")
const Dashboard = preload("res://ui/dashboard.gd")

var _errors: Array[String] = []


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("Run node tools/verify-game.mjs")
		quit(1)
		return
	var catalog: Catalog = Catalog.from_document(_json("res://data/round-02.json"))
	if catalog == null:
		push_error("无法加载本地设计数据")
		quit(1)
		return
	var fixtures: Array = _json(args[0])
	var actions := 0
	for row: Dictionary in fixtures:
		actions += _replay(catalog, row)
		if not _errors.is_empty():
			break
	_invariants(catalog, args[1])
	_ui_flow(args[1])
	if not _errors.is_empty():
		for issue in _errors.slice(0, 12):
			printerr(issue)
		quit(1)
		return
	print("Godot verified: %d routes, %d event snapshots, save recovery, offline income and UI actions." % [fixtures.size(), actions])
	quit(0)


func _replay(catalog: Catalog, row: Dictionary) -> int:
	var economy := Economy.new(catalog, row["load"])
	var seen := 0
	for event: Dictionary in row["events"]:
		var time := float(event["time"])
		# JSON readers can differ by an ULP. Compare finish events at the engine's event boundary.
		var prior := economy.snapshot()
		if event["kind"] == "finish" and not prior["job"].is_empty():
			time = maxf(time, float(prior["job"]["ends"]))
		elif event["kind"] == "policy" and not prior["policy"].is_empty():
			var policy: Dictionary = prior["policy"]
			time = maxf(time, float(policy["started"]) + float(policy["seconds"]) * (float(policy["step"]) + 1.0) / float(policy["steps"]))
		economy.advance_to(time)
		var context := "%s #%d %s" % [row["name"], seen, event["name"]]
		if event["action"] is Dictionary:
			var reply := economy.command(event["action"])
			if not reply["ok"]:
				_errors.append("%s rejected: %s, %s" % [context, reply, economy.snapshot()])
		var state := economy.snapshot()
		for key in ["level", "humans", "pending", "subscribers", "capacity", "locked"]:
			_check(state[key] == event[key], "%s %s: %s != %s" % [context, key, state[key], event[key]])
		for key in ["cash", "revenue", "used", "iq"]:
			var tolerance := maxf(1e-6, absf(event[key]) * 1e-10)
			if key == "cash":
				tolerance = maxf(tolerance, maxf(1e-4, float(event["revenue"]) * 1e-9))
			_check(absf(state[key] - event[key]) <= tolerance, "%s %s: %s != %s" % [context, key, state[key], event[key]])
		for i in range(event["agents"].size()):
			_check(state["agents"][i]["count"] == event["agents"][i], "%s A%d count differs" % [context, i + 1])
		if not _errors.is_empty():
			break
		seen += 1
	var final := economy.snapshot()
	_check(final["level"] == 9 and final["humans"] == 8_000_000_000 and final["subscribers"] >= 96_000_000_000 or not _errors.is_empty(), "%s endgame not reached" % row["name"])
	return seen


func _invariants(catalog: Catalog, path: String) -> void:
	var economy := Economy.new(catalog)
	_check(economy.snapshot()["cash"] == 900 and economy.snapshot()["humans"] == 24, "initial state")
	_check(economy.command({"type": "purchase", "id": "L9/BUY/census"})["reason"] == "wrong_stage", "rejects stale items")
	_check(economy.command({"type": "evolve", "id": "L1/EVO/L2"})["reason"] == "intelligence", "evolution requires IQ")
	_check(economy.command({"type": "purchase", "id": "L1/BUY/market"})["ok"], "first purchase")
	_check(economy.command({"type": "research", "id": "L1/RES/signal"})["reason"] == "capacity", "research needs unoccupied compute")
	economy.command({"type": "set_admission_paused", "paused": true})
	economy.command({"type": "purchase", "id": "L1/BUY/rack"})
	_check(economy.command({"type": "research", "id": "L1/RES/signal"})["ok"], "research after reserve")
	_check(economy.command({"type": "research", "id": "L1/RES/engine"})["reason"] == "slot_busy", "single research slot")

	var store := SaveStore.new(path.path_join("integration"))
	var model_clock := Time.get_unix_time_from_system() - 120.0
	_check(store.save(economy.export_state(), model_clock) == OK, "first persisted slot")
	var resumed := Session.new()
	var loaded := resumed.open("res://data/round-02.json", path.path_join("integration"))
	_check(loaded["ok"] and loaded["offline_income"] > 0, "offline accrual after loading")
	if not loaded["ok"]:
		return
	var state := resumed.query()
	_check(state["time"] >= 120.0 and state["job"].is_empty() and state["iq"] > 10.0, "offline research completion")
	_check(resumed.flush() == OK, "second persisted slot")
	var damaged := FileAccess.open(path.path_join("integration.0.json"), FileAccess.WRITE)
	damaged.store_string('{"not": "a save"}')
	damaged.close()
	var recovery := Session.new()
	var restored := recovery.open("res://data/round-02.json", path.path_join("integration"))
	_check(restored["ok"] and restored["recovered"], "fallback to verified save")
	_check(recovery.flush() == OK, "fallback can repair slot")


func _ui_flow(path: String) -> void:
	var session := Session.new()
	var save_path := path.path_join("ui")
	var opened := session.open("res://data/round-02.json", save_path)
	_check(opened["ok"], "UI session opened with its own save")
	if not opened["ok"]:
		return
	var screen := Dashboard.new()
	root.add_child(screen)
	screen.start(session.query, session.submit, opened)
	var purchase := _button(screen, "朋友也算付费客户")
	var reserve := _button(screen, "暂停新接入 · 为研究预留算力")
	var rack := _button(screen, "网吧夜班")
	var research := _button(screen, "去除重复句尾")
	var evolve := _button(screen, "进化 · ECHO → HERMES")
	var restart := _button(screen, "重开")
	_check(purchase != null and reserve != null and rack != null and research != null and evolve != null and restart != null, "UI exposes the confirmed starting actions")
	if purchase and reserve and rack and research and evolve and restart:
		_check(evolve.disabled, "UI disables evolution when gate is unmet")
		purchase.pressed.emit()
		_check(session.query()["pending"] > 0 and research.disabled, "UI purchase updates the queue and blocks research")
		_check(screen._market.text.contains("算力不足，到「购买」扩容"), "pending label shows the capacity action")
		reserve.button_pressed = true
		_check(screen._market.text.contains("接入已暂停，关闭下方开关"), "pending label shows how to resume")
		rack.pressed.emit()
		_check(not research.disabled, "UI restores research availability after reserving new capacity")
		research.pressed.emit()
		_check(session.query()["job"]["id"] == "L1/RES/signal", "UI sends research through the session boundary")
		_check(research.disabled and not reserve.button_pressed, "UI reflects the research lock and reopened admission")
		_check(session.query()["pending"] == 0 and not screen._market.text.contains("（"), "no pending hint after the queue clears")

		restart.pressed.emit()
		_check(screen._restart_dialog.visible and not session.query()["job"].is_empty(), "restart opens confirmation before touching the game")
		screen._restart_dialog.get_cancel_button().pressed.emit()
		_check(not session.query()["job"].is_empty(), "cancel preserves active research")
		restart.pressed.emit()
		screen._restart_dialog.get_ok_button().pressed.emit()
		var fresh := session.query()
		_check(fresh["level"] == 0 and fresh["humans"] == 24 and fresh["capacity"] == 40 and fresh["job"].is_empty(), "confirmed restart resets economy and research")
		_check(absf(fresh["cash"] - 900.0) < 1.0 and fresh["time"] < 1.0, "confirmed restart resets balance and elapsed time")
		for slot in range(2):
			var saved: Dictionary = _json("%s.%d.json" % [save_path, slot])
			var saved_state: Dictionary = saved["payload"]["state"]
			_check(saved_state["time"] == 0 and saved_state["bought"].is_empty() and saved_state["job"].is_empty(), "restart overwrites both save slots")
		var reopened := Session.new()
		var reload := reopened.open("res://data/round-02.json", save_path)
		_check(reload["ok"] and reopened.query()["humans"] == 24 and reopened.query()["job"].is_empty(), "reopening keeps the restarted game")
	screen.queue_free()


func _button(node: Node, caption: String) -> BaseButton:
	if node is Button and node.text == caption:
		return node
	for child: Node in node.get_children():
		var match_button := _button(child, caption)
		if match_button != null:
			return match_button
	return null


func _check(ok: bool, message: String) -> void:
	if not ok:
		_errors.append(message)


static func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

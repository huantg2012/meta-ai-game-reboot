extends SceneTree

const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")
const SaveStore = preload("res://local/save_store.gd")
const Session = preload("res://local/session.gd")
const PlaytestSession = preload("res://local/playtest_session.gd")
const Dashboard = preload("res://ui/dashboard.gd")
const Studio = preload("res://preview/studio.tscn")
const Startup = preload("res://preview/workshop_startup.gd")

var _errors: Array[String] = []


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("Run node tools/verify-game.mjs")
		quit(1)
		return
	_check(load(ProjectSettings.get_setting("application/run/main_scene")) is PackedScene, "configured main scene loads")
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
	_save_slots(catalog, args[1].path_join("slots"))
	_uncapped_recruitment(catalog)
	_verify_purchase_limits(catalog)
	_verify_repeat_recruitment(catalog)
	_verify_service_scaled_compute(catalog)
	_verify_evolution_discounts(catalog)
	_verify_multi_use_event()
	_ui_flow(args[1])
	_live_studio_flow(args[1])
	_playtest_flow(args[1])
	await _title_flow(args[1].path_join("title"))
	_verify_saved_startup(args[1], catalog)
	if not _errors.is_empty():
		for issue in _errors.slice(0, 12):
			printerr(issue)
		quit(1)
		return
	print("Godot verified: %d routes, %d event snapshots, save recovery, offline income, UI actions and playtest isolation." % [fixtures.size(), actions])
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
	_check(final["level"] == 9 or not _errors.is_empty(), "%s endgame not reached" % row["name"])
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
	var legacy := economy.export_state()
	legacy["ruleset"] = "round-02-v1"
	_check(store.save(legacy, model_clock) == OK, "persist an old ruleset save with active research")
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


func _save_slots(catalog: Catalog, base: String) -> void:
	var legacy := Economy.new(catalog)
	legacy.command({"type": "set_admission_paused", "paused": true})
	legacy.command({"type": "purchase", "id": "L1/BUY/rack"})
	var payload := legacy.export_state()
	payload.ruleset = "round-02-v1"
	var old_store := SaveStore.new(base)
	_check(old_store.save(payload, Time.get_unix_time_from_system() - 60) == OK, "create legacy profile")
	var archive := Session.list_slots(base)
	_check(archive.size() == 3 and Session.latest_slot(archive) == 1, "legacy profile is the first and latest slot")
	_check(archive[0].model == "ECHO" and archive[0].level == 1 and archive[0].valid, "archive names the saved model")
	_check(archive[1].revision == -1 and not archive[1].occupied and not FileAccess.file_exists(base + ".1.json"), "listing is read-only")
	var session := Session.new()
	_check(not session.open_slot(2, false, Session.ANY_REVISION, base).ok, "loading an empty slot does not create a profile")
	var loaded := session.open_slot(1, false, archive[0].revision, base)
	_check(loaded.ok and loaded.offline_income > 0 and session.query().paused, "loading legacy slot pays offline income")
	if not loaded.ok:
		return
	session.set_paused(true)
	var stopped := session.query()
	session._last_ticks -= 3_000_000
	_check(session.save_to_slot(2, archive[1].revision) == OK and session.slot_id == 2, "save as adopts the new slot")
	_check(session.query().time == stopped.time and session.query().cash == stopped.cash, "saving while paused excludes menu time")
	var original_revision: int = Session.list_slots(base)[0].revision
	session.set_paused(false)
	session._last_ticks -= 2_000_000
	_check(session.query().time >= stopped.time + 2, "resuming advances the clock")
	session.submit({"type": "set_admission_paused", "paused": false})
	archive = Session.list_slots(base)
	_check(archive[0].revision == original_revision and Session.latest_slot(archive) == 2, "autosaves follow the active slot")
	var fresh := Session.new()
	_check(fresh.open_slot(2, true, -1, base).get("reason") == "save_changed", "stale empty-slot confirmation cannot overwrite")
	var old_revision: int = archive[1].revision
	session.flush()
	_check(fresh.open_slot(2, true, old_revision, base).get("reason") == "save_changed", "stale overwrite confirmation cannot replace progress")
	var bad_file := FileAccess.open(base + "-3.0.json", FileAccess.WRITE)
	bad_file.store_string("{}")
	bad_file.close()
	archive = Session.list_slots(base)
	_check(archive[2].occupied and not archive[2].valid and archive[2].reason == "invalid_save", "damaged slot remains occupied but cannot be continued")
	_check(session.save_to_slot(3, -1) == ERR_ALREADY_IN_USE and session.slot_id == 2, "failed save as preserves the active slot")
	var created := fresh.open_slot(2, true, archive[1].revision, base)
	_check(created.ok and created.is_new and created.offline_seconds == 0, "confirmed replacement starts a fresh game")
	_check(session.flush() == ERR_ALREADY_IN_USE, "stale session cannot autosave over a replacement")
	var damaged := FileAccess.open(base + "-2.1.json", FileAccess.WRITE)
	damaged.store_string("{}")
	damaged.close()
	var recovered := Session.new()
	var backup := recovered.open_slot(2, false, Session.ANY_REVISION, base)
	_check(backup.ok and backup.recovered and recovered.query().capacity == catalog.initial.capacity, "backup recovers the new company, never the overwritten game")
	_check(fresh.open_slot(3, true, 0, base).ok and Session.list_slots(base)[2].valid, "confirmed damaged slot can be reused")


func _uncapped_recruitment(catalog: Catalog) -> void:
	var economy := Economy.new(catalog)
	var state := economy.export_state()
	state["state"].merge({"cash": 1e17, "capacity": 1e14}, true)
	_check(economy.restore(state), "load ECHO with extra cash and capacity")
	var before := economy.snapshot()
	var market: Array = economy.view().purchases.filter(func(row: Dictionary): return row.id == "L1/BUY/market")
	var quoted_candidates: int = market[0].effects[0].amount
	_check(economy.command({"type": "purchase", "id": "L1/BUY/market"})["ok"], "buy the quoted ECHO recruitment")
	_check(economy.snapshot().humans + economy.snapshot().pending == before.humans + before.pending + quoted_candidates,
		"the recruitment quote matches everyone acquired before and after admission")
	for i in range(7):
		_check(economy.command({"type": "purchase", "id": "L1/BUY/market"})["ok"], "repeat ECHO recruitment")
	_check(economy.snapshot()["humans"] == 352, "ECHO can exceed its previous limit of 320")

	state = economy.export_state()
	state["state"].merge({"level": 8, "seats": 8_000_000_000, "pending": 123, "paused": true, "bought": {}}, true)
	_check(economy.restore(state), "load ATLAS with existing candidates at 8 billion")
	_check(economy.command({"type": "purchase", "id": "L9/BUY/census"})["ok"], "buy fixed ATLAS recruitment batch")
	_check(economy.snapshot()["pending"] == 900_000_123, "fixed batch appends while admission is paused")
	economy.command({"type": "set_admission_paused", "paused": false})
	_check(economy.snapshot()["humans"] == 8_900_000_123, "ATLAS can admit more than 8 billion humans")

	state = economy.export_state()
	state["state"].merge({"level": 9, "bought": {}}, true)
	_check(economy.restore(state), "restore ALEPH above the old limit")
	for i in range(6):
		_check(economy.command({"type": "purchase", "id": "L10/BUY/market"})["ok"], "repeat ALEPH recruitment")
	_check(economy.snapshot()["humans"] > 8_900_000_123, "ALEPH continues to admit humans above the old limit")


func _verify_purchase_limits(catalog: Catalog) -> void:
	var economy := Economy.new(catalog)
	for level in catalog.stages.size():
		var document := Economy.new(catalog).export_state()
		document.state.merge({"level": level, "cash": 1e26, "capacity": 1e14}, true)
		_check(economy.restore(document), "load a funded stage for purchase verification")
		for item: Dictionary in catalog.entries(level, "purchase").values():
			var purchase := {"type": "purchase", "id": item.id}
			var cap: Variant = item.cap
			var pure_permit: bool = str(item.id).ends_with("/permit")
			var count := 3 if pure_permit else (10 if cap == null else int(cap))
			for i in count:
				_check(economy.command(purchase)["ok"], "%s purchase %d succeeds" % [item.id, i + 1])
			if pure_permit:
				_check(economy.command(purchase).get("reason") == "permit_floor", "%s cannot go below the permit floor" % item.id)
			elif cap != null:
				_check(item.event and economy.command(purchase).get("reason") == "purchase_cap", "%s exhausts as an event" % item.id)
			else:
				_check(economy.command(purchase)["ok"], "%s remains available beyond ten purchases" % item.id)
		_check(economy.restore(economy.export_state()), "purchases beyond the old limits survive reload")

	var legacy := Economy.new(catalog).export_state()
	legacy.ruleset = "round-02-v2"
	legacy.state.merge({
		"level": 9, "cash": 1e26, "capacity": 1e14,
		"ratios": [0.0, 0.0, 0.0, 0.0, 1.55], "bought": {"L10/BUY/agent5": 3},
	}, true)
	_check(economy.restore(legacy), "load previously capped A5 protocol from a v2 save")
	_check(economy.command({"type": "purchase", "id": "L10/BUY/agent5"})["ok"], "fourth A5 contract after loading v2")
	_check(is_equal_approx(economy.snapshot()["agents"][4]["ratio"], 1.95), "A5 adds the new 0.40 increment to the legacy ratio")

	var discounted := Economy.new(catalog).export_state()
	discounted.ruleset = "round-02-v3"
	discounted.state.permit = 0.51
	discounted.state.cash = 1e6
	_check(economy.restore(discounted), "load a legacy discount below the new multiplier floor")
	_check(economy.view().evolution.cash == ceilf(catalog.stages[0].evolution.cash * 0.51), "preserve the accumulated legacy discount")
	_check(economy.command({"type": "purchase", "id": "L1/BUY/permit"}).get("reason") == "permit_floor", "legacy discounts cannot stack further")


func _verify_repeat_recruitment(catalog: Catalog) -> void:
	var economy := Economy.new(catalog)
	var save := economy.export_state()
	var id := "L4/BUY/market"
	save.state.merge({"level": 3, "cash": 1e10, "capacity": 1e9}, true)
	# The third purchase still has two opening increases. The fourth starts the repeat curve.
	for prior: int in [2, 3, 22]:
		save.state.bought[id] = prior
		_check(economy.restore(save), "restore the existing recruitment count")
		var quote := economy._purchase_quote(id)
		var expected := ceilf(9_216_000 * pow(1.52, 2) * pow(1.17, prior - 2))
		_check(quote.cash == expected, "L04 recruitment quote after %d orders" % prior)
		var before := economy.snapshot()
		_check(economy.command({"type": "purchase", "id": id}).ok, "purchase at the repeat quote")
		var after := economy.snapshot()
		_check(before.cash - after.cash == expected and after.humans - before.humans == quote.effects[0].amount,
			"the quoted payment admits the recruited humans into free capacity")


func _verify_service_scaled_compute(catalog: Catalog) -> void:
	var economy := Economy.new(catalog)
	var legacy := economy.export_state()
	legacy.ruleset = "round-02-v4"
	legacy.state.merge({"level": 3, "cash": 1e10, "seats": 16_088_400, "points": 0.42,
		"efficiency": 0.226501, "capacity": 26_000_000}, true)
	_check(economy.restore(legacy), "load a prior PROMETHEUS save with its purchased compute intact")
	var project := "L4/RES/reason"
	var quote := economy._job_quote("research", project)
	var before := economy.snapshot()
	_check(quote.capacity == ceilf(before.used * 0.30) and quote.reason == "capacity",
		"research needs capacity proportional to running service")
	economy.command({"type": "set_admission_paused", "paused": true})
	for i in 2:
		_check(economy.command({"type": "purchase", "id": "L4/BUY/rack"}).ok, "fund the new research reservation")
	quote = economy._job_quote("research", project)
	_check(quote.capacity == ceilf(before.used * 0.30) and quote.available,
		"added racks fund the same quote while admissions are paused")
	_check(economy.command({"type": "research", "id": project}).ok, "start with the compute reservation")
	var started := economy.export_state()
	_check(economy.command({"type": "purchase", "id": "L4/BUY/market"}).ok, "recruit while the lab is busy")
	_check(economy.snapshot().locked == quote.capacity and economy.snapshot().pending > 0,
		"new customers compete with research without resizing the active job")
	started.ruleset = "round-02-v4"
	started.state.job.capacity = 1_246_400
	_check(economy.restore(started) and economy.snapshot().locked == 1_246_400,
		"an in-flight job in a prior save retains its lock")
	_check(economy.snapshot().job.ends == started.state.job.ends, "an in-flight job retains its deadline")

	var prior_engine := Economy.new(catalog)
	var old := prior_engine.export_state()
	old.ruleset = "round-02-v5"
	old.state.merge({"level": 3, "capacity": 30_000_000,
		"job": {"id": "L4/RES/engine", "kind": "research", "name": "沙盘路径复用",
			"started": 0.0, "ends": 1260.0, "capacity": 528_000, "points": 0.16, "efficiency": 0.92}}, true)
	_check(prior_engine.restore(old), "old engineering project loads under the new rates")
	prior_engine.advance_to(1260.0)
	var settled: Dictionary = prior_engine.export_state().state
	_check(is_equal_approx(settled.efficiency, 0.92) and is_equal_approx(settled.points, 0.16),
		"old engineering project completes with its quoted intelligence and efficiency gains")


func _verify_evolution_discounts(catalog: Catalog) -> void:
	var economy := Economy.new(catalog)
	var state := economy.export_state()
	state.state.merge({"level": 2, "points": 2.0, "cash": 1e14, "capacity": 1e10}, true)
	_check(economy.restore(state), "fund ARGUS at its evolution gate")
	var permit := {"type": "purchase", "id": "L3/BUY/permit"}
	var original: Dictionary = economy.view().evolution
	_check(economy.command({"type": "research", "id": "L3/RES/signal"}).ok, "start ordinary research")
	_check(economy.command(permit).ok, "the discount can be bought during research")
	economy.advance(float(economy.snapshot().job.ends))
	var terms: Dictionary = economy.view().evolution
	_check(terms.cash < original.cash and terms.capacity < original.capacity and terms.min_iq < original.min_iq,
		"buying before evolution reduces all three terms")
	_check(economy.command({"type": "evolve", "id": terms.id}).ok, "start the discounted evolution")
	var started := economy.export_state()
	_check(started.state.job.capacity == terms.capacity, "the job locks the discounted compute")
	_check(economy.command(permit).get("reason") == "evolution_started", "reject a discount after evolution starts")
	_check(economy.export_state() == started, "the rejected order leaves the balance and job intact")
	_check(economy.restore(started) and economy.command(permit).get("reason") == "evolution_started",
		"reopening a running evolution keeps the restriction")
	_check(economy.command({"type": "purchase", "id": "L3/BUY/rack"}).ok, "expansion stays available during evolution")
	economy.advance(float(terms.duration))
	_check(economy.command({"type": "purchase", "id": "L4/BUY/permit"}).ok, "the next generation offers its own discount")

	state.state.merge({"level": 6, "capacity": 1e12}, true)
	_check(economy.restore(state), "fund THEMIS at its evolution gate")
	var bundle := {"type": "purchase", "id": "L7/BUY/charter"}
	for i in 3:
		_check(economy.command({"type": "purchase", "id": "L7/BUY/permit"}).ok, "stack a THEMIS permit up to the floor")
	var capped := economy.export_state()
	var capped_gate: Dictionary = economy.view().evolution
	_check(is_equal_approx(capped.state.permit, 0.76), "three permits reach the exact floor")
	_check(economy.command(bundle).ok, "the mixed order still recruits after reaching the floor")
	var after_bundle := economy.snapshot()
	_check(economy.view().evolution.cash == capped_gate.cash and after_bundle.humans + after_bundle.pending > capped.state.seats + capped.state.pending,
		"the mixed order recruits without additional discount")
	_check(economy.restore(capped), "restore capped THEMIS without the bundle")
	_check(economy.command({"type": "evolve", "id": economy.view().evolution.id}).ok, "start THEMIS evolution")
	_check(economy.command(bundle).get("reason") == "evolution_started", "discount bundles are also blocked after launch")


func _verify_multi_use_event() -> void:
	var document: Dictionary = _json("res://data/round-02.json")
	for item: Dictionary in document.purchases:
		if item.id == "L1/BUY/fee":
			item.cap = 3
			_check(Catalog.from_document(document) == null, "reject purchase cap on a normal upgrade")
			item.cap = null
		elif item.id == "L2/BUY/egg":
			item.cap = 2
	var catalog: Catalog = Catalog.from_document(document)
	_check(catalog != null, "allow configuring two uses for an event")
	if catalog == null:
		return
	var economy := Economy.new(catalog)
	var state := economy.export_state()
	state.state.merge({"level": 1, "cash": 1e6, "capacity": 1e4}, true)
	_check(economy.restore(state), "load a funded HERMES for a two-use event")
	var purchase := {"type": "purchase", "id": "L2/BUY/egg"}
	_check(economy.command(purchase)["ok"], "first event activation")
	_check(economy.command(purchase).get("reason") == "policy_active", "event cannot overlap its recovery")
	economy.advance(180)
	_check(economy.command(purchase)["ok"], "second event activation")
	economy.advance(180)
	_check(economy.command(purchase).get("reason") == "purchase_cap", "event exhausts after two activations")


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
	var reserve := _button(screen, "暂停营业")
	var rack := _button(screen, "租用推理算力")
	var research := _button(screen, "去除重复句尾")
	var evolve := _button(screen, "进化 · ECHO → HERMES")
	var restart := _button(screen, "重开")
	_check(purchase != null and reserve != null and rack != null and research != null and evolve != null and restart != null, "UI exposes the confirmed starting actions")
	if purchase and reserve and rack and research and evolve and restart:
		_check(evolve.disabled, "UI disables evolution when gate is unmet")
		purchase.pressed.emit()
		_check(session.query()["pending"] > 0 and research.disabled, "UI purchase updates the queue and blocks research")
		_check(screen._market.text.begins_with("营业中") and screen._market.text.contains("算力不足，到「购买」扩容"), "capacity pressure keeps the business open")
		reserve.button_pressed = true
		_check(reserve.text == "恢复营业" and screen._market.text.begins_with("已停业")
			and screen._market.text.contains("恢复营业后按可用算力接入"), "paused business names the resume action")
		rack.pressed.emit()
		_check(not research.disabled, "UI restores research availability after reserving new capacity")
		research.pressed.emit()
		_check(session.query()["job"]["id"] == "L1/RES/signal", "UI sends research through the session boundary")
		_check(research.disabled and not reserve.button_pressed, "UI reflects the research lock and reopened admission")
		_check(session.query()["pending"] == 0 and not screen._market.text.contains("（"), "no pending hint after the queue clears")

		restart.pressed.emit()
		_check(screen._menu.visible and not session.query()["job"].is_empty(), "restart opens confirmation before touching the game")
		_button(screen._menu, "取消").pressed.emit()
		_check(not session.query()["job"].is_empty(), "cancel preserves active research")
		restart.pressed.emit()
		_button(screen._menu, "确认重开").pressed.emit()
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


func _playtest_flow(path: String) -> void:
	var normal_path := path.path_join("normal-mode")
	var playtest_path := path.path_join("playtest-mode")
	var normal := Session.new()
	var opened := normal.open(Session.DATA_PATH, normal_path)
	_check(opened["ok"], "normal profile opens")
	if not opened["ok"]:
		return
	_check(normal.submit({"type": "purchase", "id": "L1/BUY/rack"})["ok"], "normal profile has real progress")
	_check(normal.flush() == OK, "normal profile is saved")
	var original: Array[String] = []
	for slot in range(2):
		original.append(FileAccess.get_file_as_string("%s.%d.json" % [normal_path, slot]))
	_check(not normal.submit({"type": "playtest_jump", "id": "L10"})["ok"], "normal profile rejects jumps")
	_check(not normal.submit({"type": "playtest_set_speed", "speed": 3600})["ok"], "normal profile rejects speed changes")

	var test_session := PlaytestSession.new()
	var started := test_session.open_playtest(playtest_path)
	_check(started["ok"], "independent playtest profile opens")
	if not started["ok"]:
		return
	var stages: Array = started["playtest"]["stages"]
	_check(stages.size() == 10 and started["playtest"]["speeds"].has(3600), "playtest exposes all generations and fast speeds")
	_check(not test_session.submit({"type": "playtest_jump", "id": "L99"})["ok"], "invalid generation is rejected")
	_check(not test_session.submit({"type": "playtest_jump", "id": "L1", "preset": "missing"})["ok"], "invalid preset is rejected")
	for stage: Dictionary in stages:
		var id: String = stage["id"]
		_check(test_session.submit({"type": "playtest_jump", "id": id})["ok"], "load generation checkpoint " + id)
		var state := test_session.query()
		_check(state["model"]["id"] == id and state["job"].is_empty(), "checkpoint matches the published model and a free research slot")
		_check(test_session.submit({"type": "playtest_jump", "id": id, "preset": "expanded"})["ok"], "load expanded checkpoint " + id)
		var expanded := test_session.query()
		_check(expanded["model"]["id"] == id and expanded["capacity"] > state["capacity"] and expanded["job"].is_empty(),
			"expanded checkpoint keeps the model and adds capacity with a free research slot")
		var capacity_order := "stellar" if id == "L10" else "rack"
		_check(expanded["purchases"].any(func(row: Dictionary) -> bool: return row.id.ends_with("/"+capacity_order) and row.available),
			"expanded checkpoint can afford another capacity order")

	var screen := Dashboard.new()
	root.add_child(screen)
	screen.start(test_session.query, test_session.submit, started, func() -> void: pass)
	_check(_button(screen, "返回正常玩法") != null, "playtest dashboard can return to normal mode")
	screen._stage_select.pressed.emit()
	screen._menu.find_child("Slot_4", true, false).pressed.emit()
	screen._jump_button.pressed.emit()
	_check(test_session.query()["model"]["id"] == "L5" and screen._model.text.contains("TALOS"), "jump control updates the playtest dashboard")
	screen._speed_select.pressed.emit()
	screen._menu.find_child("Slot_3600", true, false).pressed.emit()
	_check(test_session.query()["playtest_speed"] == 3600, "speed control updates only the playtest session")
	test_session.set_paused(true)
	var paused_time: float = test_session.query().time
	test_session._last_ticks -= 1_000_000
	_check(test_session.query().time == paused_time, "pause also freezes accelerated playtest time")
	_check(test_session.save_to_slot(1) == ERR_UNCONFIGURED, "isolated playtest cannot save as a normal profile")
	test_session.set_paused(false)
	_check(not test_session.submit({"type": "playtest_set_speed", "speed": 9000})["ok"], "unsupported speed is rejected")
	test_session.submit({"type": "set_admission_paused", "paused": true})
	_check(test_session.submit({"type": "purchase", "id": "L5/BUY/rack"})["ok"], "playtest keeps stage purchases functional")
	_check(test_session.submit({"type": "research", "id": "L5/RES/signal"})["ok"], "playtest keeps stage research functional")
	var before := test_session.query()
	test_session._last_ticks -= 1000000
	var later := test_session.query()
	_check(later["time"] - before["time"] >= 3600, "one real second advances at least one simulated hour at ×3600")
	_check(later["cash"] > before["cash"] and normal.query()["time"] < 10, "accelerated income does not change normal time")
	if not later.job.is_empty():
		var remaining_seconds: float = float(later.job.ends) - float(later.time)
		test_session._last_ticks -= ceili(remaining_seconds * 1_000_000.0 / 3600.0) + 1
		later = test_session.query()
	_check(later["job"].is_empty() and later["iq"] > before["iq"], "accelerated time completes research")
	_check(test_session.flush() == OK, "playtest progress persists")
	for slot in range(2):
		_check(FileAccess.get_file_as_string("%s.%d.json" % [normal_path, slot]) == original[slot], "playtest never writes normal save slots")
	var resumed := PlaytestSession.new()
	var reopened := resumed.open_playtest(playtest_path)
	_check(reopened["ok"] and resumed.query()["model"]["id"] == "L5", "reentering playtest restores that profile")
	_check(resumed.query()["playtest_speed"] == 1, "playtest reopens at normal speed")
	screen.queue_free()


func _live_studio_flow(path: String) -> void:
	var normal := Session.new()
	var opened := normal.open(Session.DATA_PATH, path.path_join("studio-normal"))
	_check(opened["ok"], "pixel game opens its normal profile")
	if not opened["ok"]:
		return
	var studio = Studio.instantiate()
	studio.configure_game(normal.query, normal.submit, opened, func() -> void: pass)
	root.add_child(studio)
	studio.set_process(false)
	_check(not studio.world.visible and studio.argus.hardware_level == 0 and studio.argus.active_slots == 1
		and studio.argus.towers.size() == 1 and studio.argus.towers[0].visible,
		"normal pixel game begins with one ECHO cabinet")
	_check(not studio.buttons.has("speed") and studio.models.is_empty(), "normal pixel game cannot change speed or jump")
	_check(not studio.buttons.has("playtest_level_0") and not studio.buttons.has("playtest_preset_expanded"), "normal pixel game has no playtest shortcuts")
	_check(not studio.buttons.has("mode") and is_equal_approx(studio.shop_area.end.y,studio.status_panel.end.y),
		"the order sheet fills the former mode button's space")
	var admission: Button = studio.buttons.admission
	admission.grab_focus()
	_check(not studio._button_highlighted(admission), "mouse-style focus alone does not leave a button highlighted")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	studio._input(tab)
	_check(studio._button_highlighted(admission), "keyboard navigation still shows focus on the admission button")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	studio._input(click)
	_check(not studio._button_highlighted(admission), "pointer interaction clears keyboard-only highlight")
	studio.buttons.model.pressed.emit()
	_check(_button(studio.model_menu,"试玩测试") != null, "the model menu exposes the independent test mode")
	_check(_button(studio.model_menu,"重看开场") == null and _button(studio.model_menu,"重开游戏") == null,
		"the live model menu has no session actions")
	var world_events := _button(studio.model_menu,"事件")
	_check(world_events != null and not studio.buttons.has("world_events"), "world events live in the model dropdown")
	if world_events != null:
		world_events.pressed.emit()
		_check(studio.model_menu.page == "world" and _button(studio.model_menu,"日历") != null,
			"the dropdown opens the world event panel")
	studio.model_menu.dismiss()
	studio.buttons.row0.pressed.emit()
	_check(normal.query()["capacity"] == 156 and studio.argus.active_slots > 1,
		"the live compute order expands both capacity and equipment")
	_check(studio.argus.tower_loads[1].target == Vector2.ZERO,
		"fresh capacity with no assigned users stays dark")
	studio.buttons.research.pressed.emit()
	_check(studio.argus.state.running and studio.argus.state.locked > 0, "research locks equipment in the live workshop")
	var first_rack = studio.argus.tower_loads[0]
	studio._advance_argus(0.25)
	_check(first_rack.target.y > first_rack.target.x and first_rack.progress() > 0.0 and first_rack.progress() < 1.0,
		"reserved compute lights up through a timed power transition")
	normal._last_ticks -= 60_000_000
	studio._tick(1.0)
	_check(not studio.argus.state.running and studio.argus.archive_reveal > 0,
		"completed research grows live knowledge storage")
	_check(first_rack.target.y == first_rack.target.x,
		"research completion clears the reserved color and preserves any service load")
	studio.free()

	var test_session := PlaytestSession.new()
	var test_profile := test_session.open_playtest(path.path_join("studio-playtest"))
	_check(test_profile["ok"], "pixel game opens its independent test profile")
	if not test_profile["ok"]:
		return
	studio = Studio.instantiate()
	studio.configure_game(test_session.query, test_session.submit, test_profile, func() -> void: pass)
	root.add_child(studio)
	studio.set_process(false)
	_check(studio.buttons.speed.get_rect().end.y < studio.shop_area.position.y,
		"the live test speed sits above the full-height order sheet")
	for level in 10:
		studio.buttons["playtest_level_%d" % level].pressed.emit()
		_check(studio.live.level == level, "pixel game jumps to checkpoint %d" % (level+1))
		if level < 7:
			_check(studio.argus.visible and not studio.world.visible and studio.argus.knowledge.generation == level+1,
				"three-dimensional workshop installs model %d" % (level+1))
		else:
			_check(studio.world.visible and not studio.argus.visible, "the late-scale scene replaces the workshop")
	studio.buttons.playtest_preset_expanded.pressed.emit()
	_check(studio.live.level == 9 and studio.live.agents[4].count > 0, "expanded ALEPH preset has a paying A5 population")
	studio.buttons.playtest_level_2.pressed.emit()
	_check(studio.live.level == 2 and studio.live.iq > studio.live.base_iq, "the next model shortcut uses the selected preset")
	studio.buttons.playtest_preset_release.pressed.emit()
	_check(studio.live.level == 2 and studio.live.iq == studio.live.base_iq, "release preset reloads the current generation")
	studio.buttons.model.pressed.emit()
	_check(_button(studio.model_menu,"返回正常玩法") != null, "the model menu exposes the normal save from test mode")
	world_events = _button(studio.model_menu,"事件")
	_check(world_events != null, "playtest can enter world events through the model dropdown")
	if world_events != null:
		world_events.pressed.emit()
		_check(_button(studio.model_menu,"试玩") != null, "world events retain test controls in the playtest profile")
		studio.model_menu.dismiss()
		studio.buttons.model.pressed.emit()
	studio.model_menu.find_child("Model9", true, false).pressed.emit()
	studio.buttons.speed.pressed.emit()
	_check(test_session.query()["playtest_speed"] == 10, "pixel game changes the real test session's speed")
	studio.buttons.playtest_level_0.pressed.emit()
	_check(studio.live.level == 0 and studio.argus.knowledge.generation == 1 and studio.argus.pulses.is_empty(),
		"jumping back to ECHO restores its workshop and clears feedback")
	_check(normal.query()["capacity"] == 156, "test profile changes leave the normal profile intact")
	_crowd_salute_flow(studio)
	_payout_flow(studio,test_session)
	_locked_order_flow(studio,test_session)
	_world_order_flow(studio,test_session)
	studio.free()


func _world_order_flow(studio, session: PlaytestSession) -> void:
	for scenario: Dictionary in [
		{"stage":"L4", "event":"hospital_bundle", "choice":"1"},
		{"stage":"L8", "event":"sun_auction", "choice":"2"},
	]:
		_check(session.submit({"type":"playtest_jump", "id":scenario.stage, "preset":"expanded"}).ok,
			"load workshop for inline world orders")
		session.submit({"type":"set_admission_paused", "paused":true})
		studio._reset_view()
		studio._refresh()
		_check(session.submit({"type":"playtest_world_event", "id":scenario.event}).ok,
			"send an order to the workshop")
		studio._refresh()
		var active: Array = studio.live.world.active
		var row: Dictionary = {}
		for event: Dictionary in active:
			if event.id == scenario.event: row = event
		_check(not row.is_empty() and studio.event_strip._cards.has(row.key), "offer appears in the workshop")
		if row.is_empty() or not studio.event_strip._cards.has(row.key): return
		var key: String = row.key
		var entry: Dictionary = studio.event_strip._cards[key]
		_check(studio.rows.all(func(item: Dictionary) -> bool: return item.get("event_key") != key),
			"contracts and their alternatives never appear in the purchase list")
		studio._show_world("active")
		_check(studio.model_menu.find_children("Choose_*", "Button", true, false).is_empty(),
			"the current-events archive has no duplicate transaction controls")
		studio.model_menu.dismiss()
		entry.offer.pressed.emit()
		_check(entry.options.visible and entry.choices.has(scenario.choice), "expanding a card exposes its quotes")
		if not entry.choices.has(scenario.choice): return
		var choice: Dictionary = entry.choices[scenario.choice]
		_check(choice.price.text.begins_with("支出") and not choice.gains.text.is_empty()
			and not choice.button.disabled, "inline pricing and consequences match the available offer")
		choice.button.pressed.emit()
		_check(not studio.model_menu.visible and studio.event_strip._cards.has(key),
			"accepting in the workshop keeps the same event card on screen")
		if not studio.event_strip._cards.has(key): return
		entry = studio.event_strip._cards[key]
		_check(entry.tags.has("待履约") and entry.receipts.text.begins_with("已接单"), "signed orders show their status and immediate receipt")
		if scenario.event == "hospital_bundle":
			_check(entry.contract_progress.text.begins_with("付费人类净增 0 / "), "the hospital card counts actual paid growth since signing")
			var event_world := session._economy._world
			var signed: Dictionary = event_world.state.active[0]
			var context := session._economy._world_context()
			context.humans = signed.contract_baseline.humans - 100
			_check(event_world._contract_progress(signed, context).contains("当前较签约时减少 100"),
				"a drop below the signing baseline is described in words")
			session.submit({"type":"set_admission_paused", "paused":false})
			studio._refresh()
			_check(studio.event_strip._cards[key].receipts.text.contains("已结算"), "the hospital order settles on its original card")
		else:
			_check(entry.options.visible and entry.choices.has("complete"), "the next payment is available in the expanded card")
			if not entry.choices.has("complete"): return
			session.set_paused(true)
			var balance: float = session._economy._state.cash
			session._economy._state.cash = 0
			studio._refresh()
			_check(entry.choices.complete.button.disabled and entry.choices.complete.reason.text.contains("余额不足"),
				"the open quote immediately reflects insufficient cash")
			session._economy._state.cash = balance
			studio._refresh()
			_check(not entry.choices.complete.button.disabled, "the same button becomes available when funds return")
			entry.choices.complete.button.pressed.emit()
			entry = studio.event_strip._cards[key]
			_check(entry.clock.visible and entry.deliveries.text.begins_with("待到账"), "paid goods show scheduled delivery on the same card")
			var deliveries: Array = studio.live.world.deliveries
			var until := float(deliveries[0].due) - float(studio.live.time) if not deliveries.is_empty() else 0.0
			session._economy.advance(until + 1.0, false)
			studio._refresh()
			_check(not studio.event_strip._cards[key].deliveries.visible
				and studio.event_strip._cards[key].receipts.text.contains("算力到账"), "delivery replaces the countdown with an in-card receipt")

	_direct_world_purchase(studio, session)
	session.submit({"type":"playtest_jump", "id":"L2", "preset":"expanded"})
	session.set_paused(true)
	session.submit({"type":"playtest_world_event", "id":"customs"})
	studio._reset_view()
	studio._refresh()
	var first: Dictionary = studio.rows[0]
	_check(first.has("limited_until") and first.id == "L2/BUY/rack"
		and float(first.limited_until) > float(studio.live.time), "a normal purchase with a temporary term is also pinned")
	var last_pinned: int = studio.rows.find_custom(func(row: Dictionary) -> bool: return not row.has("limited_until"))
	_check(last_pinned > 0 and studio.rows.slice(last_pinned).all(func(row: Dictionary) -> bool: return not row.has("limited_until")),
		"every limited quote is grouped ahead of regular orders")
	session._economy.advance(float(first.get("limited_until", studio.live.time)) - float(studio.live.time) + 1.0, false)
	studio._refresh()
	_check(not studio.rows[0].has("limited_until"), "expired temporary terms leave the pinned group")


func _direct_world_purchase(studio, session: PlaytestSession) -> void:
	session.submit({"type":"playtest_jump", "id":"L8", "preset":"expanded"})
	session.set_paused(true)
	_check(session.submit({"type":"playtest_world_event", "id":"secondary_quote"}).ok, "open a direct limited purchase")
	studio._reset_view()
	studio._refresh()
	var item: Dictionary = studio.rows[0]
	_check(item.has("event_purchase") and item.limited_until > studio.live.time
		and studio._order_tooltip(Vector2.ZERO).contains("剩余"), "the direct purchase is pinned with its price and deadline")
	if not item.has("event_purchase"): return
	_check(item.event_purchase.summary.begins_with("增加算力 ") and item.event_purchase.summary.contains("分批到账"),
		"the limited purchase names the increase and the delivery schedule")
	var key: String = item.event_key
	var entry: Dictionary = studio.event_strip._cards[key]
	_check(not entry.offer.visible and not entry.clock.visible and entry.guidance.text.contains("采购单"),
		"the corresponding world card only announces the direct purchase")
	var before_cash: float = studio.live.cash
	var before_capacity: float = studio.live.capacity
	var amount := ceilf(float(studio.live.pack) * 0.5)
	session._economy._state.cash = 0
	studio._refresh()
	_check(studio.buttons.row0.disabled and studio._order_tooltip(Vector2.ZERO).contains("余额不足"),
		"an unaffordable direct purchase is unavailable and explains why")
	session._economy._state.cash = before_cash
	studio._refresh()
	studio.buttons.row0.pressed.emit()
	_check(studio.live.cash == before_cash-item.cash and studio.live.capacity == before_capacity+amount
		and studio.rows.all(func(row: Dictionary) -> bool: return row.get("event_key") != key),
		"one click buys and closes the quote, crediting the first part")
	_check(not session.submit({"type":"world_choice", "id":key, "choice":item.event_purchase.id}).ok
		and session.query().cash == before_cash-item.cash, "a stale repeat cannot charge the purchase twice")
	entry = studio.event_strip._cards[key]
	_check(entry.receipts.text.contains("已购入") and entry.deliveries.text.contains("待到账"),
		"the existing event card shows the purchase receipt and delivery")
	var deliveries: Array = studio.live.world.deliveries
	_check(deliveries.size() == 1 and deliveries[0].source == key, "the second part belongs to the same event")
	if deliveries.is_empty(): return
	session._economy.advance(float(deliveries[0].due)-float(studio.live.time)+1.0, false)
	studio._refresh()
	_check(studio.live.capacity == before_capacity+amount*2 and not studio.event_strip._cards[key].deliveries.visible,
		"the second part arrives automatically")


func _crowd_salute_flow(studio) -> void:
	var cues: Array[String] = []
	studio.crowd_salute_started.connect(func(id: String, level: int) -> void: cues.append("%s:%d" % [id,level]))
	studio.buttons.row1.pressed.emit() # Human recruitment
	studio.buttons.row0.pressed.emit() # Compute
	_check(cues.is_empty(), "pure recruitment and compute orders have no salute cue")
	_check(not studio.dialogue.busy(), "plain recruitment and compute orders enqueue no dialogue")
	studio.buttons.row2.pressed.emit()
	studio.buttons.row2.pressed.emit()
	_check(cues == ["L1/BUY/fee:1"], "the sound hook fires when the first purchased salute starts")
	var words: Array[String] = []
	var animated := false
	for i in 100:
		studio._advance_argus(0.04)
		animated = animated or studio.argus.crowd.material_override.get_shader_parameter("salute_age") > 0.0
		for line: Dictionary in studio.dialogue.lines:
			if not words.has(line.text): words.append(line.text)
	_check(animated, "the workshop renders the active salute")
	_check(cues == ["L1/BUY/fee:1","L1/BUY/fee:1"], "a rapid second purchase earns its own performance")
	_check(words.size() == 2 and words.all(func(line): return line.trim_prefix("“").trim_suffix("”") in studio.Dialogue.Corpus.data[0].purchase),
		"back-to-back purchases show two different voices from the current model's pool")
	studio.buttons.playtest_level_9.pressed.emit()
	_check(studio.world.salute.age < 0.0 and not studio.dialogue.busy(),
		"jumping model clears the previous crowd performance")

func _payout_flow(studio, session: PlaytestSession) -> void:
	studio.buttons.playtest_level_0.pressed.emit()
	studio._advance_argus(1.6)
	for i in 2:
		var previous: int = studio.last_payer
		session._last_ticks -= 2_000_000
		studio._tick(2.0)
		_check(studio.payout > 0 and studio.payout_source is Vector3, "subscription payout starts in the 3D crowd")
		_check(studio.last_payer != previous and studio.last_payer < studio.argus.crowd.paid,
			"successive payouts choose different paying people")
		studio._advance_argus(2.0)
		_check(studio.payout_age == 0.0, "payout finishes after reaching the vault")


func _locked_order_flow(studio, session: PlaytestSession) -> void:
	var purchase: Dictionary = studio.rows[studio.current_order_count]
	_check(purchase.reason == "model_locked" and purchase.required_level == 2 and purchase.required_model == "HERMES",
		"future purchases show the unlocking generation")
	_check(not purchase.available and studio._order_shortcut(studio.current_order_count) == 0,
		"future purchase rows have no action shortcut")
	var help: String = studio._order_tooltip(Vector2(0,studio.current_order_count*studio.ROW_H))
	_check(help.begins_with(purchase.description) and help.contains("需 L02 HERMES"), "future purchases expose rules and an unlock requirement")
	studio._order(studio.current_order_count)
	_check(not session.submit({"type":"purchase","id":purchase.id}).ok, "the economy rejects future purchases")
	studio.buttons.labtab.pressed.emit()
	var study: Dictionary = studio.rows[studio.current_order_count]
	_check(not study.available and study.required_model == "HERMES", "future research is visible and locked too")
	_check(not session.submit({"type":"research","id":study.id}).ok, "the economy rejects future research")
	studio.buttons.playtest_level_1.pressed.emit()
	_check(studio.live.purchases.any(func(row: Dictionary) -> bool: return row.id == purchase.id and row.has("cash")),
		"entering HERMES promotes its catalog preview to a live purchase quote")
	_check(studio.live.research.any(func(row: Dictionary) -> bool: return row.id == study.id and row.has("capacity")),
		"entering HERMES promotes its catalog preview to a live research quote")
	_check(studio.rows[studio.current_order_count].required_level == 3, "HERMES previews begin at ARGUS")
	studio.buttons.playtest_level_9.pressed.emit()
	_check(studio.rows.size() == studio.current_order_count, "the final generation has no future rows")


func _title_flow(path: String) -> void:
	var main = preload("res://ui/main.tscn").instantiate()
	main.save_path = path
	root.add_child(main)
	var menu = main._menu
	_check(menu.visible and main._desk == null and main._opening == null, "launch opens the title first")
	_button(menu, "新游戏").pressed.emit()
	_check(main._opening != null and not Session.list_slots(path)[0].occupied, "new game enters the prologue before starting its clock")
	for shot in preload("res://opening/shots.gd").SHOTS:
		main._opening._advance()
	await process_frame
	await process_frame
	_check(main._desk != null and main._session.slot_id == 1, "the last frame opens ECHO in the first empty slot")
	var desk = main._desk
	if desk == null: return
	desk.set_process(false)
	_check(desk.company_starting() and not desk.order_scroll.visible and not desk.buttons.evolve.visible,
		"new company is staged before enabling its controls")
	_check(not desk.argus.service_deck.visible and not desk.argus.towers[0].visible and not desk.argus.knowledge.visible
		and desk.argus.crowd.payer_count() == 0, "the presentation starts with an empty workshop")
	var initial: Dictionary = main._session.query()
	var render_size: Vector2i = desk.frame.size
	var centered: Vector2 = desk.image.position
	var hidden_offset: Vector2 = desk._setup_panel_offset()
	_check(desk.status_panel.position.y + hidden_offset.y >= floorf(desk.size.y)
		and desk.scene_panel.end.y + desk._setup_scene_growth(hidden_offset).y == desk.status_panel.end.y,
		"the status bar starts below the window and the workshop occupies its space")
	_check(initial.cash == 900.0 and initial.time == 0.0 and initial.humans == 24 and initial.iq == 10.0,
		"the simulation starts with the canonical values and its clock paused")
	_check(not desk._submit({"type":"purchase","id":"L1/BUY/rack"}).ok, "a purchase cannot slip through during setup")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape, true)
	_check(menu.visible and not desk.can_process(), "Escape pauses the company during assembly")
	_check(menu._stack.get_children().map(func(button: Button) -> String: return button.text)
		== ["继续", "保存", "返回", "退出"], "the pause menu contains exactly four actions in order")
	_button(menu, "继续").pressed.emit()
	_check(main._session._clock_paused, "resuming the presentation leaves the economy paused")
	_advance_setup(desk, Startup.rack_contact(0,desk.argus.active_slots)+0.04)
	_check(desk.argus.towers[0].visible and desk.argus.rack_flashes[0] > 0.0 and desk.argus.crowd.payer_count() == 0,
		"the first rack seats with an impact before any users arrive")
	_advance_setup(desk, Startup.CUSTOMERS+0.22)
	var first_wave: int = desk.argus.crowd.payer_count()
	_check(desk.argus.crowd.airborne > 0 and first_wave > 0 and first_wave < initial.humans
		and Startup.count_fraction(desk.startup_age) == 0.0, "the first visitors drop in while the counters are still at zero")
	var first_head: Vector3 = desk.argus.crowd.payer(0).head
	_check(first_head.y > Startup.Crowd.FLOOR+25.0, "the first visitor enters well above the workshop")
	var reactions := {}
	var last_visitor_count := first_wave
	while desk.startup_age < Startup.COUNTERS:
		desk._advance_company_setup(0.05)
		var visitors: int = desk.argus.crowd.payer_count()
		_check(visitors >= last_visitor_count and visitors <= initial.humans, "entrance releases a growing prefix")
		last_visitor_count = visitors
		if desk.entrance_line.is_empty() or reactions.has(desk.entrance_line.text): continue
		var text: String = desk.entrance_line.text
		var head: Vector3 = desk.entrance_line.head
		_check(text in Startup.REACTIONS and head.y > Startup.Crowd.ENTRANCE_SPEECH_HEIGHT
			and desk.murmur.is_empty(), "a new entrance reaction belongs to a visitor still falling")
		reactions[text] = true
	_check(reactions.size() == 2, "ECHO's entrance has two distinct reactions")
	_advance_setup(desk, Startup.COUNTERS+0.34)
	var count := Startup.count_fraction(desk.startup_age)
	_check(desk.argus.crowd.airborne == 0 and desk.argus.crowd.payer_count() == initial.humans and count > 0.0 and count < 1.0,
		"users are on the ground while the display counts up")
	_check(desk.order_scroll.visible and not desk.order_scroll.can_process() and not desk.buttons.buytab.visible
		and desk.image.position.x < centered.x and desk.image.position.x > desk.scene_area.position.x
		and desk.frame.size == render_size
		and is_equal_approx(desk.order_scroll.position.x-desk.ORDER_INSET.x-desk.scene_panel.end.x-desk._setup_panel_offset().x,desk.PANEL_GAP),
		"the drawer slides in with the scene gutter and without resizing its render target or enabling input")
	var entry_offset: Vector2 = desk._setup_panel_offset()
	_check(entry_offset.y > 0.0 and entry_offset.y < hidden_offset.y and not desk.buttons.admission.visible
		and desk.image.position.y < centered.y and desk.image.position.y > desk.scene_area.position.y,
		"the status bar rises with the drawer and gives the workshop back its final height")
	_check(desk._n(10_000,0.5) == "0.5万" and desk._n(10_000,1.0) == "1万" and desk._n(24,0.48) == "11",
		"the count-up retains the target units, keeps whole counts, and moves for exact large totals")
	_check(main._session.query().time == 0.0 and desk.live.cash == initial.cash, "presentation never earns income")
	_advance_setup(desk, Startup.READY)
	_check(not desk.company_starting() and desk.order_scroll.visible and desk.buttons.evolve.visible
		and desk.order_scroll.can_process() and desk.buttons.admission.visible and desk.image.position == desk.scene_area.position
		and not main._session._clock_paused and desk.live.cash == initial.cash, "the exact initial state hands off to gameplay")
	main._session._last_ticks -= 2_000_000
	_check(main._session.query().cash > initial.cash, "ordinary income kicks in after the handoff")
	root.push_input(escape, true)
	_check(menu.visible and not main._desk.can_process(), "Escape pauses the playable company")
	_button(menu, "保存").pressed.emit()
	menu.find_child("Slot_2", true, false).pressed.emit()
	_check(main._session.slot_id == 2, "save-as moves subsequent saves to the selected slot")
	_button(menu, "返回").pressed.emit()
	_button(menu, "继续游戏").pressed.emit()
	_check(main._opening == null and main._desk != null and main._session.slot_id == 2, "continue goes straight to the last saved company")
	var resumed_desk = main._desk
	resumed_desk.set_process(false)
	_check(resumed_desk.company_starting() and main._session._clock_paused, "title continue assembles the saved workshop")
	_advance_setup(resumed_desk, Startup.READY)
	root.push_input(escape,true)
	root.push_input(escape,true)
	_check(not menu.visible and main._desk == resumed_desk and not main._session._clock_paused,
		"pressing Escape in the pause menu resumes the loaded workshop")
	root.push_input(escape, true)
	_button(menu, "返回").pressed.emit()
	_button(menu, "新游戏").pressed.emit()
	_check(main._opening != null and main._desk == null, "a second new game also shows the prologue")
	main._opening._finish()
	await process_frame
	await process_frame
	_check(main._desk.company_starting(), "skipping the prologue still assembles the fresh workshop")
	main.free()

func _verify_saved_startup(directory: String, catalog: Catalog) -> void:
	var checkpoints: Dictionary = _json(PlaytestSession.CHECKPOINTS_PATH).presets
	for level in range(1,9):
		var model := "L%d" % level
		var preset := "release" if level == 7 else "expanded"
		var start: Dictionary = checkpoints[preset][model].duplicate(true)
		if level == 4:
			start.state.capacity = 90_000_000.0
		if level == 7:
			start.state.capacity += 2_000_000_000
			start.state.compute_installations = 2_400
		var economy := Economy.new(catalog)
		_check(economy.restore(start), "%s saved workshop fixture restores" % model)
		if level == 7:
			_check(economy.command({"type":"research","id":"L7/RES/signal"}).ok, "L07 can save a running job")
			economy.command({"type":"set_admission_paused","paused":true})
			_check(economy.command({"type":"purchase","id":"L7/BUY/market"}).ok, "L07 can save a waiting queue")
		var base := directory.path_join("startup-" + model)
		var wall := Time.get_unix_time_from_system() - 2.0
		_check(SaveStore.new(base).save(economy.export_state(),wall) == OK, "%s saved workshop fixture writes" % model)
		var main = preload("res://ui/main.tscn").instantiate()
		main.save_path = base
		root.add_child(main)
		if level % 2 == 0:
			_button(main._menu,"读取存档").pressed.emit()
			main._menu.find_child("Slot_1",true,false).pressed.emit()
		else:
			_button(main._menu,"继续游戏").pressed.emit()
		var desk = main._desk
		_check(desk != null and main._opening == null, "%s title loads without a prologue" % model)
		if desk == null:
			main.free()
			continue
		if level == 8:
			_check(not desk.company_starting() and not main._session._clock_paused, "L08 opens its orbital scene with its clock running")
			main.free()
			continue
		desk.set_process(false)
		var yard = desk.argus
		var saved: Dictionary = main._session.query()
		_check(saved.level == level-1 and saved.time > start.state.time and saved.cash > economy.snapshot().cash,
			"%s assembly uses the saved generation and credited offline income" % model)
		_check(desk.company_starting() and main._session._clock_paused and not desk.order_scroll.visible,
			"%s starts with the simulation and controls paused" % model)
		_check(yard.hardware_level == level-1 and yard.active_slots > 0 and not yard.service_deck.visible
			and not yard.towers[0].visible and not yard.array_structure.visible and not yard.research_progress.visible
			and yard.settled_racks.multimesh.visible_instance_count == 0 and not yard.crowd.visible and yard.crowd.payer_count() == 0,
			"%s selects its equipment but starts visually empty" % model)
		var racks: int = yard.active_slots
		var interval := Startup.rack_interval(racks)
		_advance_setup(desk,Startup.RACK+interval*0.45)
		_check(yard.towers[0].visible and not yard.towers[1].visible and yard.tower_heights[0] > 3.0,
			"%s launches its first main device before revealing its second" % model)
		_check(_rack_bottom_on_screen(yard,yard.towers[0].position) < 0.0,
			"%s starts its first main device completely above the viewport" % model)
		if racks > yard.INDIVIDUAL_RACKS+1:
			var batch_launch := Startup.RACK+interval*float(yard.INDIVIDUAL_RACKS)
			_advance_setup(desk,batch_launch+interval*0.45)
			_check(yard.settled_racks.multimesh.visible_instance_count == 1 and yard.settled_racks.position == Vector3.ZERO,
				"%s streams individual devices through the stationary render batch" % model)
			var projection: Vector4 = yard.settled_racks.material_override.get_shader_parameter("startup_skyline")
			var skyline := Plane(Vector3(projection.x,projection.y,projection.z),projection.w)
			var highest := 0
			for index in racks:
				if yard.rack_cells[index].y > yard.rack_cells[highest].y: highest = index
			for index in [yard.INDIVIDUAL_RACKS,highest,racks-1]:
				var rest: Vector3 = yard._rack_position(index)
				var rise: Vector3 = yard._startup_rack_offset(index,skyline)
				var launch_y := _rack_bottom_on_screen(yard,rest+rise)
				var landing_y := _rack_bottom_on_screen(yard,rest)
				_check(launch_y < 0.0 and landing_y-launch_y > yard.render_size.y*0.20,
					"%s starts device %d out of sight and gives it a visible approach" % [model,index])
			if level in [4,7]:
				var all_above_frame := true
				for index in racks:
					var at: Vector3 = yard._rack_position(index)+yard._startup_rack_offset(index,skyline)
					if _rack_bottom_on_screen(yard,at) < 0.0: continue
					all_above_frame = false
					break
				_check(all_above_frame, "%s starts every installed device above the viewport" % model)
		var last_contact := Startup.rack_contact(racks-1,racks)
		var array_start := Startup.array_start(int(yard.array_anchor),racks)
		_advance_setup(desk,maxf(last_contact+0.20,array_start+Startup.DROP+0.05))
		_check(yard.towers[0].visible and yard.array_structure.visible == (level >= 5) and yard.crowd.payer_count() == 0,
			"%s lands the actual racks and optional array before arrivals" % model)
		_check(yard.tower_heights[0] == 0.0
			and yard.settled_racks.multimesh.visible_instance_count == maxi(0,racks-yard.INDIVIDUAL_RACKS),
			"%s leaves all delivered devices installed at their own sockets" % model)
		_verify_rack_grid(yard, racks, "%s after opening" % model)
		var delay: float = desk.startup_delay
		_check(delay <= 1.85 and Startup.CUSTOMERS+delay > last_contact, "%s bounds the hardware arrival window" % model)
		_advance_setup(desk,Startup.CUSTOMERS+delay+0.22)
		var first_wave: int = yard.crowd.payer_count()
		_check(yard.crowd.airborne > 0 and first_wave > 0 and first_wave < yard.crowd.live_sample.paid,
			"%s reveals only its earliest arrivals" % model)
		for kind in yard.crowd.distant.size():
			var total: int = yard.crowd.live_sample.far[kind]
			if total <= 1: continue
			var displayed: int = yard.crowd.distant[kind].multimesh.visible_instance_count
			_check(displayed > 0 and displayed < total, "%s streams GPU cohort %d" % [model,kind])
		if level == 7:
			_check(not saved.job.is_empty() and yard.research_progress.visible and yard.crowd.displayed_waiting > 0
				and yard.crowd.live_sample.far[2] > 0, "L07 presents running research, waiting users and both Agent cohorts")
		_advance_setup(desk,Startup.COUNTERS+delay+0.30)
		_check(yard.crowd.airborne == 0 and yard.crowd.entrance_started < 0.0
			and yard.crowd.payer_count() == yard.crowd.live_sample.paid
			and main._session.query().time == saved.time,
			"%s visitors all land before the counters rise, with the economy still paused" % model)
		_advance_setup(desk,Startup.READY+delay)
		_check(not desk.company_starting() and not main._session._clock_paused and desk.order_scroll.visible
			and desk.live.cash == saved.cash and desk.live.job == saved.job,
			"%s hands the exact loaded state to a running workshop" % model)
		_verify_rack_purchase(main, model, racks)
		main.free()

func _verify_rack_grid(yard, count: int, label: String) -> void:
	var first: Vector3i = yard.rack_cells[0]
	var origin: Vector3 = yard._rack_position(0)
	var step_x: Vector3 = yard._rack_position(1)-origin
	var step_z: Vector3 = yard._rack_position(2)-origin
	var step_y := Vector3.UP*float(yard.RACK_PITCH_Y)
	var bases: MultiMesh = yard.foundations.multimesh
	var base_size := bases.mesh.get_aabb().size
	# The headless renderer does not retain MultiMesh instance transforms.
	var read_instances := DisplayServer.get_name() != "headless"
	_check(step_x.x+0.001 >= base_size.x and -step_z.z+0.001 >= base_size.z,
		"%s fits the bases side by side" % label)
	var lattice := true
	var seated := true
	for index in count:
		var cell: Vector3i = yard.rack_cells[index]-first
		var expected := origin+step_x*cell.x+step_y*cell.y+step_z*cell.z
		var socket: Vector3 = yard._rack_position(index)
		lattice = lattice and socket.distance_to(expected) < 0.001
		if index < yard.INDIVIDUAL_RACKS:
			seated = seated and yard.towers[index].position.is_equal_approx(socket)
		elif read_instances:
			var batch: MultiMesh = yard.settled_racks.multimesh
			seated = seated and batch.get_instance_transform(index-yard.INDIVIDUAL_RACKS).origin.is_equal_approx(socket)
	_check(lattice, "%s has uniform spacing across both ground axes and up each stack" % label)
	_check(seated, "%s seats individual and batched devices exactly at their sockets" % label)
	var bases_aligned: bool = bases.visible_instance_count == yard.occupied_footings.size()
	if read_instances:
		var index := 0
		for cell: Vector2i in yard.occupied_footings:
			var at := origin+step_x*(cell.x-first.x)+step_z*(cell.y-first.z)-step_y*first.y
			bases_aligned = bases_aligned and bases.get_instance_transform(index).origin.distance_to(at) < 0.001
			index += 1
	_check(bases_aligned, "%s centers the foundations under the same grid" % label)

func _verify_rack_purchase(main, model: String, previous_count: int) -> void:
	var desk = main._desk
	var yard = desk.argus
	main._session.set_paused(true)
	var order := "%s/BUY/rack" % model
	_check(main._session.submit({"type":"purchase","id":order}).ok, "%s places an actual hardware order" % model)
	desk._refresh()
	var count: int = yard.active_slots
	var drops: int = yard.rack_drops.size()
	_check(drops > 0 and drops == count-previous_count, "%s schedules a drop for every purchased rack" % model)
	if drops == 0: return
	for index in range(previous_count,count):
		var flight: MeshInstance3D = yard._flight_rack(index)
		var landing: Vector3 = yard._rack_position(index)
		_check(flight.mesh == yard.hardware[yard.hardware_level].rack and flight.position.y > landing.y+7.0,
			"%s launches device %d above its landing with the generation's main model" % [model,index])
	for i in 60: desk._advance_argus(1.0/30.0)
	_check(yard.rack_drops.is_empty() and yard._seated_count() == count, "%s lands the whole order" % model)
	_verify_rack_grid(yard,count,"%s after the purchase" % model)

func _rack_bottom_on_screen(yard, position: Vector3) -> float:
	var bounds: AABB = yard.towers[0].mesh.get_aabb()
	var bottom := -INF
	for i in 8:
		var at: Vector3 = yard.to_global(position+bounds.get_endpoint(i))
		if yard.camera.is_position_behind(at): return INF
		bottom = maxf(bottom,yard.camera.unproject_position(at).y)
	return bottom

func _advance_setup(desk, to: float) -> void:
	while desk.company_starting() and desk.startup_age < to:
		desk._advance_company_setup(minf(0.05,to-desk.startup_age))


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

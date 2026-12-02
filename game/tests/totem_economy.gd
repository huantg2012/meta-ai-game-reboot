extends SceneTree

const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")
const World = preload("res://core/world_events.gd")
const Store = preload("res://local/save_store.gd")

var catalog: Catalog
var presets: Dictionary
var events: Dictionary
var failures := PackedStringArray()


func _initialize() -> void:
	catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")))
	presets = JSON.parse_string(FileAccess.get_file_as_string("res://data/playtest-checkpoints.json")).presets
	events = World.load_data()
	_ownership_and_research()
	_delivery()
	_retired_receipts()
	_imported_totem_effects()
	if failures.is_empty():
		print("通过：外部模型开放后的购置与切换、分批交付、旧图腾退款、在研项目迁移和离线读档。")
	for message: String in failures: push_error(message)
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)


func _company(level: int, with_events := false, rules: Catalog = null) -> Economy:
	var economy := Economy.new(rules if rules != null else catalog, 0.0, events if with_events else {}, 51)
	var save: Dictionary = presets.release["L%d" % level].duplicate(true)
	save.state.cash = 1.0e14
	save.state.capacity *= 20.0
	_check(economy.restore(save), "old save restores without totems")
	return economy


func _act(company: Economy, type: String, id: String) -> Dictionary:
	return company.command({"type":type, "id":id})


func _ownership_and_research() -> void:
	var company := _company(5)
	var previous := company.view()
	_check(previous.totems.map(func(row): return row.id) == ["penguin","twin_towers"] and previous.active_totem == "", "remaining catalog entries")
	for row: Dictionary in previous.totems:
		_check(not row.model_ready and not row.can_buy and not row.can_activate, "no model-less purchases or activations")
		_check(_act(company, "buy_totem", row.id).get("reason") == "model_pending", "missing art cannot be sold")
	for id in ["black_hole", "eye"]:
		_check(not _act(company,"buy_totem",id).ok and not _act(company,"activate_totem",id).ok, "retired totem cannot be bought or activated")

	var imported: Catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")), ["penguin", "twin_towers"])
	company = _company(5, false, imported)
	_check(_act(_company(3, false, imported), "buy_totem", "penguin").get("reason") == "wrong_stage", "honor debut generation")
	var poor := Economy.new(imported)
	var empty := company.export_state()
	empty.state.cash = 0.0
	_check(poor.restore(empty) and _act(poor, "buy_totem", "penguin").get("reason") == "cash", "cannot purchase without funds")
	_check(_act(company, "activate_totem", "penguin").get("reason") == "not_owned", "ownership required")
	var price := float(previous.totems[0].cash)
	_check(_act(company, "buy_totem", "penguin").ok and company.snapshot().cash == previous.cash - price, "exact permanent purchase debit")
	_check(_act(company, "buy_totem", "penguin").get("reason") == "already_owned" and company.snapshot().cash == previous.cash - price, "retry cannot charge twice")
	_check(company.snapshot().active_totem == "" and _act(company, "buy_totem", "twin_towers").ok, "buying alone does not activate")
	var id := "L5/RES/product"
	var regular := company._job_quote("research", id)
	_check(_act(company, "activate_totem", "penguin").ok, "first activation")
	_check(not company.command({"type":"research","id":id,"quote":regular.world_quote}).ok, "reject stale quote")
	_check(_act(company,"research",id).ok, "start ordinary research")
	company.advance(479, false)
	_check(_act(company,"activate_totem","twin_towers").get("reason") == "totem_cooldown", "cooldown spans offline accrual")
	company.advance(1, false)
	var mid := company.snapshot()
	var preview: Dictionary = company.view().totems[1]
	_check(_act(company,"activate_totem","twin_towers").ok, "switch at eight minutes")
	var switched := company.snapshot()
	_check(switched.job.ends == mid.job.ends and switched.job.progress == mid.job.progress and switched.locked == mid.locked
		and switched.cash == mid.cash, "switch preserves completed research, signed lock and paid price")
	_check(is_equal_approx(switched.revenue, preview.revenue) and switched.revenue > mid.revenue, "activation matches forecast")
	var copy := _company(5, false, imported)
	_check(copy.restore(JSON.parse_string(JSON.stringify(company.export_state(), "", false, true))), "active formation and project persist")
	_check(is_equal_approx(copy.snapshot().job.progress, switched.job.progress) and copy.snapshot().active_totem == "twin_towers", "reload preserves active progress")
	copy.advance_to(switched.job.ends - 1, false)
	_check(not copy.snapshot().job.is_empty(), "offline job cannot finish early")
	copy.advance(1, false)
	_check(copy.snapshot().job.is_empty() and copy.export_state().state.learned.has(id), "offline research settles on time")
	var faulty := copy.export_state()
	faulty.state.active_totem = "unknown"
	_check(not copy.restore(faulty) and copy.snapshot().active_totem == "twin_towers", "reject invalid ownership atomically")


func _delivery() -> void:
	# Exercise both shop entry points with a real hardware price modifier.
	var imported: Catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")), ["penguin", "twin_towers"])
	var company := _company(5, true, imported)
	var rack := "L5/BUY/rack"
	var original := company._purchase_quote(rack)
	for id in ["penguin","twin_towers"]: _check(_act(company,"buy_totem",id).ok, "own "+id)
	_check(_act(company,"activate_totem","twin_towers").ok, "activate towers")
	company.advance(480, false)
	var delay: Dictionary = events.coolant.duplicate(true)
	delay.terms.append({"op":"split", "target":"rack", "value":0.45})
	company._world.start(delay, company.snapshot().time)
	var quote := company._purchase_quote(rack)
	var start := company.view()
	var credited := float(quote.effects[0].amount)
	_check(quote.cash == ceilf(original.cash * 1.2) and credited == original.effects[0].amount, "signed pack price and amount")
	var shop: Dictionary = start.world.active.back().purchase
	var base_offer: Dictionary = delay.choices[0]
	var baseline: Dictionary = company._world.state.active.back().baseline
	_check(shop.cost == ceilf(float(base_offer.cost) * 1.2 * float(baseline.pack_price)), "event shop quotes the hardware surcharge")
	_check(_act(company,"purchase",rack).ok and company.snapshot().capacity == start.capacity + floorf(credited * 0.45), "first shipment is booked")
	_check(company.view().compute_installations > start.compute_installations, "first shipment physically lands")
	var action := {"type":"world_choice", "id":company._world.state.active.back().key, "choice":"1"}
	var capacity := float(company.snapshot().capacity)
	var cash := float(company.snapshot().cash)
	_check(company.command(action).ok and company.snapshot().capacity == capacity + ceilf(float(baseline.pack))
		and company.snapshot().cash == cash - float(shop.cost), "event shop debits and delivers exactly its offer")
	_check(_act(company,"activate_totem","penguin").ok, "switch away before second shipment")
	var copy := _company(5, true, imported)
	_check(copy.restore(company.export_state()), "queued shipment persists")
	copy.advance(120, false)
	_check(copy.snapshot().capacity == start.capacity + credited + ceilf(float(baseline.pack)), "deferred amount frozen before switch")


func _retired_receipts() -> void:
	var company := _company(4, true)
	var rack := "L4/BUY/rack"
	var standard := company._purchase_quote(rack)
	var baseline := company.snapshot()
	var legacy := company.export_state()
	# A signed L04 pack in a previous release delivered six cylinders up
	# front and eight with the second shipment. Keep the receipt as saved.
	var order_amount := ceilf(float(standard.effects[0].amount) * 1.20)
	var first_amount := floorf(order_amount * 0.45)
	legacy.state.capacity += first_amount
	legacy.state.compute_installations += 6
	legacy.state.owned_totems = {"black_hole":true,"eye":true}
	legacy.state.active_totem = "black_hole"
	legacy.state.totem_switch_at = legacy.state.time + 300.0
	legacy.world.scheduled.append({"action":{"op":"capacity","value":1.0,"installations":8}, "due":legacy.state.time+120.0,
		"title":"预言机总线", "amount":order_amount-first_amount, "source":""})
	var temp := DirAccess.create_temp("retired-totem-save")
	var store := Store.new(temp.get_current_dir().path_join("company"))
	_check(store.save(legacy,1.0) == OK and store.load_into(company).ok, "legacy ownership loads through the rotating save store")
	var migrated := company.export_state()
	_check(migrated.state.cash == baseline.cash + 1_688_000_000.0 + 64_000_000.0 and migrated.state.owned_totems.is_empty(),
		"refund the recorded acquisition at its original price")
	_check(migrated.state.active_totem == "" and migrated.state.totem_switch_at == 0.0, "retired active formation releases its cooldown")
	_check(company.snapshot().revenue == baseline.revenue and company._purchase_quote(rack).cash == standard.cash,
		"ordinary operating terms restored")
	var signed_shipments: Array = JSON.parse_string(JSON.stringify(legacy.world.scheduled, "", false, true))
	_check(migrated.state.compute_installations == legacy.state.compute_installations and migrated.world.scheduled == signed_shipments,
		"preserve installed equipment and already signed shipment")
	_check(store.save(migrated,2.0) == OK and store.load_into(company).ok and company.snapshot().cash == migrated.state.cash,
		"rotating save round-trip cannot refund twice")
	company.advance(120,false)
	_check(company.view().compute_installations == legacy.state.compute_installations + 8 and company.snapshot().capacity == baseline.capacity + order_amount,
		"honor signed second shipment offline")
	var after := company.view()
	_check(_act(company,"purchase",rack).ok and company.view().compute_installations == after.compute_installations + 12,
		"new L04 order delivers the standard twelve modules")
	var imported: Catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")), ["penguin"])
	var with_model := _company(4, true, imported)
	legacy.state.owned_totems["penguin"] = true
	legacy.state.active_totem = "penguin"
	_check(with_model.restore(legacy) and with_model.snapshot().active_totem == "penguin" and with_model.snapshot().totem_switch_remaining == 300.0,
		"retiring inactive acquisitions preserves another active totem and its cooldown")
	legacy.state.owned_totems.black_hole = false
	_check(not with_model.restore(legacy), "invalid legacy receipt cannot receive the refund")

	# A save already migrated by the prior release contains just the second receipt.
	var studying := _company(4)
	var research := "L4/RES/product"
	_check(_act(studying, "research", research).ok, "start legacy research")
	var active_save := studying.export_state()
	var job: Dictionary = active_save.state.job
	var work := float(job.ends) - float(job.started)
	job.work = work
	job.ends = float(job.started) + work / 1.35
	active_save.state.time = float(job.started) + work * 0.4 / 1.35
	active_save.state.owned_totems = {"eye": true}
	active_save.state.active_totem = "eye"
	active_save.state.totem_switch_at = active_save.state.time + 120.0
	_check(studying.restore(active_save), "load an ongoing accelerated research project")
	var recovered := studying.snapshot()
	_check(recovered.active_totem == "" and recovered.totem_switch_remaining == 0.0 and recovered.cash == active_save.state.cash + 64_000_000.0,
		"only the outstanding receipt is refunded")
	_check(is_equal_approx(recovered.job.progress, 0.4) and is_equal_approx(recovered.job.ends - recovered.time, work * 0.6)
		and recovered.locked == job.capacity, "preserve research progress and the previously agreed compute lock")
	var saved_again := studying.export_state()
	_check(studying.restore(saved_again) and studying.snapshot().job.ends == recovered.job.ends and studying.snapshot().cash == recovered.cash,
		"subsequent loads preserve the converted deadline and cash")
	studying.advance_to(recovered.job.ends - 1.0, false)
	_check(not studying.snapshot().job.is_empty(), "converted project cannot settle early")
	studying.advance(1, false)
	_check(studying.export_state().state.learned.has(research), "converted project settles once offline")


func _imported_totem_effects() -> void:
	# Use the same two available-template IDs supplied by the asset loader on import.
	var imported := Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")), ["penguin", "twin_towers"]) as Catalog
	var company := _company(5, true, imported)
	company.command({"type":"set_admission_paused","paused":true})
	var original := company.snapshot()
	var regular := company._purchase_quote("L5/BUY/market")
	_check(_act(company,"buy_totem","penguin").ok and _act(company,"activate_totem","penguin").ok, "imported penguin can be bought and activated")
	var recruited := company._purchase_quote("L5/BUY/market")
	_check(recruited.cash == ceilf(regular.cash * 0.88) and absf(float(recruited.effects[0].amount) - float(regular.effects[0].amount) * 1.4) < 2,
		"penguin price and recruitment")
	_check(_act(company,"purchase","L5/BUY/market").ok and company.snapshot().pending == original.pending + recruited.effects[0].amount,
		"penguin candidates enter the real queue")
	company = _company(5, true, imported)
	company.command({"type":"set_admission_paused","paused":true})
	var standard := company._purchase_quote("L5/BUY/rack")
	var humans := int(company.snapshot().humans)
	var first := company.export_state()
	company._world_action({"op":"churn","value":1.0}, humans * 0.8, {})
	var lost := humans - int(company.snapshot().humans)
	_check(lost > 0 and company.restore(first), "normal churn baseline")
	_check(_act(company,"buy_totem","twin_towers").ok and _act(company,"activate_totem","twin_towers").ok, "imported towers can be bought and activated")
	_check(company._purchase_quote("L5/BUY/rack").cash == ceilf(standard.cash * 1.2), "towers raise hardware costs")
	company._world_action({"op":"churn","value":1.0}, humans * 0.8, {})
	_check(humans - int(company.snapshot().humans) == floori(lost * 0.55 + 1e-7), "towers protect actual post-safeguard losses")

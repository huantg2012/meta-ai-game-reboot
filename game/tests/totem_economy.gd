extends SceneTree

const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")
const World = preload("res://core/world_events.gd")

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
	_future_totem_effects()
	if failures.is_empty():
		print("通过：四尊图腾的购置与归属、现金与产量、分批交付、研究分段推进、退订保护和离线读档。")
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
	var company := _company(4)
	var previous := company.view()
	_check(previous.totems.size() == 4 and previous.active_totem == "", "exactly four catalog entries")
	_check(_act(_company(2), "buy_totem", "eye").get("reason") == "wrong_stage", "honor debut generation")
	var poor := Economy.new(catalog)
	var empty := company.export_state()
	empty.state.cash = 0.0
	_check(poor.restore(empty) and _act(poor, "buy_totem", "eye").get("reason") == "cash", "cannot purchase without funds")
	for row: Dictionary in previous.totems:
		if not row.model_ready:
			_check(_act(company, "buy_totem", row.id).get("reason") == "model_pending", "missing art cannot be sold")
	_check(_act(company, "activate_totem", "eye").get("reason") == "not_owned", "ownership required")
	var price := float(previous.totems[0].cash)
	_check(_act(company, "buy_totem", "eye").ok and company.snapshot().cash == previous.cash - price, "exact permanent purchase debit")
	_check(_act(company, "buy_totem", "eye").get("reason") == "already_owned" and company.snapshot().cash == previous.cash - price, "retry cannot charge twice")
	_check(company.snapshot().active_totem == "" and _act(company, "buy_totem", "black_hole").ok, "buying alone does not activate")
	var id := "L4/RES/product"
	var regular := company._job_quote("research", id)
	var evolve := company._job_quote("evolve", "L4/EVO/L5")
	_check(_act(company, "activate_totem", "eye").ok, "first activation")
	var eye := company._job_quote("research", id)
	_check(is_equal_approx(eye.duration * 1.35, regular.duration) and eye.cash == ceilf(regular.cash * 0.85)
		and eye.capacity == ceilf(regular.capacity * 1.25), "eye changes ordinary research price, speed and lock")
	_check(eye.running_capacity == ceilf(company.snapshot().used + eye.capacity) and eye.migration_capacity == regular.migration_capacity,
		"project still checks both capacity limits")
	var unchanged := company._job_quote("evolve", "L4/EVO/L5")
	_check(unchanged.cash == evolve.cash and unchanged.capacity == evolve.capacity and unchanged.duration == evolve.duration, "eye does not modify evolution")
	_check(not company.command({"type":"research","id":id,"quote":regular.world_quote}).ok, "reject stale price")
	_check(_act(company,"research",id).ok, "start ordinary research")
	company.advance(479, false)
	_check(_act(company,"activate_totem","black_hole").get("reason") == "totem_cooldown", "cooldown spans offline accrual")
	company.advance(1, false)
	var mid := company.snapshot()
	var preview: Dictionary = company.view().totems[1]
	var normal_work := float(regular.duration) - 480.0 * 1.35
	_check(is_equal_approx(preview.research_remaining, normal_work), "preview precisely projects remaining work")
	_check(_act(company,"activate_totem","black_hole").ok, "switch at eight minutes")
	var switched := company.snapshot()
	_check(is_equal_approx(switched.job.ends - switched.time, normal_work) and is_equal_approx(switched.job.progress, mid.job.progress)
		and switched.locked == mid.locked and switched.cash == mid.cash, "switch preserves completed research, signed lock and paid price")
	_check(is_equal_approx(switched.revenue, preview.revenue) and is_equal_approx(switched.revenue, previous.revenue * 0.78),
		"activation matches forecast")
	var copy := _company(4)
	_check(copy.restore(JSON.parse_string(JSON.stringify(company.export_state(), "", false, true))), "active formation and project persist")
	_check(is_equal_approx(copy.snapshot().job.progress, switched.job.progress) and copy.snapshot().active_totem == "black_hole", "reload preserves active progress")
	copy.advance_to(switched.job.ends - 1, false)
	_check(not copy.snapshot().job.is_empty(), "offline job cannot finish early")
	copy.advance(1, false)
	_check(copy.snapshot().job.is_empty() and copy.export_state().state.learned.has(id), "offline research settles on time")
	var faulty := copy.export_state()
	faulty.state.active_totem = "unknown"
	_check(not copy.restore(faulty) and copy.snapshot().active_totem == "black_hole", "reject invalid ownership atomically")


func _delivery() -> void:
	var company := _company(4, true)
	var rack := "L4/BUY/rack"
	var original := company._purchase_quote(rack)
	for id in ["eye", "black_hole"]: _check(_act(company,"buy_totem",id).ok, "own "+id)
	_check(_act(company,"activate_totem","black_hole").ok, "activate black hole")
	company.advance(480, false)
	var delay: Dictionary = events.coolant.duplicate(true)
	delay.terms.append({"op":"split", "target":"rack", "value":0.45})
	company._world.start(delay, company.snapshot().time)
	var quote := company._purchase_quote(rack)
	var start := company.view()
	var credited := float(quote.effects[0].amount)
	_check(quote.cash == ceilf(original.cash * 0.75) and credited == ceilf(float(original.effects[0].amount) * 1.20), "one boosted order, matching price and amount")
	var shop: Dictionary = start.world.active.back().purchase
	var base_offer: Dictionary = delay.choices[0]
	var baseline: Dictionary = company._world.state.active.back().baseline
	_check(shop.cost == ceilf(float(base_offer.cost) * 0.75 * float(baseline.pack_price)), "event shop order shows same totem discount")
	_check(_act(company,"purchase",rack).ok and company.snapshot().capacity == start.capacity + floorf(credited * 0.45), "first shipment is booked")
	_check(company.view().compute_installations > start.compute_installations, "first shipment physically lands")
	var action := {"type":"world_choice", "id":company._world.state.active.back().key, "choice":"1"}
	var capacity := float(company.snapshot().capacity)
	var cash := float(company.snapshot().cash)
	_check(company.command(action).ok and company.snapshot().capacity == capacity + ceilf(float(baseline.pack) * 1.20)
		and company.snapshot().cash == cash - float(shop.cost), "event shop actually debits and delivers its offer")
	_check(_act(company,"activate_totem","eye").ok, "switch away before second shipment")
	var copy := _company(4,true)
	_check(copy.restore(company.export_state()), "queued shipment persists")
	copy.advance(120, false)
	_check(copy.snapshot().capacity == start.capacity + credited + ceilf(float(baseline.pack) * 1.20), "deferred amount frozen before switch")
	_check(copy.view().compute_installations == int(start.compute_installations) + 28, "two boosted packs deliver all 28 modules once")
	var initial := copy.view()
	_check(_act(copy,"purchase",rack).ok, "buy a standard pack with the eye active")
	copy.advance(120, false)
	_check(copy.view().compute_installations == int(initial.compute_installations) + 12, "L04 ordinary pack still delivers exactly twelve cylinders")


func _future_totem_effects() -> void:
	# Use the same two available-template IDs supplied by the asset loader on import.
	var four := Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")), ["penguin", "twin_towers"]) as Catalog
	var company := _company(5, true, four)
	company.command({"type":"set_admission_paused","paused":true})
	var original := company.snapshot()
	var regular := company._purchase_quote("L5/BUY/market")
	_check(_act(company,"buy_totem","penguin").ok and _act(company,"activate_totem","penguin").ok, "imported penguin can be bought and activated")
	var recruited := company._purchase_quote("L5/BUY/market")
	_check(recruited.cash == ceilf(regular.cash * 0.88) and absf(float(recruited.effects[0].amount) - float(regular.effects[0].amount) * 1.4) < 2,
		"penguin price and recruitment")
	_check(_act(company,"purchase","L5/BUY/market").ok and company.snapshot().pending == original.pending + recruited.effects[0].amount,
		"penguin candidates enter the real queue")
	company = _company(5, true, four)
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

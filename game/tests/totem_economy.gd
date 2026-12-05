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
	_construction()
	_deactivate()
	_cathedral()
	_hardware_orders()
	_penguin_project()
	_evolution_refits_capacity()
	_delivery()
	_retired_black_hole()
	_imported_totem_effects()
	if failures.is_empty():
		print("通过：巨瞳研究加成、图腾切换、分批交付、旧图腾退款与离线读档。")
	for message: String in failures: push_error(message)
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)


func _company(level: int, with_events := false, rules: Catalog = null) -> Economy:
	var economy := Economy.new(rules if rules != null else catalog, 0.0, events if with_events else {}, 51)
	var save: Dictionary = presets.release["L%d" % level].duplicate(true)
	save.state.cash = 1.0e14
	if level == 4: save.state.compute_installations = 220
	if level in [5,7]: save.state.compute_installations = 2400
	save.state.capacity *= 20.0
	_check(economy.restore(save), "old save restores without totems")
	return economy


func _act(company: Economy, type: String, id: String) -> Dictionary:
	return company.command({"type":type, "id":id})


func _ownership_and_research() -> void:
	var company := _company(4)
	var previous := company.view()
	_check(previous.totems.map(func(row): return row.id) == ["eye","penguin","twin_towers","cathedral"] and previous.active_totem == "", "remaining catalog entries")
	_check(_act(_company(2), "buy_totem", "eye").get("reason") == "wrong_stage", "honor debut generation")
	var poor := Economy.new(catalog)
	var empty := company.export_state()
	empty.state.cash = 0.0
	_check(poor.restore(empty) and _act(poor, "buy_totem", "eye").get("reason") == "cash", "cannot purchase without funds")
	for row: Dictionary in previous.totems:
		if not row.model_ready:
			_check(_act(company, "buy_totem", row.id).get("reason") == "model_pending", "missing art cannot be sold")
	_check(not _act(company,"buy_totem","black_hole").ok and not _act(company,"activate_totem","black_hole").ok, "retired totem cannot be bought or activated")
	var with_penguin: Catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")), ["penguin"])
	company = _company(4, false, with_penguin)
	_check(_act(company, "activate_totem", "eye").get("reason") == "not_owned", "ownership required")
	var price := float(previous.totems[0].cash)
	_check(_act(company, "buy_totem", "eye").ok and company.snapshot().cash == previous.cash - price, "exact permanent purchase debit")
	_check(_act(company, "buy_totem", "eye").get("reason") == "already_owned" and company.snapshot().cash == previous.cash - price, "retry cannot charge twice")
	_check(company.snapshot().active_totem == "" and _act(company, "buy_totem", "penguin").ok, "buying alone does not activate")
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
	_check(_act(company,"activate_totem","penguin").get("reason") == "totem_cooldown", "cooldown spans offline accrual")
	company.advance(1, false)
	var mid := company.snapshot()
	var preview: Dictionary = company.view().totems[1]
	var normal_work := float(regular.duration) - 480.0 * 1.35
	_check(is_equal_approx(preview.research_remaining, normal_work), "preview precisely projects remaining work")
	_check(_act(company,"activate_totem","penguin").ok, "switch at eight minutes")
	var switched := company.snapshot()
	_check(is_equal_approx(switched.job.ends - switched.time, normal_work) and is_equal_approx(switched.job.progress, mid.job.progress)
		and switched.locked == mid.locked and switched.cash == mid.cash, "switch preserves completed research, signed lock and paid price")
	_check(is_equal_approx(switched.revenue, preview.revenue) and switched.revenue < previous.revenue,
		"activation matches forecast")
	var copy := _company(4, false, with_penguin)
	_check(copy.restore(JSON.parse_string(JSON.stringify(company.export_state(), "", false, true))), "active formation and project persist")
	_check(is_equal_approx(copy.snapshot().job.progress, switched.job.progress) and copy.snapshot().active_totem == "penguin", "reload preserves active progress")
	copy.advance_to(switched.job.ends - 1, false)
	_check(not copy.snapshot().job.is_empty(), "offline job cannot finish early")
	copy.advance(1, false)
	_check(copy.snapshot().job.is_empty() and copy.export_state().state.learned.has(id), "offline research settles on time")
	var faulty := copy.export_state()
	faulty.state.active_totem = "unknown"
	_check(not copy.restore(faulty) and copy.snapshot().active_totem == "penguin", "reject invalid ownership atomically")


func _construction() -> void:
	var company := _company(4)
	var save := company.export_state()
	save.state.compute_installations = 110
	_check(company.restore(save), "half-built L04 save")
	var study := "L4/RES/product"
	var base := company._job_quote("research", study)
	_act(company, "buy_totem", "eye")
	_act(company, "activate_totem", "eye")
	var half := company._job_quote("research", study)
	_check(is_equal_approx(half.duration * (1.0 + 0.35/3.0), base.duration)
		and half.cash == ceilf(base.cash * 0.95) and half.capacity == ceilf(base.capacity * 1.25),
		"half the core gives one third of both benefits and the full tradeoff")
	_act(company, "research", study)
	company.advance(30.0,false)
	var before := company.snapshot()
	company._credit_capacity(100.0, 110)
	var full := company.snapshot()
	_check(full.job.ends < before.job.ends and is_equal_approx(full.job.progress,before.job.progress)
		and full.cash == before.cash and full.locked == before.locked, "delivery retimes only remaining work")
	_check(company.view().totems[0].awaits_dedication and _act(company,"dedicate_totem","eye").ok,
		"the first complete core earns its dedication")
	company._credit_capacity(200.0, 220)
	_check(is_equal_approx(company._totem_factor("research_speed"), 1.385)
		and not _act(company,"dedicate_totem","eye").ok, "double stock gives ten percent extra bonus without another dedication")
	var copy := _company(4)
	_check(copy.restore(company.export_state()) and not copy.view().totems[0].awaits_dedication
		and is_equal_approx(copy.snapshot().job.ends,company.snapshot().job.ends), "reload preserves the deadline and milestone")
	var legacy := company.export_state()
	legacy.state.job.erase("totem_speed")
	legacy.state.erase("dedicated_totems")
	legacy.state.compute_installations = 110
	var old_remaining := float(legacy.state.job.ends) - float(legacy.state.time)
	_check(copy.restore(legacy) and is_equal_approx(copy.snapshot().job.ends-copy.snapshot().time,
		old_remaining*1.35/(1.0+0.35/3.0)), "old active research retains its remaining work on migration")


func _deactivate() -> void:
	var company := _company(4)
	_check(_act(company,"buy_totem","eye").ok and _act(company,"activate_totem","eye").ok,"prepare a running totem")
	_check(_act(company,"research","L4/RES/product").ok,"start research under the eye")
	company.advance(30.0,false)
	var before := company.snapshot()
	_check(_act(company,"deactivate_totem","penguin").get("reason") == "not_active",
		"a stale row cannot close another totem")
	_check(company.view().totems[0].can_deactivate and _act(company,"deactivate_totem","eye").ok,
		"close the current totem immediately during cooldown")
	var after := company.snapshot()
	_check(after.active_totem == "" and after.cash == before.cash and after.locked == before.locked
		and after.totem_switch_remaining == before.totem_switch_remaining,"deactivation keeps the receipt and activation cooldown")
	_check(is_equal_approx(after.job.progress,before.job.progress)
		and is_equal_approx(after.job.ends-after.time,1.35*(before.job.ends-before.time)),
		"the remaining work returns to ordinary speed with signed research intact")
	var restored := _company(4)
	_check(restored.restore(company.export_state()) and restored.snapshot().active_totem == ""
		and restored.view().totems[0].owned,"reloading preserves deactivation and ownership")
	_check(_act(restored,"activate_totem","eye").get("reason") == "totem_cooldown","closure cannot bypass activation cooldown")
	restored.advance(after.totem_switch_remaining,false)
	_check(_act(restored,"activate_totem","eye").ok,"the owner can activate again after cooldown")


func _cathedral() -> void:
	const PRICE := 30_000_000_000_000.0
	var early := _company(6)
	_check(_act(early,"buy_totem","cathedral").get("reason") == "wrong_stage","the cathedral opens at THEMIS")
	var company := _company(7)
	var before := company.view()
	var rack := company._purchase_quote("L7/BUY/rack")
	var study := company._job_quote("research","L7/RES/product")
	_check(_act(company,"buy_totem","cathedral").ok and company.snapshot().cash == before.cash-PRICE,
		"the cathedral license charges its posted price")
	_check(_act(company,"activate_totem","cathedral").ok,"owned cathedral can be activated")
	var reduced := company._job_quote("research","L7/RES/product")
	_check(company._purchase_quote("L7/BUY/rack").cash == ceilf(float(rack.cash)*0.85)
		and reduced.capacity == ceilf(float(study.capacity)*0.82)
		and is_equal_approx(reduced.duration*0.90,study.duration),"cathedral applies its two benefits and its research tradeoff")
	var restored := _company(7)
	_check(restored.restore(company.export_state()) and restored.snapshot().active_totem == "cathedral",
		"cathedral ownership and activation survive reload")


func _hardware_orders() -> void:
	const STANDARD := [1,2,3,4,6,8,11]
	const RESERVE := [0,3,5,7,10,13,18]
	for level in range(1,8):
		var company := _company(level)
		var pack := float(company.view().pack)
		for offer: String in ["rack","reserve"]:
			if level == 1 and offer == "reserve": continue
			var before := company.view()
			var id := "L%d/BUY/%s" % [level,offer]
			var price := float(company._purchase_quote(id).cash)
			var units: int = STANDARD[level-1] if offer == "rack" else RESERVE[level-1]
			var capacity := pack if offer == "rack" else ceilf(pack*1.65)
			_check(_act(company,"purchase",id).ok, "purchase "+id)
			var after := company.view()
			_check(after.compute_installations == before.compute_installations+units and after.capacity == before.capacity+capacity
				and after.cash == before.cash-price, "L%d %s delivers %d devices at the quoted price and capacity" % [level,offer,units])

	var company := _company(4)
	var legacy := company.export_state()
	legacy.state.erase("compute_installations")
	legacy.state.capacity = 10.34*float(company.view().pack)
	_check(company.restore(legacy) and company.view().compute_installations == 168,
		"legacy L04 capacity restores the 48 inherited cylinders and ten old twelve-cylinder packs")


func _penguin_project() -> void:
	var imported := Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")),["penguin"],{"penguin":7}) as Catalog
	var company := _company(5,false,imported)
	_check(_act(company,"purchase","L5/BUY/penguin_works").get("reason") == "wrong_stage","project opens at L06")
	for level in [6,7]:
		var id := "L%d/BUY/penguin_works" % level
		var price := 950_000_000_000.0 if level == 6 else 13_000_000_000_000.0
		company = _company(level,false,imported)
		_check(_act(company,"purchase",id).get("reason") == "requires_totem","project requires permanent ownership")
		_check(not _act(company,"activate_totem","penguin").ok,"project ownership cannot be bypassed")
		var prior := company.view()
		_check(prior.totems[0].cash == 500_000_000.0 and prior.totems[1].cash == 50_000_000_000.0,
			"the two permanent prices match the catalog")
		_check(_act(company,"buy_totem","penguin").ok and company.snapshot().cash == prior.cash-50_000_000_000.0,
			"the penguin license is debited at its new price")
		var baseline := company.view()
		var amount := ceilf(float(baseline.pack)*400.0/(8.0 if level == 6 else 11.0))
		for batch in 6:
			var offer := company._purchase_quote(id)
			_check(offer.available and offer.count == batch and offer.cap == 6 and offer.cash == price
				and offer.devices == 400 and offer.effects[0].amount == amount,"each batch quotes hardware, capacity and price")
			_check(_act(company,"purchase",id).ok,"confirmed batch is delivered")
		var delivered := company.view()
		_check(delivered.compute_installations == baseline.compute_installations+2400 and delivered.capacity == baseline.capacity+6*amount
			and delivered.cash == baseline.cash-6*price,"all six lots debit cash and increase physical and economic capacity")
		var reopened := _company(level,false,imported)
		_check(reopened.restore(company.export_state()) and reopened.view().compute_installations == delivered.compute_installations
			and _act(reopened,"purchase",id).get("reason") == "project_cap","save and reload preserve both installations and quota")


func _evolution_refits_capacity() -> void:
	const DESTINATION_UNITS := [2,3,4,6,8,11]
	for level in range(1,7):
		var company := _company(level)
		var save := company.export_state()
		var target_pack := float(catalog.stage_at(level).pack)
		var remainder := level % 2
		var capacity := target_pack - ceilf(target_pack * 0.3) + remainder
		save.state.capacity = capacity
		save.state.compute_installations = 100
		save.state.points = 2.0
		save.state.seats = 0
		save.state.pending = 0
		save.state.agents.fill(0)
		var order := "L%d/EVO/L%d" % [level,level+1]
		if not company.restore(save) or not _act(company,"evolve",order).ok:
			_check(false, "%s starts from the stored capacity and rack count" % order)
			continue
		var ends: float = company.snapshot().job.ends
		company.advance_to(ends-1.0,false)
		var before := company.view()
		_check(before.capacity == capacity and before.compute_installations == 100, "%s waits until release to refit" % order)
		company.advance_to(ends,false)
		var after := company.view()
		_check(after.level == level and after.capacity == target_pack + remainder
			and after.compute_installations == DESTINATION_UNITS[level-1] + remainder,
			"%s keeps total capacity including the bonus and refits to the new rack capacity" % order)
		var reopened := _company(level)
		_check(reopened.restore(company.export_state()) and reopened.view().compute_installations == after.compute_installations,
			"%s keeps the refitted count on reload" % order)


func _delivery() -> void:
	# Exercise both shop entry points with a real hardware price modifier.
	var imported: Catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")), ["penguin", "twin_towers"], {}, {"penguin":2400, "twin_towers":2400})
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


func _retired_black_hole() -> void:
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
	_check(migrated.state.cash == baseline.cash + 1_688_000_000.0 and migrated.state.owned_totems == {"eye":true},
		"refund the recorded acquisition at its original price")
	_check(migrated.state.active_totem == "" and migrated.state.totem_switch_at == 0.0, "retired active formation releases its cooldown")
	_check(company.snapshot().revenue == baseline.revenue and company._purchase_quote(rack).cash == standard.cash,
		"ordinary operating terms restored")
	var signed_shipments: Array = JSON.parse_string(JSON.stringify(legacy.world.scheduled, "", false, true))
	_check(migrated.state.compute_installations == legacy.state.compute_installations and migrated.world.scheduled == signed_shipments,
		"preserve installed equipment and already signed shipment")
	_check(store.save(migrated,2.0) == OK and store.load_into(company).ok and company.snapshot().cash == migrated.state.cash,
		"rotating save round-trip cannot refund twice")
	_check(_act(company,"activate_totem","eye").ok, "player may immediately choose a replacement")
	company.advance(120,false)
	_check(company.view().compute_installations == legacy.state.compute_installations + 8 and company.snapshot().capacity == baseline.capacity + order_amount,
		"honor signed second shipment offline")
	var after := company.view()
	_check(_act(company,"purchase",rack).ok and company.view().compute_installations == after.compute_installations + 4,
		"new L04 order delivers the standard four modules")
	legacy.state.active_totem = "eye"
	_check(company.restore(legacy) and company.snapshot().active_totem == "eye" and company.snapshot().totem_switch_remaining == 300.0,
		"retire an inactive acquisition without resetting the active totem's cooldown")
	legacy.state.owned_totems.black_hole = false
	_check(not company.restore(legacy), "invalid legacy receipt cannot receive the refund")


func _imported_totem_effects() -> void:
	# Use the same two available-template IDs supplied by the asset loader on import.
	var imported := Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")), ["penguin", "twin_towers"], {}, {"penguin":2400, "twin_towers":2400}) as Catalog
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

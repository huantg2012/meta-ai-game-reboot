extends RefCounted
## Exercise each authored branch separately so a random draw can't hide a broken reward.

const Economy = preload("res://core/economy.gd")
const Catalog = preload("res://core/catalog.gd")

var catalog: Catalog
var failures := PackedStringArray()
var case_label := ""
var branch_rules: Array
var branches := 0
var choices := 0
var contracts := 0
var transactions := 0


func verify(data: Catalog, definitions: Dictionary) -> PackedStringArray:
	catalog = data
	for definition: Dictionary in definitions.values():
		var base := definition.duplicate(true)
		base.erase("variants")
		branch_rules = []
		_verify_branch(base, "base")
		var index := 0
		for variant: Dictionary in definition.get("variants", []):
			var branch := base.duplicate(true)
			branch.merge(variant.override, true)
			branch_rules = variant.when
			index += 1
			_verify_branch(branch, "variant %d" % index)
	if failures.is_empty():
		print("Event economic outcomes: %d definitions, %d branch cases, %d choices, %d contracts, %d affected transactions." % [
			definitions.size(), branches, choices, contracts, transactions])
	return failures


func _verify_branch(event: Dictionary, branch: String) -> void:
	branches += 1
	case_label = "%s / %s" % [event.id, branch]
	if event.has("actions") or event.has("default_actions"):
		_verify_dispatch(event)
	for term: Dictionary in event.get("terms", []):
		_verify_term(event, term)
	for choice: Dictionary in event.get("choices", []):
		case_label = "%s / %s / choice %s" % [event.id, branch, choice.id]
		_verify_choice(event, choice)
		for term: Dictionary in choice.get("terms", []):
			_verify_term(event, term, choice)


func _company(event: Dictionary, choice := {}) -> Economy:
	var level := int(event.first)
	for rule: Array in event.get("when", []) + branch_rules + choice.get("when", []):
		if rule[0] == "level" and rule[1] == "gte": level = maxi(level, int(rule[2]))
		if rule[0] in ["highest_agent", "agents"] and rule[1] == "gte" and float(rule[2]) > 0.0:
			var generation := int(rule[2]) if rule[0] == "highest_agent" else 1
			level = maxi(level, catalog.level_of(catalog.agents[generation - 1].stage) + 1)
	var company := Economy.new(catalog, 0.0, {event.id: event}, 102)
	for rule: Array in branch_rules:
		if rule[0] == "level":
			_check(level >= rule[2] if rule[1] == "gte" else level <= rule[2], "branch tested at its eligible model level")
	var stage := catalog.stage_at(level - 1)
	company._state.level = level - 1
	# Keep money and resources ample, but use the real level's costs and project durations.
	company._state.cash = 1000.0 * catalog.entries(level - 1, "purchase")["L%d/BUY/rack" % level].price
	company._state.capacity = maxf(10000.0, stage.pack * 100.0)
	company._state.seats = 1000
	company._state.points = 1.4
	company._state.ratios.fill(0.5)
	company.command({"type":"set_admission_paused", "paused":false})
	for rule: Array in choice.get("when", []):
		if rule[0] == "research_done" and rule[1] == "gte":
			for index in int(rule[2]):
				_finish_research(company, ["value", "bridge", "reason"][index])
		if str(rule[0]).begins_with("signal/research_finished:"):
			_finish_research(company, str(rule[0]).get_slice(":", 1))
	if event.kind == "periodic":
		var now := float(company.snapshot().time)
		var window := company._world._window(event, now)
		company.advance_to(float(window.opens) + float(event.period), false)
	return company


func _finish_research(company: Economy, target: String) -> void:
	var id := "%s/RES/%s" % [company._stage().id, target]
	var result := company.command({"type":"research", "id":id})
	_check(result.ok, "project %s can start (%s)" % [id, result])
	if result.ok: company.advance_to(company.snapshot().job.ends, false)


func _start(company: Economy, event: Dictionary) -> void:
	company._world.start(event, company.snapshot().time)


func _choose(company: Economy, choice: Dictionary) -> bool:
	var active: Array = company.view().world.active
	if active.is_empty():
		_check(false, "event available for choice " + choice.id)
		return false
	var displayed: Array = active[0].choices.filter(func(row: Dictionary) -> bool: return row.id == choice.id)
	_check(displayed.size() == 1 and displayed[0].available, "choice is enabled in the event ledger")
	var result := company.command({"type":"world_choice", "id":active[0].key, "choice":choice.id})
	_check(result.ok, "sign choice %s (%s)" % [choice.id, result])
	return result.ok


func _verify_dispatch(event: Dictionary) -> void:
	var company := _company(event)
	if event.get("recheck_warning", false):
		company._state.capacity = company.snapshot().used
		company._state.pending = company.snapshot().humans
	company.command({"type":"set_admission_paused", "paused":true})
	var context := company._world_context()
	var before := company.snapshot()
	_start(company, event)
	var actions: Array = event.get("actions", [])
	if event.has("warning"):
		company.advance(float(event.warning) - 0.25)
		before = company.snapshot()
		company.advance(0.25)
	if event.has("default_actions"):
		company.advance(float(event.duration) - 0.25)
		before = company.snapshot()
		company.advance(0.25)
		actions = event.default_actions
	_assert_changes(before, company.snapshot(), actions, context)
	_deliveries(company, actions, context)


func _verify_choice(event: Dictionary, choice: Dictionary) -> void:
	choices += 1
	var company := _company(event, choice)
	company.command({"type":"set_admission_paused", "paused":true})
	var context := company._world_context()
	_start(company, event)
	var before := company.snapshot()
	if not _choose(company, choice): return
	_assert_changes(before, company.snapshot(), choice.actions, context, 0.0, choice.cost)
	if choice.has("contract"):
		_verify_contract(company, event, choice.contract, context)
	_deliveries(company, choice.actions, context)


func _deliveries(company: Economy, actions: Array, context: Dictionary) -> void:
	var delays := []
	for action: Dictionary in actions:
		if action.has("delay") and action.delay not in delays: delays.append(action.delay)
	delays.sort()
	var started := float(company.snapshot().time)
	for delay: float in delays:
		company.advance_to(started + delay - 0.25, false)
		var before := company.snapshot()
		company.advance(0.25, false)
		_assert_changes(before, company.snapshot(), actions, context, delay)
	_check(company.view().world.deliveries.is_empty(), "all paid deliveries discharged")


func _assert_changes(before: Dictionary, after: Dictionary, actions: Array, context: Dictionary, delay := 0.0, cost := 0.0) -> void:
	var cash := -ceilf(cost * float(context.pack_price))
	var capacity := 0.0
	var people := 0
	for action: Dictionary in actions:
		if float(action.get("delay", 0.0)) != delay: continue
		match action.op:
			"cash": cash += ceilf(context.pack_price * action.value)
			"capacity": capacity += ceilf(context.pack * action.value)
			"recruit": people += floori(context.recruitment_base * action.value + 1e-7)
			"churn": people -= floori(minf(before.humans, context.humans) * action.value)
			"queue_loss": people -= floori(before.pending * action.value)
	# Check actual balances. The 0.25s before a delivery also earns ordinary subscription income.
	cash += float(after.time - before.time) * float(before.revenue) / 60.0
	var gained_cash := float(after.cash - before.cash)
	_check(absf(gained_cash - cash) <= maxf(0.00001, absf(before.cash) * 2e-15),
		"cash changed by %s, expected %s" % [gained_cash, cash])
	_check(after.capacity - before.capacity == capacity, "capacity change %s expected %s" % [after.capacity - before.capacity, capacity])
	var gained_people := int(after.seats + after.pending - before.seats - before.pending)
	_check(gained_people == people, "paid seats plus queue changed by %d, expected %d" % [gained_people, people])


func _verify_contract(company: Economy, event: Dictionary, contract: Dictionary, baseline: Dictionary) -> void:
	contracts += 1
	if contract.has("confirm"):
		var before := company.snapshot()
		if not _choose(company, {"id":"complete"}): return
		_assert_changes(before, company.snapshot(), contract.actions, baseline, 0.0, contract.cost)
		_deliveries(company, contract.actions, baseline)
		return
	# An otherwise identical company completes the same ordinary job/purchase without the contract reward.
	var control := Economy.new(catalog, 0.0, {event.id:event}, 102)
	var saved := company.export_state()
	saved.world.active[0].contract = contract.duplicate(true)
	saved.world.active[0].contract.actions = []
	if not control.restore(saved):
		_check(false, "restore comparison company for contract")
		return
	var rule: String = contract.when[0][0]
	for sample in [control, company]:
		if rule == "delta/humans":
			sample.command({"type":"set_admission_paused","paused":false})
			sample.command({"type":"purchase","id":sample._stage().id+"/BUY/market"})
		elif rule == "delta/agents":
			sample.command({"type":"set_admission_paused","paused":false})
			sample.command({"type":"purchase","id":sample._stage().id+"/BUY/agent1"})
		elif rule == "delta/level":
			var result: Dictionary = sample.command({"type":"evolve", "id":sample._stage().evolution.id})
			_check(result.ok, "launch next model against contract (%s)" % result)
			if result.ok: sample.advance_to(sample.snapshot().job.ends, false)
		elif rule == "delta/research_done" or rule.begins_with("signal/research_finished:"):
			_finish_research(sample, rule.get_slice(":", 1) if rule.contains(":") else "signal")
		else: _check(false, "uncovered contract rule " + rule)
	var actual := company.snapshot()
	var other := control.snapshot()
	_assert_changes(other, actual, contract.actions, baseline)


func _verify_term(event: Dictionary, term: Dictionary, choice := {}) -> void:
	var company := _company(event, choice)
	var reference := _company(event, choice)
	company.command({"type":"set_admission_paused", "paused":true})
	reference.command({"type":"set_admission_paused", "paused":true})
	var origin := company.snapshot()
	_start(company, event)
	if not choice.is_empty() and not _choose(company, choice): return
	if term.op in ["human_revenue", "agent_revenue"]:
		var offers: Array = event.get("terms", []) + choice.get("terms", [])
		_check_revenue(company, origin, offers)
		if str(term.target).begins_with("A"):
			# A different mix distinguishes generation-specific receipts from a blanket discount.
			var first_only := _company(event, choice)
			first_only._state.ratios[1] = 0.0
			first_only.command({"type":"set_admission_paused", "paused":false})
			var single_generation := first_only.snapshot()
			_check(single_generation.agents[0].count > 0 and single_generation.agents[1].count == 0,
				"comparison market has only first-generation Agents")
			_start(first_only, event)
			if not choice.is_empty() and not _choose(first_only, choice): return
			_check_revenue(first_only, single_generation, offers)
		return
	var id: String
	var kind: String
	var stage_id := str(company._stage().id)
	match str(term.target):
		"hardware", "rack", "market", "recruitment", "civic", "agent":
			kind = "purchase"
			var item := str({"hardware":"rack", "agent":"agent1", "recruitment":"civic"}.get(term.target, term.target))
			id = stage_id + "/BUY/" + item
		"evolution":
			kind = "evolve"
			id = company._stage().evolution.id
		_:
			kind = "research"
			id = stage_id + "/RES/" + ("signal" if term.target == "research" else str(term.target))
	var ordinary := _quote(reference, kind, id)
	var quote := _quote(company, kind, id)
	if not quote.available or not ordinary.available:
		_check(false, "real %s unavailable at %s (%s)" % [term.target, id, quote.reason])
		return
	transactions += 1
	var before := company.snapshot()
	for sample in [company, reference]:
		var result: Dictionary = sample.command({"type":kind, "id":id, "quote":_quote(sample,kind,id).world_quote})
		_check(result.ok, "affected order %s signed (%s)" % [id, result])
	var after := company.snapshot()
	match str(term.op):
		"price":
			var expected := ceilf(ordinary.cash * float(term.value))
			_check(quote.cash == expected and before.cash - after.cash == expected, id + " paid adjusted price")
		"duration":
			var expected := float(ordinary.duration) * float(term.value)
			if term.has("limit"): expected = minf(expected, ordinary.duration + float(term.limit))
			_check(is_equal_approx(after.job.ends - after.time, expected), id + " uses signed duration")
		"lock":
			_check(after.locked == ceilf(ordinary.capacity * float(term.value)), id + " actually locks the adjusted compute")
		"acquisition":
			var base_effect: Dictionary = catalog.entries(origin.level,kind)[id].effects[0]
			var count := floori(company._world_context().recruitment_base * float(base_effect.value) * float(term.value) + 1e-7)
			_check(after.seats + after.pending - before.seats - before.pending == count, id + " recruits the adjusted number")
		"delay":
			_check(after.capacity == before.capacity, "paid hardware absent before delivery")
			company.advance(float(term.value) - 0.25, false)
			_check(company.snapshot().capacity == before.capacity, "hardware still in transit")
			company.advance(0.25, false)
			_check(company.snapshot().capacity == reference.snapshot().capacity, "all purchased hardware delivered")
		_: _check(false, "uncovered transaction modifier " + str(term.op))
	if term.has("uses"):
		var next := _quote(company, kind, id)
		var terms: Array = next.get("world_terms", [])
		var matching := terms.filter(func(item: Dictionary) -> bool:
			return item.op == term.op and item.target == term.target)
		var remaining := int(term.uses) - 1
		_check(matching.is_empty() if remaining == 0 else matching.size() == 1 and matching[0].remaining == remaining,
			"commit consumes exactly one use of the modifier for " + id)


func _quote(company: Economy, kind: String, id: String) -> Dictionary:
	if kind == "purchase": return company._purchase_quote(id)
	return company._job_quote(kind, id)


func _check_revenue(company: Economy, origin: Dictionary, offers: Array) -> void:
	var humans := float(origin.humans * origin.fee)
	var expected := float(origin.revenue)
	for offer: Dictionary in offers:
		if offer.op == "human_revenue":
			expected += humans * (float(offer.value) - 1.0)
		if offer.op == "agent_revenue":
			for generation: Dictionary in origin.agents:
				if offer.target in ["revenue", "A%d" % int(generation.generation)]:
					expected += float(generation.count * generation.subscription) * (float(offer.value) - 1.0)
	var changed := company.snapshot()
	_check(changed.agents == origin.agents and changed.fee == origin.fee and changed.humans == origin.humans,
		"settlement rate preserves subscriber count and the subscription fee paid by each customer")
	_check(is_equal_approx(changed.revenue, expected), "revenue rate matches the affected customer classes")
	company.advance(60.0, false)
	_check(absf((company.snapshot().cash - changed.cash) - expected) <= maxf(0.0001, changed.cash * 1e-15),
		"one minute of receipts credits the exact amounts for the affected and unaffected customer classes")


func _check(ok: bool, message: String) -> void:
	if not ok: failures.append(case_label + ": " + message)

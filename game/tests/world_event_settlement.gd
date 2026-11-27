extends RefCounted
## Lifecycle and overlap cases that require more than one event or model generation.

const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")

var _catalog: Catalog
var _events: Dictionary
var _saves: Dictionary
var _failures := PackedStringArray()


func verify(catalog: Catalog, events: Dictionary, saves: Dictionary) -> PackedStringArray:
	_catalog = catalog
	_events = events
	_saves = saves
	_stacked_research_quotes()
	_agent_receipts()
	_market_and_contract_clocks()
	_existing_research()
	_cross_generation_research()
	return _failures


func _company(model: int, preset := "release") -> Economy:
	var company := Economy.new(_catalog, 0.0, _events, 123)
	var document: Dictionary = _saves[preset]["L%d" % model].duplicate(true)
	document.state.cash *= 50.0
	document.state.capacity *= 50.0
	_check(company.restore(document), "restore L%d" % model)
	return company


func _sign(company: Economy, id: String, choice := "1") -> void:
	company._world.start(_events[id], company.snapshot().time)
	var item: Dictionary = company._world.state.active.back()
	_check(company.command({"type":"world_choice", "id":item.key, "choice":choice}).ok, "sign "+id)


func _check(condition: bool, message: String) -> void:
	if not condition: _failures.append("Event settlement: "+message)


func _stacked_research_quotes() -> void:
	var company := _company(4)
	var project := "L4/RES/engine"
	var original := company._job_quote("research", project)
	company._world.start(_events.open_weights, 0.0)
	_sign(company, "server_liquidation")
	var offer := company._job_quote("research", project)
	_check(offer.cash == ceilf(original.cash * (0.88 * 0.8)) and offer.get("world_terms", []).size() == 2,
		"two independent research discounts appear on the same real quote")
	var balance: float = company.snapshot().cash
	_check(company.command({"type":"research", "id":project, "quote":offer.world_quote}).ok
		and is_equal_approx(company.snapshot().cash, balance - offer.cash), "both discounts reach the actual debit")
	_check(not company._job_quote("research", project).has("world_terms"), "both signed price benefits are consumed once")


func _market_and_contract_clocks() -> void:
	var company := _company(8)
	var project := "L8/RES/mandate"
	var original := company._job_quote("research", project)
	_sign(company, "double_audit")
	var event: Dictionary = company._world.state.active[0]
	var affected := company._job_quote("research", project)
	_check(is_equal_approx(affected.duration, original.duration * 1.12), "late research receives the full 12% extension")
	_check(event.get("contract_end", event.end) >= affected.duration, "the signed standard fits its deadline")
	var legacy := company.export_state()
	legacy.world.active[0].erase("contract_end")
	legacy.world.active[0].contract_baseline.erase("total_research_finished")
	legacy.world.active[0].definition.choices[0].title = "旧标题"
	company = _company(8)
	_check(company.restore(legacy), "legacy signed standard restores")
	event = company._world.state.active[0]
	_check(event.definition.choices[0].title == _events.double_audit.choices[0].title, "legacy choice receives its new wording")
	company.advance_to(event.end, false)
	_check(event.armed and event.get("market_closed", false) and company._job_quote("research", project).duration == original.duration,
		"regular work prices and times return at market close while the order survives")
	var closed_save := company.export_state()
	var resumed := _company(8)
	_check(resumed.restore(closed_save), "closed market with undelivered order reloads")
	_check(resumed.command({"type":"research", "id":project}).ok, "company may start the standard after market close")
	resumed.advance_to(resumed.snapshot().job.ends, false)
	_check(resumed._world.state.memory.double_audit.completed, "signed standard pays after completion offline")
	company.advance_to(event.contract_end, false)
	_check(not company._world.state.memory.double_audit.completed and company._world.state.active.is_empty(),
		"a signed but unfulfilled commission expires at its own deadline")


func _agent_receipts() -> void:
	var company := _company(8, "expanded")
	company.command({"type":"set_admission_paused", "paused":true})
	var plain := company.snapshot()
	var human_income := float(plain.humans) * float(plain.fee)
	var agent_income := 0.0
	for agent: Dictionary in plain.agents:
		var factor := 1.08 if agent.generation == 1 else (0.94 if agent.generation == 2 else 1.0)
		agent_income += float(agent.count) * float(agent.subscription) * factor
	company._world.start(_events.agent_chargeback, 0.0)
	var old := company.export_state()
	var old_offer: Dictionary = old.world.active[0]
	for term: Dictionary in old_offer.terms + old_offer.definition.terms:
		term.op = "agent_yield"
	_check(company.restore(old), "restore an old A1/A2 order")
	_check(is_equal_approx(company.snapshot().revenue, human_income + agent_income),
		"legacy per-generation terms adjust actual company receipts")
	company._world.start(_events.spare_compute_lease, 0.0)
	var expected := human_income + agent_income * 1.08
	_check(is_equal_approx(company.snapshot().revenue, expected), "all-Agent and per-generation receipts apply together")
	company.advance(60.0, false)
	_check(is_equal_approx(company.snapshot().cash - plain.cash, expected), "one minute of both terms reaches the bank")


func _existing_research() -> void:
	var company := _company(8)
	var project := "L8/RES/mandate"
	var result := company.command({"type":"research", "id":project})
	_check(result.ok, "start the standard before its commission appears")
	if not result.ok: return
	company.advance_to(company.snapshot().job.ends, false)
	var reward: float = ceilf(company._world_context().pack_price * 0.9)
	var before: float = company.snapshot().cash
	_sign(company, "double_audit")
	_check(company.snapshot().cash == before + reward and not company._world.state.active[0].armed,
		"a previously completed named standard pays as soon as the player signs")


func _cross_generation_research() -> void:
	var company := _company(1, "expanded")
	_sign(company, "new_annotators")
	_check(company.command({"type":"evolve", "id":"L1/EVO/L2"}).ok, "launch ECHO's successor with a research order open")
	company.advance_to(company.snapshot().job.ends, false)
	_check(company._world.state.active[0].armed, "changing generation alone does not count as a new research result")
	_check(company.command({"type":"research", "id":"L2/RES/signal"}).ok, "start the new generation's first research")
	company.advance_to(company.snapshot().job.ends, false)
	_check(company._world.state.active[0].get("completed", false),
		"one new result meets the contract despite the generation's cleared research list")

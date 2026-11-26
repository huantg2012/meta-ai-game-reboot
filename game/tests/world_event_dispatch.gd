extends RefCounted
## Isolate each candidate to test reachability; full-pool distribution is tested separately.
const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")

var catalog: Catalog
var definitions: Dictionary
var checkpoints: Dictionary
var failures := PackedStringArray()


func verify(models: Catalog, events: Dictionary, presets: Dictionary) -> PackedStringArray:
	catalog = models
	definitions = events
	checkpoints = presets
	failures.clear()
	for event: Dictionary in definitions.values():
		var seen := false
		for level in range(int(event.first), int(event.last) + 1):
			for profile: String in ["release", "expanded"]:
				var company := _company(level, profile)
				var time := _prepare(company, event)
				_prepare_conditions(company, event, time)
				_tick(company, time)
				seen = company._world.state.last.has(event.id)
				if seen: break
			if seen: break
		if not seen: failures.append("Never dispatched through the scheduler: " + str(event.id))
	_test_markers_and_work()
	_test_welcome_calendar()
	_test_branch_fallback()
	_test_closed_market()
	return failures


func _company(level: int, profile: String) -> Economy:
	var company := Economy.new(catalog, 0.0, definitions, 23)
	if not company.restore(checkpoints[profile]["L%d" % level]):
		failures.append("Invalid dispatch checkpoint: %s L%d" % [profile, level])
	return company


func _prepare(company: Economy, event: Dictionary) -> float:
	var world := company._world
	world.catalog = {event.id:event}
	var time := 500000.0
	if event.kind == "periodic":
		time = float(world._window(event, time).opens) + 2
	company._state.time = time
	world.state.started = true
	world.state.first_due = -1.0
	world.state.level_at = 0.0
	world.state.online = time
	world.state.level_online = 0.0
	world.state.next_random[event.group] = time
	if event.has("hold"):
		world.state.held[event.id] = time - float(event.hold)
	if event.has("after"):
		var previous := {"at":time - 10.0, "followed":false}
		if event.has("after_outcome"): previous[event.after_outcome] = true
		world.state.memory[event.after] = previous
	return time


func _tick(company: Economy, time: float) -> void:
	# Both eligibility and application go through the production simulation boundary.
	company._world.state.next_check = company._world.state.online
	company.advance_to(time)


func _prepare_conditions(company: Economy, event: Dictionary, time: float) -> void:
	var state := company._state
	var world := company._world
	var context := company._world_context()
	# These represent constrained companies, not invented signals for the effect under test.
	for rule: Array in event.get("when", []):
		match str(rule[0]):
			"cash_packs":
				state.cash = context.pack_price * (float(rule[2]) + 1.0 if rule[1] == "gte" else float(rule[2]) * 0.5)
			"pending", "pending_ratio":
				state.paused = true
				state.pending = maxi(int(state.seats), 1)
			"load_ratio":
				var ratio := 0.97 if rule[1] == "gte" else 0.65
				state.capacity = ceilf(company.snapshot().used / ratio)
			"highest_agent":
				state.capacity *= 4.0
			"signal/event:supply":
				for count in int(rule[2]): world.signal_change("event", "supply")
	# A real L04 save with two small projects can still be below the evolution IQ requirement.
	if event.id == "gap_grant":
		var save := company.export_state()
		save.state.learned.clear()
		save.state.points = 0.0
		for track: String in ["signal", "value"]:
			var id := "L%d/RES/%s" % [int(state.level) + 1, track]
			save.state.learned[id] = true
			save.state.points += float(catalog.entries(int(state.level), "research")[id].points)
		company.restore(save)
	company._rebalance()
	company._world.state.next_check = time


func _test_markers_and_work() -> void:
	var legacy := _company(2, "expanded")
	var save := legacy.export_state()
	save.world.level_markers.clear()
	save.world.markers.clear()
	legacy.restore(save)
	var markers: Dictionary = legacy._world.state.level_markers
	if markers.get("research_finished:engine", 0) != 1 or markers.get("purchase:civic", 0) != legacy._state.bought["L2/BUY/civic"] \
			or legacy._world.state.markers.get("evolution_finished", 0) < 1:
		failures.append("Legacy company does not recover its actual research, purchases and evolution signals")
	var event: Dictionary = definitions.double_ticket
	var time := _prepare(legacy, event)
	_tick(legacy, time)
	if legacy._world.state.last.has(event.id): failures.append("Discount dispatched for an already completed engineering project")

	var working := _company(2, "release")
	time = _prepare(working, event)
	working._state.cash *= 100
	working._state.capacity *= 100
	var started := working.command({"type":"research", "id":"L2/RES/engine"})
	_tick(working, time)
	if not started.ok or working._world.state.last.has(event.id):
		failures.append("Discount dispatched for the same engineering project already under way")


func _test_welcome_calendar() -> void:
	var company := _company(1, "release")
	var event: Dictionary = definitions.low_grid
	var open := _prepare(company, event)
	var time: float = open - 12.0
	company._state.time = time
	company._world.state.online = time
	company._world.state.first_due = time
	_tick(company, time)
	if company._world.state.last.has(event.id): failures.append("Welcome dispatch ignored the calendar opening")
	company.advance(20.0)
	if not company._world.state.last.has(event.id): failures.append("Welcome event did not open on its actual calendar")


func _test_branch_fallback() -> void:
	var company := _company(10, "expanded")
	var event: Dictionary = definitions.consensus_window
	var save := company.export_state()
	save.state.learned.clear()
	save.state.points = 0.0
	save.state.capacity *= 10.0
	for project: Dictionary in catalog.entries(9, "research").values():
		save.state.learned[project.id] = true
		save.state.points += float(project.points)
	if not company.restore(save):
		failures.append("Invalid fully researched final model")
		return
	var time := _prepare(company, event)
	# Rotate onto the ordinary research contract first. With no projects left the cash grant must win.
	if posmod(int(company._world._window(event,time).cycle) + int(company._world.state.seed), 2) != 1:
		time += float(event.period)
		company._state.time = time
	_tick(company, time)
	var active: Array = company._world.state.active
	if active.is_empty() or active[0].definition.choices[0].id != "3":
		failures.append("No fallback from the impossible final research contract to the eligible grant")


func _test_closed_market() -> void:
	var company := _company(4, "release")
	var event: Dictionary = definitions.disclaimer_attachment
	var time := _prepare(company, event)
	_tick(company, time)
	var world := company._world
	if world.state.active.is_empty():
		failures.append("Failed to dispatch the study contract for the conflict test")
		return
	var key: String = world.state.active[0].key
	if not company.command({"type":"world_choice", "id":key, "choice":"1"}).ok:
		failures.append("Failed to sign the study contract for the conflict test")
		return
	company.advance(float(event.duration), false)
	var rival: Dictionary = definitions.dumbed_down
	world.catalog = {rival.id:rival}
	company.advance(60.0)
	_tick(company, float(company._state.time))
	if world.state.active.size() != 2 or not world.state.last.has(rival.id):
		failures.append("A signed contract still occupies its market conflict slot after the offer closes")

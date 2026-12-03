extends SceneTree
## Verifies the catalog and the state changes through the same economy and session used by the game.

const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")
const WorldEvents = preload("res://core/world_events.gd")
const Session = preload("res://local/session.gd")
const Playtest = preload("res://local/playtest_session.gd")
const EventFeed = preload("res://preview/event_feed.gd")
const EventPalette = preload("res://ui/event_palette.gd")
const CatalogEffects = preload("res://tests/world_event_catalog_effects.gd")
const Dispatch = preload("res://tests/world_event_dispatch.gd")

var catalog: Catalog
var definitions: Dictionary
var checkpoints: Dictionary
var problems := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string(Session.DATA_PATH)))
	definitions = WorldEvents.load_data()
	checkpoints = JSON.parse_string(FileAccess.get_file_as_string(Playtest.CHECKPOINTS_PATH)).presets
	_check(definitions.size() == 72, "all proposed events are available")
	if definitions.size() != 72:
		_finish()
		return
	problems.append_array(CatalogEffects.new().verify(catalog, definitions))
	problems.append_array(Dispatch.new().verify(catalog, definitions, checkpoints))
	_catalog_coverage()
	_quotes_and_restoration()
	_recruitment_price_pressure()
	_churn_and_offline()
	_late_churn()
	_saved_churn_terms()
	_deliveries_and_contracts()
	_split_hardware_order()
	_event_copy()
	problems.append_array(preload("res://tests/world_event_settlement.gd").new().verify(catalog, definitions, checkpoints))
	_scope_and_timing()
	_passive_rearming()
	_notice_rules()
	_natural_distribution()
	_finish()


func _catalog_coverage() -> void:
	var kinds := {"random":0,"periodic":0,"passive":0}
	var domains := {}
	for definition: Dictionary in definitions.values():
		kinds[definition.kind] += 1
		domains[definition.group] = int(domains.get(definition.group, 0)) + 1
		var company := _company(int(definition.first))
		var world: WorldEvents = company._world
		world.start(definition, 0.0)
		var ledger: Dictionary = company.view().world
		_check(ledger.active.size() == 1 and ledger.history.size() == 1, "start and project "+definition.id)
		_check(ledger.active[0].choices.all(func(choice: Dictionary) -> bool: return not choice.effects.is_empty()),
			"all quotes describe their rewards for "+definition.id)
		for choice: Dictionary in ledger.active[0].choices:
			if not choice.available: continue
			_check(company.command({"type":"world_choice","id":ledger.active[0].key,"choice":choice.id}).ok,
				"apply a valid choice for "+definition.id)
			break
		var checkpoint: Variant = JSON.parse_string(JSON.stringify(company.export_state()))
		var restored := _company(int(definition.first))
		_check(restored.restore(checkpoint), "JSON save round trip "+definition.id)
		restored.advance(27*3600, false)
		_check(restored.snapshot().used+restored.snapshot().locked <= restored.snapshot().capacity+1.0,
			"offline capacity is valid after "+definition.id)
		for variant: Dictionary in definition.get("variants", []):
			var branch := definition.duplicate(true)
			branch.erase("variants")
			branch.merge(variant.override, true)
			var test := _company(int(branch.first))
			test._world.start(branch, 0.0)
			_check(test.view().world.active[0].summary == branch.get("warning_text", branch.summary),
				"project alternate terms for "+definition.id)
			_check(test.view().world.active[0].choices.all(func(choice: Dictionary) -> bool: return not choice.effects.is_empty()),
				"alternate quotes describe their rewards for "+definition.id)
	_check(kinds == {"random":30,"periodic":18,"passive":24} and domains.size() == 6, "all trigger types and domains are covered")


func _quotes_and_restoration() -> void:
	var company := _company(2)
	var id := "L2/BUY/rack"
	var ordinary: Dictionary = company._purchase_quote(id)
	company._world.start(definitions.customs, 0.0)
	var expensive: Dictionary = company._purchase_quote(id)
	_check(expensive.cash == ceilf(ordinary.cash*1.30) and expensive.world_terms[0].title == "海关收紧", "customs quotes are real")
	var cash: float = company.snapshot().cash
	var stale := company.command({"type":"purchase","id":id,"quote":ordinary.world_quote})
	_check(not stale.ok and stale.reason == "world_quote_changed" and company.snapshot().cash == cash, "a stale quote cannot charge")
	var restored := _company(2)
	_check(restored.restore(company.export_state()), "a live customs event saves")
	_check(restored._purchase_quote(id).world_quote == expensive.world_quote, "load freezes the active price and quote")
	restored.advance(1200, false)
	_check(restored._purchase_quote(id).cash == ordinary.cash, "expiry restores the original purchase price")
	restored._world.start(definitions.low_grid, 1200.0)
	var discount: Dictionary = restored._purchase_quote(id)
	_check(discount.cash < ordinary.cash and restored.command({"type":"purchase","id":id,"quote":discount.world_quote}).ok,
		"the one-use grid discount buys at the real quoted cost")
	_check(not restored._purchase_quote(id).has("world_terms"), "a successful purchase consumes the discount")


func _recruitment_price_pressure() -> void:
	var forum := _company(2)
	var market := "L2/BUY/market"
	var civic := "L2/BUY/civic"
	var original := forum._purchase_quote(market)
	var other := forum._purchase_quote(civic)
	forum._world.start(definitions.forum_failures,0.0)
	_check(forum._purchase_quote(market).cash == ceilf(original.cash * 1.40)
		and forum._purchase_quote(civic).cash == other.cash, "the forum increases only commercial recruitment by 40 percent")
	forum.advance(719.0,false)
	_check(forum._purchase_quote(market).cash > original.cash, "the market surcharge lasts until the 12-minute deadline")
	forum.advance(1.0,false)
	_check(forum._purchase_quote(market).cash == original.cash, "the market surcharge expires at 12 minutes")

	var institution := _company(4)
	civic = "L4/BUY/civic"
	institution._world.start(definitions.disclaimer_attachment,0.0)
	var quote := institution._purchase_quote(civic)
	_check(quote.cash == ceilf(quote.base_cash * 1.50) and quote.world_terms[0].remaining == 2,
		"the first institutional order is 50 percent more expensive")
	_check(institution.command({"type":"purchase", "id":civic, "quote":quote.world_quote}).ok, "buy the first order")
	var resumed := _company(4)
	_check(resumed.restore(institution.export_state()), "reload between the two affected orders")
	quote = resumed._purchase_quote(civic)
	_check(quote.cash == ceilf(quote.base_cash * 1.50) and quote.world_terms[0].remaining == 1,
		"the second order keeps its surcharge after a reload")
	_check(resumed.command({"type":"purchase", "id":civic, "quote":quote.world_quote}).ok, "buy the second order")
	_check(not resumed._purchase_quote(civic).has("world_terms"), "the third order returns to its ordinary price")


func _churn_and_offline() -> void:
	var company := _company(2)
	company._state.pending = 0
	company._world.start(definitions.hakimi, 0.0)
	var first: int = company.snapshot().humans
	company.advance(5000, false)
	_check(company.snapshot().humans == first and company.view().world.active[0].remaining == 120, "competitive warning waits for the player")
	_check(EventPalette.world_tone(company.view().world.active[0]) == EventPalette.Tone.WARNING,
		"an upcoming impact keeps the warning accent")
	var feed := EventFeed.new()
	var number := func(value: float) -> String: return str(value)
	feed.sync(company.view(), number)
	var notice_key: String = feed.notices[0].key
	company.advance(120)
	_check(company.snapshot().humans == first - floori(first*.15), "competitive churn permanently removes the advertised number of seats")
	_check(str(company.view().world.history[0].summary).contains("候补补位"), "competitive churn records replacement separately")
	_check(EventPalette.world_tone(company.view().world.history[0]) == EventPalette.Tone.RISK,
		"settled losses retain the risk accent in history")
	feed.sync(company.view(), number)
	var outcomes := feed.notices.filter(func(notice: Dictionary) -> bool: return notice.title == definitions.hakimi.title)
	_check(outcomes.size() == 1 and outcomes[0].key == notice_key
		and outcomes[0].world.status == "已结束" and outcomes[0].dismissible,
		"the warning turns into a result on the same card when it resolves")
	var improved := _company(2)
	improved._state.pending = 0
	improved._world.start(definitions.hakimi, 0.0)
	improved._state.learned["L2/RES/new_fixture_result"] = true
	var humans: int = improved.snapshot().humans
	improved.advance(120)
	_check(improved.snapshot().humans == humans - floori(humans*.05), "finishing research limits the churn")


func _late_churn() -> void:
	var company := _company(8)
	company._state.pending = 0
	var before := company.snapshot()
	company._world.start(definitions.offline_country, 0.0)
	company.advance(480)
	var after := company.snapshot()
	_check(after.humans == before.humans - floori(before.humans * 0.20),
		"the online deadline can remove the full 20% advertised for the late event")

	var small := _company(8)
	small._state.merge({"seats":20, "pending":0, "ratios":[0.06,4.0,2.0,0.0,0.0]}, true)
	small._rebalance()
	before = small.snapshot()
	small._world.start(definitions.offline_country, 0.0)
	small.advance(480)
	after = small.snapshot()
	_check(after.humans == 18 and after.revenue >= before.revenue * 0.75,
		"the safety floor limits the cascade when churn would drop several generations of agents")


func _saved_churn_terms() -> void:
	var company := _company(2)
	company._state.pending = 0
	var legacy: Dictionary = definitions.hakimi.duplicate(true)
	legacy.actions[0].value = 0.05
	legacy.actions[0].mitigated = 0.02
	legacy.warning_text = "2 分钟后最多 5% 的付费用户退订。"
	company._world.start(legacy,0.0)
	var before := company.snapshot()
	var restored := _company(2)
	_check(restored.restore(company.export_state()), "old churn warning restores with its stated terms")
	_check(restored.view().world.active[0].summary == legacy.warning_text, "old churn warning keeps its shown percentage")
	restored.advance(120)
	_check(restored.snapshot().humans == before.humans - floori(before.humans * 0.05),
		"the already active event settles at its original rate")


func _deliveries_and_contracts() -> void:
	var company := _company(2)
	company._world.start(definitions.coolant, 0.0)
	var rack := "L2/BUY/rack"
	var capacity: float = company.snapshot().capacity
	var installed: int = company.view().compute_installations
	var amount: float = company._purchase_quote(rack).effects[0].amount
	_check(company.command({"type":"purchase","id":rack}).ok and company.snapshot().capacity == capacity, "hardware is paid now and delivered later")
	_check(company.view().compute_installations == installed, "hardware in transit does not install a main device")
	company.advance(120, false)
	_check(company.snapshot().capacity == capacity+amount and company.view().world.deliveries.is_empty(), "offline delivery arrives exactly once")
	_check(company.view().compute_installations == installed+2, "the offline delivery installs exactly one HERMES pack")
	var late := _company(8)
	late._world.start(definitions.sun_auction, 0.0)
	var event: Dictionary = late.view().world.active[0]
	_check(late.command({"type":"world_choice","id":event.key,"choice":"2"}).ok, "reserve an auction order")
	_check(late.view().world.deliveries.is_empty() and late.view().world.active[0].choices[0].id == "complete", "deposit waits for the remainder")
	_check(late.command({"type":"world_choice","id":event.key,"choice":"complete"}).ok and late.view().world.deliveries.size() == 1,
		"paying the remainder creates one delivery")
	_check(not late.command({"type":"world_choice","id":event.key,"choice":"complete"}).ok, "tail payment cannot be duplicated")


func _split_hardware_order() -> void:
	var company := _company(7)
	company._world.start(definitions.memory_futures,0.0)
	var before := company.view()
	var offer: Dictionary = before.world.active[0]
	_check(company.command({"type":"world_choice","id":offer.key,"choice":"1"}).ok, "order the two-part THEMIS pack")
	var signed := company.export_state()
	_check(signed.state.compute_installations == before.compute_installations+6 and signed.state.capacity == before.capacity+before.pack/2,
		"the first half of an eleven-device pack installs six devices")
	_check(signed.world.scheduled.size() == 1 and signed.world.scheduled[0].action.get("installations") == 5,
		"the remaining five devices are recorded at purchase")
	var resumed := _company(7)
	_check(resumed.restore(JSON.parse_string(JSON.stringify(signed,"",false,true))), "reload a split hardware order")
	resumed.advance(180,false)
	var after := resumed.view()
	_check(after.compute_installations == before.compute_installations+11 and after.capacity == before.capacity+before.pack
		and after.world.deliveries.is_empty(), "both shipments deliver exactly the purchased pack offline")

	# An L04 shipment can still be in transit in an old L05 save after its event closed.
	resumed = _company(5)
	var legacy := resumed.export_state()
	var pending: Dictionary = signed.world.scheduled[0].duplicate(true)
	pending.action.erase("installations")
	var old_half_pack := ceilf(float(catalog.stage_at(3).pack)*0.5)
	pending.amount = old_half_pack
	legacy.world.scheduled.append(pending)
	_check(resumed.restore(legacy), "restore an old half pack without a saved device count")
	resumed.advance(180,false)
	_check(resumed.view().compute_installations == legacy.state.compute_installations+6 and resumed.snapshot().capacity == legacy.state.capacity+old_half_pack,
		"an old half pack still delivers six PROMETHEUS devices after evolution")


func _event_copy() -> void:
	var company := _company(2)
	var trial: Dictionary = definitions.trial_day.duplicate(true)
	trial.erase("variants")
	trial.merge(definitions.trial_day.variants[1].override,true)
	company._world.start(trial,0.0)
	var ledger: Dictionary = company.view().world
	var delivery: Dictionary = ledger.deliveries[0]
	var queue: String = WorldEvents.Text.outcome("recruit",delivery.amount)
	_check(ledger.history[0].summary.contains("2 分钟后 "+queue)
		and ledger.history[0].summary.contains("营业中且算力够时自动接入"), "recommendation announces both batches and explains subscription")
	var old_recommendation := company.export_state()
	old_recommendation.world.active[0].definition.title = "试用第七天"
	old_recommendation.world.history[0].title = "试用第七天"
	old_recommendation.world.scheduled[0].title = "试用第七天"
	old_recommendation.world.memory.users.title = "试用第七天"
	var resumed := _company(2)
	_check(resumed.restore(old_recommendation), "restore a recommendation from before its rename")
	var renamed: Dictionary = resumed.view().world
	var new_title: String = definitions.trial_day.title
	_check(renamed.active[0].title == new_title and renamed.history[0].title == new_title
		and renamed.deliveries[0].title == new_title and resumed._world.state.memory.users.title == new_title,
		"restored recommendation and its queued batch use the same title")
	resumed.advance(120,false)
	_check(resumed.view().world.history[0].summary == queue and resumed.view().world.deliveries.is_empty(),
		"the forecast uses the same amount and text as the actual second delivery")

	var solar := _company(8)
	solar._world.start(definitions.sun_auction,0.0)
	var offer: Dictionary = solar.view().world.active[0]
	var deposit: Dictionary = offer.choices.filter(func(choice: Dictionary) -> bool: return choice.id == "2")[0]
	_check(deposit.effects.contains("付尾款 ¥") and deposit.effects.contains("付清尾款 12 分钟后 算力到账"),
		"auction option explains the remainder and its separate delivery clock before payment")

	var heritage := _company(2)
	heritage._world.start(definitions.low_grid,0.0)
	var checkpoint: Dictionary = heritage.export_state()
	var saved: Dictionary = checkpoint.world.active[0]
	var branch_summary: String = saved.definition.summary
	saved.definition.summary = "旧存档里的文字"
	checkpoint = JSON.parse_string(JSON.stringify(checkpoint))
	var terms: Array = checkpoint.world.active[0].terms
	var restored := _company(2)
	_check(restored.restore(checkpoint), "restore an active event with old wording")
	_check(restored.view().world.active[0].summary == branch_summary and restored._world.state.active[0].terms == terms,
		"updating old wording keeps the selected event branch and price terms")


func _scope_and_timing() -> void:
	var late := _company(6)
	var q := late._job_quote("evolve","L6/EVO/L7")
	late._world.start(definitions.release_check, 0.0)
	var changed := late._job_quote("evolve","L6/EVO/L7")
	_check(changed.duration == q.duration+900 and changed.capacity == q.capacity, "release delay is bounded and does not change compute")
	var company := _company(2)
	company._world.start(definitions.dumbed_down, 0.0)
	company._world.start(definitions.hakimi, 0.0)
	company._world.change_level(1.0)
	_check(company.view().world.active.is_empty(), "a generation launch ends the matching pressure and churn warning")
	var locked := _company(1)
	locked._state.capacity += 10000.0
	locked._state.learned.erase("L1/RES/engine")
	locked._world.start(definitions.double_ticket, 0.0)
	var item := "L1/RES/engine"
	var research := locked._job_quote("research",item)
	var result := locked.command({"type":"research","id":item,"quote":research.world_quote})
	_check(result.ok, "an affected project can start "+str(result))
	if locked.snapshot().job.is_empty(): return
	var finish: float = locked.snapshot().job.ends
	locked.advance(1, false)
	_check(locked.snapshot().job.ends == finish, "the signed job keeps its duration")


func _natural_distribution() -> void:
	var seen := {}
	for model in range(1,11):
		for seed in range(1, 9):
			var company := _company(model,seed)
			var other := _company(model,seed)
			for economy in [company,other]:
				economy._world.signal_change("purchase")
				economy._world.signal_change("research_finished","product")
			company.advance(1800)
			for step in 30: other.advance(60)
			_check(company._world.state.rng == other._world.state.rng and company.view().world.history == other.view().world.history,
				"single and multiple ticks draw the same events")
			for row: Dictionary in company.view().world.history:
				for definition: Dictionary in definitions.values():
					if row.title == definition.title: seen[definition.kind] = true
			_check(not company.view().world.history.is_empty(), "the company receives a natural event")
	_check(seen.size() == 3, "natural play exercises all three trigger types")


func _passive_rearming() -> void:
	var company := _company(5)
	var world: WorldEvents = company._world
	var definition: Dictionary = definitions.cooling_budget
	world.start(definition, 0.0)
	world.state.online = 1200.0
	world.settle(1200.0, false)
	var operating := {"level":5,"recovery":false,"load_ratio":0.93,"pending":300}
	_check(not world._eligible(definition, operating, 1200.0), "continuing pressure cannot repeat the passive offer")
	operating.load_ratio = 0.70
	_check(not world._eligible(definition, operating, 1200.0), "pressure has subsided and rearms the passive offer")
	operating.load_ratio = 0.93
	_check(not world._eligible(definition, operating, 1200.0), "new pressure starts its own timer")
	world.state.online = 1500.0
	_check(world._eligible(definition, operating, 1500.0), "the same condition can trigger after rearming")


func _notice_rules() -> void:
	var company := _company(2)
	company._world.start(definitions.customs,0.0)
	var feed := EventFeed.new()
	var number := func(value: float) -> String: return str(value)
	feed.sync(company.view(),number)
	_check(feed.notices.size() == 1 and not feed.notices[0].dismissible,
		"an ongoing world adjustment is shown when the event list is first populated")
	if feed.notices.is_empty(): return
	_check(feed.notices[0].tone == EventPalette.Tone.RISK, "hardware surcharge is a visible risk")
	_check(WorldEvents.Text.effect_group(feed.notices[0].world.effect_lines, WorldEvents.Impact.RISK)
		.contains("提高 30%"), "surcharges spell out the direction of change")
	feed.dismiss(feed.notices[0].key)
	_check(feed.notices.size() == 1, "an active adjustment cannot be dismissed through the feed")
	company._world.start(definitions.weekly_leaderboard,0.0)
	feed.sync(company.view(),number)
	_check(feed.notices.size() == 2 and feed.notices[1].dismissible,
		"an immediate recruitment announcement can be dismissed")
	if feed.notices.size() < 2: return
	_check(feed.notices[1].tone == EventPalette.Tone.OPPORTUNITY, "the recruitment notice shows its positive outcome")
	feed.dismiss(feed.notices[1].key)
	feed.sync(company.view(),number)
	_check(feed.notices.size() == 1, "a dismissed announcement stays out of the list")
	company.advance(1200,false)
	feed.sync(company.view(),number)
	_check(feed.notices.all(func(row: Dictionary) -> bool: return row.title != "海关收紧"),
		"the adjustment leaves the list when its effect expires")
	company._world.start(definitions.low_grid,1200.0)
	feed.sync(company.view(),number)
	_check(feed.notices.any(func(row: Dictionary) -> bool:
		return row.title == definitions.low_grid.title and row.tone == EventPalette.Tone.OPPORTUNITY),
		"an active per-purchase discount is an opportunity")
	var mixed := _company(7)
	mixed._world.start(definitions.open_weights,0.0)
	feed.clear()
	feed.sync(mixed.view(),number)
	var mixed_tags := {"风险": EventPalette.Tone.RISK}
	_check(feed.notices.size() == 1 and feed.notices[0].tags == mixed_tags,
		"events with a loss are never labeled an opportunity, including mixed events")
	var effects: Array = feed.notices[0].world.effect_lines
	_check(WorldEvents.Text.effect_group(effects, WorldEvents.Impact.RISK).contains("人类订阅收入降低 6%")
		and WorldEvents.Text.effect_group(effects, WorldEvents.Impact.OPPORTUNITY).contains("工程研究价格降低 12%"),
		"world event cards spell out changes to income and research costs")


func _company(level: int, seed := 4321) -> Economy:
	var company := Economy.new(catalog, 0.0, definitions, seed)
	var preset: Dictionary = checkpoints.expanded["L%d" % level].duplicate(true)
	preset.state.cash *= 50
	_check(company.restore(preset), "use original checkpoint L%d" % level)
	return company


func _check(ok: bool, message: String) -> void:
	if not ok: problems.append(message)


func _finish() -> void:
	for problem in problems: printerr(problem)
	if problems.is_empty(): print("World events verified: 72 definitions, three dispatch modes, real effects, JSON saves, offline boundaries and deterministic timelines.")
	quit(0 if problems.is_empty() else 1)

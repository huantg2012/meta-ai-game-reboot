extends RefCounted
## Time and selection belong to the rules layer. The session tells it when the player is present.

const DATA_PATH := "res://data/world-events.json"
const Text = preload("res://core/world_event_text.gd")
const Totems = preload("res://core/totems.gd")
const ComputeInstallations = preload("res://core/compute_installations.gd")
const PREVIOUS_TITLES := {"试用第七天":"trial_day"}
const STEP := 20.0
const WELCOME_DISPATCH_GAP := 45.0
const WORKSHOP_DISPATCH_GAP := 140.0
const LATE_DISPATCH_GAP := 80.0
const HISTORY_LIMIT := 40
const MODULUS := 2147483647
const GROUPS := ["supply", "rival", "users", "research", "contracts", "agents"]
const TERMS := ["price", "duration", "lock", "acquisition", "delay", "split", "human_revenue", "agent_revenue", "agent_yield"]
const ACTIONS := ["recruit", "churn", "queue_loss", "cash", "capacity"]
# A live term or a settled action can contribute either or both directions.
enum Impact { NEUTRAL = 0, OPPORTUNITY = 1, RISK = 2, MIXED = 3 }
var catalog: Dictionary
var state: Dictionary
var _context: Callable
var _apply: Callable
var _work_seconds: Callable


static func load_data() -> Dictionary:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not document is Dictionary or document.get("schema") != 1 or not document.get("events") is Array:
		return {}
	var by_id := {}
	for event: Variant in document.events:
		if not event is Dictionary or not _valid_event(event) or by_id.has(event.id):
			return {}
		by_id[event.id] = event
	for event: Dictionary in document.events:
		if event.has("after") and not by_id.has(event.after):
			return {}
		for variant: Variant in event.get("variants", []):
			if not variant is Dictionary or not _valid_conditions(variant.get("when")) or not variant.get("override") is Dictionary:
				return {}
			var merged := event.duplicate()
			for key: String in variant.override:
				if key not in ["summary", "response", "warning_text", "terms", "choices", "actions"]:
					return {}
			merged.merge(variant.override, true)
			if not _valid_event(merged):
				return {}
	return by_id


static func _valid_event(event: Dictionary) -> bool:
	for key in ["id", "title", "story", "summary", "response", "group", "kind"]:
		if not event.get(key) is String or event[key].is_empty():
			return false
	if event.group not in GROUPS or event.kind not in ["random", "periodic", "passive"]:
		return false
	if not _positive(event.get("first")) or not _positive(event.get("last")) or event.first > event.last or event.last > 10:
		return false
	if not _positive(event.get("duration")) or (event.kind == "periodic" and not _positive(event.get("period"))):
		return false
	if event.has("period") and event.period <= event.duration:
		return false
	if not event.get("terms", []) is Array or not event.get("actions", []) is Array or not event.get("choices", []) is Array:
		return false
	if not _valid_terms(event.get("terms", [])) or not _valid_actions(event.get("actions", [])) \
			or not _valid_actions(event.get("default_actions", [])) or not _valid_conditions(event.get("when", [])) \
			or not _valid_conditions(event.get("rearm", [])):
		return false
	var choice_ids := {}
	for choice: Variant in event.get("choices", []):
		if not choice is Dictionary or not choice.get("id") is String or choice_ids.has(choice.id) \
				or not choice.get("title") is String or not _nonnegative(choice.get("cost", 0)) \
				or not _valid_actions(choice.get("actions")) or not _valid_terms(choice.get("terms", [])) \
				or not _valid_conditions(choice.get("when", [])):
			return false
		if choice.has("contract") and not _valid_contract(choice.contract): return false
		choice_ids[choice.id] = true
	return not event.get("terms", []).is_empty() or not event.get("actions", []).is_empty() or not event.get("choices", []).is_empty()


static func _positive(value: Variant) -> bool:
	return _nonnegative(value) and value > 0


static func _nonnegative(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= 0


static func _valid_action(action: Variant) -> bool:
	return action is Dictionary and action.get("op") in ACTIONS and _positive(action.get("value")) and _nonnegative(action.get("delay", 0))


static func _valid_actions(actions: Variant) -> bool:
	return actions is Array and actions.all(_valid_action)


static func _valid_terms(terms: Variant) -> bool:
	if not terms is Array: return false
	for term: Variant in terms:
		if not term is Dictionary or term.get("op") not in TERMS or not term.get("target") is String \
				or not _positive(term.get("value")) or term.has("uses") and not _positive(term.uses):
			return false
	return true


static func _valid_conditions(conditions: Variant) -> bool:
	if not conditions is Array: return false
	for rule: Variant in conditions:
		if not rule is Array or rule.size() != 3 or not rule[0] is String or rule[1] not in ["gte", "lte"] \
				or not (rule[2] is String or _nonnegative(rule[2])):
			return false
	return true


static func _valid_contract(contract: Variant) -> bool:
	return contract is Dictionary and _valid_conditions(contract.get("when")) \
		and _valid_actions(contract.get("actions")) and _nonnegative(contract.get("cost", 0)) \
		and (not contract.has("confirm") or contract.confirm is String)


func _init(definitions: Dictionary, seed: int, context: Callable, apply: Callable, work_seconds: Callable) -> void:
	catalog = definitions
	_context = context
	_apply = apply
	_work_seconds = work_seconds
	reset(seed)


func reset(seed: int, at := 0.0) -> void:
	state = {
		"seed": posmod(seed, MODULUS - 1) + 1, "rng": posmod(seed, MODULUS - 1) + 1, "online": 0.0,
		"next_check": STEP, "first_due": -1.0, "started": false, "level_at": at, "level_online": 0.0,
		"next_random": {}, "scheduled": [], "active": [], "history": [], "last": {}, "cycles": {},
		"held": {}, "markers": {}, "level_markers": {}, "checks": {}, "next_id": 1, "last_dispatch": -1e9,
		"memory": {}, "revision": 0,
	}
	for group: String in GROUPS:
		state.next_random[group] = 180.0 + _random() * 240.0


func restore(saved: Variant, time: float) -> bool:
	if not saved is Dictionary:
		return false
	for key: String in ["seed", "rng", "online", "next_check", "level_at", "level_online", "next_id", "revision"]:
		if not _nonnegative(saved.get(key)):
			return false
	if not saved.get("first_due") is float and not saved.get("first_due") is int:
		return false
	if not saved.get("last_dispatch") is float and not saved.get("last_dispatch") is int:
		return false
	if not saved.get("started") is bool or saved.seed < 1 or saved.seed >= MODULUS or saved.rng < 1 or saved.rng >= MODULUS:
		return false
	for key: String in ["next_random", "last", "cycles", "held", "markers", "level_markers", "checks", "memory"]:
		if not saved.get(key) is Dictionary:
			return false
	for group: String in GROUPS:
		if not _nonnegative(saved.next_random.get(group)):
			return false
	for key: String in ["scheduled", "active", "history"]:
		if not saved.get(key) is Array:
			return false
	for item: Variant in saved.active:
		if not item is Dictionary or not item.get("definition") is Dictionary or not _valid_event(item.definition) \
				or not item.get("key") is String or not _nonnegative(item.get("start")) or not _positive(item.get("end")) \
				or item.end <= item.start or not item.get("phase") in ["warning", "active"] or not item.get("terms") is Array \
				or not item.get("claimed") is bool or not item.get("baseline") is Dictionary or not item.get("armed") is bool:
			return false
		for term: Variant in item.terms:
			if not term is Dictionary or term.get("op") not in TERMS or not term.get("target") is String \
					or not _positive(term.get("value")) or not _nonnegative(term.get("remaining")):
				return false
		if item.armed and (not _valid_contract(item.get("contract")) or not item.get("contract_baseline") is Dictionary):
			return false
		if item.has("contract_end") and (not _positive(item.contract_end) or item.contract_end < item.end):
			return false
		if item.get("market_closed", false) and (not item.armed or not item.has("contract_end")):
			return false
	for delivery: Variant in saved.scheduled:
		if not delivery is Dictionary or not _nonnegative(delivery.get("due")) or delivery.due <= time \
				or not delivery.get("title") is String or not _valid_action(delivery.get("action")) \
				or not _nonnegative(delivery.get("amount")) or not delivery.get("source", "") is String:
			return false
		if delivery.action.has("installations"):
			var units: Variant = delivery.action.installations
			if delivery.action.op != "capacity" or not _nonnegative(units) or units > 9e15 or float(units) != floorf(units):
				return false
	for item: Variant in saved.history:
		if not item is Dictionary or not item.get("key") is String or not item.get("title") is String \
				or not item.get("summary") is String or not _nonnegative(item.get("at")):
			return false
	state = saved.duplicate(true)
	for item: Dictionary in state.active:
		for term: Dictionary in item.terms + item.definition.get("terms", []):
			if item.definition.id == "grid_shift":
				term.erase("within_window")
			if item.definition.id == "historical_error" and int(item.baseline.level) == 10 and term.op == "acquisition" and term.target == "civic":
				term.target = "market"
			if item.definition.id in ["agent_chargeback", "six_claims"] and term.op == "agent_yield":
				term.op = "agent_revenue"
		_refresh_saved_copy(item.definition)
		if item.armed and not item.has("contract_end"):
			var work := _contract_work(item.contract)
			if work > 0.0:
				item.contract_end = maxf(item.end, time + work + float(item.definition.duration))
		if item.armed and not item.contract_baseline.has("total_research_finished"):
			var since_signing := 0
			var current: Dictionary = _context.call()
			var completed := maxi(int(state.markers.get("research_finished", 0)), int(current.research_done))
			if int(current.level) == int(item.contract_baseline.level):
				since_signing = maxi(0, int(current.research_done) - int(item.contract_baseline.research_done))
			item.contract_baseline.total_research_finished = maxi(0, completed - since_signing)
	for records: Array in [state.history,state.scheduled,state.memory.values()]:
		for record: Variant in records:
			if not record is Dictionary: continue
			var id: String = PREVIOUS_TITLES.get(record.get("title",""),"")
			if catalog.has(id): record.title = catalog[id].title
	return true


func _refresh_saved_copy(definition: Dictionary) -> void:
	var current: Dictionary = catalog.get(definition.id,{})
	if current.is_empty(): return
	var copies: Array[Dictionary] = [current]
	for variant: Dictionary in current.get("variants",[]):
		var branch := current.duplicate()
		branch.merge(variant.override,true)
		copies.append(branch)
	for copy: Dictionary in copies:
		# Match the saved branch without rerolling or replacing its terms.
		if not ["terms","actions","default_actions"].all(func(key: String) -> bool:
			return copy.get(key,[]) == definition.get(key,[])):
			continue
		var choices: Array = copy.get("choices", [])
		var saved: Array = definition.get("choices", [])
		if choices.size() != saved.size(): continue
		var match_choices := true
		for index in choices.size():
			var previous: Dictionary = saved[index].duplicate()
			previous.title = choices[index].title
			if previous != choices[index]:
				match_choices = false
				break
		if not match_choices: continue
		for index in choices.size():
			saved[index].title = choices[index].title
		for key: String in ["title","story","summary","response","warning_text"]:
			if copy.has(key): definition[key] = copy[key]
		return


func _random() -> float:
	state.rng = (int(state.rng) * 48271) % MODULUS
	return float(state.rng) / MODULUS


func signal_change(name: String, target := "") -> void:
	var key := name if target.is_empty() else "%s:%s" % [name, target]
	state.markers[key] = int(state.markers.get(key, 0)) + 1
	state.level_markers[key] = int(state.level_markers.get(key, 0)) + 1
	if name in ["purchase", "research_started", "evolution_started", "resume_company"]:
		if not state.started:
			state.started = true
			state.first_due = float(state.online) + 60.0 + _random() * 80.0


func change_level(time: float) -> void:
	state.revision += 1
	state.level_at = time
	state.level_online = state.online
	state.held.clear()
	state.level_markers.clear()
	for item: Dictionary in state.active.duplicate():
		if item.definition.get("end_at_level", false) or item.phase == "warning" and item.definition.get("cancel_on_evolution", false):
			_close(item, time, "新模型发布，调整结束")
	signal_change("evolution_finished")


func next_time(time: float, online: bool) -> float:
	var next := INF
	if online and state.started:
		next = time + maxf(0.0, float(state.next_check) - float(state.online))
	for item: Dictionary in state.active:
		if item.phase == "warning":
			if online:
				next = minf(next, time + maxf(0.0, float(item.end) - float(state.online)))
		else:
			next = minf(next, float(item.contract_end) if item.get("market_closed", false) else float(item.end))
	for delivery: Dictionary in state.scheduled:
		next = minf(next, float(delivery.due))
	return maxf(time, next)


func advance_clock(seconds: float, online: bool) -> void:
	if online:
		state.online += seconds


func settle(time: float, online: bool) -> void:
	for delivery: Dictionary in state.scheduled.duplicate():
		if float(delivery.due) <= time + 1e-6:
			state.scheduled.erase(delivery)
			var description: String = _apply.call(delivery.action, delivery.amount, {})
			if not description.is_empty():
				var source: String = delivery.get("source", "")
				_record(delivery.title, description, time, true, source, false, _action_impact(delivery.action), "delivered")
	check_contracts(time)
	for item: Dictionary in state.active.duplicate():
		var clock := float(state.online) if item.phase == "warning" else time
		if (item.phase != "warning" or online) and clock + 1e-6 >= float(item.end):
			if item.phase == "warning":
				_resolve_warning(item, time)
			elif item.armed and time + 1e-6 < float(item.get("contract_end", item.end)):
				if not item.get("market_closed", false):
					item.market_closed = true
					item.terms.clear()
					state.revision += 1
			elif item.armed:
				var detail := "未在截止前完成，合同已到期。"
				if item.contract.has("confirm"):
					detail = "未在截止前付清尾款，订单已取消，定金不退。"
				_close(item, time, detail, true, Impact.RISK, "expired")
			else:
				var outcome := {"lines":PackedStringArray(), "impact":Impact.NEUTRAL}
				if online and not item.claimed:
					outcome = _run(item.definition.get("default_actions", []), item, time)
				var changed: bool = not outcome.lines.is_empty()
				_close(item, time, " · ".join(outcome.lines) if changed else "影响结束", changed, outcome.impact)
	if online and state.started and float(state.online) + 1e-6 >= float(state.next_check):
		state.next_check = float(state.online) + STEP
		_evaluate(time)


func _evaluate(time: float) -> void:
	var context: Dictionary = _context.call(true)
	var candidates: Array[Dictionary] = []
	if float(state.first_due) >= 0.0 and float(state.online) < float(state.first_due):
		return
	var first := float(state.first_due) >= 0.0 and float(state.online) >= float(state.first_due)
	for event: Dictionary in catalog.values():
		if not _eligible(event, context, time):
			continue
		if first and not event.get("welcome", false) and (event.get("severity", 0) > 0 or event.kind == "periodic"):
			continue
		if (not first or event.kind == "periodic") and not _due(event, time):
			continue
		var branch := _select_variant(event, context, time, true)
		if not branch.is_empty(): candidates.append(branch)
	if candidates.is_empty() or float(state.online) - float(state.last_dispatch) + 1e-6 < dispatch_gap(int(context.level), first):
		return
	var chosen := _draw(candidates, context)
	start(chosen, time)
	if first:
		state.first_due = -1.0


static func dispatch_gap(level: int, welcome: bool) -> float:
	if welcome: return WELCOME_DISPATCH_GAP
	if level <= 7: return WORKSHOP_DISPATCH_GAP
	return LATE_DISPATCH_GAP


func _eligible(event: Dictionary, context: Dictionary, time: float) -> bool:
	if context.level < event.first or context.level > event.last:
		return false
	if event.has("rearm") and state.checks.get(event.id, false):
		if not _conditions(event.rearm, context):
			return false
		state.checks.erase(event.id)
	if not _conditions(event.get("when", []), context):
		state.held.erase(event.id)
		return false
	if event.has("hold"):
		if not state.held.has(event.id):
			state.held[event.id] = state.online
		if float(state.online) - float(state.held[event.id]) < float(event.hold):
			return false
	var last: Dictionary = state.last.get(event.id, {})
	if not last.is_empty() and time - float(last.at) < float(event.get("cooldown", maxf(600.0, float(event.duration) * 2.0))):
		return false
	if event.get("once", false) and int(last.get("level", 0)) == int(context.level):
		return false
	for item: Dictionary in state.active:
		if item.definition.id == event.id:
			return false
		if item.get("market_closed", false): continue
		if event.get("conflict", "") != "" and item.definition.get("conflict") == event.conflict:
			return false
		if event.get("severity", 0) >= 2 and item.definition.get("severity", 0) >= 2:
			return false
	if context.level == 1 and event.get("severity", 0) >= 2:
		return false
	if event.get("conflict", "") == "churn" and context.recovery:
		return false
	if event.id == "customs" and context.capacity_gate and context.extra_hardware_wait > 300.0:
		return false
	if event.has("after"):
		var preceding: Dictionary = state.memory.get(event.after, {})
		if preceding.is_empty() or preceding.get("followed", false) or time - float(preceding.at) > float(event.get("follow_window", 1800)):
			return false
		var outcome: String = event.get("after_outcome", "")
		if not outcome.is_empty() and not preceding.get(outcome, false):
			return false
	return true


func _conditions(conditions: Array, context: Dictionary) -> bool:
	for condition: Array in conditions:
		var key: String = condition[0]
		var number: float = _signal_value(context, key)
		var required: float = _signal_value(context, condition[2]) if condition[2] is String else float(condition[2])
		match condition[1]:
			"gte":
				if number < required: return false
			"lte":
				if number > required: return false
	return true


func _signal_value(context: Dictionary, key: String) -> float:
	if key in ["cash", "cash_packs"] and context.get("unlimited_cash", false): return INF
	if key == "residence": return float(context.time) - float(state.level_at)
	if key == "residence_limit": return float(context.residence_limit)
	if key == "level_online": return float(state.online) - float(state.level_online)
	if key.begins_with("signal/"):
		var name := key.trim_prefix("signal/")
		return float((state.markers if name == "evolution_finished" else state.level_markers).get(name, 0))
	return float(context.get(key, 0))


func _due(event: Dictionary, time: float) -> bool:
	match event.kind:
		"random": return float(state.online) >= float(state.next_random[event.group])
		"periodic":
			var window := _window(event, time)
			return time >= window.opens and time + 30.0 < window.closes and (not state.cycles.has(event.id) or int(state.cycles[event.id]) < int(window.cycle))
	return true


func _window(event: Dictionary, time: float) -> Dictionary:
	var period := float(event.period)
	var offset := fmod(float(posmod(hash(event.id) + int(state.seed), 100003)), period)
	var cycle := floori((time - offset) / period)
	var opens := offset + float(cycle) * period
	return {"opens": opens, "closes": opens + float(event.duration), "cycle": cycle}


func _draw(candidates: Array[Dictionary], context: Dictionary) -> Dictionary:
	var weights := PackedFloat64Array()
	var total := 0.0
	for event: Dictionary in candidates:
		var domain: Dictionary = state.memory.get(event.group, {})
		var novelty := 0.36 if not domain.is_empty() and float(context.time) - float(domain.at) < 900.0 else 1.0
		var priority := 3.0 if event.has("after") or event.kind == "periodic" else (2.0 if event.kind == "passive" else 1.0)
		var climate := _market_phase(event.group, float(context.time))
		if climate == 1 and event.get("severity", 0) > 0 or climate == 2 and event.get("severity", 0) == 0:
			priority *= 1.5
		if event.group == "supply" and context.load_ratio > 0.82 or event.group == "users" and context.pending_ratio > 0.5:
			priority *= 1.4
		total += priority * novelty * float(event.get("weight", 1.0))
		weights.append(total)
	var point := _random() * total
	for index in candidates.size():
		if point < weights[index]: return candidates[index]
	return candidates.back()


func _market_phase(group: String, time: float) -> int:
	const PERIODS := [3900, 5400, 3060, 5700, 7800, 6300]
	var period: float = PERIODS[GROUPS.find(group)]
	var offset := float(posmod(hash(group) + int(state.seed), 1997))
	return posmod(floori((time + offset) / period), 3)


func start(event: Dictionary, time: float) -> void:
	var context: Dictionary = _context.call()
	event = _select_variant(event, context, time)
	var key := "world:%d" % int(state.next_id)
	state.next_id += 1
	state.last[event.id] = {"at": time, "level": int(context.level)}
	state.last_dispatch = state.online
	state.memory[event.group] = {"at": time, "title": event.title}
	signal_change("event", event.group)
	state.next_random[event.group] = float(state.online) + 240.0 + float(context.level) * 32.0 + _random() * 260.0
	state.held.erase(event.id)
	if event.has("rearm"):
		state.checks[event.id] = true
	if event.has("after") and state.memory.has(event.after):
		state.memory[event.after].followed = true
	var end := time + float(event.duration)
	if event.kind == "periodic":
		var window := _window(event, time)
		state.cycles[event.id] = window.cycle
		end = window.closes if time < window.closes else end
	var item := {"key": key, "definition": event.duplicate(true), "start": time, "end": end, "phase": "active",
		"terms": [], "claimed": false, "armed": false, "baseline": context.duplicate(true)}
	if event.has("warning"):
		item.phase = "warning"
		item.start = state.online
		item.end = float(state.online) + float(event.warning)
	else:
		for definition: Dictionary in event.get("terms", []):
			var term := definition.duplicate(true)
			term.remaining = int(term.get("uses", 0))
			item.terms.append(term)
	state.active.append(item)
	var detail: String = event.get("warning_text", event.summary) if item.phase == "warning" else event.summary
	var impact := Impact.NEUTRAL
	if item.phase == "active":
		var actions: Array = event.get("actions",[])
		var outcome := _run(actions, item, time)
		if not outcome.lines.is_empty():
			detail = " · ".join(outcome.lines)
			if actions.any(func(action: Dictionary) -> bool: return action.op == "recruit"):
				detail += "。营业中且算力够时自动接入。"
		impact = int(outcome.impact)
	if _has_ongoing_effect(item):
		impact |= _effect_impact(_active_effects(item), _event_choices(item, context))
	_record(event.title, detail, time, true, key, _has_ongoing_effect(item), impact)


func _select_variant(event: Dictionary, context: Dictionary, time: float, for_dispatch := false) -> Dictionary:
	var variants: Array = event.get("variants", [])
	var window := float(event.duration)
	if for_dispatch and event.kind == "periodic":
		window = float(_window(event, time).closes) - time
	if variants.is_empty():
		return event if not for_dispatch or _can_affect_company(event, context, window) else {}
	var cycle := int(_window(event, time).cycle) if event.kind == "periodic" else int(state.next_id)
	var start_index := posmod(cycle + int(state.seed), variants.size())
	var matched := false
	for offset in variants.size():
		var variant: Dictionary = variants[(start_index + offset) % variants.size()]
		if not _conditions(variant.get("when", []), context): continue
		matched = true
		var result := event.duplicate()
		result.erase("variants")
		result.merge(variant.get("override", {}), true)
		if not for_dispatch or _can_affect_company(result, context, window): return result
	if for_dispatch and (matched or not _can_affect_company(event, context, window)): return {}
	var base := event.duplicate()
	base.erase("variants")
	return base


func _can_affect_company(event: Dictionary, context: Dictionary, window: float) -> bool:
	var openings: Dictionary = context.work_open_in
	for term: Dictionary in event.get("terms", []):
		if float(openings.get(term.target, 0.0)) >= window: return false
	if not event.get("terms", []).is_empty() or not event.get("actions", []).is_empty() or not event.get("default_actions", []).is_empty():
		return true
	for choice: Dictionary in event.get("choices", []):
		if not _conditions(choice.get("when", []), context): continue
		if choice.has("contract") and _contract_work(choice.contract) < 0.0: continue
		if choice.get("terms", []).all(func(term: Dictionary) -> bool: return float(openings.get(term.target, 0.0)) < window):
			return true
	return false


func _resolve_warning(item: Dictionary, time: float) -> void:
	if item.definition.get("recheck_warning", false) and not _conditions(item.definition.get("when", []), _context.call()):
		_close(item, time, "相关压力已解除", true)
		return
	item.published = true
	var outcome := _run(item.definition.get("actions", []), item, time)
	var detail := " · ".join(outcome.lines) if not outcome.lines.is_empty() else "本次影响已解除"
	_close(item, time, detail, true, outcome.impact)


func _close(item: Dictionary, time: float, detail: String, notify := false, impact := Impact.NEUTRAL,
		transaction := "", receipt := "") -> void:
	state.active.erase(item)
	state.memory[item.definition.id] = {"at": time,"followed":false,"claimed":item.claimed,
		"completed":item.get("completed",false),"published":item.get("published",false)}
	_record(item.definition.title, detail, time, notify, item.key, false, impact, transaction, receipt)


func _record(title: String, summary: String, time: float, notify: bool, source := "", ongoing := false,
		impact := Impact.NEUTRAL, transaction := "", receipt := "") -> void:
	var row := {"key": "news:%d" % int(state.next_id), "title": title, "summary": summary,
		"at": time, "source": source, "notify": notify, "ongoing": ongoing, "impact": impact}
	if not transaction.is_empty(): row.transaction = transaction
	if not receipt.is_empty(): row.receipt = receipt
	state.next_id += 1
	state.revision += 1
	state.history.push_front(row)
	if state.history.size() > HISTORY_LIMIT: state.history.pop_back()


func _run(actions: Array, item: Dictionary, time: float, purchase := false) -> Dictionary:
	var lines := PackedStringArray()
	var immediate := PackedStringArray()
	var impact := Impact.NEUTRAL
	var order_capacity := 0.0
	var order_units := 0
	if purchase and int(item.baseline.level) <= 7:
		for action: Dictionary in actions:
			if action.op == "capacity":
				order_capacity += float(_apply.call(action, -1.0, item.baseline))
		if order_capacity > 0.0:
			order_units = ComputeInstallations.delivered(order_capacity, int(item.baseline.level) - 1, float(item.baseline.pack))
	var allocated_capacity := 0.0
	var allocated_units := 0
	for action: Dictionary in actions:
		var actual := action.duplicate(true)
		var delay := float(actual.get("delay", 0.0))
		actual.erase("delay")
		var amount: float = _apply.call(actual, -1.0, item.baseline)
		if order_units > 0 and actual.op == "capacity":
			allocated_capacity += amount
			var cumulative_units := roundi(order_units * allocated_capacity / order_capacity)
			actual.installations = cumulative_units - allocated_units
			allocated_units = cumulative_units
		if delay > 0.0:
			schedule(item.definition.title, actual, amount, time + delay, item.key)
			if amount > 0.0:
				lines.append(Text.duration(delay)+"后 "+Text.outcome(action.op,amount))
				impact = impact | _action_impact(action)
		else:
			var result: String = _apply.call(actual, amount, item.baseline)
			if not result.is_empty():
				lines.append(result)
				immediate.append(result)
				impact = impact | _action_impact(action)
	return {"lines":lines, "impact":impact, "immediate":immediate}


func _describe_reward(contract: Dictionary, baseline: Dictionary, after := "") -> PackedStringArray:
	var lines := PackedStringArray()
	for effect: Dictionary in _describe_effects(contract, baseline, after):
		lines.append(effect.text)
	return lines


func _describe_effects(offer: Dictionary, baseline: Dictionary, after := "") -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	for action: Dictionary in offer.get("actions", []):
		var delay := float(action.get("delay",0))
		var prefix := "立即" if after.is_empty() else after+"即"
		if delay > 0.0:
			prefix = Text.duration(delay)+"后" if after.is_empty() else after+" "+Text.duration(delay)+"后"
		var amount: float = _apply.call(action, -1.0, baseline)
		var brief := Text.outcome_brief(action.op, amount)
		if not after.is_empty():
			brief = after + ("即" if delay <= 0.0 else "后") + brief
		elif delay > 0.0:
			brief = Text.duration(delay) + "后" + brief
		effects.append({"impact":_action_impact(action), "text":prefix+" "+Text.outcome(action.op,amount), "brief":brief})
	for term: Dictionary in offer.get("terms", []):
		var impact := _term_impact(term)
		if impact != Impact.NEUTRAL:
			effects.append({"impact":impact, "text":Text.offer(term), "brief":Text.offer_brief(term)})
	return effects


func _describe_requirements(rules: Array, context: Dictionary, only_unmet := false, research_names := {}) -> String:
	var lines := PackedStringArray()
	for rule: Array in rules:
		if only_unmet and _conditions([rule],context): continue
		var required := _signal_value(context,rule[2]) if rule[2] is String else float(rule[2])
		var caption := Text.requirement(rule,required)
		if str(rule[0]).begins_with("signal/research_finished:"):
			var project: String = research_names.get(str(rule[0]).get_slice(":", 1), "")
			if not project.is_empty(): caption = "完成本代研究「%s」" % project
		if not caption.is_empty(): lines.append(caption)
	return "、".join(lines)


func _contract_work(contract: Dictionary) -> float:
	var work := 0.0
	for rule: Array in contract.get("when", []):
		var seconds: float = _work_seconds.call(rule[0])
		if seconds < 0.0: return -1.0
		work = maxf(work, seconds)
	return work


func _choice_view(choice: Dictionary, baseline: Dictionary, context: Dictionary, window_duration: float) -> Dictionary:
	var cost := ceilf(float(choice.get("cost",0))*float(baseline.pack_price))
	var rules: Array = choice.get("when",[])
	var effects := _describe_effects(choice, baseline)
	var projects: Dictionary = context.get("research_names", {})
	var missing := _describe_requirements(rules,context,true,projects)
	if choice.has("contract"):
		var contract: Dictionary = choice.contract
		if contract.has("confirm"):
			var balance := ceilf(float(contract.get("cost",0))*float(baseline.pack_price))
			effects.append({"impact":Impact.NEUTRAL, "text":"关窗前付尾款 ¥%s。" % Text.quantity(balance)})
			effects.append({"impact":Impact.RISK, "text":"逾期未付清尾款，定金不退"})
			effects.append_array(_describe_effects(contract, baseline, "付清尾款"))
		else:
			var requirement := _describe_requirements(contract.when,context,false,projects)
			var work := _contract_work(contract)
			var condition := ""
			if work < 0.0:
				missing = "本代没有可交付的课题"
			elif work > 0.0:
				condition = "%s。履约期限为 %s。" % [requirement, Text.duration(work + window_duration)]
			elif _conditions(contract.when,context) and str(contract.when[0][0]).begins_with("signal/research_finished:"):
				condition = "已完成指定研究，签约即可验收。"
			else:
				condition = "关窗前%s。" % requirement
			if not condition.is_empty(): effects.append({"impact":Impact.NEUTRAL, "text":condition})
			effects.append_array(_describe_effects(contract, baseline, "达标"))
	if _signal_value(context, "cash") < cost:
		missing = "余额不足" if missing.is_empty() else missing+"、余额不足"
	var lines := PackedStringArray()
	for effect: Dictionary in effects:
		lines.append(effect.text)
	return {"id":choice.id,"title":choice.title,"cost":cost,"effects":"\n".join(lines), "effect_lines":effects,
		"missing":missing,"available":missing.is_empty() and _conditions(rules,context)}


static func _action_impact(action: Dictionary) -> int:
	return Impact.RISK if action.op in ["churn", "queue_loss"] else Impact.OPPORTUNITY


static func _term_impact(term: Dictionary) -> int:
	match term.op:
		"delay", "split": return Impact.RISK
		"price", "duration", "lock":
			if not is_equal_approx(float(term.value), 1.0):
				return Impact.RISK if float(term.value) > 1.0 else Impact.OPPORTUNITY
		"acquisition", "human_revenue", "agent_revenue", "agent_yield":
			if not is_equal_approx(float(term.value), 1.0):
				return Impact.OPPORTUNITY if float(term.value) > 1.0 else Impact.RISK
	return Impact.NEUTRAL


static func _effect_impact(effects: Array, choices: Array) -> int:
	var impact := Impact.NEUTRAL
	for effect: Dictionary in effects:
		impact |= int(effect.impact)
	for choice: Dictionary in choices:
		for effect: Dictionary in choice.effect_lines:
			impact |= int(effect.impact)
	return impact


func _active_effects(item: Dictionary, include_hud := false) -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	for i in item.terms.size():
		var term: Dictionary = item.terms[i]
		if term.has("uses") and int(term.remaining) <= 0: continue
		var impact := _term_impact(term)
		if impact != Impact.NEUTRAL:
			var line := {"impact":impact, "text":Text.offer(term), "brief":Text.offer_brief(term)}
			if include_hud:
				# A contract may outlive its market terms. Use the term deadline.
				line.hud = {"slot":i, "op":term.op, "until":item.end}
				if term.op == "split":
					line.hud.detail = "%s，首批交付 %s" % [line.text, Text._percent(term.value)]
			effects.append(line)
	var actions: Array = item.definition.get("actions" if item.phase == "warning" else "default_actions", [])
	for action: Dictionary in actions:
		if item.claimed and item.phase != "warning": continue
		var loss := Text.loss_preview(action, "到期未签约" if item.phase != "warning" else "预告结束时")
		if not loss.is_empty():
			effects.append({"impact":Impact.RISK, "text":loss, "brief":Text.loss_brief(action)})
	return effects


func schedule(title: String, action: Dictionary, amount: float, due: float, source := "") -> void:
	if amount > 0.0:
		state.scheduled.append({"title": title, "action": action, "amount": amount, "due": due, "source":source})
		state.revision += 1


func term(operation: String, tags: Array) -> Dictionary:
	var result := {}
	for item: Dictionary in state.active:
		for offer: Dictionary in item.terms:
			if offer.op != operation or offer.target not in tags or offer.has("uses") and int(offer.remaining) <= 0:
				continue
			var source := offer.duplicate()
			source.key = item.key
			source.title = item.definition.title
			source.until = item.end
			if result.is_empty():
				result = source
			elif operation in ["delay", "split"]:
				if operation == "delay" and source.value > result.value or operation == "split" and source.value < result.value:
					result = source
			else:
				if not result.has("sources"):
					result = result.duplicate()
					result.sources = [result.duplicate()]
				result.sources.append(source)
				result.value *= float(source.value)
	return result


func use_term(offer: Dictionary) -> void:
	if offer.is_empty() or not offer.has("uses"):
		return
	for item: Dictionary in state.active:
		if item.key != offer.key: continue
		for term: Dictionary in item.terms:
			if term.op == offer.op and term.target == offer.target:
				term.remaining = maxi(0, int(term.remaining) - 1)
				state.revision += 1
				if not item.armed and (item.claimed or item.definition.get("choices", []).is_empty()) \
						and item.terms.all(func(current: Dictionary) -> bool: return current.has("uses") and current.remaining == 0):
					var context: Dictionary = _context.call()
					_close(item, float(context.time), "本期名额已使用")
				return


func claim(key: String, option: String, time: float, context: Dictionary) -> Dictionary:
	for item: Dictionary in state.active:
		if item.key == key and item.armed and option == "complete" and item.contract.has("confirm"):
			var remaining_cost := ceilf(float(item.contract.get("cost", 0)) * float(item.baseline.pack_price))
			if _signal_value(context, "cash") < remaining_cost: return {"ok": false, "reason": "cash"}
			_apply.call({"op": "debit"}, remaining_cost, {})
			_complete_contract(item, time, remaining_cost)
			return {"ok": true}
		if item.key != key or item.claimed or item.phase != "active":
			continue
		var purchase := _purchase_choice(item.definition, context.get("active_totem", ""), context.get("totem_strength", 1.0))
		for choice: Dictionary in item.definition.get("choices", []):
			if not purchase.is_empty(): choice = purchase
			if choice.id != option:
				continue
			var cost := ceilf(float(choice.get("cost", 0)) * float(item.baseline.pack_price))
			if _signal_value(context, "cash") < cost: return {"ok": false, "reason": "cash"}
			if not _conditions(choice.get("when", []), context): return {"ok": false, "reason": "world_condition"}
			var work := _contract_work(choice.get("contract", {}))
			if work < 0.0: return {"ok": false, "reason": "world_condition"}
			_apply.call({"op": "debit"}, cost, {})
			item.claimed = true
			for definition: Dictionary in choice.get("terms", []):
				var term := definition.duplicate(true)
				term.remaining = int(term.get("uses", 0))
				item.terms.append(term)
			var result := _run(choice.actions, item, time, cost > 0.0)
			if choice.has("contract"):
				item.armed = true
				item.contract = choice.contract
				item.contract_baseline = context.duplicate(true)
				item.contract_baseline.total_research_finished = int(state.markers.get("research_finished", 0))
				if work > 0.0:
					item.contract_end = maxf(item.end, time + work + float(item.definition.duration))
			var receipt := " · ".join(result.immediate) if not result.immediate.is_empty() else str(choice.title)
			if cost > 0.0: receipt = "支出 ¥%s · %s" % [Text.quantity(cost), receipt]
			var transaction := "accepted" if purchase.is_empty() else "purchased"
			_record(item.definition.title, " · ".join(result.lines) if not result.lines.is_empty() else choice.title,
				time, true, key, false, result.impact, transaction, receipt)
			check_contracts(time)
			return {"ok": true}
	return {"ok": false, "reason": "world_unavailable"}


func check_contracts(time: float) -> void:
	# One settlement can supply the cash, seats or compute for another contract.
	var changed := true
	while changed:
		changed = false
		for item: Dictionary in state.active.duplicate():
			if not item.armed or item.contract.has("confirm"): continue
			var current := _contract_context(item, _context.call())
			if current.level != item.contract_baseline.level and item.contract.when.any(func(rule: Array) -> bool:
				return str(rule[0]).begins_with("signal/research_finished:")):
				_close(item, time, "模型已换代，本代指定研究的委托结束。", true, Impact.RISK, "expired")
			elif _conditions(item.contract.when, current):
				_complete_contract(item, time)
				changed = true


func _contract_context(item: Dictionary, context: Dictionary) -> Dictionary:
	var current := context.duplicate()
	for key: String in ["humans", "agents", "capacity", "revenue", "level"]:
		current["delta/"+key] = float(current[key]) - float(item.contract_baseline[key])
	current["delta/research_done"] = int(state.markers.get("research_finished", 0)) - int(item.contract_baseline.total_research_finished)
	for key: String in ["contract_human_quota", "contract_agent_quota"]:
		current[key] = float(item.contract_baseline[key])
	return current


func _contract_progress(item: Dictionary, context: Dictionary) -> String:
	if not item.armed or item.contract.has("confirm"): return ""
	var current := _contract_context(item, context)
	var lines := PackedStringArray()
	const LABELS := {"delta/humans":"付费人类净增", "delta/agents":"付费 Agent 净增",
		"delta/research_done":"签约后完成研究"}
	for rule: Array in item.contract.when:
		var key: String = rule[0]
		if LABELS.has(key):
			var goal := _signal_value(current, rule[2]) if rule[2] is String else float(rule[2])
			var count: float = current[key]
			if count < 0.0:
				lines.append("%s目标 %s · 当前较签约时减少 %s" % [LABELS[key], Text.quantity(goal), Text.quantity(-count)])
			else:
				lines.append("%s %s / %s" % [LABELS[key], Text.quantity(count), Text.quantity(goal)])
		elif str(key).begins_with("signal/research_finished:") or key == "delta/level":
			lines.append("交付进度 · " + ("已完成" if _conditions([rule], current) else "待完成"))
	return "\n".join(lines)


func _complete_contract(item: Dictionary, time: float, payment := 0.0) -> void:
	item.armed = false
	item.completed = true
	var result := _run(item.contract.actions, item, time)
	var detail := " · ".join(result.lines) if not result.lines.is_empty() else "合同已结算"
	var receipt := " · ".join(result.immediate)
	var transaction := "settled"
	if payment > 0.0:
		var paid := "已付尾款 ¥%s" % Text.quantity(payment)
		detail = paid + " · " + detail
		receipt = paid if receipt.is_empty() else paid + " · " + receipt
		transaction = "paid"
	elif receipt.is_empty() and not result.lines.is_empty():
		receipt = "交付已排期"
	if item.get("market_closed", false):
		_close(item, time, detail, true, result.impact, transaction, receipt)
	else:
		_record(item.definition.title, detail, time, true, item.key, false, result.impact, transaction, receipt)


func _event_choices(item: Dictionary, context: Dictionary) -> Array[Dictionary]:
	var event: Dictionary = item.definition
	var choices: Array[Dictionary] = []
	if not item.claimed and item.phase == "active":
		var purchase := _purchase_choice(event, context.get("active_totem", ""), context.get("totem_strength", 1.0))
		for choice: Dictionary in event.get("choices", []):
			if not purchase.is_empty(): choice = purchase
			var stage_rules: Array = choice.get("when", []).filter(func(rule: Array) -> bool: return rule[0] == "level")
			if _conditions(stage_rules, context):
				choices.append(_choice_view(choice, item.baseline, context, float(event.duration)))
	elif item.armed and item.contract.has("confirm"):
		var confirm := {"id":"complete","title":item.contract.confirm,"cost":item.contract.get("cost",0),
			"actions":item.contract.actions}
		choices.append(_choice_view(confirm, item.baseline, context, float(event.duration)))
	return choices


static func _purchase_choice(event: Dictionary, active_totem := "", strength := 1.0) -> Dictionary:
	var choices: Array = event.get("choices", [])
	if choices.size() != 1 or not event.get("default_actions", []).is_empty(): return {}
	var choice: Dictionary = choices[0]
	if float(choice.get("cost", 0)) <= 0.0 or choice.has("contract") or choice.actions.is_empty(): return {}
	# A purchase ends with payment and automatic delivery. Comparisons, commitments and adverse terms stay in the event card.
	if not choice.actions.all(func(action: Dictionary) -> bool: return action.op in ["capacity", "recruit"]):
		return {}
	if choice.get("terms", []).any(func(term: Dictionary) -> bool: return _term_impact(term) == Impact.RISK):
		return {}
	if active_totem.is_empty(): return choice
	# Only an actual shop order takes hardware/recruitment purchase modifiers.
	# Quotes, the shop summary and the signed delivery share these terms.
	var order := choice.duplicate(true)
	var categories := {}
	for action: Dictionary in order.actions:
		var category := "hardware" if action.op == "capacity" else "recruitment"
		categories[category] = true
		if action.op == "recruit": action.value *= Totems.factor(active_totem, "recruitment_amount", strength)
	for category: String in categories:
		order.cost *= Totems.factor(active_totem, category + "_price", strength)
	return order


func _purchase_summary(choice: Dictionary, baseline: Dictionary) -> String:
	var totals := {"capacity":0.0, "recruit":0.0}
	var delivery_times := {}
	for action: Dictionary in choice.actions:
		totals[action.op] += float(_apply.call(action, -1.0, baseline))
		delivery_times[float(action.get("delay", 0))] = true
	var parts := PackedStringArray()
	if totals.capacity > 0: parts.append("增加算力 "+Text.quantity(totals.capacity))
	if totals.recruit > 0: parts.append("新增候补 %s 人" % Text.quantity(totals.recruit))
	if delivery_times.size() > 1:
		parts.append("分批到账")
	elif not delivery_times.has(0.0):
		parts.append("稍后到账")
	return " · ".join(parts)


func view(time: float, context: Dictionary) -> Dictionary:
	var active: Array[Dictionary] = []
	var calendar: Array[Dictionary] = []
	for item: Dictionary in state.active:
		var event: Dictionary = item.definition
		var clock := float(state.online) if item.phase == "warning" else time
		var choices := _event_choices(item, context)
		var purchase := {}
		if choices.size() == 1 and not item.claimed:
			var direct := _purchase_choice(event, context.get("active_totem", ""), context.get("totem_strength", 1.0))
			if not direct.is_empty():
				purchase = choices[0].duplicate()
				purchase.summary = _purchase_summary(direct, item.baseline)
		var summary: String = event.get("warning_text",event.summary) if item.phase == "warning" else event.summary
		var ongoing := _has_ongoing_effect(item)
		var result := ""
		if not ongoing and not event.get("actions",[]).is_empty():
			var index: int = state.history.find_custom(func(news: Dictionary) -> bool:
				return news.get("source","") == item.key and news.get("notify",false))
			if index >= 0: result = state.history[index].summary
		if item.claimed:
			summary = "已接单。结算记录可在历史中查看。"
			if item.armed and item.contract.has("confirm"):
				summary = "定金已付。请在关窗前付清尾款。"
			elif item.armed:
				var requirements := _describe_requirements(item.contract.when,item.contract_baseline,false,context.get("research_names", {}))
				summary = "%s。%s" % [requirements,"。".join(_describe_reward(item.contract,item.baseline,"达标"))]
			var terms := PackedStringArray()
			for term: Dictionary in item.terms:
				if not term.has("uses") or int(term.remaining) > 0:
					terms.append(Text.offer(term))
			if not terms.is_empty():
				var offer_text := "。".join(terms)+"。"
				if item.armed and item.has("contract_end"):
					offer_text += "交易条款在签约后 %s 到期。" % Text.duration(float(item.end) - float(item.contract_baseline.time))
				summary = summary+"。"+offer_text if item.armed else offer_text
		var deadline := float(item.get("contract_end", item.end)) if item.armed else float(item.end)
		var started := float(item.contract_baseline.time) if item.armed else float(item.start)
		var effect_lines := _active_effects(item, int(context.level) <= 7)
		var guidance: String = event.response if not item.claimed and item.phase == "warning" else ""
		if item.armed:
			if item.contract.has("confirm"):
				effect_lines.append({"impact":Impact.RISK, "text":"逾期未付清尾款，定金不退"})
			else:
				effect_lines.append_array(_describe_effects(item.contract, item.baseline, "达标"))
				guidance = _describe_requirements(item.contract.when, item.contract_baseline, false, context.get("research_names", {}))
		var action_hint := ""
		if int(context.level) <= 7:
			if item.phase == "warning":
				var responses := PackedStringArray()
				for action: Dictionary in event.get("actions", []):
					if action.op == "churn" and action.has("mitigated") and context.research_done <= int(item.baseline.get("research_done", 0)):
						responses.append("完成一项研究")
					elif action.op == "queue_loss":
						responses.append("扩容或降低单客算力")
				if event.get("cancel_on_evolution", false): responses.append("完成进化")
				action_hint = "可" + "，或".join(responses) if not responses.is_empty() else ""
			elif item.armed:
				action_hint = guidance
		var impact := _effect_impact(effect_lines, choices)
		active.append({"key": item.key, "id": event.id, "title": event.title, "story": event.story,
			"summary": summary, "result":result, "response": event.response if not item.claimed else "", "purchase":purchase,
			"contract_progress": _contract_progress(item, context),
			"effect_lines": effect_lines, "guidance":guidance, "action_hint":action_hint,
			"kind": event.kind, "group": event.group, "phase": item.phase,
			"remaining": maxf(0.0, deadline - clock), "choices": choices,
			"duration": deadline - started, "ongoing": ongoing,
			"claimed":item.claimed,"contract_pending":item.armed,"impact":impact})
	for event: Dictionary in catalog.values():
		if event.kind != "periodic" or context.level < event.first or context.level > event.last:
			continue
		var window := _window(event, time)
		var opens := float(window.opens)
		if opens <= time:
			opens += float(event.period)
		calendar.append({"id":event.id,"title":event.title,"at":opens,"summary":event.summary})
	calendar.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	var calendar_key := PackedStringArray()
	for row: Dictionary in calendar:
		calendar_key.append("%s:%d" % [row.id, int(row.at)])
	var markets: Array[Dictionary] = []
	for group: String in GROUPS:
		markets.append({"group":group,"phase":_market_phase(group,time),"last":state.memory.get(group, {}).get("title", "")})
	return {"revision": state.revision, "active": active, "history": state.history.duplicate(true), "calendar": calendar,
		"deliveries": state.scheduled.duplicate(true),"markets":markets,"calendar_key":";".join(calendar_key)}


func _has_ongoing_effect(item: Dictionary) -> bool:
	if item.phase == "warning" or item.armed or not item.claimed and not item.definition.get("choices", []).is_empty():
		return true
	for term: Dictionary in item.terms:
		if not term.has("uses") or int(term.remaining) > 0:
			return true
	return false


func has_conflict(group: String) -> bool:
	for item: Dictionary in state.active:
		if not item.get("market_closed", false) and item.definition.get("conflict", "") == group:
			return true
	return false

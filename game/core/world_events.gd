extends RefCounted
## Time and selection belong to the rules layer. The session tells it when the player is present.

const DATA_PATH := "res://data/world-events.json"
const STEP := 20.0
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
				if key not in ["summary", "warning_text", "terms", "choices", "actions"]:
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


func _init(definitions: Dictionary, seed: int, context: Callable, apply: Callable) -> void:
	catalog = definitions
	_context = context
	_apply = apply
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
	for delivery: Variant in saved.scheduled:
		if not delivery is Dictionary or not _nonnegative(delivery.get("due")) or delivery.due <= time \
				or not delivery.get("title") is String or not _valid_action(delivery.get("action")) \
				or not _nonnegative(delivery.get("amount")):
			return false
	for item: Variant in saved.history:
		if not item is Dictionary or not item.get("key") is String or not item.get("title") is String \
				or not item.get("summary") is String or not _nonnegative(item.get("at")):
			return false
	state = saved.duplicate(true)
	return true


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
			next = minf(next, float(item.end))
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
				_record(delivery.title, description, time, true, "", false, _action_impact(delivery.action))
	if not state.active.is_empty():
		_evaluate_contracts(_context.call(), time)
	for item: Dictionary in state.active.duplicate():
		var clock := float(state.online) if item.phase == "warning" else time
		if (item.phase != "warning" or online) and clock + 1e-6 >= float(item.end):
			if item.phase == "warning":
				_resolve_warning(item, time)
			else:
				var outcome := {"lines":PackedStringArray(), "impact":Impact.NEUTRAL}
				if online and not item.claimed:
					outcome = _run(item.definition.get("default_actions", []), item.definition.title, time, item.baseline)
				var changed: bool = not outcome.lines.is_empty()
				_close(item, time, " · ".join(outcome.lines) if changed else "影响结束", changed, outcome.impact)
	if online and state.started and float(state.online) + 1e-6 >= float(state.next_check):
		state.next_check = float(state.online) + STEP
		_evaluate(time)


func _evaluate(time: float) -> void:
	var context: Dictionary = _context.call()
	var candidates: Array[Dictionary] = []
	if float(state.first_due) >= 0.0 and float(state.online) < float(state.first_due):
		return
	var first := float(state.first_due) >= 0.0 and float(state.online) >= float(state.first_due)
	for event: Dictionary in catalog.values():
		if not _eligible(event, context, time):
			continue
		if first and not event.get("welcome", false) and (event.get("severity", 0) > 0 or event.kind == "periodic"):
			continue
		if not first and not _due(event, time):
			continue
		candidates.append(event)
	if candidates.is_empty() or float(state.online) - float(state.last_dispatch) < 45.0:
		return
	var chosen := _draw(candidates, context)
	start(chosen, time)
	if first:
		state.first_due = -1.0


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
		if item.definition.id == event.id or event.get("conflict", "") != "" and item.definition.get("conflict") == event.conflict:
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
			return time >= window.opens and time + 30.0 < window.closes and int(state.cycles.get(event.id, -1)) < int(window.cycle)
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
		var outcome := _run(event.get("actions", []), event.title, time, item.baseline)
		if not outcome.lines.is_empty():
			detail = " · ".join(outcome.lines)
		impact = _active_impact(item) if _has_ongoing_effect(item) else int(outcome.impact)
	_record(event.title, detail, time, true, key, _has_ongoing_effect(item), impact)


func _select_variant(event: Dictionary, context: Dictionary, time: float) -> Dictionary:
	var variants: Array = event.get("variants", [])
	if variants.is_empty(): return event
	var cycle := int(_window(event, time).cycle) if event.kind == "periodic" else int(state.next_id)
	var start_index := posmod(cycle + int(state.seed), variants.size())
	for offset in variants.size():
		var variant: Dictionary = variants[(start_index + offset) % variants.size()]
		if not _conditions(variant.get("when", []), context): continue
		var result := event.duplicate()
		result.erase("variants")
		result.merge(variant.get("override", {}), true)
		return result
	return event


func _resolve_warning(item: Dictionary, time: float) -> void:
	if item.definition.get("recheck_warning", false) and not _conditions(item.definition.get("when", []), _context.call()):
		_close(item, time, "相关压力已解除", true)
		return
	item.published = true
	var outcome := _run(item.definition.get("actions", []), item.definition.title, time, item.baseline)
	var detail := " · ".join(outcome.lines) if not outcome.lines.is_empty() else "本次影响已解除"
	_close(item, time, detail, true, outcome.impact)


func _close(item: Dictionary, time: float, detail: String, notify := false, impact := Impact.NEUTRAL) -> void:
	state.active.erase(item)
	state.memory[item.definition.id] = {"at": time,"followed":false,"claimed":item.claimed,
		"completed":item.get("completed",false),"published":item.get("published",false)}
	_record(item.definition.title, detail, time, notify, item.key, false, impact)


func _record(title: String, summary: String, time: float, notify: bool, source := "", ongoing := false,
		impact := Impact.NEUTRAL) -> void:
	var row := {"key": "news:%d" % int(state.next_id), "title": title, "summary": summary,
		"at": time, "source": source, "notify": notify, "ongoing": ongoing, "impact": impact}
	state.next_id += 1
	state.revision += 1
	state.history.push_front(row)
	if state.history.size() > HISTORY_LIMIT: state.history.pop_back()


func _run(actions: Array, title: String, time: float, baseline: Dictionary) -> Dictionary:
	var lines := PackedStringArray()
	var impact := Impact.NEUTRAL
	for action: Dictionary in actions:
		var actual := action.duplicate(true)
		var delay := float(actual.get("delay", 0.0))
		actual.erase("delay")
		var amount: float = _apply.call(actual, -1.0, baseline)
		if delay > 0.0:
			schedule(title, actual, amount, time + delay)
		else:
			var result: String = _apply.call(actual, amount, baseline)
			if not result.is_empty():
				lines.append(result)
				impact = impact | _action_impact(action)
	return {"lines":lines, "impact":impact}


static func _action_impact(action: Dictionary) -> int:
	return Impact.RISK if action.op in ["churn", "queue_loss"] else Impact.OPPORTUNITY


static func _active_impact(item: Dictionary) -> int:
	var impact := Impact.NEUTRAL
	for term: Dictionary in item.terms:
		if term.has("uses") and int(term.remaining) <= 0:
			continue
		match term.op:
			"delay", "split":
				impact = impact | Impact.RISK
			"price", "duration", "lock":
				if not is_equal_approx(float(term.value), 1.0):
					impact = impact | (Impact.RISK if float(term.value) > 1.0 else Impact.OPPORTUNITY)
			"acquisition", "human_revenue", "agent_revenue", "agent_yield":
				if not is_equal_approx(float(term.value), 1.0):
					impact = impact | (Impact.OPPORTUNITY if float(term.value) > 1.0 else Impact.RISK)
	if impact == Impact.NEUTRAL and not item.claimed and not item.definition.get("choices", []).is_empty():
		return Impact.OPPORTUNITY if item.definition.get("default_actions", []).is_empty() else Impact.MIXED
	return impact


func schedule(title: String, action: Dictionary, amount: float, due: float) -> void:
	if amount > 0.0:
		state.scheduled.append({"title": title, "action": action, "amount": amount, "due": due})
		state.revision += 1


func term(operation: String, tags: Array) -> Dictionary:
	var best := {}
	for item: Dictionary in state.active:
		for offer: Dictionary in item.terms:
			if offer.op != operation or offer.target not in tags or offer.has("uses") and int(offer.remaining) <= 0:
				continue
			if best.is_empty() or _weight(offer) > _weight(best):
				best = offer.duplicate()
				best.key = item.key
				best.title = item.definition.title
				best.until = item.end
	return best


func _weight(offer: Dictionary) -> float:
	return maxf(0.0, float(offer.get("priority", 0))) + absf(float(offer.value) - 1.0)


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
			if float(context.cash) < remaining_cost: return {"ok": false, "reason": "cash"}
			_apply.call({"op": "debit"}, remaining_cost, {})
			_complete_contract(item, time)
			return {"ok": true}
		if item.key != key or item.claimed or item.phase != "active":
			continue
		for choice: Dictionary in item.definition.get("choices", []):
			if choice.id != option:
				continue
			var cost := ceilf(float(choice.get("cost", 0)) * float(item.baseline.pack_price))
			if float(context.cash) < cost: return {"ok": false, "reason": "cash"}
			if not _conditions(choice.get("when", []), context): return {"ok": false, "reason": "world_condition"}
			_apply.call({"op": "debit"}, cost, {})
			item.claimed = true
			for definition: Dictionary in choice.get("terms", []):
				var term := definition.duplicate(true)
				term.remaining = int(term.get("uses", 0))
				item.terms.append(term)
			var result := _run(choice.actions, item.definition.title, time, item.baseline)
			if choice.has("contract"):
				item.armed = true
				item.contract = choice.contract
				item.contract_baseline = context.duplicate(true)
			_record(item.definition.title, " · ".join(result.lines) if not result.lines.is_empty() else choice.title,
				time, true, key, false, result.impact)
			return {"ok": true}
	return {"ok": false, "reason": "world_unavailable"}


func _evaluate_contracts(context: Dictionary, time: float) -> void:
	for item: Dictionary in state.active:
		if not item.armed or item.contract.has("confirm"):
			continue
		var relative := context.duplicate()
		for key: String in ["humans", "agents", "capacity", "research_done", "revenue", "level"]:
			relative["delta/"+key] = float(context[key]) - float(item.contract_baseline[key])
		for key: String in ["contract_human_quota", "contract_agent_quota"]:
			relative[key] = float(item.contract_baseline[key])
		if _conditions(item.contract.when, relative):
			_complete_contract(item, time)


func _complete_contract(item: Dictionary, time: float) -> void:
	item.armed = false
	item.completed = true
	var result := _run(item.contract.actions, item.definition.title, time, item.baseline)
	_record(item.definition.title, " · ".join(result.lines) if not result.lines.is_empty() else "合同已结算",
		time, true, item.key, false, result.impact)


func view(time: float, context: Dictionary) -> Dictionary:
	var active: Array[Dictionary] = []
	var calendar: Array[Dictionary] = []
	for item: Dictionary in state.active:
		var event: Dictionary = item.definition
		var clock := float(state.online) if item.phase == "warning" else time
		var choices: Array[Dictionary] = []
		if not item.claimed and item.phase == "active":
			for choice: Dictionary in event.get("choices", []):
				var cost := ceilf(float(choice.get("cost", 0)) * float(item.baseline.pack_price))
				choices.append({"id": choice.id, "title": choice.title, "cost": cost,
					"available": float(context.cash) >= cost and _conditions(choice.get("when", []), context)})
		elif item.armed and item.contract.has("confirm"):
			var cost := ceilf(float(item.contract.get("cost", 0)) * float(item.baseline.pack_price))
			choices.append({"id":"complete","title":item.contract.confirm,"cost":cost,"available":float(context.cash)>=cost})
		active.append({"key": item.key, "id": event.id, "title": event.title, "story": event.story,
			"summary": event.get("warning_text", event.summary) if item.phase == "warning" else event.summary,
			"response": event.response, "kind": event.kind, "group": event.group, "phase": item.phase,
			"remaining": maxf(0.0, float(item.end) - clock), "choices": choices,
			"duration": float(item.end) - float(item.start), "ongoing": _has_ongoing_effect(item),
			"claimed":item.claimed,"contract_pending":item.armed,"impact":_active_impact(item)})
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
		if item.definition.get("conflict", "") == group:
			return true
	return false

extends RefCounted
## Deterministic economy. No nodes, files, real-time clock, or UI dependencies.

const Catalog = preload("res://core/catalog.gd")
const WorldEvents = preload("res://core/world_events.gd")
const ComputeInstallations = preload("res://core/compute_installations.gd")
const Totems = preload("res://core/totems.gd")
const STATE_VERSION := 1
const EVENTS_MAX := 16
const MIN_REVENUE_AFTER_CHURN := 0.75
# Previous releases sold this totem at one fixed price. Its saved ownership
# is the receipt, removed together with the refund on the next save.
const RETIRED_BLACK_HOLE_PRICE := 1_688_000_000.0

var _catalog: Catalog
var _load_step: float
var _state: Dictionary
var _events: Array[Dictionary] = []
var _event_sequence := 0
var _locked_orders_level := -1
var _locked_orders: Dictionary
var _world: WorldEvents


func _init(catalog: Catalog, load_override: float = 0.0, world_events := {}, seed := 0) -> void:
	_catalog = catalog
	_load_step = load_override if load_override > 0 else float(catalog.tuning["load_step"])
	var zeroes: Array = []
	zeroes.resize(_catalog.agents.size())
	zeroes.fill(0)
	_state = {
		"time": 0.0, "level": 0, "cash": float(catalog.initial["cash"]),
		"seats": int(catalog.initial["humans"]), "capacity": float(catalog.initial["capacity"]),
		"pending": 0, "agents": zeroes.duplicate(), "ratios": zeroes.duplicate(), "points": 0.0,
		"fee": 1.0, "human_fee": 1.0, "agent_fee": 1.0, "audit_load": 1.0, "audit_fee": 1.0,
		"owned_totems": {}, "active_totem": "", "totem_switch_at": 0.0, "dedicated_totems": {},
		"efficiency": 1.0, "permit": 1.0, "policy": {}, "paused": false, "bought": {}, "learned": {}, "job": {},
	}
	_restore_compute_installations()
	if not world_events.is_empty():
		_world = WorldEvents.new(world_events, seed, _world_context, _world_action, _world_contract_work)


func command(request: Dictionary) -> Dictionary:
	var identifier: Variant = request.get("id", "")
	if not identifier is String:
		return _error("invalid_command")
	match request.get("type"):
		"buy_totem", "activate_totem", "deactivate_totem":
			return _totem_command(str(request.type), identifier)
		"dedicate_totem":
			if identifier.is_empty() or identifier != _state.active_totem or not _awaits_dedication(identifier):
				return _error("invalid_command")
			_state.dedicated_totems[identifier] = true
			return {"ok":true}
		"purchase":
			return _purchase(identifier, request.get("quote"))
		"research", "evolve":
			return _start(str(request["type"]), identifier, request.get("quote"))
		"world_choice":
			if _world == null or not request.get("choice") is String:
				return _error("invalid_command")
			return _world.claim(identifier, request.choice, float(_state.time), _world_context())
		"set_admission_paused":
			if not request.get("paused") is bool:
				return _error("invalid_command")
			_state["paused"] = request["paused"]
			_rebalance()
			if _world != null: _world.check_contracts(float(_state.time))
			return {"ok": true}
	return _error("invalid_command")


func view() -> Dictionary:
	var stage: Dictionary = _stage()
	var result := snapshot()
	result["base_iq"] = float(stage["iq"])
	result["pack"] = float(stage["pack"])
	result["compute_installations"] = int(_state.compute_installations)
	result["model"] = {
		"id": stage["id"], "name": stage["name"], "meaning": stage.get("meaning", {}).duplicate(true),
		"capability": stage.get("capability", ""), "power": stage.get("power", ""),
	}
	# Admission runs whenever demand or capacity changes. A remaining queue
	# either waits for the player's pause to end or a capacity check to pass.
	result["pending_reason"] = ""
	if result["pending"] > 0:
		result["pending_reason"] = "paused" if result["paused"] else "capacity"
	result["totems"] = _totem_rows()
	result["purchases"] = _rows("purchase")
	result["research"] = _rows("research")
	result["locked_orders"] = _future_orders(int(result["level"]))
	var evolution: Variant = stage.get("evolution")
	result["evolution"] = {}
	if evolution is Dictionary:
		result["evolution"] = _job_quote("evolve", evolution["id"])
	result["events"] = _events.duplicate(true)
	if _world != null:
		var context := _world_context()
		var affected := {}
		if not _world.state.active.is_empty():
			var research_names := {}
			for row: Dictionary in result.research:
				research_names[str(row.id).get_slice("/", 2)] = row.name
			context.research_names = research_names
			for group: Array in [result.purchases, result.research, [result.evolution]]:
				for row: Dictionary in group:
					if row.get("reason") in ["learned", "purchase_cap", "project_cap", "requires_totem", "permit_floor", "evolution_started"] or row.get("id", "") == _state.job.get("id"):
						continue
					for source: Dictionary in row.get("world_terms", []):
						if not affected.has(source.key): affected[source.key] = PackedStringArray()
						if row.name not in affected[source.key]: affected[source.key].append(row.name)
		result["world"] = _world.view(float(_state.time), context)
		for event: Dictionary in result.world.active:
			event.affected_items = "、".join(affected.get(event.key, PackedStringArray()))
	return result


func snapshot() -> Dictionary:
	var job: Dictionary = _state["job"]
	var displayed_job := job.duplicate(true)
	if not job.is_empty():
		var work := _project_work(job)
		displayed_job.progress = clampf(1.0 - _remaining_work(job) / work, 0.0, 1.0)
	var policy: Dictionary = _state["policy"]
	var humans := _humans()
	var per_seat := _current_load()
	var locked := float(job.get("capacity", 0.0))
	var used := _weighted() * per_seat
	var agents: Array = []
	var subscribers := humans
	for i in range(_catalog.agents.size()):
		var count := int(_state["agents"][i])
		subscribers += count
		var terms := _work(i)
		agents.append({
			"generation": i + 1, "count": count, "ratio": float(_state["ratios"][i]),
			"load": _agent_weight(i) * per_seat, "unlocked": _agent_unlocked(i),
			"work": _catalog.agents[i].get("work", ""), "earnings": terms["earnings"], "operating": terms["operating"],
			"subscription": terms["subscription"], "retained": terms["retained"],
		})
	return {
		"time": _state["time"], "level": int(_state["level"]), "cash": _state["cash"],
		"unlimited_cash": _state.get("unlimited_cash", false),
		"humans": humans, "seats": int(_state["seats"]), "pending": int(_state["pending"]),
		"agents": agents, "subscribers": subscribers, "revenue": _revenue(), "iq": _iq(),
		"fee": _human_fee(), "capacity": _state["capacity"], "used": used, "locked": locked,
		"free": maxf(0, float(_state["capacity"]) - used - locked), "unit": per_seat,
		"paused": _state["paused"], "job": displayed_job, "policy": policy.duplicate(true),
		"active_totem": _state.active_totem, "totem_switch_remaining": maxf(0.0, _state.totem_switch_at - _state.time),
	}


func export_state() -> Dictionary:
	var document := {"schema": STATE_VERSION, "ruleset": _catalog.ruleset, "state": _state.duplicate(true)}
	if _world != null:
		document["world"] = _world.state.duplicate(true)
	return document


func enable_unlimited_cash() -> bool:
	if _state.get("unlimited_cash", false): return false
	_state.unlimited_cash = true
	return true


func supports_save(document: Variant) -> bool:
	if not document is Dictionary or document.get("schema") != STATE_VERSION:
		return false
	var ruleset: Variant = document.get("ruleset")
	if ruleset == _catalog.ruleset:
		return true
	var revisions := ["round-02-v1", "round-02-v2", "round-02-v3", "round-02-v4", "round-02-v5", "round-02-v6"]
	var current := revisions.find(_catalog.ruleset)
	var saved := revisions.find(ruleset)
	return current >= 2 and saved >= 0 and saved < current


func restore(document: Variant) -> bool:
	if not supports_save(document):
		return false
	var candidate: Variant = document.get("state")
	if not candidate is Dictionary or not _valid_state(candidate):
		return false
	var old := _state
	var previous_world := _world.state if _world != null else {}
	_state = candidate.duplicate(true)
	if not _state.has("owned_totems"):
		_state.merge({"owned_totems": {}, "active_totem": "", "totem_switch_at": 0.0})
	if _state.owned_totems.erase("black_hole"):
		_state.cash += RETIRED_BLACK_HOLE_PRICE
		if _state.active_totem == "black_hole":
			_state.active_totem = ""
			_state.totem_switch_at = 0.0
	_restore_compute_installations()
	if not _state.has("dedicated_totems"):
		_state.dedicated_totems = {}
		# An old save that already shows a finished monument resumes quietly.
		if _awaits_dedication(_state.active_totem): _state.dedicated_totems[_state.active_totem] = true
	if _state.job.get("kind") == "research" and int(_state.level) < 7:
		var old_speed := float(_state.job.get("totem_speed", Totems.factor(_state.active_totem, "research_speed")))
		_retime_research(old_speed, _totem_factor("research_speed"))
	# A missing optional art pack must not invalidate the company's economy or
	# its permanent ownership. Restore the regular formation until it is available.
	if not _state.active_totem.is_empty() and not _catalog.totem_model_ready(_state.active_totem,int(_state.level)+1):
		if _state.job.get("kind") == "research":
			_retime_research(_totem_factor("research_speed"), 1.0)
		_state.active_totem = ""
		_state.totem_switch_at = 0.0
	if _world != null:
		if not document.has("world"):
			_world.reset(int(_world.state.seed), float(_state.time))
			if float(_state.time)>0.0 or not _state.bought.is_empty() or not _state.learned.is_empty():
				_world.signal_change("resume_company")
		elif not _world.restore(document.world, float(_state.time)):
			_state = old
			return false
	var current := snapshot()
	var valid: bool = current["used"] + current["locked"] <= current["capacity"] + _epsilon(current["capacity"])
	if valid and not _state["job"].is_empty():
		valid = _weighted() * _future_load(_state["job"]) <= current["capacity"] + _epsilon(current["capacity"])
	if not valid:
		_state = old
		if _world != null: _world.state = previous_world
		return false
	if _world != null:
		_restore_world_markers()
		_restore_pending_installations()
	_events.clear()
	return true


func _restore_world_markers() -> void:
	# Older companies and playtest checkpoints already own projects and orders.
	# Rebuild the evidence still present in the save without replaying any reward.
	var counts := {}
	for id: String in _state.learned:
		counts["research_finished:"+id.get_slice("/", 2)] = 1
	counts["research_finished"] = _state.learned.size()
	for id: String in _state.bought:
		var count := int(_state.bought[id])
		var tags := _purchase_tags(_catalog.entries(int(_state.level), "purchase")[id])
		counts["purchase"] = int(counts.get("purchase", 0)) + count
		for tag: String in tags:
			var key := "purchase:"+tag
			counts[key] = int(counts.get(key, 0)) + count
	for key: String in counts:
		if int(counts[key]) <= 0: continue
		for markers: Dictionary in [_world.state.level_markers, _world.state.markers]:
			markers[key] = maxi(int(markers.get(key, 0)), int(counts[key]))
	if int(_state.level) > 0:
		_world.state.markers.evolution_finished = maxi(int(_world.state.markers.get("evolution_finished", 0)), int(_state.level))


func advance(seconds: float, online := true) -> void:
	if not is_finite(seconds) or seconds <= 0.0:
		return
	advance_to(float(_state["time"]) + seconds, online)


func advance_to(end: float, online := true) -> void:
	if not is_finite(end) or end < float(_state["time"]):
		return
	while true:
		var policy_time := _policy_event()
		var job_time := float(_state["job"].get("ends", INF))
		var world_time := _world.next_time(float(_state.time), online) if _world != null else INF
		var next := minf(world_time, minf(policy_time, job_time))
		if next > end:
			break
		_accrue(next, online)
		# Recovery is settled before research when both events share a timestamp.
		if policy_time == next:
			_recover()
		if job_time == next:
			_finish()
		if _world != null:
			_world.settle(next, online)
			_rebalance()
	_accrue(end, online)


func _core_target(id: String) -> int:
	return int(_catalog.totem_core_counts.get(id, 0)) if int(_state.level) < 7 else 0

func _strength(id: String) -> float:
	var target := _core_target(id)
	return Totems.strength(float(_state.compute_installations) / target) if target > 0 else 1.0

func _awaits_dedication(id: String) -> bool:
	var target := _core_target(id)
	return target > 0 and _state.compute_installations >= target and not _state.dedicated_totems.has(id)

func _totem_factor(key: String) -> float:
	return Totems.factor(_state.active_totem, key, _strength(_state.active_totem))

func _retime_research(old_speed: float, new_speed: float) -> void:
	var job: Dictionary = _state.job
	if job.get("kind") != "research": return
	job.work = _project_work(job)
	if old_speed != new_speed:
		job.ends = float(_state.time) + maxf(0.0, float(job.ends) - float(_state.time)) * old_speed / new_speed
	if int(_state.level) < 7: job.totem_speed = new_speed


func _totem_reason(id: String, buying: bool) -> String:
	if not Totems.MODELS.has(id): return "invalid_command"
	var owned: bool = _state.owned_totems.has(id)
	if buying and owned: return "already_owned"
	if not _catalog.totem_model_ready(id,int(_state.level)+1): return "model_pending"
	if int(_state.level) + 1 < int(Totems.MODELS[id].level): return "wrong_stage"
	if buying: return "" if _afford(Totems.acquisition_price(id,int(_state.level)+1)) else "cash"
	if not owned: return "not_owned"
	if _state.active_totem == id: return "already_active"
	if _state.time < _state.totem_switch_at: return "totem_cooldown"
	return ""


func _totem_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var human_revenue := _human_receipts()
	var agent_revenue := _agent_receipts()
	var job: Dictionary = _state.job
	for id: String in Totems.MODELS:
		var definition: Dictionary = Totems.MODELS[id]
		if int(_state.level)+1 > int(definition.get("last_stage",_catalog.stages.size())): continue
		var buy := _totem_reason(id, true)
		var activate := _totem_reason(id, false)
		var strength := _strength(id)
		var remaining := -1.0
		if job.get("kind") == "research":
			remaining = _remaining_work(job) / Totems.factor(id, "research_speed", strength)
		rows.append({
			"id": id, "name": definition.name, "intent": definition.intent, "effects": Totems.effects(id, strength),
			"core_target": _core_target(id), "strength": strength,
			"awaits_dedication": _state.active_totem == id and _awaits_dedication(id),
			"cash": Totems.acquisition_price(id,int(_state.level)+1),
			"level": definition.level, "model_ready": _catalog.totem_model_ready(id,int(_state.level)+1),
			"owned": _state.owned_totems.has(id), "active": _state.active_totem == id,
			"can_buy": buy.is_empty(), "can_activate": activate.is_empty(), "buy_reason": buy, "activate_reason": activate,
			"can_deactivate": int(_state.level) < 7 and _state.active_totem == id,
			"research_remaining": remaining, "revenue": _company_receipts(id, human_revenue, agent_revenue),
		})
	return rows


func _totem_command(kind: String, id: String) -> Dictionary:
	var buying := kind == "buy_totem"
	var stopping := kind == "deactivate_totem"
	if stopping:
		if int(_state.level) >= 7: return _error("wrong_stage")
		if id.is_empty() or id != _state.active_totem: return _error("not_active")
	else:
		var reason := _totem_reason(id, buying)
		if not reason.is_empty(): return _error(reason)
	if buying:
		_debit(Totems.acquisition_price(id,int(_state.level)+1))
		_state.owned_totems[id] = true
	else:
		var next := "" if stopping else id
		var job: Dictionary = _state.job
		if job.get("kind") == "research":
			# The purchase price and locked capacity were signed at the start.
			# Only the remaining work takes on the new totem's speed.
			_retime_research(_totem_factor("research_speed"), Totems.factor(next, "research_speed", _strength(next)))
		_state.active_totem = next
		if not stopping: _state.totem_switch_at = float(_state.time) + Totems.SWITCH_SECONDS
	_log(kind, id, Totems.MODELS[id].name)
	if _world != null: _world.check_contracts(float(_state.time))
	return {"ok": true}


func _remaining_work(job: Dictionary) -> float:
	var remaining := maxf(0.0, float(job.ends) - float(_state.time))
	return remaining * _totem_factor("research_speed") if job.kind == "research" else remaining


func _project_work(job: Dictionary) -> float:
	# Before variable speed was introduced, every second represented one unit of work.
	return float(job.get("work", float(job.ends) - float(job.started)))


func _purchase(id: String, expected_quote: Variant) -> Dictionary:
	var quote := _purchase_quote(id)
	if expected_quote != null and expected_quote != quote.get("world_quote", ""):
		return _error("world_quote_changed")
	if not quote["available"]:
		return _error(quote["reason"])
	var item: Dictionary = _catalog.entries(int(_state["level"]), "purchase")[id]
	_debit(quote["cash"])
	_state["bought"][id] = int(_state["bought"].get(id, 0)) + 1
	var tags := _purchase_tags(item)
	_effects(item["effects"], tags, item.name)
	if _world != null:
		_use_terms(quote.get("world_terms", []))
		_world.signal_change("purchase")
		for tag: String in tags: _world.signal_change("purchase", tag)
	_rebalance()
	_log("purchase", id, item["name"])
	if _world != null: _world.settle(float(_state.time), true)
	return {"ok": true}


func _purchase_quote(id: String) -> Dictionary:
	var item: Dictionary = _catalog.entries(int(_state["level"]), "purchase").get(id, {})
	if item.is_empty():
		return {"available": false, "reason": "wrong_stage"}
	var count := int(_state["bought"].get(id, 0))
	var base_cost: float
	if count > 2 and item.has("growth_after_third"):
		base_cost = ceilf(float(item.price) * pow(float(item.growth), 2) * pow(float(item.growth_after_third), count - 2))
	else:
		base_cost = ceilf(float(item.price) * pow(float(item.growth), count))
	var tags := _purchase_tags(item)
	var terms := _world_terms(["price","acquisition","delay","split"], tags)
	var totem_price := 1.0
	if "hardware" in tags: totem_price *= _totem_factor("hardware_price")
	if "recruitment" in tags: totem_price *= _totem_factor("recruitment_price")
	var cost := ceilf(base_cost * totem_price * float(terms.get("price", {}).get("value", 1.0)))
	var cap: Variant = item.get("cap")
	var required_totem := str(item.get("requires_totem",""))
	var reason := ""
	if not required_totem.is_empty() and (not _catalog.totem_model_ready(required_totem,int(_state.level)+1) or not _state.owned_totems.has(required_totem)):
		reason = "requires_totem"
	elif cap != null and count >= int(cap):
		reason = "purchase_cap" if required_totem.is_empty() else "project_cap"
	elif _state["job"].get("kind") == "evolve" and _has_effect(item["effects"], "multiply", "permit"):
		reason = "evolution_started"
	elif item["effects"].size() == 1 and _has_effect(item["effects"], "multiply", "permit") \
			and _next_permit(float(item["effects"][0]["value"])) == float(_state["permit"]):
		reason = "permit_floor"
	elif _has_effect(item["effects"], "recovery") and (not _state["policy"].is_empty() or _world != null and _world.has_conflict("churn")):
		reason = "policy_active"
	elif not _afford(cost):
		reason = "cash"
	var quote := {
		"id": id, "name": item["name"], "group": item.get("group", ""), "description": item.get("description", ""),
		"effects": _purchase_effect_quote(item, _stage(), true, terms),
		"count": count, "cap": cap, "cash": cost if is_finite(cost) else 0.0, "available": reason.is_empty(), "reason": reason,
	}
	if not required_totem.is_empty(): quote["devices"] = item.devices
	if not is_finite(cost): quote["price_overflow"] = true
	_project_terms(quote, terms, ceilf(base_cost * totem_price))
	return quote


func _purchase_effect_quote(item: Dictionary, stage: Dictionary, live_quote: bool, terms := {}) -> Array:
	var effects: Array = item["effects"].duplicate(true)
	var acquired := _totem_factor("recruitment_amount") * float(terms.get("acquisition", {}).get("value", 1.0)) if live_quote else 1.0
	for effect: Dictionary in effects:
		match effect["op"]:
			"capacity_packs":
				effect["amount"] = _capacity_pack_amount(stage, float(effect["value"]))
			"demand_fraction":
				if live_quote:
					effect["amount"] = _recruitment_count(float(stage["recruitment_base"]) * float(effect["value"]) * acquired)
			"demand_batch":
				if live_quote: effect["value"] = floori(float(effect.value) * acquired + 1e-7)
			"multiply":
				if live_quote and effect["field"] == "permit":
					effect["value"] = _next_permit(float(effect["value"])) / float(_state["permit"])
	return effects


func _job_quote(kind: String, id: String) -> Dictionary:
	var evolution: Variant = _stage().get("evolution")
	var item: Dictionary
	if kind == "evolve":
		if not evolution is Dictionary or evolution.get("id") != id:
			return {"available": false, "reason": "wrong_stage"}
		item = evolution
	else:
		item = _catalog.entries(int(_state["level"]), "research").get(id, {})
		if item.is_empty():
			return {"available": false, "reason": "wrong_stage"}
	var is_evolution := kind == "evolve"
	var modifier := float(_state["permit"]) if is_evolution else 1.0
	var tags := ["evolution"] if is_evolution else ["research", id.get_slice("/", 2)]
	var terms := _world_terms(["price","duration","lock"], tags)
	var base_cost := ceilf(float(item["cash"]) * modifier)
	var speed := 1.0 if is_evolution else _totem_factor("research_speed")
	var price_factor := 1.0 if is_evolution else _totem_factor("research_price")
	var lock_factor := 1.0 if is_evolution else _totem_factor("research_lock")
	var duration := _project_duration(float(item.seconds), terms.get("duration", {})) / speed
	if terms.has("lock") and terms.lock.get("within_window", false) and float(_state.time) + duration > float(terms.lock.until):
		terms.erase("lock")
	var name: String = item.get("name", "")
	var next_model: Dictionary = {}
	if is_evolution:
		var next := _catalog.stage_at(int(_state["level"]) + 1)
		name = "%s → %s" % [_stage()["name"], next["name"]]
		next_model = {"id": next["id"], "name": next["name"], "meaning": next.get("meaning", {}).duplicate(true)}
	var weighted := _weighted()
	var occupancy := weighted * _current_load()
	var service_lock := maxf(float(item["capacity"]), occupancy * float(item.get("service_share", 0.0)))
	var base_lock := ceilf(service_lock * modifier)
	var quote := {
		"id": id, "kind": kind, "name": name, "next": next_model, "group": item.get("group", ""),
		"description": item.get("description", ""), "cash": ceilf(base_cost * price_factor * float(terms.get("price", {}).get("value", 1.0))),
		"capacity": ceilf(base_lock * lock_factor * float(terms.get("lock", {}).get("value", 1.0))), "duration": duration,
		"points": float(item.get("points", 0.0)), "efficiency": _efficiency_factor(item.get("effects", [])),
		"min_iq": float(_stage()["iq"]) * (1.0 + float(item["iq_bonus"]) * modifier) if is_evolution else 0.0,
	}
	quote["running_capacity"] = ceilf(occupancy + float(quote["capacity"]))
	quote["migration_capacity"] = ceilf(weighted * _future_load(quote))
	quote["required_capacity"] = maxf(quote["running_capacity"], quote["migration_capacity"])
	quote["learned"] = _state["learned"].has(id)
	var reason := ""
	if quote["learned"]:
		reason = "learned"
	elif not _state["job"].is_empty():
		reason = "slot_busy"
	elif _iq() + _epsilon(quote["min_iq"]) < float(quote["min_iq"]):
		reason = "intelligence"
	elif float(_state["capacity"]) < float(quote["required_capacity"]):
		reason = "capacity"
	elif not _afford(quote["cash"]):
		reason = "cash"
	quote["reason"] = reason
	quote["available"] = reason.is_empty()
	_project_terms(quote, terms, ceilf(base_cost * price_factor))
	return quote


static func _project_duration(seconds: float, offer: Dictionary) -> float:
	var duration := seconds * float(offer.get("value", 1.0))
	return minf(duration, seconds + float(offer.limit)) if offer.has("limit") else duration


func _start(kind: String, id: String, expected_quote: Variant) -> Dictionary:
	var quote := _job_quote(kind, id)
	if expected_quote != null and expected_quote != quote.get("world_quote", ""):
		return _error("world_quote_changed")
	if not quote["available"]:
		return _error(quote["reason"])
	_debit(quote["cash"])
	if _world != null:
		_use_terms(quote.get("world_terms", []))
		_world.signal_change("evolution_started" if kind == "evolve" else "research_started", id.get_slice("/", 2))
	_state["job"] = {
		"id": id, "kind": kind, "name": quote["name"], "started": _state["time"],
		"ends": float(_state["time"]) + float(quote["duration"]), "capacity": quote["capacity"],
		"work": float(quote.duration) * (_totem_factor("research_speed") if kind == "research" else 1.0),
		"points": quote["points"], "efficiency": quote["efficiency"],
	}
	if kind == "research" and int(_state.level) < 7: _state.job.totem_speed = _totem_factor("research_speed")
	_state["paused"] = false
	_rebalance()
	if _world != null: _world.check_contracts(float(_state.time))
	return {"ok": true}


func _finish() -> void:
	var job: Dictionary = _state["job"]
	var previous_iq := _iq()
	_state["job"] = {}
	var description: String = job["name"]
	if job["kind"] == "evolve":
		_state["level"] = int(_state["level"]) + 1
		if not _state.active_totem.is_empty() and not _catalog.totem_model_ready(_state.active_totem,int(_state.level)+1):
			_state.active_totem = ""
			_state.totem_switch_at = 0.0
		if _world != null: _world.change_level(float(_state.time))
		_state["points"] = 0.0
		_state["permit"] = 1.0
		_state["bought"] = {}
		_state["learned"] = {}
		_effects([
			{"op": "capacity_packs", "value": _catalog.tuning["release_capacity"]},
			{"op": "demand_fraction", "value": _catalog.tuning["release_demand"]},
		])
		if int(_state.level) < 7:
			_state.compute_installations = ComputeInstallations.after_upgrade(
				float(_state.capacity), int(_state.level), float(_stage().pack))
		description = "%s 发布" % _stage()["name"]
	else:
		var item: Dictionary = _catalog.entries(int(_state["level"]), "research")[job["id"]]
		_state["points"] = float(_state["points"]) + float(job["points"])
		_state["learned"][job["id"]] = true
		# Use the efficiency gain booked by the project, including after a balance update.
		_state["efficiency"] = float(_state["efficiency"]) * float(job["efficiency"])
		var other_effects: Array = item["effects"].filter(func(effect: Dictionary) -> bool:
			return effect.op != "multiply" or effect.field != "efficiency")
		_effects(other_effects)
		if _world != null:
			_world.signal_change("research_finished")
			_world.signal_change("research_finished", str(job.id).get_slice("/", 2))
	_rebalance()
	_log("research_finished", job["id"], description, {
		"action": job["kind"], "job_name": job["name"], "iq_before": previous_iq, "iq_after": _iq(),
		"released_capacity": job["capacity"], "model": _stage()["name"],
		"meaning": _stage().get("meaning", {}).get("gloss", ""),
	})


func _effects(operations: Array, purchase_tags := [], title := "") -> void:
	var acquired := _term_value("acquisition", purchase_tags)
	if "recruitment" in purchase_tags: acquired *= _totem_factor("recruitment_amount")
	for effect: Dictionary in operations:
		match effect["op"]:
			"capacity_packs":
				var amount := _capacity_pack_amount(_stage(), float(effect["value"]))
				if amount <= 0.0: continue
				if purchase_tags.is_empty():
					_credit_capacity(amount)
					continue
				var modules := ComputeInstallations.delivered(amount, int(_state.level), float(_stage().pack))
				var delayed := _term_value("delay", purchase_tags, 0.0)
				var split := _term_value("split", purchase_tags, 1.0)
				if delayed > 0.0:
					var immediate := floorf(amount * split) if split < 1.0 else 0.0
					var first_modules := roundi(modules * immediate / amount)
					_credit_capacity(immediate, first_modules)
					var delivery := {"op": "capacity", "value": 1.0, "installations": modules - first_modules}
					_world.schedule(title, delivery, amount-immediate, float(_state.time)+delayed)
				else:
					_credit_capacity(amount, modules)
			"demand_fraction":
				_recruit(float(_stage()["recruitment_base"]) * float(effect["value"]) * acquired)
			"demand_batch":
				_state["pending"] += floori(float(effect["value"]) * acquired + 1e-7)
			"multiply":
				if effect["field"] == "permit":
					_state["permit"] = _next_permit(float(effect["value"]))
				else:
					_state[effect["field"]] *= float(effect["value"])
			"agent_ratio":
				var i := int(effect["generation"]) - 1
				_state["ratios"][i] += float(effect["value"])
			"recovery":
				var count := floori(float(_humans()) * float(effect["fraction"]) + 1e-8)
				_state["policy"] = {
					"started": _state["time"], "count": count, "out": count, "step": 0,
					"seconds": effect["seconds"], "steps": int(effect["steps"]), "fee": effect["fee"],
				}


func _next_permit(discount: float) -> float:
	var current := float(_state["permit"])
	return maxf(minf(current, float(_catalog.tuning.get("permit_floor", 0.0))), current * discount)


func _recover() -> void:
	var policy: Dictionary = _state["policy"]
	policy["step"] = int(policy["step"]) + 1
	policy["out"] = int(policy["count"]) - floori(float(policy["count"]) * float(policy["step"]) / float(policy["steps"]))
	if policy["step"] >= policy["steps"]:
		_state["fee"] *= float(policy["fee"])
		_state["policy"] = {}
		_log("recovery_finished", "", "一粒蛋 CEO · 订阅恢复", {"fee_multiplier": policy["fee"]})
	_rebalance()


func _policy_event() -> float:
	var policy: Dictionary = _state["policy"]
	if policy.is_empty():
		return INF
	return float(policy["started"]) + float(policy["seconds"]) * (float(policy["step"]) + 1.0) / float(policy["steps"])


static func _capacity_pack_amount(stage: Dictionary, packs: float) -> float:
	return ceilf(float(stage["pack"]) * packs)

func _restore_compute_installations() -> void:
	if not _state.has("compute_installations"):
		_state.compute_installations = ComputeInstallations.from_legacy(
			float(_state.capacity),int(_state.level),float(_stage().pack))

func _restore_pending_installations() -> void:
	if _state.level >= 7: return
	for shipment: Dictionary in _world.state.scheduled:
		var action: Dictionary = shipment.action
		if action.op != "capacity" or action.has("installations"): continue
		# Old event receipts store both the pack fraction and the signed capacity,
		# even when the originating event has since expired or the company evolved.
		var level := int(_state.level)
		for candidate in range(level,-1,-1):
			if _capacity_pack_amount(_catalog.stage_at(candidate),float(action.value)) == float(shipment.amount):
				level = candidate
				break
		var pack := float(_catalog.stage_at(level).pack)
		action.installations = ComputeInstallations.legacy_delivered(shipment.amount,level,pack)

func _credit_capacity(amount: float, installations := -1) -> void:
	if amount <= 0.0: return
	var speed := _totem_factor("research_speed")
	_state.capacity += amount
	# Orders carry their signed count. Free capacity awards keep their original allocation.
	_state.compute_installations += installations if installations >= 0 else ComputeInstallations.legacy_delivered(amount,int(_state.level),float(_stage().pack))
	if int(_state.level) < 7: _retime_research(speed, _totem_factor("research_speed"))


func _recruitment_count(base: float) -> int:
	return floori(base * float(_stage()["acquisition"]) * pow(1.0 + float(_state["points"]), float(_catalog.tuning["acquisition_power"])) + 1e-7)


func _recruit(base: float) -> void:
	_state["pending"] += _recruitment_count(base)


func _rebalance() -> void:
	var job: Dictionary = _state["job"]
	var limit := (float(_state["capacity"]) - float(job.get("capacity", 0.0))) / _current_load()
	if not job.is_empty():
		limit = minf(limit, float(_state["capacity"]) / _future_load(job))
	if not _state["paused"]:
		var room := maxf(0.0, limit - float(_state["seats"]))
		var additional := floori(minf(float(_state["pending"]), room + 1e-7))
		_state["seats"] += additional
		_state["pending"] -= additional
	var left := maxf(0.0, limit - float(_state["seats"]))
	var parent := _humans()
	for i in range(_catalog.agents.size()):
		var count := 0
		var weight := _agent_weight(i)
		if _agent_unlocked(i) and float(_work(i)["retained"]) >= 0.0:
			var eligible := floori(float(parent) * float(_state["ratios"][i]) + 1e-7)
			count = floori(minf(float(eligible), left / weight + 1e-7))
			if _state["paused"]:
				count = mini(count, int(_state["agents"][i]))
		_state["agents"][i] = count
		left = maxf(0.0, left - float(count) * weight)
		parent = count


func _rows(kind: String) -> Array:
	var rows := []
	for id: String in _catalog.entries(int(_state["level"]), kind):
		rows.append(_purchase_quote(id) if kind == "purchase" else _job_quote(kind, id))
	return rows


# Future items are catalog previews. Live quotes are still produced only for
# the active generation, and the previews may be shared across snapshots.
func _future_orders(current_level: int) -> Dictionary:
	if _locked_orders_level == current_level:
		return _locked_orders
	var previews := {}
	for kind in ["purchase", "research"]:
		var rows: Array[Dictionary] = []
		for level in range(current_level + 1, _catalog.stages.size()):
			var model := _catalog.stage_at(level)
			for item: Dictionary in _catalog.entries(level,kind).values():
				var row := {
					"id": item["id"], "name": item["name"], "description": item.get("description",""),
					"required_level": level + 1, "required_model": model["name"],
					"available": false, "reason": "model_locked",
				}
				if kind == "purchase":
					if item.has("devices"): row["devices"] = item.devices
					var effects := _purchase_effect_quote(item, model, false)
					for effect: Dictionary in effects: effect.make_read_only()
					effects.make_read_only()
					row["effects"] = effects
				row.make_read_only()
				rows.append(row)
		rows.make_read_only()
		previews[kind] = rows
	previews.make_read_only()
	_locked_orders_level = current_level
	_locked_orders = previews
	return _locked_orders


func _stage() -> Dictionary:
	return _catalog.stage_at(int(_state["level"]))


func _iq() -> float:
	return float(_stage()["iq"]) * (1.0 + float(_state["points"]))


func _load(level: int, points: float, efficiency: float) -> float:
	return pow(_load_step, level) * (1.0 + float(_catalog.tuning["research_load"]) * points) * efficiency


func _current_load() -> float:
	return _load(int(_state["level"]), float(_state["points"]), float(_state["efficiency"]))


func _future_load(job: Dictionary) -> float:
	var level := int(_state["level"])
	var efficiency := float(_state["efficiency"])
	if job["kind"] == "evolve":
		return _load(level + 1, 0.0, efficiency)
	return _load(level, float(_state["points"]) + float(job["points"]), efficiency * float(job["efficiency"]))


func _agent_weight(i: int) -> float:
	return float(_catalog.agents[i]["load"]) * (float(_state["audit_load"]) if i == 2 else 1.0)


func _weighted() -> float:
	var amount := float(_state["seats"])
	for i in range(_catalog.agents.size()):
		amount += float(_state["agents"][i]) * _agent_weight(i)
	return amount


func _agent_unlocked(i: int) -> bool:
	return int(_state["level"]) >= _catalog.level_of(_catalog.agents[i]["stage"])


func _humans() -> int:
	return int(_state["seats"]) - int(_state["policy"].get("out", 0))


func _base_fee() -> float:
	return float(_stage()["fee"]) * float(_state["fee"])


func _human_fee() -> float:
	return _base_fee() * float(_state["human_fee"])


func _work(i: int) -> Dictionary:
	var rule: Dictionary = _catalog.agents[i]
	var basis := _base_fee() * float(rule["fee"])
	var earnings := basis * float(rule["job_yield"]) * _term_value("agent_yield", ["agent", "A%d" % (i+1)])
	var operating := basis * float(_catalog.tuning["agent_operating_share"])
	var subscription := basis * float(_state["agent_fee"]) * (float(_state["audit_fee"]) if i == 2 else 1.0)
	return {"earnings": earnings, "operating": operating, "subscription": subscription, "retained": earnings - operating - subscription}


func _human_receipts() -> float:
	return float(_humans()) * _human_fee() * _term_value("human_revenue", ["revenue"])


func _agent_receipts() -> float:
	var amount := 0.0
	for i in range(_catalog.agents.size()):
		if int(_state.agents[i]) == 0: continue
		amount += float(_state["agents"][i]) * float(_work(i)["subscription"]) * _term_value("agent_revenue", ["revenue", "A%d" % (i+1)])
	return amount


func _company_receipts(id: String, human: float, agent: float) -> float:
	return human * Totems.factor(id, "human_revenue", _strength(id)) + agent


func _revenue() -> float:
	return _company_receipts(_state.active_totem, _human_receipts(), _agent_receipts())


func _accrue(until: float, online: bool) -> void:
	var elapsed := until - float(_state.time)
	if elapsed <= 0.0: return
	_state["cash"] += _revenue() * elapsed / 60.0
	_state["time"] = until
	if _world != null: _world.advance_clock(elapsed, online)


func _afford(cost: float) -> bool:
	if _state.get("unlimited_cash", false):
		# Positive prices can exceed floating-point range after thousands of purchases.
		return cost >= 0.0
	return is_finite(cost) and float(_state["cash"]) + _epsilon(cost) >= cost


func _debit(amount: float) -> void:
	if not _state.get("unlimited_cash", false):
		_state["cash"] = maxf(0.0, float(_state["cash"]) - amount)


func _log(kind: String, id: String, label: String, details: Dictionary = {}) -> void:
	_event_sequence += 1
	_events.append({"kind": kind, "id": id, "label": label, "at": _state["time"],
		"sequence": _event_sequence, "details": details})
	if _events.size() > EVENTS_MAX:
		_events.pop_front()


func _valid_state(state: Dictionary) -> bool:
	if not state.get("unlimited_cash", false) is bool:
		return false
	for key in ["time", "cash", "capacity", "points"]:
		if not Catalog._number(state.get(key), 0):
			return false
	for key in Catalog.MULTIPLIERS:
		if not Catalog._number(state.get(key), 0) or state[key] <= 0:
			return false
	for key in ["level", "seats", "pending"]:
		if not _integer(state.get(key)):
			return false
	if state.has("compute_installations") and not _integer(state.compute_installations):
		return false
	var level := int(state["level"])
	if not _valid_totems(state, level): return false
	if level >= _catalog.stages.size():
		return false
	if not state.get("paused") is bool:
		return false
	for key in ["bought", "learned", "job", "policy"]:
		if not state.get(key) is Dictionary:
			return false
	for key in ["ratios", "agents"]:
		if not state.get(key) is Array or state[key].size() != _catalog.agents.size():
			return false
	for i in range(_catalog.agents.size()):
		if not _integer(state["agents"][i]) or not Catalog._number(state["ratios"][i], 0):
			return false
	for id: Variant in state["bought"]:
		var row: Dictionary = _catalog.entries(level, "purchase").get(id, {})
		var cap: Variant = row.get("cap")
		if row.is_empty() or not _integer(state["bought"][id]) or (cap != null and state["bought"][id] > cap):
			return false
	for id: Variant in state["learned"]:
		if not _catalog.entries(level, "research").has(id) or state["learned"][id] != true:
			return false
	var policy: Dictionary = state["policy"]
	if not policy.is_empty():
		for key in ["count", "out", "step", "steps"]:
			if not _integer(policy.get(key)):
				return false
		for key in ["started", "seconds", "fee"]:
			if not Catalog._number(policy.get(key), 0):
				return false
		if policy["out"] > policy["count"] or policy["count"] > state["seats"] or policy["step"] >= policy["steps"] or policy["seconds"] <= 0 or policy["fee"] <= 0:
			return false
		if policy["started"] + policy["seconds"] * (policy["step"] + 1) / policy["steps"] <= state["time"]:
			return false
	return _valid_job(state["job"], level, state["time"])


func _valid_totems(state: Dictionary, level: int) -> bool:
	if not state.has("owned_totems"):
		return not state.has("active_totem") and not state.has("totem_switch_at") and not state.has("dedicated_totems")
	if not state.owned_totems is Dictionary or not state.get("active_totem") is String: return false
	if not Catalog._number(state.get("totem_switch_at"), 0.0): return false
	if state.totem_switch_at > float(state.time) + Totems.SWITCH_SECONDS + _epsilon(state.time): return false
	for id: Variant in state.owned_totems:
		if not id is String or not is_same(state.owned_totems[id], true): return false
		if id == "black_hole":
			if level + 1 < 4: return false
		elif not Totems.MODELS.has(id) or int(Totems.MODELS[id].level) > level + 1:
			return false
	var dedicated: Variant = state.get("dedicated_totems", {})
	if not dedicated is Dictionary: return false
	for id: Variant in dedicated:
		if not state.owned_totems.has(id) or not is_same(dedicated[id], true): return false
	return state.active_totem.is_empty() or state.owned_totems.has(state.active_totem)


func _valid_job(job: Dictionary, level: int, time: float) -> bool:
	if job.is_empty():
		return true
	for key in ["started", "ends", "capacity", "points", "efficiency"]:
		if not Catalog._number(job.get(key), 0):
			return false
	if job.has("totem_speed") and (not Catalog._number(job.totem_speed, 0.0) or job.totem_speed <= 0.0): return false
	if job.has("work") and (not Catalog._number(job.work, 0.0) or job.work <= 0.0):
		return false
	if not job.get("name") is String or job["started"] > time or job["ends"] <= time or job["efficiency"] <= 0:
		return false
	if job.get("kind") == "research":
		return _catalog.entries(level, "research").has(job.get("id"))
	var next: Variant = _catalog.stage_at(level).get("evolution")
	return job.get("kind") == "evolve" and next is Dictionary and job.get("id") == next["id"]


static func _integer(value: Variant) -> bool:
	return Catalog._number(value, 0) and float(value) <= 9e15 and float(value) == floorf(float(value))


static func _epsilon(value: float) -> float:
	return maxf(1e-8, absf(value) * 1e-12)


static func _error(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


static func _has_effect(operations: Array, operation: String, field := "") -> bool:
	for effect: Dictionary in operations:
		if effect["op"] == operation and (field.is_empty() or effect.get("field") == field):
			return true
	return false


static func _efficiency_factor(operations: Array) -> float:
	var factor := 1.0
	for effect: Dictionary in operations:
		if effect["op"] == "multiply" and effect["field"] == "efficiency":
			factor *= float(effect["value"])
	return factor


func _purchase_tags(item: Dictionary) -> Array:
	var tags := [str(item.id).get_slice("/", 2)]
	for operation: Dictionary in item.effects:
		match operation.op:
			"capacity_packs":
				if "hardware" not in tags: tags.append("hardware")
			"demand_fraction", "demand_batch":
				if "recruitment" not in tags: tags.append("recruitment")
			"agent_ratio":
				if "agent" not in tags: tags.append("agent")
	return tags


func _world_terms(operations: Array, tags: Array) -> Dictionary:
	var terms := {}
	if _world != null:
		for operation: String in operations:
			var offer := _world.term(operation, tags)
			if not offer.is_empty(): terms[operation] = offer
	return terms


func _term_value(operation: String, tags: Array, fallback := 1.0) -> float:
	if _world == null or tags.is_empty():
		return fallback
	return float(_world.term(operation, tags).get("value", fallback))


func _project_terms(quote: Dictionary, terms: Dictionary, base_cost: float) -> void:
	var data := []
	var sources: Array = []
	for term: Dictionary in terms.values():
		for source: Dictionary in term.get("sources", [term]):
			data.append([source.key, source.op, source.target, source.value])
			sources.append(source)
	quote.world_quote = JSON.stringify([quote.cash, quote.get("capacity", 0), quote.get("duration", 0), _state.active_totem, data])
	if not terms.is_empty():
		quote.world_terms = sources
		quote.base_cash = base_cost if is_finite(base_cost) else 0.0


func _use_terms(terms: Array) -> void:
	for term: Dictionary in terms:
		_world.use_term(term)


func _world_context(for_dispatch := false) -> Dictionary:
	var pack_price := 0.0
	var next_pack_price := 0.0
	var level := int(_state.level)
	var stage := _stage()
	for item: Dictionary in _catalog.entries(level, "purchase").values():
		if "hardware" in _purchase_tags(item):
			pack_price = float(item.price)
			if not _state.get("unlimited_cash", false):
				next_pack_price = ceilf(pack_price * pow(float(item.growth), int(_state.bought.get(item.id, 0))) * _totem_factor("hardware_price"))
			break
	var load := _weighted() * _current_load() + float(_state.job.get("capacity", 0.0))
	var humans := _humans()
	var agents := 0
	var highest := 0
	for i in _state.agents.size():
		var count := int(_state.agents[i])
		agents += count
		if count > 0: highest = i + 1
	var evolution: Variant = stage.get("evolution")
	var required_iq := float(stage.iq) * (1.0 + float(evolution.iq_bonus) * float(_state.permit)) if evolution is Dictionary else INF
	var capacity_gate := false
	if evolution is Dictionary and _iq() >= required_iq and _state.job.is_empty():
		capacity_gate = _job_quote("evolve", evolution.id).reason == "capacity"
	var surcharge := maxf(0.0,next_pack_price*1.30-float(_state.cash))-maxf(0.0,next_pack_price-float(_state.cash))
	var revenue := _revenue()
	var recruitment_base := float(stage.recruitment_base) * float(stage.acquisition) \
		* pow(1.0 + float(_state.points), float(_catalog.tuning.acquisition_power))
	const RESIDENCE := [0, 2700, 9000, 21600, 46800, 93600, 165600, 273600, 406800, 0]
	var context := {"time": _state.time, "totem_strength": _strength(_state.active_totem), "active_totem": _state.active_totem, "level": level + 1, "cash": _state.cash, "pack_price": maxf(1.0, pack_price),
		"unlimited_cash": _state.get("unlimited_cash", false),
		"humans": humans, "pending": _state.pending, "load_ratio": load / maxf(1.0, _state.capacity),
		"pending_ratio": float(_state.pending) / maxf(1.0, humans), "free_ratio": maxf(0.0, 1.0-load/maxf(1.0,_state.capacity)),
		"recovery": not _state.policy.is_empty(), "paused": int(_state.paused), "agents": agents,
		"agent_share": float(agents)/maxf(1.0, agents+humans), "highest_agent": highest,
		"research_done": _state.learned.size(), "capacity": _state.capacity, "pack": stage.pack,"recruitment_base":recruitment_base,
		"cash_packs": float(_state.cash)/maxf(1.0,pack_price), "working": int(not _state.job.is_empty()),
		"contract_human_quota":maxi(5,_recruitment_count(float(stage.recruitment_base)*0.06)),
		"contract_agent_quota":maxi(2,floori(float(agents)*0.05)),
		"revenue": revenue, "iq_progress": _iq()/required_iq, "residence_limit": RESIDENCE[level],
		"capacity_gate":capacity_gate,"extra_hardware_wait":surcharge*60.0/maxf(revenue,0.01)}
	if for_dispatch:
		var openings := {"research": INF}
		var wait := maxf(0.0, float(_state.job.get("ends", _state.time)) - float(_state.time))
		for id: String in _catalog.entries(level, "research"):
			var available: bool = not _state.learned.has(id) and _state.job.get("id") != id and _state.job.get("kind") != "evolve"
			openings[id.get_slice("/", 2)] = wait if available else INF
			if available: openings["research"] = wait
		openings["evolution"] = wait if evolution is Dictionary and _state.job.get("kind") != "evolve" else INF
		context.work_open_in = openings
	return context


## A signed research or release order reserves enough time for the single work slot.
## Use the signed ETA for the running job and the live quote for a new one.
func _world_contract_work(rule: String) -> float:
	var specific := rule.begins_with("signal/research_finished:")
	if not specific and rule not in ["delta/level", "delta/research_done"]:
		return 0.0
	var current: Dictionary = _state.job
	var waiting := maxf(0.0, float(current.get("ends", _state.time)) - float(_state.time))
	if rule == "delta/level":
		if current.get("kind") == "evolve": return waiting
		var evolution: Variant = _stage().get("evolution")
		if not evolution is Dictionary: return -1.0
		return waiting + _project_duration(evolution.seconds, _world.term("duration", ["evolution"]))
	var target := rule.get_slice(":", 1)
	var longest := -1.0
	for project: Dictionary in _catalog.entries(int(_state.level), "research").values():
		if specific and target != str(project.id).get_slice("/", 2): continue
		if _state.learned.has(project.id):
			if specific: return 0.0
			continue
		if current.get("kind") == "evolve": continue
		if current.get("id") == project.id:
			longest = maxf(longest, waiting)
		else:
			var terms := _world.term("duration", ["research", str(project.id).get_slice("/", 2)])
			longest = maxf(longest, waiting + _project_duration(project.seconds, terms) / _totem_factor("research_speed"))
	return longest


func _world_action(action: Dictionary, amount: float, baseline: Dictionary) -> Variant:
	if amount < 0.0:
		match action.op:
			"recruit":
				return floorf(float(baseline.recruitment_base) * float(action.value) + 1e-7)
			"capacity":
				return ceilf(float(baseline.pack) * float(action.value))
			"cash":
				return ceilf(float(baseline.pack_price) * float(action.value))
			"queue_loss":
				return floorf(float(_state.pending) * float(action.value))
			"churn":
				if not _state.policy.is_empty(): return 0.0
				var fraction := float(action.value)
				if _state.learned.size() > int(baseline.get("research_done", 0)):
					fraction = float(action.get("mitigated", fraction))
				return floorf(minf(float(_humans()), float(baseline.get("humans", _humans()))) * fraction)
	if amount <= 0.0: return ""
	match action.op:
		"debit":
			_debit(amount)
		"recruit":
			_state.pending += int(amount)
			_rebalance()
			return WorldEvents.Text.outcome(action.op,amount)
		"capacity":
			_credit_capacity(amount, int(action.get("installations", -1)))
			_rebalance()
			return WorldEvents.Text.outcome(action.op,amount)
		"cash":
			_state.cash += amount
			return WorldEvents.Text.outcome(action.op,amount)
		"queue_loss":
			amount = minf(amount, float(_state.pending))
			_state.pending -= int(amount)
			return WorldEvents.Text.outcome(action.op,amount)
		"churn":
			if not _state.policy.is_empty(): return ""
			var seats := int(_state.seats)
			var pending := int(_state.pending)
			var agents: Array = _state.agents.duplicate()
			var revenue := _revenue()
			var lost := mini(int(amount), seats)
			while lost > 0:
				_state.seats = seats - lost
				_state.pending = pending
				_state.agents = agents.duplicate()
				_rebalance()
				if _revenue() + _epsilon(revenue) >= revenue * MIN_REVENUE_AFTER_CHURN:
					# Mitigate the actual loss after applying the normal revenue floor.
					var protected_loss := floori(lost * _totem_factor("event_churn") + 1e-7)
					if protected_loss != lost:
						lost = protected_loss
						_state.seats = seats - lost
						_state.pending = pending
						_state.agents = agents.duplicate()
						_rebalance()
					return "%s · 候补补位 %s 人" % [WorldEvents.Text.outcome("churn",lost),
						WorldEvents.Text.quantity(pending-int(_state.pending))]
				lost /= 2
			_state.seats = seats
			_state.pending = pending
			_state.agents = agents
	return ""

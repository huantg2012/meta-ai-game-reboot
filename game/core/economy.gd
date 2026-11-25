extends RefCounted
## Deterministic economy. No nodes, files, real-time clock, or UI dependencies.

const Catalog = preload("res://core/catalog.gd")
const STATE_VERSION := 1
const EVENTS_MAX := 16

var _catalog: Catalog
var _load_step: float
var _state: Dictionary
var _events: Array[Dictionary] = []
var _event_sequence := 0
var _locked_orders_level := -1
var _locked_orders: Dictionary


func _init(catalog: Catalog, load_override: float = 0.0) -> void:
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
		"efficiency": 1.0, "permit": 1.0, "policy": {}, "paused": false, "bought": {}, "learned": {}, "job": {},
	}


func command(request: Dictionary) -> Dictionary:
	var identifier: Variant = request.get("id", "")
	if not identifier is String:
		return _error("invalid_command")
	match request.get("type"):
		"purchase":
			return _purchase(identifier)
		"research", "evolve":
			return _start(str(request["type"]), identifier)
		"set_admission_paused":
			if not request.get("paused") is bool:
				return _error("invalid_command")
			_state["paused"] = request["paused"]
			_rebalance()
			return {"ok": true}
	return _error("invalid_command")


func view() -> Dictionary:
	var stage: Dictionary = _stage()
	var result := snapshot()
	result["base_iq"] = float(stage["iq"])
	result["pack"] = float(stage["pack"])
	result["model"] = {
		"id": stage["id"], "name": stage["name"], "meaning": stage.get("meaning", {}).duplicate(true),
		"capability": stage.get("capability", ""), "power": stage.get("power", ""),
	}
	# Admission runs whenever demand or capacity changes. A remaining queue
	# either waits for the player's pause to end or a capacity check to pass.
	result["pending_reason"] = ""
	if result["pending"] > 0:
		result["pending_reason"] = "paused" if result["paused"] else "capacity"
	result["purchases"] = _rows("purchase")
	result["research"] = _rows("research")
	result["locked_orders"] = _future_orders(int(result["level"]))
	var evolution: Variant = stage.get("evolution")
	result["evolution"] = {}
	if evolution is Dictionary:
		result["evolution"] = _job_quote("evolve", evolution["id"])
	result["events"] = _events.duplicate(true)
	return result


func snapshot() -> Dictionary:
	var job: Dictionary = _state["job"]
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
		"humans": humans, "seats": int(_state["seats"]), "pending": int(_state["pending"]),
		"agents": agents, "subscribers": subscribers, "revenue": _revenue(), "iq": _iq(),
		"fee": _human_fee(), "capacity": _state["capacity"], "used": used, "locked": locked,
		"free": maxf(0, float(_state["capacity"]) - used - locked), "unit": per_seat,
		"paused": _state["paused"], "job": job.duplicate(true), "policy": policy.duplicate(true),
	}


func export_state() -> Dictionary:
	return {"schema": STATE_VERSION, "ruleset": _catalog.ruleset, "state": _state.duplicate(true)}


func supports_save(document: Variant) -> bool:
	if not document is Dictionary or document.get("schema") != STATE_VERSION:
		return false
	var ruleset: Variant = document.get("ruleset")
	if ruleset == _catalog.ruleset:
		return true
	if _catalog.ruleset in ["round-02-v3", "round-02-v4"] and ruleset in ["round-02-v1", "round-02-v2"]:
		return true
	return _catalog.ruleset == "round-02-v4" and ruleset == "round-02-v3"


func restore(document: Variant) -> bool:
	if not supports_save(document):
		return false
	var candidate: Variant = document.get("state")
	if not candidate is Dictionary or not _valid_state(candidate):
		return false
	var old := _state
	_state = candidate.duplicate(true)
	var current := snapshot()
	var valid: bool = current["used"] + current["locked"] <= current["capacity"] + _epsilon(current["capacity"])
	if valid and not _state["job"].is_empty():
		valid = _weighted() * _future_load(_state["job"]) <= current["capacity"] + _epsilon(current["capacity"])
	if not valid:
		_state = old
		return false
	_events.clear()
	return true


func advance(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0:
		return
	advance_to(float(_state["time"]) + seconds)


func advance_to(end: float) -> void:
	if not is_finite(end) or end < float(_state["time"]):
		return
	while true:
		var policy_time := _policy_event()
		var job_time := float(_state["job"].get("ends", INF))
		var next := minf(policy_time, job_time)
		if next > end:
			break
		_accrue(next)
		# Recovery is settled before research when both events share a timestamp.
		if policy_time == next:
			_recover()
		if job_time == next:
			_finish()
	_accrue(end)


func _purchase(id: String) -> Dictionary:
	var quote := _purchase_quote(id)
	if not quote["available"]:
		return _error(quote["reason"])
	var item: Dictionary = _catalog.entries(int(_state["level"]), "purchase")[id]
	_debit(quote["cash"])
	_state["bought"][id] = int(_state["bought"].get(id, 0)) + 1
	_effects(item["effects"])
	_rebalance()
	_log("purchase", id, item["name"])
	return {"ok": true}


func _purchase_quote(id: String) -> Dictionary:
	var item: Dictionary = _catalog.entries(int(_state["level"]), "purchase").get(id, {})
	if item.is_empty():
		return {"available": false, "reason": "wrong_stage"}
	var count := int(_state["bought"].get(id, 0))
	var cost := ceilf(float(item["price"]) * pow(float(item["growth"]), count))
	var cap: Variant = item.get("cap")
	var reason := ""
	if cap != null and count >= int(cap):
		reason = "purchase_cap"
	elif _state["job"].get("kind") == "evolve" and _has_effect(item["effects"], "multiply", "permit"):
		reason = "evolution_started"
	elif item["effects"].size() == 1 and _has_effect(item["effects"], "multiply", "permit") \
			and _next_permit(float(item["effects"][0]["value"])) == float(_state["permit"]):
		reason = "permit_floor"
	elif _has_effect(item["effects"], "recovery") and not _state["policy"].is_empty():
		reason = "policy_active"
	elif not _afford(cost):
		reason = "cash"
	return {
		"id": id, "name": item["name"], "group": item.get("group", ""), "description": item.get("description", ""),
		"effects": _purchase_effect_quote(item, _stage(), true),
		"count": count, "cap": cap, "cash": cost if is_finite(cost) else 0.0, "available": reason.is_empty(), "reason": reason,
	}


func _purchase_effect_quote(item: Dictionary, stage: Dictionary, live_quote: bool) -> Array:
	var effects: Array = item["effects"].duplicate(true)
	for effect: Dictionary in effects:
		match effect["op"]:
			"capacity_packs":
				effect["amount"] = _capacity_pack_amount(stage, float(effect["value"]))
			"demand_fraction":
				if live_quote:
					effect["amount"] = _recruitment_count(float(stage["recruitment_base"]) * float(effect["value"]))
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
	var name: String = item.get("name", "")
	var next_model: Dictionary = {}
	if is_evolution:
		var next := _catalog.stage_at(int(_state["level"]) + 1)
		name = "%s → %s" % [_stage()["name"], next["name"]]
		next_model = {"id": next["id"], "name": next["name"], "meaning": next.get("meaning", {}).duplicate(true)}
	var quote := {
		"id": id, "kind": kind, "name": name, "next": next_model, "group": item.get("group", ""),
		"description": item.get("description", ""), "cash": ceilf(float(item["cash"]) * modifier),
		"capacity": ceilf(float(item["capacity"]) * modifier), "duration": float(item["seconds"]),
		"points": float(item.get("points", 0.0)), "efficiency": _efficiency_factor(item.get("effects", [])),
		"min_iq": float(_stage()["iq"]) * (1.0 + float(item["iq_bonus"]) * modifier) if is_evolution else 0.0,
	}
	var weighted := _weighted()
	var occupancy := weighted * _current_load()
	quote["migration_capacity"] = ceilf(weighted * _future_load(quote))
	quote["required_capacity"] = ceilf(maxf(occupancy + float(quote["capacity"]), weighted * _future_load(quote)))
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
	return quote


func _start(kind: String, id: String) -> Dictionary:
	var quote := _job_quote(kind, id)
	if not quote["available"]:
		return _error(quote["reason"])
	_debit(quote["cash"])
	_state["job"] = {
		"id": id, "kind": kind, "name": quote["name"], "started": _state["time"],
		"ends": float(_state["time"]) + float(quote["duration"]), "capacity": quote["capacity"],
		"points": quote["points"], "efficiency": quote["efficiency"],
	}
	_state["paused"] = false
	_rebalance()
	return {"ok": true}


func _finish() -> void:
	var job: Dictionary = _state["job"]
	var previous_iq := _iq()
	_state["job"] = {}
	var description: String = job["name"]
	if job["kind"] == "evolve":
		_state["level"] = int(_state["level"]) + 1
		_state["points"] = 0.0
		_state["permit"] = 1.0
		_state["bought"] = {}
		_state["learned"] = {}
		_effects([
			{"op": "capacity_packs", "value": _catalog.tuning["release_capacity"]},
			{"op": "demand_fraction", "value": _catalog.tuning["release_demand"]},
		])
		description = "%s 发布" % _stage()["name"]
	else:
		var item: Dictionary = _catalog.entries(int(_state["level"]), "research")[job["id"]]
		_state["points"] = float(_state["points"]) + float(job["points"])
		_state["learned"][job["id"]] = true
		_effects(item["effects"])
	_rebalance()
	_log("research_finished", job["id"], description, {
		"action": job["kind"], "job_name": job["name"], "iq_before": previous_iq, "iq_after": _iq(),
		"released_capacity": job["capacity"], "model": _stage()["name"],
		"meaning": _stage().get("meaning", {}).get("gloss", ""),
	})


func _effects(operations: Array) -> void:
	for effect: Dictionary in operations:
		match effect["op"]:
			"capacity_packs":
				_state["capacity"] += _capacity_pack_amount(_stage(), float(effect["value"]))
			"demand_fraction":
				_recruit(float(_stage()["recruitment_base"]) * float(effect["value"]))
			"demand_batch":
				_state["pending"] += int(effect["value"])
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
	var earnings := basis * float(rule["job_yield"])
	var operating := basis * float(_catalog.tuning["agent_operating_share"])
	var subscription := basis * float(_state["agent_fee"]) * (float(_state["audit_fee"]) if i == 2 else 1.0)
	return {"earnings": earnings, "operating": operating, "subscription": subscription, "retained": earnings - operating - subscription}


func _revenue() -> float:
	var amount := float(_humans()) * _human_fee()
	for i in range(_catalog.agents.size()):
		amount += float(_state["agents"][i]) * float(_work(i)["subscription"])
	return amount


func _accrue(until: float) -> void:
	_state["cash"] += _revenue() * (until - float(_state["time"])) / 60.0
	_state["time"] = until


func _afford(cost: float) -> bool:
	return is_finite(cost) and float(_state["cash"]) + _epsilon(cost) >= cost


func _debit(amount: float) -> void:
	_state["cash"] = maxf(0.0, float(_state["cash"]) - amount)


func _log(kind: String, id: String, label: String, details: Dictionary = {}) -> void:
	_event_sequence += 1
	_events.append({"kind": kind, "id": id, "label": label, "at": _state["time"],
		"sequence": _event_sequence, "details": details})
	if _events.size() > EVENTS_MAX:
		_events.pop_front()


func _valid_state(state: Dictionary) -> bool:
	for key in ["time", "cash", "capacity", "points"]:
		if not Catalog._number(state.get(key), 0):
			return false
	for key in Catalog.MULTIPLIERS:
		if not Catalog._number(state.get(key), 0) or state[key] <= 0:
			return false
	for key in ["level", "seats", "pending"]:
		if not _integer(state.get(key)):
			return false
	var level := int(state["level"])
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


func _valid_job(job: Dictionary, level: int, time: float) -> bool:
	if job.is_empty():
		return true
	for key in ["started", "ends", "capacity", "points", "efficiency"]:
		if not Catalog._number(job.get(key), 0):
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

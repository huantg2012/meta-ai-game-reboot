extends RefCounted
## Read-only by convention inside the rules layer. The UI receives projected copies.

const MULTIPLIERS := ["fee", "human_fee", "agent_fee", "audit_load", "audit_fee", "efficiency", "permit"]
const EFFECTS := ["capacity_packs", "demand_fraction", "demand_batch", "multiply", "agent_ratio", "recovery"]
const Totems = preload("res://core/totems.gd")
const ComputeInstallations = preload("res://core/compute_installations.gd")

var available_totems: Array[String] = ["eye","cathedral"]
var totem_core_counts := {"eye": Totems.EYE_CORE, "cathedral": Totems.CATHEDRAL_CORE}
var totem_stage_limits: Dictionary
var ruleset: String
var initial: Dictionary
var tuning: Dictionary
var stages: Array
var agents: Array
var _purchases: Dictionary = {}
var _research: Dictionary = {}
var _levels: Dictionary = {}


static func from_document(document: Variant, imported_totems: Array = [], stage_limits := {}, imported_counts := {}):
	var result = new()
	if not result._load_document(document):
		return null
	result.available_totems.append_array(imported_totems)
	result.totem_core_counts.merge(imported_counts)
	result.totem_stage_limits = stage_limits.duplicate()
	for stage_id: String in Totems.PENGUIN_BATCH_PRICES:
		if not result._purchases.has(stage_id): continue
		var level: int = result.level_of(stage_id)
		if level not in [5,6]: continue
		var order := Totems.penguin_order(stage_id,ComputeInstallations.UNITS_PER_PACK[level])
		result._purchases[stage_id][order.id] = order
	return result

func totem_model_ready(id: String, stage: int) -> bool:
	var definition: Dictionary = Totems.MODELS.get(id,{})
	var last := mini(int(definition.get("last_stage",stages.size())),int(totem_stage_limits.get(id,stages.size())))
	return available_totems.has(id) and stage <= last


func stage_at(level: int) -> Dictionary:
	return stages[level]


func level_of(id: String) -> int:
	return _levels[id]


func entries(level: int, kind: String) -> Dictionary:
	var id: String = stages[level]["id"]
	return (_purchases if kind == "purchase" else _research)[id]


func _load_document(document: Variant) -> bool:
	if not document is Dictionary or document.get("schema") != 1:
		return false
	if not document.get("ruleset") is String or document["ruleset"].is_empty():
		return false
	if not document.get("initial") is Dictionary or not document.get("tuning") is Dictionary:
		return false
	for key in ["stages", "agents", "purchases", "research"]:
		if not document.get(key) is Array:
			return false
	if document["stages"].is_empty():
		return false

	document = document.duplicate(true)
	ruleset = document["ruleset"]
	initial = document["initial"]
	tuning = document["tuning"]
	stages = document["stages"]
	agents = document["agents"]
	for key in ["load_step", "research_load", "acquisition_power", "release_capacity", "release_demand", "agent_operating_share"]:
		if not _number(tuning.get(key), 0.0):
			return false
	if tuning["load_step"] < 1:
		return false
	if not _number(tuning.get("permit_floor", 0.0), 0.0) or float(tuning.get("permit_floor", 0.0)) >= 1.0:
		return false
	for key in ["cash", "humans", "capacity"]:
		if not _number(initial.get(key), 0.0):
			return false
	for level in range(stages.size()):
		var stage: Variant = stages[level]
		if not stage is Dictionary or not _named(stage) or _levels.has(stage["id"]):
			return false
		for key in ["recruitment_base", "iq", "fee", "acquisition", "pack"]:
			if not _number(stage.get(key), 0.0):
				return false
		if stage["iq"] <= 0 or stage["fee"] <= 0 or stage["pack"] <= 0:
			return false
		_levels[stage["id"]] = level
		_purchases[stage["id"]] = {}
		_research[stage["id"]] = {}
	if initial["humans"] < 1 or initial["humans"] > initial["capacity"]:
		return false
	for level in range(stages.size()):
		var evolution: Variant = stages[level].get("evolution")
		if level == stages.size() - 1:
			if evolution != null:
				return false
			continue
		if not evolution is Dictionary or evolution.get("next") != stages[level + 1]["id"]:
			return false
		if not evolution.get("id") is String:
			return false
		for key in ["iq_bonus", "cash", "capacity", "seconds"]:
			if not _number(evolution.get(key), 0.0):
				return false
		if evolution["seconds"] <= 0 or not _valid_service_share(evolution):
			return false
	for i in range(agents.size()):
		var rule: Variant = agents[i]
		if not rule is Dictionary or rule.get("generation") != i + 1 or not _levels.has(rule.get("stage")):
			return false
		for key in ["load", "fee", "job_yield"]:
			if not _number(rule.get(key), 0.0):
				return false
		if rule["load"] <= 0:
			return false
	return _index(document["purchases"], _purchases, true) and _index(document["research"], _research, false)


func _index(rows: Array, index: Dictionary, purchase: bool) -> bool:
	for row: Variant in rows:
		if not row is Dictionary or not _named(row) or not index.has(row.get("stage")):
			return false
		var stage_entries: Dictionary = index[row["stage"]]
		if stage_entries.has(row["id"]) or not row.get("effects") is Array:
			return false
		if purchase:
			if row.has("growth_after_third") and not _number(row.growth_after_third, 1): return false
			if not _number(row.get("price"), 0) or not _number(row.get("growth"), 1):
				return false
			var event: Variant = row.get("event", false)
			var cap: Variant = row.get("cap")
			if not event is bool:
				return false
			if cap != null and (not event or not _number(cap, 1) or cap != floorf(cap)):
				return false
		else:
			for key in ["cash", "points", "capacity", "seconds"]:
				if not _number(row.get(key), 0):
					return false
			if row["seconds"] <= 0 or not _valid_service_share(row):
				return false
		for effect: Variant in row["effects"]:
			if not effect is Dictionary or not EFFECTS.has(effect.get("op")):
				return false
			match effect["op"]:
				"capacity_packs", "demand_fraction":
					if not _number(effect.get("value"), 0):
						return false
				"demand_batch":
					if not _number(effect.get("value"), 0) or effect["value"] != floorf(effect["value"]):
						return false
				"multiply":
					if not MULTIPLIERS.has(effect.get("field")) or not _number(effect.get("value"), 0.000001):
						return false
					# Research uses this for the projected load at completion.
					if not purchase and effect["field"] == "efficiency" and effect["value"] > 1.0:
						return false
				"agent_ratio":
					if not _number(effect.get("value"), 0) or not _number(effect.get("generation"), 1) or effect["generation"] > agents.size():
						return false
				"recovery":
					if not purchase or not row.get("event", false):
						return false
					for key in ["fraction", "seconds", "steps", "fee"]:
						if not _number(effect.get(key), 0.000001):
							return false
					if effect["fraction"] >= 1 or effect["steps"] != int(effect["steps"]):
						return false
		stage_entries[row["id"]] = row
	return true


static func _valid_service_share(row: Dictionary) -> bool:
	var share: Variant = row.get("service_share", 0.0)
	return _number(share, 0.0) and share <= 1.0


static func _named(row: Dictionary) -> bool:
	return row.get("id") is String and not row["id"].is_empty() and row.get("name") is String


static func _number(value: Variant, minimum: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= minimum

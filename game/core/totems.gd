extends RefCounted
## Fixed cash prices are based on earnings at the totem's debut generation.
## Each factor applies only while that single totem is active.
const EYE_CORE := 220
const CATHEDRAL_CORE := 2400
const HIGHER_IS_BETTER := ["research_speed", "recruitment_amount", "human_revenue"]

# Strength scales the signed bonus, never the entire economic multiplier.
static func strength(progress: float) -> float:
	if progress <= 1.0: return progress / (2.0 - progress)
	return 1.0 + 0.2 * (1.0 - 1.0 / progress)

static func percent(fraction: float) -> String:
	# Bonus strength is shown separately from the whole-number construction gauge.
	return String.num(floorf(fraction * 1000.0 + 0.0000001) / 10.0, 1).trim_suffix(".0") + "%"

const SWITCH_SECONDS := 480.0
const PENGUIN_BATCH_UNITS := 400
const PENGUIN_BATCH_LIMIT := 6
const PENGUIN_BATCH_PRICES := {"L6":950_000_000_000.0,"L7":13_000_000_000_000.0}
const WORKSHOP_PRICES := {"eye":500_000_000.0,"penguin":50_000_000_000.0}
const MODELS := {
	"eye": {
		"name": "全知之瞳", "level": 3, "cash": 64_000_000.0,
		"intent": "牺牲空闲算力，加速普通研究。",
		"factors": {"research_speed": 1.35, "research_price": 0.85, "research_lock": 1.25},
	},
	"penguin": {
		"name": "企鹅帝国", "level": 4, "cash": 1_266_000_000.0,
		"intent": "让利吸引人类候补，填满空闲席位。",
		"factors": {"recruitment_amount": 1.40, "recruitment_price": 0.88, "human_revenue": 0.82},
	},
	"twin_towers": {
		"name": "断层双塔", "level": 5, "cash": 23_000_000_000.0,
		"intent": "守住现有订户，应对世界事件引发的退订。",
		"factors": {"event_churn": 0.55, "human_revenue": 1.12, "hardware_price": 1.20},
	},
	"cathedral": {
		"name": "算力圣堂", "level": 7, "last_stage": 7, "cash": 30_000_000_000_000.0,
		"intent": "扩建算力圣堂，以研究速度换取扩容折扣和更轻的研究负载。",
		"factors": {"hardware_price": 0.85, "research_lock": 0.82, "research_speed": 0.90},
	},
}
const LABELS := {
	"research_speed": "普通研究推进速度", "research_price": "普通研究现金费用", "research_lock": "普通研究开工锁定算力",
	"hardware_price": "算力扩容采购价格",
	"recruitment_amount": "招募采购所得候补", "recruitment_price": "招募采购价格", "human_revenue": "人类订阅收入",
	"event_churn": "世界事件实际人类退订人数",
}

static func acquisition_price(id: String, stage: int) -> float:
	var base: float = MODELS[id].cash
	return float(WORKSHOP_PRICES.get(id,base)) if stage <= 7 else base

static func penguin_order(stage: String, standard_units: int) -> Dictionary:
	return {
		"id":stage+"/BUY/penguin_works", "stage":stage, "name":"企鹅工程 · 算力专列",
		"group":"capacity", "price":PENGUIN_BATCH_PRICES[stage], "growth":1.0, "cap":PENGUIN_BATCH_LIMIT,
		"requires_totem":"penguin", "devices":PENGUIN_BATCH_UNITS,
		"description":"每批交付 %d 台主设备，本代开放 %d 批。需拥有企鹅帝国。" % [PENGUIN_BATCH_UNITS,PENGUIN_BATCH_LIMIT],
		"effects":[{"op":"capacity_packs","value":float(PENGUIN_BATCH_UNITS)/standard_units}],
	}

static func factor(id: String, key: String, bonus_strength := 1.0) -> float:
	if id.is_empty(): return 1.0
	var base := float(MODELS[id].factors.get(key, 1.0))
	if base == 1.0 or bonus_strength == 1.0: return base
	if (base > 1.0) == (key in HIGHER_IS_BETTER): return 1.0 + (base - 1.0) * bonus_strength
	return base


static func effect_change(id: String, key: String, bonus_strength := 1.0) -> String:
	var multiplier := factor(id, key, bonus_strength)
	var change := absf(multiplier - 1.0) * 100.0
	var value := "不足 0.1%" if change > 0.0 and change < 0.1 else String.num(change, 1).trim_suffix(".0") + "%"
	return ("提高 " if factor(id, key) > 1.0 else "降低 ") + value

static func effects(id: String, bonus_strength := 1.0) -> Array[String]:
	var result: Array[String] = []
	for key: String in MODELS[id].factors:
		result.append(LABELS[key] + effect_change(id, key, bonus_strength))
	return result

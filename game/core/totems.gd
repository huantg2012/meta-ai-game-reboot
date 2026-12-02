extends RefCounted
## Fixed cash prices are based on earnings at the totem's debut generation.
## Each factor applies only while that single totem is active.
const SWITCH_SECONDS := 480.0
const MODELS := {
	"eye": {
		"name": "全知之瞳", "level": 3, "cash": 64_000_000.0,
		"intent": "牺牲空闲算力，加速普通研究。",
		"factors": {"research_speed": 1.35, "research_price": 0.85, "research_lock": 1.25},
	},
	"black_hole": {
		"name": "饥饿视界", "level": 4, "cash": 1_688_000_000.0,
		"intent": "牺牲订阅收入，集中扩建机阵。",
		"factors": {"hardware_price": 0.75, "hardware_amount": 1.20, "revenue": 0.78},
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
}
const LABELS := {
	"research_speed": "普通研究推进速度", "research_price": "普通研究现金费用", "research_lock": "普通研究开工锁定算力",
	"hardware_price": "算力扩容采购价格", "hardware_amount": "扩容采购交付算力", "revenue": "全部订阅收入",
	"recruitment_amount": "招募采购所得候补", "recruitment_price": "招募采购价格", "human_revenue": "人类订阅收入",
	"event_churn": "世界事件实际人类退订人数",
}

static func factor(id: String, key: String) -> float:
	if id.is_empty(): return 1.0
	return float(MODELS[id].factors.get(key, 1.0))


static func effects(id: String) -> Array[String]:
	var result: Array[String] = []
	for key: String in MODELS[id].factors:
		var multiplier := factor(id, key)
		result.append("%s%s %d%%" % [LABELS[key], "提高" if multiplier > 1.0 else "降低", roundi(absf(multiplier - 1.0) * 100.0)])
	return result

extends RefCounted
## Player-facing wording for event quotes and scheduled outcomes.

const TARGET := {
	"agent":"派生协议", "civic":"机构招募", "engine":"工程研究", "evolution":"模型进化",
	"hardware":"扩容采购", "market":"商业招募", "mandate":"标准研究", "product":"产品研究",
	"rack":"常规扩容算力包", "reason":"推理研究", "recruitment":"招募", "research":"研究",
	"signal":"基础研究",
}


static func quantity(value: float) -> String:
	for unit: Array in [[1e16,"京"], [1e12,"万亿"], [1e8,"亿"], [1e4,"万"]]:
		if value >= float(unit[0]):
			return "%.2f%s" % [value/float(unit[0]),unit[1]]
	return "%.0f" % value


static func duration(seconds: float) -> String:
	var total := maxi(0,ceili(seconds))
	if total < 60: return "%d 秒" % total
	if total >= 3600:
		var parts := PackedStringArray()
		var days := total / 86400
		var hours := total / 3600 % 24
		if days > 0: parts.append("%d 天" % days)
		if hours > 0: parts.append("%d 小时" % hours)
		if total / 60 % 60 > 0: parts.append("%d 分钟" % (total / 60 % 60))
		if total % 60 > 0: parts.append("%d 秒" % (total % 60))
		return " ".join(parts)
	if total % 60 == 0: return "%d 分钟" % (total/60)
	return "%d 分 %d 秒" % [total/60,total%60]


static func outcome(operation: String, amount: float) -> String:
	match operation:
		"recruit": return "%s 人加入订阅队列" % quantity(amount)
		"capacity": return "算力到账 %s" % quantity(amount)
		"cash": return "到账 ¥%s" % quantity(amount)
		"queue_loss": return "候补离队 %s 人" % quantity(amount)
		"churn": return "退订 %s 人" % quantity(amount)
		_: return ""


static func loss_preview(action: Dictionary, when: String) -> String:
	var text := ""
	match action.op:
		"churn": text = "%s，最多 %s 的人类付费用户退订" % [when, _percent(action.value)]
		"queue_loss": text = "%s若仍拥堵，最多 %s 的候补离队" % [when, _percent(action.value)]
	if not text.is_empty() and action.has("mitigated"):
		text += "。期间完成研究，上限降至 %s" % _percent(action.mitigated)
	return text


static func loss_brief(action: Dictionary) -> String:
	var limit := "付费退订上限" if action.op == "churn" else "候补离队上限"
	return "%s %s" % [limit, _percent(action.value)]


static func outcome_brief(operation: String, amount: float) -> String:
	match operation:
		"recruit": return "新增候补 %s 人" % quantity(amount)
		"capacity": return "增加算力 %s" % quantity(amount)
		_: return outcome(operation, amount)


static func effect_group(effects: Array, impact: int) -> String:
	var lines := PackedStringArray()
	for effect: Dictionary in effects:
		if effect.impact == impact: lines.append(effect.text)
	return "\n".join(lines)


static func clock(seconds: float) -> String:
	var total := maxi(0, ceili(seconds))
	if total >= 3600: return "%d:%02d:%02d" % [total/3600,total/60%60,total%60]
	return "%02d:%02d" % [total/60,total%60]


static func offer(term: Dictionary) -> String:
	var target: String = TARGET.get(term.target, term.target)
	var raised := float(term.value) > 1.0
	var percent := _percent(absf(float(term.value)-1.0))
	var change := ("提高 " if raised else "降低 ") + percent
	var text := ""
	match term.op:
		"price": text = "%s价格%s" % [target,change]
		"duration":
			text = "%s工期%s" % [target,change]
			if term.has("limit"): text += "，最多延长 "+duration(term.limit)
		"lock": text = "%s锁定算力%s" % [target,change]
		"acquisition": text = "每笔%s的候补人数%s" % [target,change]
		"delay": text = "%s下单 %s后到货" % [target,duration(term.value)]
		"human_revenue": text = "人类订阅收入%s" % change
		"agent_revenue":
			var subscribers := "Agent" if term.target == "revenue" else str(term.target)
			text = "%s 订阅收入%s" % [subscribers,change]
		"agent_yield": text = "%s 任务报酬%s" % [target,change]
		"split": text = "%s分批到货" % target
	if term.has("uses"):
		var remaining := int(term.get("remaining",term.uses))
		var limited_surcharge: bool = term.op == "price" and float(term.value) > 1.0
		text += ("，还有 %d 笔受影响" if limited_surcharge else "，可用 %d 次") % remaining
	if term.get("within_window",false): text += "，须在窗口内完成"
	return text


static func offer_brief(term: Dictionary) -> String:
	var target: String = TARGET.get(term.target, term.target)
	var amount := _percent(absf(float(term.value)-1.0))
	var raised := float(term.value) > 1.0
	var change := ("提高 " if raised else "降低 ") + amount
	match term.op:
		"price": return "%s%s %s" % [target, "涨价" if raised else "降价", amount]
		"duration": return "%s工期%s %s" % [target, "延长" if raised else "缩短", amount]
		"lock": return "锁定算力%s · %s" % [change, target]
		"acquisition": return "候补%s · %s" % [change, target]
		"human_revenue": return "人类收入%s" % change
		"agent_revenue": return "%s收入%s" % ["Agent" if term.target == "revenue" else term.target, change]
		"agent_yield": return "任务报酬%s" % change
		_: return offer(term)


static func requirement(rule: Array, required: float) -> String:
	var bound := "至少" if rule[1] == "gte" else "至多"
	match str(rule[0]):
		"agents": return "已有%s %s 个付费 Agent" % [bound,quantity(required)]
		"free_ratio": return "空闲算力%s占 %s" % [bound,_percent(required)]
		"iq_progress": return "智能达到进化要求的 %s" % _percent(required)
		"level": return "当前模型等级%s L%02d" % [bound,int(required)]
		"research_done": return "本代完成%s %d 项研究" % [bound,int(required)]
		"delta/research_done": return "签约后再完成 %d 项研究" % int(required)
		"delta/level": return "签约后完成模型进化"
		"delta/humans": return "签约后净增 %s 名人类付费用户" % quantity(required)
		"delta/agents": return "签约后净增 %s 个付费 Agent" % quantity(required)
	var prefix := "signal/research_finished:"
	if str(rule[0]).begins_with(prefix):
		var target: String = TARGET.get(rule[0].trim_prefix(prefix),"指定研究")
		return "本代完成%s %d 项%s" % [bound,int(required),target]
	return ""


static func _percent(fraction: float) -> String:
	return ("%.2f" % (fraction*100.0)).trim_suffix("0").trim_suffix("0").trim_suffix(".")+"%"

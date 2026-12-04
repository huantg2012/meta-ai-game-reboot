extends RefCounted
## Maps completed work and the subscription recovery event to session-local notices.

const Palette = preload("res://ui/event_palette.gd")
enum Source { RESEARCH, EVOLUTION, SYSTEM, WORLD }
const HISTORY_LIMIT := 40

var notices: Array[Dictionary] = []
var revision := 0
var generation := 0
var _last_sequence := 0
var _world_seen := -1
var _active_world := {}


func sync(view: Dictionary, number: Callable) -> Array[Dictionary]:
	var completions: Array[Dictionary] = []
	for event: Dictionary in view.get("events", []):
		var sequence := int(event.sequence)
		if sequence <= _last_sequence: continue
		_last_sequence = sequence
		var key := "event:%d" % sequence
		var data: Dictionary = event.details
		match event.kind:
			"research_finished":
				var evolved: bool = data.action == "evolve"
				var detail := "智能 %s → %s · 释放算力 %s" % [
					number.call(data.iq_before), number.call(data.iq_after), number.call(data.released_capacity),
				]
				var title: String = data.job_name
				if evolved: title = "%s · %s" % [data.model, data.meaning]
				var caption := "进化完成" if evolved else "研究完成"
				_post(key, Source.EVOLUTION if evolved else Source.RESEARCH,
					{caption: Palette.Tone.COMPLETION}, title, detail, {}, Palette.Tone.COMPLETION)
				completions.append(event)
			"recovery_finished":
				var change := (float(data.fee_multiplier)-1.0)*100.0
				var detail := "全体单客订阅费不变" if is_zero_approx(change) else "全体单客订阅费%s %s%%" % [
					"降低" if change < 0.0 else "提高", number.call(absf(change)),
				]
				var tone := Palette.Tone.NEWS
				if not is_zero_approx(change):
					tone = Palette.Tone.OPPORTUNITY if change > 0.0 else Palette.Tone.RISK
				_post(key, Source.SYSTEM, {"订阅已恢复": tone}, "一粒蛋 CEO", detail, {}, tone, "recovery")
	_sync_recovery(view.get("policy", {}), number)
	_sync_world(view.get("world", {}), float(view.get("time", 0)))
	return completions


func clear() -> void:
	notices.clear()
	_last_sequence = 0
	_world_seen = -1
	_active_world.clear()
	generation += 1
	revision += 1


func _sync_world(world: Dictionary, time: float) -> void:
	var cards := {}
	var ongoing := {}
	for event: Dictionary in world.get("active", []):
		if not event.ongoing: continue
		cards[event.key] = {"row":event, "receipts":PackedStringArray(), "deliveries":[]}
		ongoing[event.key] = true
	for delivery: Dictionary in world.get("deliveries", []):
		var key := _delivery_key(delivery)
		if not cards.has(key):
			cards[key] = {"row":delivery, "receipts":PackedStringArray(), "deliveries":[]}
		cards[key].deliveries.append(delivery)
		ongoing[key] = true

	var latest := _world_seen
	var messages: Array[Dictionary] = []
	var history: Array = world.get("history", [])
	for news: Dictionary in history:
		if _world_seen < 0 or int(str(news.key).get_slice(":",1)) <= _world_seen: break
		if not news.has("transaction"): continue
		var key := _delivery_key(news)
		if not cards.has(key):
			cards[key] = {"row":news, "receipts":PackedStringArray(), "deliveries":[]}
	for index in range(history.size()-1,-1,-1):
		var news: Dictionary = history[index]
		var sequence := int(str(news.key).get_slice(":",1))
		latest = maxi(latest, sequence)
		if not news.get("notify", false) or news.get("ongoing", false): continue
		var fresh := _world_seen >= 0 and sequence > _world_seen
		var transaction: String = news.get("transaction", "")
		var key := _delivery_key(news)
		if transaction.is_empty():
			if fresh and _active_world.has(key) and not cards.has(key):
				cards[key] = {"row":news, "receipts":PackedStringArray(), "deliveries":[],
					"receipt_key":news.key, "status":"已结束"}
			if fresh and cards.has(key):
				cards[key].receipts.append(news.summary)
			elif fresh:
				messages.append(news)
			continue
		if not cards.has(key): continue
		if not fresh and not ongoing.has(key) and key.begins_with("delivery:"): continue
		if not ongoing.has(key):
			cards[key].row = news
		var receipt := _transaction_receipt(transaction, news.get("receipt", news.summary))
		cards[key].receipts.append(receipt)
		cards[key].receipt_key = news.key
		cards[key].status = TRANSACTION_STATUS.get(transaction, "")

	for key: String in _active_world:
		if not cards.has(key): _remove(key)
	for key: String in cards:
		var card: Dictionary = cards[key]
		var row: Dictionary = card.row
		if card.deliveries.size() > 1:
			card.deliveries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.due < b.due)
		var timer := {}
		if row.has("remaining"):
			var end := snappedf(time + float(row.remaining), 0.001)
			timer = {"start":end-float(row.duration), "end":end}
		elif not card.deliveries.is_empty():
			timer = {"end":card.deliveries[0].due}
		var tone := Palette.world_tone(row)
		var detail: String = row.get("summary", "")
		if row.has("transaction"): detail = ""
		var purchase_only: bool = not row.get("purchase", {}).is_empty()
		var guidance := PackedStringArray()
		if purchase_only:
			guidance.append("已限时上架，可在采购单顶部购入。")
			detail = ""
		elif not str(row.get("guidance", "")).is_empty():
			guidance.append(row.guidance)
		if not str(row.get("affected_items", "")).is_empty():
			guidance.append("影响项目 · "+str(row.affected_items))
		_post(key, Source.WORLD, Palette.world_tags(row, tone), row.title, detail, timer, tone, "",
			{"choices":[] if purchase_only else row.get("choices", []), "progress":row.get("contract_progress", ""),
			"response":row.get("response", ""), "receipts":card.receipts, "deliveries":card.deliveries,
			"story":row.get("story", ""), "effect_lines":row.get("effect_lines", []),
			"guidance":"\n".join(guidance), "action_hint":row.get("action_hint", ""), "purchase_only":purchase_only,
			"purchase_effects":row.get("purchase", {}).get("effect_lines", []),
			"receipt_key":card.get("receipt_key", ""), "status":card.get("status", "")})
	_active_world = ongoing

	for news: Dictionary in messages:
		var tone := Palette.world_tone(news)
		_post(news.key, Source.WORLD, Palette.world_tags(news, tone), news.title, news.summary, {}, tone)
	if not world.is_empty(): _world_seen = maxi(0,latest)


const TRANSACTION_STATUS := {
	"accepted":"已接单", "purchased":"已购入", "paid":"尾款已付",
	"settled":"已结算", "delivered":"已到账", "expired":"已到期",
}

static func _transaction_receipt(transaction: String, summary: String) -> String:
	if transaction in ["accepted", "purchased", "settled"]:
		return TRANSACTION_STATUS[transaction]+" · "+summary
	return summary


static func _delivery_key(delivery: Dictionary) -> String:
	var source: String = delivery.get("source", "")
	return "delivery:"+str(delivery.title) if source.is_empty() else source


func dismiss(key: String) -> void:
	var index := _find(key)
	if index < 0 or not notices[index].dismissible:
		return
	notices.remove_at(index)
	revision += 1


func _sync_recovery(policy: Dictionary, number: Callable) -> void:
	if policy.is_empty():
		_remove("recovery")
		return
	_post("recovery", Source.SYSTEM, {"订阅恢复中": Palette.Tone.RISK}, "一粒蛋 CEO",
		"仍有 %s 人暂时停付" % number.call(policy.out),
		{"start":policy.started, "end":float(policy.started)+float(policy.seconds)}, Palette.Tone.RISK)


func _post(key: String, source: Source, tags: Dictionary, title: String, detail: String,
		timer: Dictionary, tone := Palette.Tone.NEWS, replaces := "", world := {}) -> void:
	var notice := {"key":key, "source":source, "tags":tags, "title":title, "detail":detail,
		"timer":timer, "dismissible":timer.is_empty(), "tone":tone, "world":world}
	var index := _find(key if replaces.is_empty() else replaces)
	if index >= 0:
		if notices[index] == notice: return
		notices[index] = notice
	else:
		notices.append(notice)
	while notices.size() > HISTORY_LIMIT:
		var oldest_finished := notices.find_custom(func(row: Dictionary) -> bool: return row.dismissible)
		if oldest_finished < 0: break
		notices.remove_at(oldest_finished)
	revision += 1


func _remove(key: String) -> void:
	var index := _find(key)
	if index < 0: return
	notices.remove_at(index)
	revision += 1


func _find(key: String) -> int:
	return notices.find_custom(func(row: Dictionary) -> bool: return row.key == key)

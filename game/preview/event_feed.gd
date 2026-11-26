extends RefCounted
## Maps completed work and the subscription recovery event to session-local notices.

enum Source { RESEARCH, EVOLUTION, SYSTEM }
const HISTORY_LIMIT := 40

var notices: Array[Dictionary] = []
var revision := 0
var _last_sequence := 0
var _dismissed_recovery_start := -INF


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
				_post(key, Source.EVOLUTION if evolved else Source.RESEARCH,
					"进化完成" if evolved else "研究完成", title, detail, {})
				completions.append(event)
			"recovery_finished":
				var change := (float(data.fee_multiplier)-1.0)*100.0
				var detail := "全体单客订阅费不变" if is_zero_approx(change) else "全体单客订阅费%s %s%%" % [
					"降低" if change < 0.0 else "提高", number.call(absf(change)),
				]
				_post(key, Source.SYSTEM, "订阅已恢复", "一粒蛋 CEO", detail, {}, "recovery")
	_sync_recovery(view.get("policy", {}), number)
	return completions


func clear() -> void:
	notices.clear()
	_last_sequence = 0
	_dismissed_recovery_start = -INF
	revision += 1


func dismiss(key: String) -> void:
	var index := _find(key)
	if index < 0:
		return
	if key == "recovery":
		_dismissed_recovery_start = float(notices[index].timer.start)
	notices.remove_at(index)
	revision += 1


func _sync_recovery(policy: Dictionary, number: Callable) -> void:
	if policy.is_empty():
		_remove("recovery")
		_dismissed_recovery_start = -INF
		return
	if float(policy.started) == _dismissed_recovery_start:
		return
	_post("recovery", Source.SYSTEM, "订阅恢复中", "一粒蛋 CEO",
		"仍有 %s 人暂时停付" % number.call(policy.out),
		{"start":policy.started, "end":float(policy.started)+float(policy.seconds)})


func _post(key: String, source: Source, caption: String, title: String, detail: String,
		timer: Dictionary, replaces := "") -> void:
	var notice := {"key":key, "source":source, "caption":caption, "title":title, "detail":detail, "timer":timer}
	var index := _find(key if replaces.is_empty() else replaces)
	if index >= 0:
		if notices[index] == notice: return
		notices[index] = notice
	else:
		notices.append(notice)
	while notices.size() > HISTORY_LIMIT:
		var oldest_finished := notices.find_custom(func(row: Dictionary) -> bool: return row.timer.is_empty())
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

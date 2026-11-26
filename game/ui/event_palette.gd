extends RefCounted

const World = preload("res://core/world_events.gd")
enum Tone { NEWS, OPPORTUNITY, RISK, COMPLETION, WARNING, MIXED }
const ACCENTS := [
	Color("#b1ccdc"), Color("#97e3c4"), Color("#ffb39f"),
	Color("#e5c7f4"), Color("#ffce87"), Color("#bdd0e2"),
]
const CAPTIONS := ["行业", "机会", "风险", "", "预告", "利弊并存"]


static func world_tone(row: Dictionary) -> Tone:
	if row.get("phase", "") == "warning" or row.get("contract_pending", false):
		return Tone.WARNING
	match int(row.get("impact", World.Impact.NEUTRAL)):
		World.Impact.OPPORTUNITY: return Tone.OPPORTUNITY
		World.Impact.RISK: return Tone.RISK
		World.Impact.MIXED: return Tone.MIXED
		_: return Tone.NEWS

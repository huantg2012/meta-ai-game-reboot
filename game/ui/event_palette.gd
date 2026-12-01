extends RefCounted

const World = preload("res://core/world_events.gd")
enum Tone { NEWS, OPPORTUNITY, RISK, COMPLETION, WARNING }
const ACCENTS := [
	Color("#b1ccdc"), Color("#97e3c4"), Color("#ffb39f"),
	Color("#e5c7f4"), Color("#ffce87"),
]
const WORLD_TAGS := {
	Tone.NEWS: {"行业": Tone.NEWS},
	Tone.OPPORTUNITY: {"机会": Tone.OPPORTUNITY},
	Tone.RISK: {"风险": Tone.RISK},
	Tone.WARNING: {"预告": Tone.WARNING},
}


static func world_tags(row: Dictionary, tone: Tone) -> Dictionary:
	if tone != Tone.WARNING: return WORLD_TAGS[tone]
	var status := "待履约" if row.get("contract_pending", false) else "预告"
	var tags := {status: Tone.WARNING}
	if int(row.get("impact", World.Impact.NEUTRAL)) & World.Impact.RISK:
		tags["风险"] = Tone.RISK
	return tags


static func world_tone(row: Dictionary) -> Tone:
	if row.get("phase", "") == "warning" or row.get("contract_pending", false):
		return Tone.WARNING
	match int(row.get("impact", World.Impact.NEUTRAL)):
		World.Impact.OPPORTUNITY: return Tone.NEWS if row.has("transaction") else Tone.OPPORTUNITY
		World.Impact.RISK, World.Impact.MIXED: return Tone.RISK
		_: return Tone.NEWS

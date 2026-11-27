extends RefCounted
## Shared entry timeline for the terrestrial workshop.

const Crowd = preload("res://preview/argus/crowd.gd")
const DECK := 0.27
const RACK := 0.47
const ARRAY := 0.84
const ARCHIVE := 0.71
const LAB := 0.94
const VAULT := 1.10
const TILL := 1.26
const GATE := 1.44
const DROP := 0.32
const CUSTOMERS := 1.93
const REACTION_DELAY := 0.32
const REACTION_DURATION := 1.02
const REACTION_GAP := 0.14
const REACTIONS := [
	"哎？我怎么在天上！", "等等，谁松的手！", "说好的走正门呢？", "我就点了个同意！",
	"下面的，借个地儿！", "等等，鞋要掉了！", "入场还带空投？！", "哎！我脚还没着地！",
]
const COUNTERS := CUSTOMERS + Crowd.ENTRANCE_DURATION
const CONSOLE_REVEAL := COUNTERS + 0.12
const COUNTERS_SETTLED := COUNTERS + 0.80
const READY := COUNTERS + 0.98

static func supports_level(level: int) -> bool:
	return level >= 0 and level < 7

static func lift(age: float, start: float, height: float) -> float:
	var progress := clampf((age-start)/DROP,0.0,1.0)
	return height*(1.0-progress*progress)

static func count_fraction(age: float) -> float:
	return smoothstep(COUNTERS,COUNTERS_SETTLED,age)

static func console_fraction(age: float) -> float:
	return smoothstep(CONSOLE_REVEAL,READY,age)

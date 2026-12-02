extends RefCounted
## Shared entry timeline for the terrestrial workshop.

const Crowd = preload("res://preview/argus/crowd.gd")
const DECK := 0.27
const FOUNDATIONS := 0.32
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
const RACK_INTERVAL := 0.096
const MAX_RACK_HEIGHT := 10.0

static func supports_level(level: int) -> bool:
	return level >= 0 and level < 7

static func lift(age: float, start: float, height: float) -> float:
	var progress := clampf((age-start)/DROP,0.0,1.0)
	return height*(1.0-progress*progress)

static func rack_interval(count: int) -> float:
	var span := lerpf(0.86,2.22,smoothstep(16.0,1200.0,float(count)))
	return minf(RACK_INTERVAL,span/float(maxi(1,count-1)))

static func rack_flight(count: int) -> float:
	return lerpf(DROP,0.53,smoothstep(1.0,72.0,float(count)))

static func rack_height(count: int) -> float:
	return lerpf(5.2,MAX_RACK_HEIGHT,smoothstep(6.0,360.0,float(count)))

static func rack_contact(slot: int, count: int) -> float:
	return RACK+float(slot)*rack_interval(count)+rack_flight(count)

static func rack_prefix(age: float, count: int, flight := 0.0) -> int:
	return clampi(floori((age-RACK-flight+0.000001)/rack_interval(count))+1,0,count)

static func array_start(anchor: int, count: int) -> float:
	return maxf(ARRAY,rack_contact(anchor,count))

static func customer_delay(count: int) -> float:
	return maxf(0.0,rack_contact(maxi(0,count-1),count)+0.54-CUSTOMERS)

static func count_fraction(age: float) -> float:
	return smoothstep(COUNTERS,COUNTERS_SETTLED,age)

static func console_fraction(age: float) -> float:
	return smoothstep(CONSOLE_REVEAL,READY,age)

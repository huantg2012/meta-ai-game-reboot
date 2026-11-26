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
const COUNTERS := CUSTOMERS + maxf(Crowd.NEAR_ARRIVAL_DURATION, Crowd.DISTANT_ARRIVAL_DURATION)
const READY := COUNTERS + 0.68

static func supports_level(level: int) -> bool:
	return level >= 0 and level < 7

static func lift(age: float, start: float, height: float) -> float:
	var progress := clampf((age-start)/DROP,0.0,1.0)
	return height*(1.0-progress*progress)

static func count_fraction(age: float) -> float:
	return smoothstep(COUNTERS,READY,age)

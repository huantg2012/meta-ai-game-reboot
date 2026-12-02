extends RefCounted
## The number of physical modules represented by delivered computing capacity.
const UNITS_PER_PACK := [1,3,8,12,14,16,18,5,6,8]
const INHERITED_UNITS := [1,6,20,48,100,160,230,290,340,400]

static func delivered(amount: float, level: int, pack: float) -> int:
	if amount <= 0.0: return 0
	return maxi(1,roundi(_archive_scale(amount/pack*UNITS_PER_PACK[level])))

static func from_legacy(capacity: float, level: int, pack: float) -> int:
	if capacity <= 0.0: return 0
	var delivered_packs := maxf(0.0,capacity/pack-0.34)
	return INHERITED_UNITS[level]+roundi(_archive_scale(delivered_packs*UNITS_PER_PACK[level]))

# A save from before installations were counted has only an aggregate total.
# Compress the estimate for unusually large stockpiles instead of treating it
# as a record of every historical delivery.
static func _archive_scale(units: float) -> float:
	if units <= 2048.0: return units
	return 2048.0+280.0*log(1.0+(units-2048.0)/280.0)

extends RefCounted
## Permanent, area-budgeted places around the workshop. Buildings can grow
## inside the reserved ellipse without moving an existing procession.
const AXES := Vector2(1.0,0.8)
const BASE_RADIUS := 13.75
const PEAK_BAND := 3
const PEAK_DENSITY := 14.0
const CAPACITY := 17_284
const LANE_ENCODING := 32.0
const WALK_PACE := 1.65
const MAX_GROUND_SPEED := 2.4
var base_radius := BASE_RADIUS
static var bands := PackedByteArray()
static var band_count := 0
var slots: Array[PackedInt32Array] = [PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
var _recycled: Array[int] = []
var _next_slot := 0
var _band_counts := PackedInt32Array()
var outer_band := 0
var framing_band := 0

func _init() -> void:
	if bands.is_empty(): _build_places()
	_band_counts.resize(band_count)

static func _build_places() -> void:
	var capacities: Array[int] = []
	var filled: Array[int] = []
	var supply := 0
	while supply < CAPACITY*1.5:
		var i := capacities.size()
		var radius := BASE_RADIUS+i
		var area := PI*AXES.y*(2.0*radius+1.0)
		var density := PEAK_DENSITY
		if i < PEAK_BAND:
			density *= [0.09,0.36,0.75][i]
		else:
			density /= 1.0+pow(0.078*(i-PEAK_BAND),1.27)
		var count := maxi(1,floori(area*density))
		capacities.append(count)
		filled.append(0)
		supply += count
	band_count = capacities.size()
	# Successive occupancy levels open shoulders around the peak. Continue
	# outward for as many one-metre annuli as the rendered population needs.
	var level := 0
	while bands.size() < CAPACITY:
		level += 1
		for i in capacities.size():
			var opens := maxf(0,PEAK_BAND-i)*0.09+maxf(0,i-PEAK_BAND)*0.17
			var target := floori(capacities[i]*clampf(level*0.035-opens,0.0,1.0))
			var add := mini(target-filled[i],CAPACITY-bands.size())
			for j in add: bands.append(i)
			filled[i] += add

func lane_offset(ordinal: int, seed: float) -> float:
	return bands[ordinal]+0.08+0.84*seed

func position_at(angle: float, offset: float) -> Vector2:
	return Vector2.from_angle(angle)*AXES*(base_radius+offset)

func tangent_length(angle: float, offset: float) -> float:
	var c := cos(angle)
	return (base_radius+offset)*sqrt(1.0-(1.0-AXES.y*AXES.y)*c*c)

func peak_offset(seed: float) -> float:
	return lane_offset(representative_slot(seed),seed)

func representative_slot(seed: float) -> int:
	# A brief overflow arrival joins the current admission front.
	return _recycled.back() if not _recycled.is_empty() else clampi(_next_slot-1-floori(seed*32.0),0,CAPACITY-1)

func assign(counts: PackedInt32Array, reset: bool) -> void:
	if not reset and counts[0] == slots[0].size() and counts[1] == slots[1].size() \
			and counts[2] == slots[2].size() and counts[3] == slots[3].size(): return
	if reset:
		_next_slot = 0
		_recycled.clear()
		_band_counts.fill(0)
		outer_band = 0
		for k in slots.size(): slots[k].clear()
	# Return all vacated places before admitting any growing cohort.
	var released := false
	for k in slots.size():
		var old := slots[k].size()
		if old <= counts[k]: continue
		for i in range(counts[k],old):
			var slot := slots[k][i]
			_band_counts[bands[slot]] -= 1
			_recycled.append(slot)
		slots[k].resize(counts[k])
		released = true
	if released:
		_recycled.sort()
		_recycled.reverse()
	for k in slots.size():
		var old := slots[k].size()
		if old >= counts[k]: continue
		slots[k].resize(counts[k])
		for i in range(old,counts[k]):
			var slot := _next_slot
			if _recycled.is_empty(): _next_slot += 1
			else: slot = _recycled.pop_back()
			slots[k][i] = slot
			_band_counts[bands[slot]] += 1
			outer_band = maxi(outer_band,bands[slot])
	while outer_band > 0 and _band_counts[outer_band] == 0: outer_band -= 1
	# Fit the procession's main body; normal camera padding includes the
	# sparse shoulders without shrinking the central model for a few walkers.
	var tail := floori((_next_slot-_recycled.size())*0.06)
	framing_band = outer_band
	while framing_band > 0 and _band_counts[framing_band] <= tail:
		tail -= _band_counts[framing_band]
		framing_band -= 1

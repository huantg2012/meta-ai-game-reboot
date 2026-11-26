extends RefCounted
## Times whole performances independently of the economy and their rendered actors.

const Corpus := preload("res://data/crowd-salutes.json")
const Salute := preload("res://preview/crowd_salute.gd")
const READ_TIME := 1.85
const PICK_WINDOW := 0.38

var lines: Array[Dictionary] = []
var _time := 0.0
var _pending: Array[Dictionary] = []
var _current: Dictionary = {}
var _pools: Dictionary = {}


func enqueue(level: int, release: bool, variation: float) -> void:
	var model: Dictionary = Corpus.data[level]
	var cues: Array
	if release:
		if model.release.is_empty(): return
		cues = model.release[_take(level, true, model.release.size())]
	else:
		var line: String = model.purchase[_take(level, false, model.purchase.size())]
		cues = [{"text":line, "phase":"jump" if level < 7 else "bow", "speaker":0, "position":""}]
	_pending.append({
		"cues":cues, "variation":variation, "started":_time,
		"slot":0, "actors":{}, "previous":_time, "picked":{},
	})


func _take(level: int, release: bool, count: int) -> int:
	var key := level*2+int(release)
	if release and not _pools.has(key):
		var alternates := range(1,count)
		alternates.shuffle()
		_pools[key] = {"remaining":alternates, "last":0}
		return 0
	var pool: Dictionary = _pools.get(key, {"remaining":[], "last":-1})
	if pool.remaining.is_empty():
		pool.remaining = range(count)
		pool.remaining.shuffle()
		if pool.remaining.back() == pool.last:
			pool.remaining[pool.remaining.size()-1] = pool.remaining[0]
			pool.remaining[0] = pool.last
	pool.last = pool.remaining.pop_back()
	_pools[key] = pool
	return pool.last


func busy() -> bool:
	return not _current.is_empty() or not _pending.is_empty() or not lines.is_empty()


func clear() -> void:
	_pending.clear()
	_current.clear()
	lines.clear()


func elapsed(line: Dictionary) -> float:
	return _time-float(line.born)


func advance(delta: float, place: Callable) -> void:
	_time += delta
	while not lines.is_empty() and elapsed(lines[0]) >= READ_TIME:
		lines.pop_front()
	if _current.is_empty():
		if _pending.is_empty() or not lines.is_empty(): return
		_current = _pending.pop_front()
	var cue: Dictionary = _current.cues[_current.slot]
	var phase: String = cue.phase
	var previous := float(_current.previous)
	var earliest := previous+0.4 if phase == "reply" else (
		maxf(previous+0.16,float(_current.started)+Salute.cue_time(phase)))
	if _time < earliest: return
	if not cue.has("text"):
		_finish_cue()
		return
	if lines.size() >= 2: return
	var actors: Dictionary = _current.actors
	var actor := int(actors.get(cue.speaker,-1))
	var prior_line_visible := actor >= 0 and lines.any(func(line: Dictionary): return line.id == actor)
	var can_skip := _time >= earliest+PICK_WINDOW and not prior_line_visible
	var picked: Dictionary = _current.picked
	if picked.is_empty():
		picked = place.call(cue,actor,actors.values())
		_current.picked = picked
	if picked.is_empty():
		if can_skip: _finish_cue()
		return
	if phase != "reply":
		var motion_time := Salute.cue_time(phase,picked.seeds,_current.variation)
		if _time < float(_current.started)+motion_time: return
	# Sample the chosen actor again at the moment the text leaves their head.
	var line: Dictionary = place.call(cue,picked.id,actors.values())
	if not line.is_empty():
		actors[cue.speaker] = line.id
		line.born = _time
		lines.append(line)
		_finish_cue()
	elif can_skip:
		_finish_cue()
	elif actor < 0:
		_current.picked = {}


func _finish_cue() -> void:
	_current.previous = _time
	_current.slot += 1
	_current.picked = {}
	if _current.slot == _current.cues.size(): _current = {}

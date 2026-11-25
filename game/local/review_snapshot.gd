extends RefCounted
## Read-only heartbeat for the review server in this source checkout.

const DIRECTORY := "res://.godot/review"
const SNAPSHOT := DIRECTORY + "/session.json"

var rules_hash := ""
var _started := Time.get_unix_time_from_system()
var _pid := OS.get_process_id()


func publish(view: Dictionary) -> void:
	if view.is_empty() or not DirAccess.dir_exists_absolute(DIRECTORY):
		return
	var temporary := "%s.%d.tmp" % [SNAPSHOT, _pid]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return
	var job: Dictionary = view["job"]
	var speed: int = view.get("playtest_speed", 1)
	var snapshot := {
		"stage": view["model"]["id"], "model": view["model"]["name"],
		"playtest": view.has("playtest_speed"), "speed": speed,
		"cash": view["cash"], "revenue": view["revenue"], "iq": view["iq"],
		"humans": view["humans"], "pending": view["pending"], "subscribers": view["subscribers"],
		"capacity": view["capacity"], "used": view["used"], "locked": view["locked"], "free": view["free"],
		"paused": view["paused"], "activity": job.get("name", ""),
		"remaining": maxf(0.0, float(job.get("ends", 0.0)) - float(view["time"])),
	}
	file.store_string(JSON.stringify({
		"pid": _pid, "updated": Time.get_unix_time_from_system(), "started": _started,
		"rules_hash": rules_hash, "session": snapshot,
	}, "", false, true))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or DirAccess.rename_absolute(temporary, SNAPSHOT) != OK:
		DirAccess.remove_absolute(temporary)

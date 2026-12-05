extends RefCounted
## Memory-only review session. All commands, admission and elapsed income use the shipping rules.
const TotemLayout = preload("res://preview/totems/totem_layout.gd")
const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")

var catalog: Catalog
var economy: Economy
var checkpoints: Dictionary
var _visited: Dictionary = {}


func open() -> bool:
	catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")),
		TotemLayout.imported_ids(),TotemLayout.imported_stage_limits(), TotemLayout.imported_core_counts())
	var document = JSON.parse_string(FileAccess.get_file_as_string("res://data/playtest-checkpoints.json"))
	if catalog == null or not document is Dictionary or document.get("ruleset") != catalog.ruleset:
		return false
	checkpoints = document["presets"]["release"]
	return visit(0)


func visit(level: int) -> bool:
	if level < 0 or level >= catalog.stages.size():
		return false
	if economy != null:
		_visited[int(economy.snapshot().level)] = economy.export_state()
	var next := Economy.new(catalog)
	var id: String = catalog.stages[level].id
	if not next.restore(_visited.get(level, checkpoints[id])):
		return false
	economy = next
	if not _visited.has(level):
		# Stage these three shots through regular purchases. The player operates the next transaction.
		if level == 0:
			_prepare("market")
		elif level == 5:
			for key in ["rack", "rack", "agent1"]:
				_prepare(key)
			_wait_for("agent2")
		elif level == 9:
			for i in 32:
				var state := economy.snapshot()
				if state.agents[3].count > 0 and state.free >= state.agents[4].load:
					break
				_prepare("stellar")
			_wait_for("agent5")
	return true


func _wait_for(key: String) -> Dictionary:
	var state := economy.view()
	for item: Dictionary in state.purchases:
		if str(item.id).get_slice("/", 2) == key:
			if item.reason == "cash" and state.revenue > 0:
				economy.advance(ceilf((item.cash - state.cash) * 60.0 / state.revenue) + 1)
			return item
	return {}


func _prepare(key: String) -> void:
	var item := _wait_for(key)
	if not item.is_empty():
		var result := submit({"type":"purchase", "id":item.id})
		assert(result.ok, "Invalid staged review purchase: " + str(item.id))


func query() -> Dictionary:
	return economy.view()


func model_list() -> Array:
	var models:Array=[]
	for stage:Dictionary in catalog.stages:
		models.append({"name":stage.name,"gloss":stage.meaning.gloss})
	return models


func submit(request: Dictionary) -> Dictionary:
	return economy.command(request)


func advance(seconds: float) -> void:
	economy.advance(seconds)

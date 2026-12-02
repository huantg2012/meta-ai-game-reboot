extends SceneTree
## Late-generation fleets use the same purchases and sockets as the 3D workshop.
const Fleet = preload("res://preview/orbital_installations.gd")
const Layout = preload("res://preview/totems/totem_layout.gd")
const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")
const Fixture = preload("res://tests/totem_model_fixture.gd")
var failures: Array[String] = []

func _initialize() -> void:
	_verify.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)

func _verify() -> void:
	var scratch := DirAccess.create_temp("orbital-totem")
	var template := Fixture.mount(scratch)
	if template.is_empty() or not Layout.imported_ids().has(Fixture.ID):
		push_error("Could not load the baked model")
		quit(1)
		return
	var id: String = template.id
	var catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")),Layout.imported_ids())
	var saves = JSON.parse_string(FileAccess.get_file_as_string("res://data/playtest-checkpoints.json"))
	for stage in range(8,11):
		var code := "L%d" % stage
		var save: Dictionary = saves.presets.release[code].duplicate(true)
		var core := Layout.core_count(id)
		save.state.cash = 1.0e34
		save.state.compute_installations = core
		var game := Economy.new(catalog)
		_check(game.restore(save),code+" loads")
		var fleet := Fleet.new()
		root.add_child(fleet)
		fleet.apply(game.view())
		var prefix := code+" "+str(id)+" "
		_check(fleet.count == core-Fleet.FOREGROUND[stage-8],prefix+"legacy banks and extra fleet account for each unit")
		_check(game.command({"type":"buy_totem","id":id}).ok and game.command({"type":"activate_totem","id":id}).ok,prefix+"purchase and activate")
		fleet.apply(game.view())
		_check(fleet.count == core and not fleet.sky.has(1),prefix+"existing hardware reforms from the scene")
		fleet.advance(5.0,Vector2.ONE)
		_check(fleet.moving_from == core and fleet.multimesh.visible_instance_count == core,prefix+"all equipment seated")
		var outer_socket: Vector2 = (fleet.positions[core-1].origin - Fleet.TOTEM_BASE) / fleet.zoom
		_check(game.command({"type":"purchase","id":code+"/BUY/rack"}).ok,prefix+"standard hardware order")
		var next := int(game.view().compute_installations)
		fleet.apply(game.view())
		_check(fleet.count == next and next > core and fleet.moving_from == core,prefix+"only the new order is airborne")
		_check(((fleet.positions[core-1].origin - Fleet.TOTEM_BASE) / fleet.zoom).is_equal_approx(outer_socket),prefix+"previous sockets stay in place")
		for index in range(core,next):
			_check(fleet.sky[index] and fleet.origins[index].origin.y < -10,prefix+"starts beyond upper edge")
			_check(index == core or fleet.starts[index] > fleet.starts[index-1],prefix+"individual launch times")
		fleet.advance(4.0,Vector2.ONE)
		var stable: Array = fleet.positions.duplicate()
		fleet.free()
		var restored := Economy.new(catalog)
		_check(restored.restore(game.export_state()),prefix+"restore purchased expansion")
		fleet = Fleet.new()
		root.add_child(fleet)
		fleet.apply(restored.view())
		_check(fleet.count == next and not fleet.sky.has(0),prefix+"re-entry rebuilds all equipment from the sky")
		fleet.advance(5.0,Vector2.ONE)
		_check(stable == fleet.positions,prefix+"same formation after reload")
		var inactive: Dictionary = restored.view().duplicate()
		inactive.active_totem = ""
		fleet.apply(inactive)
		_check(fleet.totem.is_empty() and fleet.count == next-Fleet.FOREGROUND[stage-8],prefix+"restores the ordinary fleet")
		fleet.free()
		_check_eye(stage-1)
	for problem in failures: printerr(problem)
	print("Orbital totem checks: ",failures.size()," failure(s).")
	quit(0 if failures.is_empty() else 1)

func _check_eye(level: int) -> void:
	var fleet := Fleet.new()
	root.add_child(fleet)
	var view := {"level":level,"active_totem":"eye","compute_installations":120,
		"capacity":1000.0,"used":240.0,"locked":0.0}
	var prefix := "L%02d eye " % (level+1)
	fleet.apply(view)
	_check(fleet.totem == "eye" and fleet.material != null,prefix+"uses the active eye finish on entry")
	if fleet.material == null:
		fleet.free()
		return
	fleet.advance(5.0,Vector2(0.24,0.24))
	_check(fleet.moving_from == 120,prefix+"seats the opening delivery")
	var poses := fleet.positions.duplicate()
	view.locked = 360.0
	fleet.apply(view)
	var load: Vector2 = fleet.material.get_shader_parameter("load_fractions")
	_check(load.is_equal_approx(Vector2(0.24,0.60)) and fleet.positions == poses and fleet.moving_from == 120,
		prefix+"starting research recolors seated hardware without scheduling a delivery")
	_check(not fleet.advance(0.02,load),prefix+"a settled, steady load needs no per-frame upload")
	view.compute_installations = 132
	fleet.apply(view)
	_check(fleet.moving_from == 120 and fleet.sky[131] == 1,prefix+"allocating a larger buffer appends airborne units")
	var allocated: Vector2 = fleet.material.get_shader_parameter("load_fractions")
	_check(allocated.is_equal_approx(load),prefix+"expanding preserves active load")
	fleet.advance(5.0,load)
	view.used = 0.0
	view.locked = 0.0
	fleet.apply(view)
	var empty: Vector2 = fleet.material.get_shader_parameter("load_fractions")
	_check(empty == Vector2.ZERO and fleet.moving_from == 132,prefix+"the last service and research lights extinguish in place")
	view.active_totem = ""
	fleet.apply(view)
	_check(fleet.material == null,prefix+"returns to the native foreground lighting")
	fleet.free()

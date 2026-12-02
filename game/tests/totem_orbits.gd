extends SceneTree
## Late-generation fleets use the same purchases and sockets as the 3D workshop.
const Fleet = preload("res://preview/orbital_installations.gd")
const Layout = preload("res://preview/totems/totem_layout.gd")
const Catalog = preload("res://core/catalog.gd")
const Economy = preload("res://core/economy.gd")
var failures: Array[String] = []

func _initialize() -> void:
	_verify.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)

func _verify() -> void:
	var catalog = Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string("res://data/round-02.json")))
	var saves = JSON.parse_string(FileAccess.get_file_as_string("res://data/playtest-checkpoints.json"))
	for stage in range(8,11):
		for id in ["eye","black_hole"]:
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
			var canthus_before: Vector2 = fleet.positions[core-1].origin
			_check(game.command({"type":"purchase","id":code+"/BUY/rack"}).ok,prefix+"standard hardware order")
			var next := int(game.view().compute_installations)
			fleet.apply(game.view())
			_check(fleet.count == next and next > core and fleet.moving_from == core,prefix+"only the new order is airborne")
			_check(fleet.positions[core-1].origin.is_equal_approx(canthus_before),prefix+"previous sockets stay in place")
			for index in range(core,next):
				_check(fleet.sky[index] and fleet.origins[index].origin.y < -10,prefix+"starts beyond upper edge")
				_check(index == core or fleet.starts[index] > fleet.starts[index-1],prefix+"individual launch times")
				_check(fleet.positions[index].origin.x > Fleet.TOTEM_BASE.x,prefix+"first order extends right rim")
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
			var other := "black_hole" if id == "eye" else "eye"
			restored.advance(480)
			_check(restored.command({"type":"buy_totem","id":other}).ok and restored.command({"type":"activate_totem","id":other}).ok,prefix+"switch after cooldown")
			fleet.apply(restored.view())
			_check(not fleet.sky.has(1) and fleet.count == next and fleet.totem == other,prefix+"reform every existing unit once")
			fleet.free()
	for problem in failures: printerr(problem)
	print("Orbital totem checks: ",failures.size()," failure(s).")
	quit(0 if failures.is_empty() else 1)

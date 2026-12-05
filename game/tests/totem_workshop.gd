extends SceneTree
## Exercise imported and procedural monuments through the L04 menu and order sheet.
const Game = preload("res://ui/main.tscn")
const Session = preload("res://local/session.gd")
const Store = preload("res://local/save_store.gd")
const Layout = preload("res://preview/totems/totem_layout.gd")
const RackLayout = preload("res://preview/argus/rack_layout.gd")
const Fixture = preload("res://tests/totem_model_fixture.gd")
var errors: Array[String] = []

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok: errors.append(message)

func _construction_gauge() -> void:
	var gauge := preload("res://ui/totem_construction.gd").new()
	var row := {"id":"penguin","name":"企鹅帝国","active":true,"core_target":2400,"strength":1.0}
	for sample: Array in [[2399,"99%","主体构建"], [2400,"100%","主体落成"], [2401,"100%","图腾扩建"], [3600,"150%","图腾扩建"]]:
		gauge.present(row, sample[0])
		check(gauge._percent == sample[1] and gauge._phase == sample[2],
			"whole percentages and construction phase at %d installations" % sample[0])
	gauge.free()

func run() -> void:
	_construction_gauge()
	var scratch := DirAccess.create_temp("totem-workshop")
	var shipped: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/totems/penguin.json"))
	if Layout.valid_template(shipped,"penguin"):
		_solid_penguin(shipped)
		_company("penguin",scratch.get_current_dir().path_join("shipped-penguin"),shipped)
		_project_delivery(scratch.get_current_dir().path_join("penguin-project"))
	else:
		check(false,"Could not load the shipped penguin")
	var template := Fixture.mount(scratch)
	Layout.layouts.erase(Fixture.ID)
	if template.is_empty() or not Layout.imported_ids().has(Fixture.ID):
		check(false,"Could not load the baked model")
	else:
		_company(template.id,scratch.get_current_dir().path_join("company"),template)
	_company("eye",scratch.get_current_dir().path_join("eye"))
	_cube_and_cathedral(scratch.get_current_dir().path_join("cathedral"))
	await _worship_menu(scratch.get_current_dir().path_join("worship-menu"))
	for error in errors: push_error(error)
	print("Totem construction: %d failure(s)" % errors.size())
	quit(0 if errors.is_empty() else 1)

func _worship_menu(save: String) -> void:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/playtest-checkpoints.json")).presets.expanded.L4
	doc.state.cash = 100_000_000.0
	doc.state.owned_totems = {"eye":true}
	doc.state.active_totem = "eye"
	doc.state.totem_switch_at = 480.0
	var rules: Session.Catalog = Session.Catalog.from_document(JSON.parse_string(FileAccess.get_file_as_string(Session.DATA_PATH)))
	var events := Session.WorldEvents.load_data()
	var company := Session.Economy.new(rules, 0.0, events)
	check(company.restore(doc), "restore the L04 fixture before recording its event")
	company._world.start(events.open_weights, company._state.time)
	if Store.new(save).save(company.export_state(),Time.get_unix_time_from_system()) != OK:
		check(false,"could not save the worship menu fixture")
		return
	var main := Game.instantiate()
	main.save_path = save
	root.add_child(main)
	main._menu_action("continue")
	var desk = main._desk
	if desk == null:
		check(false,"could not open the worship menu fixture")
		main.free()
		return
	desk.set_process(false)
	var totem = desk.totem_effects
	var timed = desk.world_effects
	check(totem.visible and timed.visible and not totem.is_visible_in_tree() and not timed.is_visible_in_tree(),
		"the loaded effects are populated but hidden on the first workshop frame")
	var saw_slide := false
	var synchronized := true
	for i in 350:
		if not desk.company_starting(): break
		desk._advance_company_setup(1.0/24.0)
		synchronized = synchronized and (totem.is_visible_in_tree() == desk.order_scroll.visible) \
			and (timed.is_visible_in_tree() == desk.order_scroll.visible)
		if desk.company_starting() and desk.order_scroll.visible:
			saw_slide = true
			var slide: float = desk.order_scroll.position.x - desk.shop_area.position.x - desk.ORDER_INSET.x
			synchronized = synchronized and is_equal_approx(slide,desk.effect_layer.position.x)
	check(saw_slide and synchronized and desk.effect_layer.position == Vector2.ZERO and desk.effect_layer.modulate.a == 1.0,
		"both groups enter with the purchase drawer and settle at the workshop edge")
	main._session.set_paused(true)
	desk._refresh()
	desk.buttons.totems.pressed.emit()
	var menu = desk.totem_menu
	await process_frame
	await process_frame
	var buffs = desk.totem_effects
	check(buffs.visible and buffs.get_child_count() == 4 and desk.scene_area.encloses(buffs.get_rect()),
		"active save restores the effect badges inside the workshop")
	check(buffs.get_node("research_price").beneficial and not buffs.get_node("research_lock").beneficial
		and buffs.get_node("research_lock").tooltip_text == "全知之瞳 · 减益\n普通研究开工锁定算力提高 25%",
		"badges distinguish lower costs from higher locks and report the active modifier")
	var panel: Rect2 = menu._panel.get_global_rect()
	check(panel.size == menu.PANEL_SIZE,"worship dialog uses a fixed-size frame")
	check(menu._statuses.eye.text == "已激活" and menu._statuses.penguin.text == "余额不足"
		and menu._statuses.twin_towers.text == "待开放" and menu._statuses.cathedral.text == "等级不足",
		"each ownership, availability and lock state has a visible label")
	check(menu._window.player.stream == menu._window.VIEWS.eye.near,"owned eye opens at the fogged low angle")
	for id in ["penguin","twin_towers","cathedral","eye"]:
		menu._buttons[id].pressed.emit()
		await process_frame
		check(menu._panel.get_global_rect() == panel,"selection cannot resize or move the worship dialog")
		if id == "twin_towers":
			menu._action.pressed.emit()
			check(menu._action.disabled and menu._window.player.stream == menu._window.VIEWS.twin_towers.wide,
				"the provisional towers remain a locked silhouette")
	menu._action.pressed.emit()
	await process_frame
	check(menu._action.text == "确认关闭" and menu._panel.get_global_rect() == panel,
		"the confirmation fits the same panel")
	menu._action.pressed.emit()
	check(not menu.visible and desk.live.active_totem == "" and desk.argus.active_totem == "",
		"confirming closure returns the company to ordinary placement")
	check(not buffs.visible and buffs.get_child_count() == 0,"deactivation clears every effect badge")
	check(menu._window.player.stream == null,"closing the menu releases the showcase stream")
	desk.buttons.totems.pressed.emit()
	check(menu._statuses.eye.text == "已购买" and menu._action.disabled,
		"closed totem stays owned and shows the remaining cooldown")
	menu.dismiss()
	_world_effect_badges(main._session._economy, desk)
	main.free()


func _world_effect_badges(company, desk) -> void:
	var world = company._world
	desk._refresh()
	var strip = desk.world_effects
	var badges: Array = strip._badges.values()
	check(strip.visible and badges.size() == 2, "one active event can grant both a benefit and a penalty")
	if badges.size() != 2: return
	var income = badges[0]
	var coupon = badges[1]
	var deadline: float = world.term("human_revenue", ["revenue"]).until
	var tip = income._make_custom_tooltip(income.tooltip_text)
	check(not income.beneficial and coupon.beneficial and "人类订阅收入降低 6%" in tip.description.text
		and "开放权重免登记" in tip.description.text and ("剩余 " + world.Text.clock(deadline - desk.live.time)) in tip.description.text,
		"event tooltip names the source, active effect, and term deadline")
	company.advance(2, false)
	desk._refresh()
	check(("剩余 " + world.Text.clock(deadline - desk.live.time)) in tip.description.text, "open tooltip follows game time without a second hover")
	tip.free()
	world.use_term(world.term("price", ["engine"]))
	desk._refresh()
	check(strip._badges.values() == [income], "using the last discount removes only its own badge")
	company.advance(600, false)
	desk._refresh()
	check(not strip.visible, "an expired modifier leaves no event badge")


func _solid_penguin(template: Dictionary) -> void:
	var spans: Dictionary[Vector2i,Vector2i] = {}
	var origin := Layout.ORIGIN + Vector3.UP*float(template.offset_y)
	var inverse := Layout.FRAME.transposed()
	var previous_row := 0
	var core := Layout.core_count("penguin")
	for index in 6400:
		var local := inverse*(Layout.socket("penguin",index).origin-origin)
		var cell := Vector3i((local/Layout.PITCH).round())
		var column := Vector2i(cell.x,cell.y)
		var span: Vector2i = spans.get(column,Vector2i(cell.z,cell.z))
		if cell.z < span.x-1 or cell.z > span.y+1 or (index < core and cell.y < previous_row):
			check(false,"penguin construction opens a gap at device %d" % (index+1))
			return
		spans[column] = Vector2i(mini(span.x,cell.z),maxi(span.y,cell.z))
		previous_row = cell.y
		if index+1 == core:
			var center := spans[Vector2i(0,11)]
			check(center.x < 0 and center.y > 0,"the complete penguin fills its central volume")
			for row in [6,9,11,13,16]:
				var middle := spans[Vector2i(0,row)]
				var left := spans[Vector2i(-4,row)]
				var right := spans[Vector2i(4,row)]
				check(middle.x < mini(left.x,right.x),"penguin rear rounds toward the center at row %d" % row)


func _cube_and_cathedral(save: String) -> void:
	var cube := RackLayout.new()
	cube.ensure(400)
	var installed := cube.cells.slice(0,400)
	cube.ensure(2_400)
	check(cube.cells.slice(0,400) == installed,"extending the cube keeps every existing berth")
	var seen := {}
	var low := cube.cells[0]
	var high := low
	var supported := true
	for cell in cube.cells.slice(0,2_400):
		supported = supported and (cell.y == 0 or seen.has(cell-Vector3i.UP))
		seen[cell] = true
		low = low.min(cell)
		high = high.max(cell)
	var span := Vector3(high-low+Vector3i.ONE)*RackLayout.PITCH
	check(supported and seen.size() == 2_400 and span[span.max_axis_index()]-span[span.min_axis_index()] <= 3.0,
		"the mature cube is compact with supported and distinct berths")
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/playtest-checkpoints.json")).presets.expanded.L7
	doc.state.compute_installations = 2_400
	doc.state.capacity = 2_400*5_600_000_000.0/11.0
	doc.state.cash = 100_000_000_000_000.0
	if Store.new(save).save(doc,Time.get_unix_time_from_system()) != OK:
		check(false,"could not save the cathedral fixture")
		return
	var main := Game.instantiate()
	main.save_path = save
	root.add_child(main)
	main._menu_action("continue")
	var desk = main._desk
	if desk == null:
		check(false,"could not open the cathedral fixture")
		main.free()
		return
	desk.set_process(false)
	for i in 350:
		if not desk.company_starting(): break
		desk._advance_company_setup(1.0/24.0)
	main._session.set_paused(true)
	desk._refresh()
	var yard = desk.argus
	check(yard._seated_count() == 2_400 and yard._rack_position(2399) == RackLayout.position(cube.cells[2399]),
		"the unactivated L07 company seats all machines in the cube")
	var device: Mesh = yard.settled_racks.multimesh.mesh
	desk.buttons.totems.pressed.emit()
	var menu = desk.totem_menu
	menu._buttons.cathedral.pressed.emit()
	for i in 4: menu._action.pressed.emit()
	check(yard.active_totem == "cathedral" and yard.ground_camera.active and not yard.reform_sources.is_empty(),
		"the main-scene purchase and activation reform the cube and descend to the ground")
	for i in 90: desk._advance_argus(1.0/30.0)
	check(yard.occupied_footings.get(Vector2i(-2,4)) == 28 and yard.occupied_footings.get(Vector2i(5,4)) == 28
		and yard.settled_racks.multimesh.mesh == device and yard.array_structure.visible,
		"the church reproduces both original spires and the native hardware")
	var ceremony = desk.dedication
	check(ceremony.playing() and ceremony._spires != null and ceremony._halo == null
		and ceremony.sound() == ceremony.BELLS,"cathedral starts its own two-bell performance")
	if ceremony._spires != null:
		for i in 2:
			var top := Vector3i(-2 if i == 0 else 5,27,4)
			check(ceremony._spires.peaks[i].is_equal_approx(RackLayout.position(top)+Vector3.UP*Layout.MACHINE.size.y),
				"the bell lights the topmost actual machine of spire %d" % i)
			check(ceremony._spires.emitters[i].position.is_equal_approx(ceremony._spires.peaks[i]),
				"each resonance wave expands from its own spire")
		var spires = ceremony._spires
		spires.pose(spires.STRIKES[0],yard.camera)
		check(spires.emitters[0].visible and not spires.emitters[1].visible,"the low bell emits first")
		spires.pose(spires.STRIKES[1],yard.camera)
		check(spires.emitters[0].visible and spires.emitters[1].visible,"both wave trains overlap at the second strike")
		spires.pose(ceremony.age,yard.camera)
	var before: Vector3 = yard._rack_position(2399)
	var index := 0
	while index < desk.current_order_count and desk.rows[index].id != "L7/BUY/rack": index += 1
	desk._order(index)
	for i in 110: desk._advance_argus(1.0/30.0)
	check(yard._seated_count() == 2411 and yard._rack_position(2399) == before,
		"the cathedral receives a normal order without moving its existing core")
	main.free()


func _project_delivery(save: String) -> void:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/playtest-checkpoints.json")).presets.expanded.L6
	var stock := Layout.core_count("penguin")
	doc.state.compute_installations = stock
	doc.state.capacity = stock*80_000_000.0
	doc.state.cash = 10_000_000_000_000.0
	doc.state.owned_totems = {"penguin":true}
	doc.state.active_totem = "penguin"
	doc.state.totem_switch_at = 0.0
	if Store.new(save).save(doc,Time.get_unix_time_from_system()) != OK:
		check(false,"could not save the L06 project fixture")
		return
	var main := Game.instantiate()
	main.save_path = save
	root.add_child(main)
	main._menu_action("continue")
	var desk = main._desk
	if desk == null:
		check(false,"could not open the L06 project fixture")
		main.free()
		return
	desk.set_process(false)
	for i in 350:
		if not desk.company_starting(): break
		desk._advance_company_setup(1.0/24.0)
	main._session.set_paused(true)
	desk._refresh()
	var yard = desk.argus
	var index := 0
	while index < desk.current_order_count and desk.rows[index].id != "L6/BUY/penguin_works": index += 1
	desk._order(index)
	var airborne := {}
	for frame in 1320:
		desk._advance_argus(1.0/60.0)
		for drop in yard.rack_drops:
			if drop.launch_captured: airborne[drop.slot] = true
		if yard._seated_count() == stock+400: break
	check(desk.live.compute_installations == stock+400 and airborne.size() == 400 and yard._seated_count() == stock+400,
		"all 400 machines fly through the bounded pool and settle in the L06 workshop")
	main.free()

func _company(id: String, save: String, template := {}) -> void:
	var core := Layout.core_count(id)
	var eye_origins: Array = []
	if id == "eye":
		var reference: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../design/presentation/totems/eye-hover/l04-sockets.json"))
		eye_origins = reference.slot_origins_xyz
		check(core == 220,"eye core size")
	else:
		check(core == template.sockets.size(), "Every baked body socket is loaded")
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/playtest-checkpoints.json")).presets.expanded.L4
	doc.state.compute_installations = core
	if template.get("scarf_folds",false):
		doc.state.capacity = core * 412500.0
		check(core == 2400,"penguin core size")
	doc.state.cash = 80000000000.0
	if Store.new(save).save(doc,Time.get_unix_time_from_system()) != OK:
		check(false,"Could not create isolated L04 fixture")
		return
	var main := Game.instantiate()
	main.save_path = save
	root.add_child(main)
	main._menu_action("continue")
	var desk = main._desk
	if desk == null:
		check(false,"Could not open L04")
		main.free()
		return
	desk.set_process(false)
	for i in 270:
		if not desk.company_starting(): break
		desk._advance_company_setup(1.0/24.0)
	main._session.set_paused(true)
	desk._refresh()
	var yard = desk.argus
	check(yard.active_slots == core and desk.live.active_totem == "",id+" initial stock")
	var cylinder: Mesh = yard.towers[0].mesh
	check(yard.settled_racks.multimesh.mesh == cylinder,id+" ordinary workshop uses the original cylinder for its batch")
	desk.buttons.totems.pressed.emit()
	var menu = desk.totem_menu
	check(menu._buttons.has(id) and menu._buttons.has("twin_towers"),"totem catalog in the main scene")
	menu._buttons[id].pressed.emit()
	var wallet: float = desk.live.cash
	var price: float = menu._row().cash
	check(not menu._action.disabled,id+" purchase offered in L04")
	menu._action.pressed.emit()
	check(menu._window.player.stream == menu._window.VIEWS[id].wide,id+" purchase quote holds the distant view")
	menu._back.pressed.emit()
	check(desk.live.cash == wallet and menu._window.player.stream == menu._window.VIEWS[id].wide,
		id+" cancelling payment leaves the showcase and wallet untouched")
	for i in 2: menu._action.pressed.emit()
	check(desk.live.cash == wallet-price and desk.live.active_totem == "" and menu._row().owned,id+" charged and owned")
	desk._refresh()
	check(not desk.totem_effects.visible,id+" purchase alone grants no HUD effects")
	check(menu._window.player.stream == menu._window.VIEWS[id].approach,id+" the approach survives a live refresh")
	menu._buttons.twin_towers.pressed.emit()
	menu._buttons[id].pressed.emit()
	check(menu._window.player.stream == menu._window.VIEWS[id].near,id+" reselecting a purchase restores its low angle")
	for i in 2: menu._action.pressed.emit()
	check(desk.live.active_totem == id and not menu.visible and desk.totem_effects.get_child_count() == 4,id+" activation")
	check(yard.ground_camera.active and yard.camera.position.y > yard.ground_camera.position.y,
		id+" activation starts a descent from the overview")
	var ring_at_activation: float = yard._procession_outer_radius()
	for i in 76:
		desk._advance_argus(1.0/24)
	check(desk.dedication.playing() and desk.dedication.id == id, id+" dedication follows reformation")
	if id == "penguin":
		check(desk.dedication._scarf != null and desk.dedication._halo == null
			and desk.dedication.sound() == desk.dedication.CLASP, "the sash has its own geometry and clasp")
		if desk.dedication._scarf != null:
			check(desk.dedication._scarf.berth.is_equal_approx(Layout.socket(id,core).origin+Vector3.UP*Layout.MACHINE.size.y),
				"the seam ends at the first actual expansion berth")
	elif id == "eye":
		check(desk.dedication._halo != null and desk.dedication.sound() == desk.dedication.CHIME,
			"the eye keeps its aureole and original chime")
	_check_ground_camera(desk,id,ring_at_activation)
	check(yard._seated_count() == core,id+" completed core")
	var original := PackedVector3Array()
	for i in core:
		var berth: Vector3 = yard._rack_position(i)
		original.append(berth)
	var order_index := -1
	for i in desk.current_order_count:
		if desk.rows[i].id == "L4/BUY/rack": order_index = i
	if order_index < 0:
		check(false,id+" missing capacity order")
		main.free()
		return
	desk._order(order_index)
	const delta := 4
	var total := core+delta
	check(yard.active_slots == total and desk.live.compute_installations == total,id+" delivered count")
	check(yard.rack_drops.size() == delta,id+" individual flight count")
	var launches := {}
	var arrivals := {}
	var in_view := {}
	var distinct := {}
	for cue in yard.rack_drops:
		launches[cue.at] = true
		var at: Vector3 = yard._rack_position(cue.slot)
		distinct[at] = true
		var flight = yard._flight_rack(cue.slot).material_override
		if id == "eye":
			check(flight.get_shader_parameter("eye_rank") == float(yard.eye_ranks[cue.slot]),"airborne rack uses the new socket's rank")
		var expected: Vector3
		if id == "eye":
			var xyz: Array = eye_origins[cue.slot]
			expected = Vector3(xyz[0],xyz[1],xyz[2])
		elif template.get("scarf_folds",false):
			expected = Layout.socket(id,cue.slot).origin
			var local := Layout.FRAME.transposed()*(expected-Layout.ORIGIN)
			check(local.x < 0.0,"penguin additions join the scarf on the left of the body")
		else:
			var offset: int = cue.slot - core
			var section: Array = template.extension[offset % template.extension.size()]
			var step: Array = template.step
			var repeats: int = offset / template.extension.size()
			var cell := Vector3(section[0],section[1],section[2]) + Vector3(step[0],step[1],step[2]) * repeats
			expected = Layout.ORIGIN + Layout.FRAME * (cell*Layout.PITCH) + Vector3.UP * float(template.get("offset_y",0.0))
		check(at.is_equal_approx(expected) and not original.has(at),id+" purchased machine uses its growth socket")
	check(launches.size() == delta and distinct.size() == delta,id+" disjoint sockets and departure times")
	for frame in 108:
		desk._advance_argus(1.0/24)
		for cue in yard.rack_drops:
			var machine: MeshInstance3D = yard._flight_rack(cue.slot)
			if not machine.visible or not cue.launch_captured: continue
			if not arrivals.has(cue.slot):
				var launch: Vector3 = yard._rack_position(cue.slot)+cue.offset
				var below_top := -INF
				for corner in 8:
					var at: Vector3 = launch + machine.basis * machine.get_aabb().get_endpoint(corner)
					below_top = maxf(below_top,yard.camera.unproject_position(yard.to_global(at)).y)
				check(below_top < 0,id+" entire machine spawns above viewport "+str(cue.slot))
				arrivals[cue.slot] = true
			var pixel: Vector2 = yard.camera.unproject_position(machine.global_position)
			if Rect2(Vector2.ZERO,Vector2(yard.render_size)).has_point(pixel) and (machine.position-yard._rack_position(cue.slot)).y > 2:
				in_view[cue.slot] = true
	check(arrivals.size() == delta and in_view.size() == delta,id+" all machines cross into view in flight")
	check(yard.rack_drops.is_empty() and yard._seated_count() == total,id+" all deliveries land")
	for i in core: check(original[i] == yard._rack_position(i),id+" stable socket "+str(i))
	for i in range(core,total):
		var pos: Vector2 = yard.camera.unproject_position(yard.to_global(yard._rack_position(i)))
		check(Rect2(Vector2.ZERO,Vector2(yard.render_size)).has_point(pos),id+" on-screen landing "+str(i))
	if id == "eye":
		check(yard.eye_ranks.size() == total and yard.eye_ranks == Layout.eye_load_ranks(total),
			"the new order recomputes load ranks for all installed sockets")
		for i in total:
			var xyz: Array = eye_origins[i]
			check(yard._rack_position(i) == Vector3(xyz[0],xyz[1],xyz[2]),"eye matches the approved L04 socket "+str(i))
	elif template.get("scarf_folds",false):
		var ports := {}
		for i in core+template.extension.size()*3: ports[Layout.socket(id,i).origin] = true
		check(ports.size() == core+template.extension.size()*3,"three scarf sections never overlap the body or each other")
		if DisplayServer.get_name() != "headless":
			var batch: MultiMesh = yard.settled_racks.multimesh
			var material: ShaderMaterial = yard.settled_racks.material_override
			check(batch.get_instance_color(total-1-int(yard.INDIVIDUAL_RACKS)).is_equal_approx(Color.WHITE)
				and material.get_shader_parameter("mount_scale") == Vector3.ONE,"penguin keeps the original cylinder finish and size")
	_formation_lamps(yard)
	var last_at: Vector3 = yard._rack_position(total-1)
	if id == "eye":
		for layout: String in ["eye",""]:
			var large: Dictionary = yard.state.duplicate()
			large.compute_installations = 2_400
			large.active_totem = layout
			yard.clear()
			yard.apply(large)
			check(yard._seated_count() == 2_400 and yard.settled_racks.multimesh.mesh == cylinder,
				"2,400 seated L04 cylinders keep their original mesh in layout '%s'" % layout)
			if layout == "eye": _eye_priorities(yard)
	main.free()
	var resume := Game.instantiate()
	resume.save_path = save
	root.add_child(resume)
	resume._menu_action("continue")
	check(resume._desk.live.active_totem == id and resume._desk.argus.active_slots == total,id+" reload")
	check(not resume._desk.argus.ground_camera.active,id+" loading a saved totem defaults to overview")
	check(resume._desk.argus._rack_position(total-1) == last_at,id+" reload final socket")
	resume.free()
	print("L04 %s: %d -> %d; %d offscreen starts; %d visible flights; %d distinct berths" % [id,core,total,arrivals.size(),in_view.size(),distinct.size()])

func _check_ground_camera(desk, id: String, ring_at_activation: float) -> void:
	var yard = desk.argus
	var camera: Camera3D = yard.camera
	var at := camera.position
	var average_user: float = (yard.Crowd.NEAR_MIN_SCALE+yard.Crowd.NEAR_MAX_SCALE)*0.5
	check(is_equal_approx(at.y-yard.Crowd.FLOOR,average_user*3.0),id+" ground camera starts three users above ground")
	var local: Vector3 = Layout.FRAME.transposed()*(at-yard.rack_bounds.get_center())
	check(local.x > 0.0 and local.z > 0.0,id+" starts in front of and to the right of the totem")
	var radius: float = (Vector2(at.x,at.z)/yard.Crowd.Orbits.AXES).length()
	check(is_equal_approx(radius,ring_at_activation+0.5),id+" starts at the outside of the procession")
	var ahead := -camera.transform.basis.z
	yard.drag(Vector2(32,-30))
	for i in 10: yard.advance(0.05,-1.0,0.0,0.6,Vector2(0,-1))
	check(is_equal_approx(camera.position.y,at.y) and camera.position.distance_to(at) > 1.0
		and not ahead.is_equal_approx(-camera.transform.basis.z),id+" walking and aiming preserve the same elevation")
	yard.zoom(1.0)
	yard.advance(0.05)
	check(is_equal_approx(camera.position.y,at.y),id+" zoom cannot lift the ground camera")
	var ground_pose := camera.transform
	var toggle := InputEventKey.new()
	toggle.keycode = KEY_0
	toggle.pressed = true
	desk.get_viewport().push_input(toggle,true)
	check(not yard.ground_camera.active,id+" pressing zero switches back to overview")
	for i in 30: desk._advance_argus(1.0/24.0)
	check(is_equal_approx(camera.fov,yard.OrbitCamera.FOV) and camera.position.y > at.y+1.0,
		id+" overview lens and elevation return")
	yard.drag(Vector2(76,18))
	yard.zoom(1.0)
	for i in 72: desk._advance_argus(1.0/24.0)
	var overview_pose := camera.transform
	desk.get_viewport().push_input(toggle,true)
	for i in 36: desk._advance_argus(1.0/24.0)
	check(yard.ground_camera.active and camera.transform.is_equal_approx(ground_pose),
		id+" re-entering ground view restores both the walked position and the previous aim")
	desk.get_viewport().push_input(toggle,true)
	for i in 30: desk._advance_argus(1.0/24.0)
	check(not yard.ground_camera.active and camera.transform.is_equal_approx(overview_pose),
		id+" returning to overview restores both the adjusted position and the previous aim")
	yard.home()
	for i in 48: desk._advance_argus(1.0/24.0)

func _formation_lamps(yard) -> void:
	for fractions: Vector2 in [Vector2.ZERO,Vector2(0.3,0.7),Vector2(0,1),Vector2.ONE]:
		var view: Dictionary = yard.state.duplicate()
		view.used = view.capacity * fractions.x
		view.locked = view.capacity * (fractions.y-fractions.x)
		yard.apply(view)
		for i in 24: yard.advance(0.05)
		for machine in [yard.settled_racks,yard.towers[0],yard.flight_towers[0]]:
			var mat: ShaderMaterial = machine.material_override
			if yard.active_totem == "eye":
				check(mat.get_shader_parameter("eye_units") == float(yard.active_slots),"every rack uses the same eye size")
				var reading: Vector2 = mat.get_shader_parameter("eye_load")
				check(reading.is_equal_approx(fractions),"rack load matches service and research "+str(fractions))
			else:
				check(mat.get_shader_parameter("eye_units") == 0.0,"imported formations use ordinary lamps")
	var asset: Mesh = yard.settled_racks.multimesh.mesh
	check(asset == yard.towers[0].mesh,"assembled totem uses the same cylinder for single and batched racks")
	var arrays: Array = asset.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var spill: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var emitters := 0
	var reflecting_metal := 0
	var bare_metal := 0
	for i in colors.size():
		if colors[i].a < 0.94: emitters += 1
		elif spill[i].x > 0.01: reflecting_metal += 1
		else: bare_metal += 1
	check(emitters > 0 and reflecting_metal > 0 and bare_metal > 0,"rack mesh preserves lamp, nearby housing and unlit metal")

func _eye_priorities(yard) -> void:
	var ranks: PackedInt32Array = yard.eye_ranks
	var half_extent := Layout.eye_local_bounds(ranks.size()).size * 0.5
	var center := Layout.eye_focus() - Vector3.UP * Layout.MACHINE.size.y * 0.5
	var inverse := Layout.FRAME.transposed()
	var ordered := PackedInt32Array()
	ordered.resize(ranks.size())
	for slot in ranks.size(): ordered[ranks[slot]] = slot
	var found_globe := false
	var found_sides := false
	var horizontal := INF
	var radius := INF
	var contiguous := true
	for slot in ordered:
		var at := (inverse * (Layout.socket("eye",slot).origin - center)).snapped(Vector3.ONE * 0.0001)
		var distance := Layout.eye_iris_radius_squared(at,half_extent)
		if distance > 1.0:
			contiguous = contiguous and not found_globe and absf(at.x) <= horizontal+0.0002
			horizontal = absf(at.x)
			found_sides = true
		else:
			contiguous = contiguous and distance <= radius+0.0002
			radius = distance
			found_globe = true
	check(found_sides and found_globe and contiguous,"users fill from both tips before the globe, and research fills in reverse")
	if DisplayServer.get_name() != "headless":
		var batch: MultiMesh = yard.settled_racks.multimesh
		var packed := true
		var neutral := batch.use_colors
		for slot in range(yard.INDIVIDUAL_RACKS,ranks.size()):
			var instance: int = slot-yard.INDIVIDUAL_RACKS
			var value := batch.get_instance_custom_data(instance)
			packed = packed and ranks[slot] == int(value.r)+256*int(value.g)+65536*int(value.b)
			neutral = neutral and batch.get_instance_color(instance).is_equal_approx(Color.WHITE)
		check(packed,"batched ranks stay exact in the Compatibility renderer")
		check(neutral,"all batched racks preserve their authored casing colors and lamp mask")

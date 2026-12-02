extends SceneTree
## L04 acceptance at the exact construction boundary, through the real save,
## title, totem menu, order sheet and renderer. Optionally capture native frames
## with -- <empty-temporary-directory> --capture on a graphical display.
const Game = preload("res://ui/main.tscn")
const Store = preload("res://local/save_store.gd")
const Layout = preload("res://preview/totems/totem_layout.gd")
var errors: Array[String] = []
var scratch: DirAccess
var target := ""
var capture := false

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok: errors.append(message)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		scratch = DirAccess.create_temp("totem-workshop")
		target = scratch.get_current_dir()
	else:
		target = args[0]
		capture = "--capture" in args and DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute(target)
	await _company("eye")
	for error in errors: push_error(error)
	print("L04 totem construction: %d failure(s)" % errors.size())
	quit(0 if errors.is_empty() else 1)

func _company(id: String) -> void:
	var core := Layout.core_count(id)
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/playtest-checkpoints.json")).presets.expanded.L4
	doc.state.compute_installations = core
	doc.state.cash = 8000000000.0
	var save := target.path_join(id)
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
	desk._refresh()
	var yard = desk.argus
	check(yard.active_slots == core and desk.live.active_totem == "",id+" initial stock")
	desk.buttons.totems.pressed.emit()
	var menu = desk.totem_menu
	check(menu._buttons.size() == 3 and menu._buttons.has("penguin") and menu._buttons.has("twin_towers"),"totem catalog in the main scene")
	menu._buttons[id].pressed.emit()
	for i in 4: menu._action.pressed.emit() # confirm acquisition, then confirm activation
	check(desk.live.active_totem == id and not menu.visible,id+" activation")
	for i in 76:
		desk._advance_argus(1.0/24)
		if capture and i%2 == 0: await _shot(desk,"%s-reform-%03d" % [id,i])
	check(yard._seated_count() == core,id+" completed core")
	var original := PackedVector3Array()
	var right_corner := -INF
	for i in core:
		var berth: Vector3 = yard._rack_position(i)
		original.append(berth)
		right_corner = maxf(right_corner,(Layout.FRAME.inverse()*(berth-Layout.ORIGIN)).x)
	if capture: await _shot(desk,id+"-before",true)
	var order_index := -1
	for i in desk.current_order_count:
		if desk.rows[i].id == "L4/BUY/rack": order_index = i
	if order_index < 0:
		check(false,id+" missing capacity order")
		main.free()
		return
	desk._order(order_index)
	const delta := 12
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
		var local := Layout.FRAME.inverse()*(at-Layout.ORIGIN)
		check(local.x > right_corner+0.25*Layout.PITCH.x,id+" new sockets extend the existing right corner")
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
		if capture:
			await _shot(desk,"%s-order-%03d" % [id,frame])
			if frame == 37: await _shot(desk,id+"-in-flight",true)
			if frame == 68: await _shot(desk,id+"-landed",true)
	check(arrivals.size() == delta and in_view.size() == delta,id+" all machines cross into view in flight")
	check(yard.rack_drops.is_empty() and yard._seated_count() == total,id+" all deliveries land")
	for i in core: check(original[i] == yard._rack_position(i),id+" stable socket "+str(i))
	for i in range(core,total):
		var pos: Vector2 = yard.camera.unproject_position(yard.to_global(yard._rack_position(i)))
		check(Rect2(Vector2.ZERO,Vector2(yard.render_size)).has_point(pos),id+" on-screen landing "+str(i))
	var last_at: Vector3 = yard._rack_position(total-1)
	main.free()
	var resume := Game.instantiate()
	resume.save_path = save
	root.add_child(resume)
	resume._menu_action("continue")
	check(resume._desk.live.active_totem == id and resume._desk.argus.active_slots == total,id+" reload")
	check(resume._desk.argus._rack_position(total-1) == last_at,id+" reload final socket")
	resume.free()
	print("L04 %s: %d -> %d; %d offscreen starts; %d visible flights; %d distinct berths" % [id,core,total,arrivals.size(),in_view.size(),distinct.size()])

func _shot(desk, name_key: String, full := false) -> void:
	await RenderingServer.frame_post_draw
	var texture: ViewportTexture = root.get_texture() if full else desk.frame.get_texture()
	check(texture.get_image().save_png(target.path_join(name_key+".png")) == OK,"capture "+name_key)

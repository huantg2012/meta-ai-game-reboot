extends SceneTree
## Offline GLB surface sampler. Run with the project's Godot executable.
const Layout = preload("res://preview/totems/totem_layout.gd")
const PenguinProfile = preload("penguin-totem-profile.gd")
var parts: Array[Dictionary] = []
var markers := {}
var bounds := AABB()
var first := true

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [3,4,5] or args[0] not in Layout.IMPORTED:
		_fail("Usage: -- penguin|twin_towers source.glb destination.json [width_in_machines] [--workshop-penguin]")
		return
	if args[2].get_extension().to_lower() != "json":
		_fail("The destination must be a JSON template.")
		return
	var width := int(args[3]) if args.size() >= 4 else 20
	if (args.size() >= 4 and not args[3].is_valid_int()) or width < 6 or width > 80:
		_fail("Width must be between 6 and 80 machines.")
		return
	var workshop_penguin := args.size() == 5
	if workshop_penguin and (args[4] != "--workshop-penguin" or args[0] != "penguin" or width != PenguinProfile.WIDTH):
		_fail("The workshop penguin profile requires the penguin model at width %d." % PenguinProfile.WIDTH)
		return
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	if gltf.append_from_file(args[1],state) != OK:
		_fail("Could not open the GLB.")
		return
	var scene := gltf.generate_scene(state)
	if scene == null:
		_fail("GLB has no scene.")
		return
	_collect(scene,Transform3D.IDENTITY,"")
	scene.free()
	if first or bounds.size.x < 0.00001:
		_fail("The body needs a non-empty triangle mesh.")
		return
	if workshop_penguin and (not markers.is_empty() or parts.any(func(part: Dictionary) -> bool: return part.role != "")):
		_fail("The workshop penguin profile expects the unmarked reference mesh.")
		return
	if markers.has("growthorigin") != markers.has("growthnext"):
		_fail("A growth direction needs both GrowthOrigin and GrowthNext.")
		return
	var result := _sample(args[0],width,workshop_penguin)
	if not Layout.valid_template(result,args[0]):
		_fail("The model produced no usable body or scalable growth section.")
		return
	var folder := args[2].get_base_dir()
	if folder != "" and DirAccess.make_dir_recursive_absolute(folder) != OK:
		_fail("Cannot create the destination directory.")
		return
	var temporary := args[2] + ".%d.tmp" % OS.get_process_id()
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file == null:
		_fail("Cannot open destination.")
		return
	file.store_string(JSON.stringify(result)+"\n")
	file.flush()
	var written := file.get_error()
	file.close()
	if written != OK or DirAccess.rename_absolute(temporary,args[2]) != OK:
		DirAccess.remove_absolute(temporary)
		_fail("Cannot write the complete template to the destination.")
		return
	print("%s: %d body sockets, %d repeat sockets, step %s" % [args[0],result.sockets.size(),result.extension.size(),result.step])
	quit()

func _collect(node: Node, parent: Transform3D, inherited: String) -> void:
	var space := parent*(node.transform as Transform3D) if node is Node3D else parent
	var name_key := str(node.name).to_lower()
	var role := inherited
	for tag in ["void_","outline_","grow_"]:
		if name_key.begins_with(tag): role = tag
	if name_key in ["growthorigin","growthnext"]: markers[name_key] = space.origin
	if node is MeshInstance3D and node.mesh != null:
		var faces: PackedVector3Array = space * node.mesh.get_faces()
		if not faces.is_empty():
			var box := AABB(faces[0],Vector3.ZERO)
			for v in faces: box = box.expand(v)
			parts.append({"role":role,"faces":faces,"box":box})
			if role not in ["void_","grow_"]:
				bounds = box if first else bounds.merge(box)
				first = false
	for child in node.get_children(): _collect(child,space,role)

func _sample(id: String, width: int, workshop_penguin: bool) -> Dictionary:
	if workshop_penguin:
		var faces := PackedVector3Array()
		for part in parts: faces.append_array(part.faces)
		var sculpture := PenguinProfile.refine(faces,bounds)
		if sculpture.get("sockets",[]).size() != PenguinProfile.CORE_COUNT:
			printerr("The penguin cannot fit its solid construction budget at this scale.")
			return {}
		return {"schema":1,"id":id,"last_stage":7,"offset_y":-2.50,"scarf_folds":true,
			"sockets":sculpture.sockets.map(_xyz),"extension":sculpture.extension.map(_xyz),"step":_xyz(sculpture.step)}
	var scale_factor := float(width-1)*Layout.PITCH.x/bounds.size.x
	var base := Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	var blocked: Array[AABB] = []
	for part in parts:
		if part.role == "void_": blocked.append(part.box)
	var body := {}
	var extension := {}
	var authored_growth := false
	for part in parts:
		if part.role == "void_": continue
		if part.role == "grow_": authored_growth = true
		var cells: Dictionary = extension if part.role == "grow_" else body
		var faces: PackedVector3Array = part.faces
		for start in range(0,faces.size(),3):
			var a := faces[start]
			var b := faces[start+1]
			var c := faces[start+2]
			var longest := maxf(a.distance_to(b),maxf(b.distance_to(c),c.distance_to(a)))
			var n := maxi(1,ceili(longest*scale_factor*1.6/Layout.PITCH.y))
			for i in n+1:
				for j in n+1-i:
					var cell := Vector3i((((a+(b-a)*i/n+(c-a)*j/n)-base)*scale_factor/Layout.PITCH).round())
					if cell.y < 0 or (cells.has(cell) and part.role != "outline_"): continue
					var machine := _machine_box(cell,base,scale_factor)
					if blocked.any(func(box: AABB) -> bool: return box.intersects(machine)): continue
					cells[cell] = 0 if part.role == "outline_" else 1
	if body.is_empty(): return {}
	var step := Vector3i.UP if id == "twin_towers" else Vector3i.RIGHT
	if markers.has("growthorigin") and markers.has("growthnext"):
		step = Vector3i(((markers.growthnext-markers.growthorigin)*scale_factor/Layout.PITCH).round())
	if extension.is_empty() and authored_growth:
		printerr("The grow_ section was entirely excluded by a void or the floor.")
		return {}
	if extension.is_empty():
		# Unmarked meshes can be previewed immediately. An authored growth
		# segment can replace this default without changing save data.
		var edges := {}
		for cell: Vector3i in body:
			if id == "twin_towers":
				var key := Vector2i(cell.x,cell.z)
				if not edges.has(key) or cell.y > edges[key].y: edges[key] = cell
			else:
				var key := Vector2i(cell.y,cell.z)
				if not edges.has(key) or cell.x > edges[key].x: edges[key] = cell
		for cell: Vector3i in edges.values():
			if id == "twin_towers" or cell.x >= width/2-2: extension[cell+step] = 1
	# A growing section can come back through a protected hole many orders later.
	# Check the complete sequence of integer repeats while the void meshes still exist.
	var stride := Vector3(step) * Layout.PITCH / scale_factor
	for cell: Vector3i in extension:
		var machine := _machine_box(cell,base,scale_factor)
		for box: AABB in blocked:
			if _growth_crosses(box,machine,stride):
				printerr("A growth section enters a void_ volume. Change the section or its direction.")
				return {}
	var ordered: Array = body.keys()
	ordered.sort_custom(func(a: Vector3i,b: Vector3i) -> bool:
		if body[a] != body[b]: return body[a] < body[b]
		return _cell_order(a,b))
	var growth: Array = extension.keys()
	growth.sort_custom(_cell_order)
	return {"schema":1,"id":id,"sockets":ordered.map(_xyz),"extension":growth.map(_xyz),"step":_xyz(step)}

func _machine_box(cell: Vector3i, base: Vector3, scale_factor: float) -> AABB:
	return AABB(base + (Vector3(cell)*Layout.PITCH + Layout.MACHINE.position)/scale_factor, Layout.MACHINE.size/scale_factor)


func _growth_crosses(cutout: AABB, machine: AABB, stride: Vector3) -> bool:
	# For each axis find all repeat indices where the two intervals overlap.
	var enter := -INF
	var leave := INF
	for axis in 3:
		var delta := stride[axis]
		if delta == 0.0:
			if machine.end[axis] <= cutout.position[axis] or machine.position[axis] >= cutout.end[axis]:
				return false
			continue
		var a := (cutout.position[axis]-machine.end[axis])/delta
		var b := (cutout.end[axis]-machine.position[axis])/delta
		enter = maxf(enter,minf(a,b))
		leave = minf(leave,maxf(a,b))
	return maxf(0.0,floorf(enter)+1.0) < leave


func _cell_order(a: Vector3i,b: Vector3i) -> bool:
	if a.y != b.y: return a.y < b.y
	if a.x != b.x: return a.x < b.x
	return a.z < b.z

func _xyz(cell: Vector3i) -> Array: return [cell.x,cell.y,cell.z]

func _fail(reason: String) -> void:
	printerr(reason)
	quit(1)

extends RefCounted
## Mount a baked, anonymous box in this test process only. The running game
## discovers it through the same JSON path as an artist's supplied GLB.
const ID := "penguin"

static func mount(temp: DirAccess) -> Dictionary:
	var folder := temp.get_current_dir()
	var source := folder.path_join("fixture.glb")
	var baked := folder.path_join("fixture.json")
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var box := MeshInstance3D.new()
	box.name = "Fixture"
	box.mesh = BoxMesh.new()
	var exported := document.append_from_scene(box, state)
	box.free()
	if exported != OK or document.write_to_filesystem(state, source) != OK:
		push_error("Could not export the neutral GLB fixture")
		return {}

	var project := ProjectSettings.globalize_path("res://")
	var baker := project.path_join("../tools/bake-totem.gd")
	var output := []
	var result := OS.execute(OS.get_executable_path(),
		["--headless", "--path", project, "--script", baker, "--", ID, source, baked, "7"], output, true)
	if result != 0 or not FileAccess.file_exists(baked):
		push_error("GLB template baking failed: " + str(output))
		return {}

	var pack := PCKPacker.new()
	var archive := folder.path_join("fixture.pck")
	var template_path := "res://data/totems/%s.json" % ID
	if pack.pck_start(archive) != OK or pack.add_file(template_path, baked) != OK or pack.flush() != OK:
		push_error("Could not pack the temporary construction template")
		return {}
	if not ProjectSettings.load_resource_pack(archive):
		push_error("Could not mount the temporary template")
		return {}
	return JSON.parse_string(FileAccess.get_file_as_string(baked))

extends SceneTree

const SolidEye = preload("res://preview/totems/solid_eye.gd")

# Run this file as a Godot script to export workshop-local grid coordinates.
# Cells are ordered by equipment delivery. Z is offset by half a grid step.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var detailed := args.size() == 2 and args[1] == "--positions"
	if args.size() != 1 and not detailed:
		printerr("Usage: --script solid_eye.gd -- OUTPUT.json [--positions]")
		quit(1)
		return
	var output := FileAccess.open(args[0], FileAccess.WRITE)
	if output == null:
		printerr("Cannot open output: ", args[0])
		quit(1)
		return
	var cells := []
	for cell in SolidEye.half_cells(1206):
		for depth: int in [cell.z, -1 - cell.z]:
			if detailed:
				var lattice := Vector3i(cell.x, cell.y, depth)
				var local := SolidEye.grid_position(lattice) * SolidEye.PITCH
				cells.append({"grid": [cell.x, cell.y, depth], "x_phase": SolidEye.column_phase(cell.x, cell.y),
					"local_xyz": [local.x, local.y, local.z]})
			else:
				cells.append([cell.x, cell.y, depth])
	output.store_line(JSON.stringify(cells, "", false, true))
	output.close()
	quit()

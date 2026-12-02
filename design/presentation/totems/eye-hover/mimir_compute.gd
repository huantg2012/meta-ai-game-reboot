extends RefCounted
## Turntable study of MIMIR's terrestrial blade bank. Its in-game mesh is
## authored as flat, obliquely projected faces in OrbitalInstallations._hardware.
const OrbitalInstallations = preload("res://preview/orbital_installations.gd")
const Sculpt = preload("res://preview/objects/voxel_part.gd")

# Four 0.05-unit equipment voxels per source pixel give the seven-pixel blade
# and its one-pixel rail a combined height of 1.6 workshop units.
const CELLS_PER_PIXEL := 4
const TRIANGLE_PAIR := 6

static func build() -> ArrayMesh:
	var glyph := OrbitalInstallations._hardware(0, true)
	var arrays := glyph.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]

	# The first quad is the rail. To close this single-view drawing for
	# orbit, assign two units of depth per pixel of projected setback.
	var width := roundi((vertices[1].x - vertices[0].x) * CELLS_PER_PIXEL)
	var depth := roundi((vertices[1].y - vertices[2].y) * 2 * CELLS_PER_PIXEL)
	var left := -width / 2
	var front := -depth / 2
	var mesh := Sculpt.new()
	mesh.fill(left, 0, front, width, CELLS_PER_PIXEL, depth, colors[0])

	# Each remaining pair of quads is a vertical blade and its highlighted
	# edge. Give the sheet the thickness of that edge and close its unseen
	# faces. The three blade pitches and their heights come from the glyph.
	for face in range(TRIANGLE_PAIR, vertices.size(), 2 * TRIANGLE_PAIR):
		var foot := vertices[face]
		var top := vertices[face + 1]
		var back := vertices[face + 2]
		var rim := face + TRIANGLE_PAIR
		var height := roundi((foot.y - top.y) * CELLS_PER_PIXEL)
		var blade_depth := roundi((top.y - back.y) * 2 * CELLS_PER_PIXEL)
		var thickness := roundi((vertices[rim + 2].y - vertices[rim + 1].y) * CELLS_PER_PIXEL)
		var x := left + roundi((foot.x - vertices[0].x) * CELLS_PER_PIXEL) + thickness / 2
		mesh.fill(x, CELLS_PER_PIXEL, -blade_depth / 2, thickness, height, blade_depth, colors[face])
		mesh.fill(x, CELLS_PER_PIXEL + height - thickness, -blade_depth / 2,
			thickness, thickness, blade_depth, colors[rim])
	return mesh.mesh()

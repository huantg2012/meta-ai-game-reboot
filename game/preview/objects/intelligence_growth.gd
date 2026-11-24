extends RefCounted
## A mounted envelope plus seven independently fillable cathode sections.
const Tube = preload("res://preview/objects/crystal_vessel.gd")
const Early = preload("res://preview/objects/intelligence_valves_early.gd")
const Late = preload("res://preview/objects/intelligence_valves_late.gd")


static func archive(generation: int, stocked := true) -> ArrayMesh:
	var vessel := Tube.new()
	var family = Early if generation <= 3 else Late
	if stocked:
		vessel.origin = Vector3(0, 1.875, 0)
	family.frame(vessel, generation)
	if stocked:
		for slot in 7:
			vessel.origin = Vector3(0, 1.875, 0) + slot_offset(generation, slot)
			family.carrier(vessel, generation, slot)
	return vessel.mesh()


static func slot_offset(generation: int, slot: int) -> Vector3:
	return Early.offset(generation, slot) if generation <= 3 else Late.offset(generation, slot)


static func plate(generation: int, slot := 0) -> ArrayMesh:
	var section := Tube.new()
	if generation <= 3:
		Early.carrier(section, generation, slot)
	else:
		Late.carrier(section, generation, slot)
	return section.mesh()

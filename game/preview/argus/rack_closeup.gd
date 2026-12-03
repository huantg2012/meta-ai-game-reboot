extends MeshInstance3D

const LAYER_MASK := 1 << 18
const BATCH_LIGHT_PARAMETERS := [
	&"installed_units", &"load_profile", &"transfer", &"totem_load", &"distribute_load",
	&"mount_scale", &"rack_top", &"delivery_trace", &"release_power", &"release_flash",
]

var _batch_source: ShaderMaterial
var _batch_material: ShaderMaterial


func _init() -> void:
	layers = LAYER_MASK
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


func show_rack(detail_mesh: Mesh, source: ShaderMaterial, slot: int, source_is_batch: bool) -> void:
	if mesh != detail_mesh:
		mesh = detail_mesh
	if not source_is_batch:
		material_override = source
		return

	if source != _batch_source:
		_batch_source = source
		_batch_material = source.duplicate() as ShaderMaterial
		# The inspection camera orbits the resting machine even during a yard animation.
		_batch_material.set_shader_parameter(&"startup_rack_timing", Vector4(-1, 0, 1, 1))
		_batch_material.set_shader_parameter(&"reform_wave", Vector4(-1, 0, 1, 0))
		_batch_material.set_shader_parameter(&"refit_scale", Vector3.ONE)
	# This draw has one instance. Its offset identifies the original socket to the power shader.
	_batch_material.set_shader_parameter(&"first_batched_slot", float(slot))
	material_override = _batch_material
	_copy_batch_lighting()


func sync_load() -> void:
	if visible and _batch_material != null and material_override == _batch_material:
		_copy_batch_lighting()


func _copy_batch_lighting() -> void:
	for parameter: StringName in BATCH_LIGHT_PARAMETERS:
		var live: Variant = _batch_source.get_shader_parameter(parameter)
		if live != _batch_material.get_shader_parameter(parameter):
			_batch_material.set_shader_parameter(parameter, live)

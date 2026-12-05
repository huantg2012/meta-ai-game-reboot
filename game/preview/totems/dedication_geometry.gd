extends MeshInstance3D
## Transient, depth-tested strips share one draw surface per monument.
const Layout = preload("res://preview/totems/totem_layout.gd")
var surface := ImmediateMesh.new()
var ink := StandardMaterial3D.new()

func _init() -> void:
	mesh = surface
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.vertex_color_use_as_albedo = true
	ink.vertex_color_is_srgb = true

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color, end_color: Color) -> void:
	surface.surface_set_color(color)
	surface.surface_add_vertex(a)
	surface.surface_add_vertex(b)
	surface.surface_set_color(end_color)
	surface.surface_add_vertex(c)
	surface.surface_set_color(color)
	surface.surface_add_vertex(a)
	surface.surface_set_color(end_color)
	surface.surface_add_vertex(c)
	surface.surface_add_vertex(d)

func band(a: Vector3,b: Vector3, wa: Vector3,wb: Vector3,color: Color, end_color: Color) -> void:
	quad(a-wa,a+wa,b+wb,b-wb,color,end_color)

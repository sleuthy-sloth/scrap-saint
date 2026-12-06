class_name PartVisual
extends RefCounted

## The part-mesh contract for the greybox: a box sized from the part's collision size,
## tinted by family. Real models replace this function without touching gameplay.

const BASE_KEY: StringName = &"base_color"
const DISABLED_COLOR: Color = Color(0.12, 0.12, 0.12)
const MARKED_COLOR: Color = Color(0.9, 0.3, 0.9)


static func make(definition: PartDefinition) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = definition.collision_size
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = box
	var color: Color = _family_color(definition.family)
	mesh.material_override = solid_material(color)
	mesh.set_meta(BASE_KEY, color)
	return mesh


static func set_disabled(mesh: MeshInstance3D, disabled: bool) -> void:
	var surface: StandardMaterial3D = mesh.material_override as StandardMaterial3D
	var base: Color = mesh.get_meta(BASE_KEY)
	surface.albedo_color = DISABLED_COLOR if disabled else base


static func set_marked(mesh: MeshInstance3D, marked: bool, disabled: bool) -> void:
	var surface: StandardMaterial3D = mesh.material_override as StandardMaterial3D
	if marked and not disabled:
		surface.albedo_color = MARKED_COLOR
		return
	var base: Color = mesh.get_meta(BASE_KEY)
	surface.albedo_color = DISABLED_COLOR if disabled else base


static func solid_material(color: Color) -> StandardMaterial3D:
	var surface: StandardMaterial3D = StandardMaterial3D.new()
	surface.albedo_color = color
	return surface


static func _family_color(family: StringName) -> Color:
	match family:
		&"structure":
			return Color(0.55, 0.55, 0.58)
		&"mobility":
			return Color(0.30, 0.28, 0.26)
		&"power":
			return Color(0.85, 0.65, 0.20)
		&"cooling":
			return Color(0.35, 0.60, 0.75)
		&"weapons":
			return Color(0.70, 0.25, 0.20)
		&"tools":
			return Color(0.60, 0.50, 0.30)
		&"protection_cargo":
			return Color(0.40, 0.45, 0.60)
	return Color(0.5, 0.5, 0.5)

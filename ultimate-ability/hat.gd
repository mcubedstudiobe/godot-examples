class_name Hat
extends RefCounted
## The hats: the wizard's pointy hat and the trainees' padded caps. Each comes back as a Node3D whose first child is the
## pivot that tilts, so a hat can be knocked crooked and set straight again without touching the node that rides on the head.

const SHADER := preload("res://hat.gdshader")


static func _cloth(colour: Color, light: Color, stars: float, padding: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"colour", colour)
	m.set_shader_parameter(&"colour_light", light)
	m.set_shader_parameter(&"stars", stars)
	m.set_shader_parameter(&"padding", padding)
	return m


static func _gold() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#e9b44c")
	m.metallic = 0.7
	m.roughness = 0.3
	return m


static func _part(parent: Node3D, mesh: Mesh, material: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.rotation_degrees = turn
	parent.add_child(part)
	return part


## A wizard's hat: a wide, slightly drooping brim, a tall cone with a bend near the tip and a gold band, with stars on it.
static func make_wizard_hat(colour: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "WizardHat"
	var pivot := Node3D.new()
	root.add_child(pivot)
	var cloth := _cloth(colour, colour.lightened(0.25), 1.0, 0.0)
	cloth.render_priority = 0
	var brim := PackedVector2Array([
		Vector2(0.0, -0.01), Vector2(0.3, -0.01), Vector2(0.52, -0.035), Vector2(0.6, -0.07), Vector2(0.58, -0.045), Vector2(0.5, -0.0),
		Vector2(0.34, 0.035), Vector2(0.0, 0.05),
	])
	var brim_mesh := _part(pivot, Lathe.mesh(brim, 36, true), cloth)
	brim_mesh.mesh.surface_set_material(0, cloth)
	var cone := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.26, 0.2), Vector2(0.2, 0.4), Vector2(0.14, 0.58), Vector2(0.09, 0.72), Vector2(0.0, 0.8),
	])
	var cone_mesh := _part(pivot, Lathe.mesh(cone, 28, true), cloth, Vector3(0.0, 0.02, 0.0))
	cone_mesh.mesh.surface_set_material(0, cloth)
	# The tip folds over: a short second cone, tilted forward and to the side.
	var tip_profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.092, 0.0), Vector2(0.06, 0.16), Vector2(0.0, 0.3)])
	var tip := _part(pivot, Lathe.mesh(tip_profile, 20, true), cloth, Vector3(0.0, 0.82, 0.0), Vector3(48.0, 0.0, -26.0))
	tip.mesh.surface_set_material(0, cloth)
	var band := TorusMesh.new()
	band.inner_radius = 0.275
	band.outer_radius = 0.325
	band.rings = 36
	band.ring_segments = 10
	_part(pivot, band, _gold(), Vector3(0.0, 0.06, 0.0))
	for part: Node in pivot.get_children():
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## A padded training cap: a quilted dome with a leather band round it and a small plume on top.
static func make_cap(colour: Color, plume: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Cap"
	var pivot := Node3D.new()
	root.add_child(pivot)
	var cloth := _cloth(colour, colour.lightened(0.22), 0.0, 1.0)
	var dome := PackedVector2Array([
		Vector2(0.0, -0.02), Vector2(0.46, -0.02), Vector2(0.5, 0.06), Vector2(0.49, 0.16), Vector2(0.43, 0.27), Vector2(0.33, 0.35),
		Vector2(0.19, 0.4), Vector2(0.0, 0.42),
	])
	var shell := _part(pivot, Lathe.mesh(dome, 32, true), cloth)
	shell.mesh.surface_set_material(0, cloth)
	var strap := StandardMaterial3D.new()
	strap.albedo_color = Color("#4f301a")
	strap.roughness = 0.7
	var band := TorusMesh.new()
	band.inner_radius = 0.455
	band.outer_radius = 0.51
	band.rings = 36
	band.ring_segments = 8
	var ring := _part(pivot, band, strap, Vector3(0.0, 0.05, 0.0))
	ring.scale = Vector3(1.0, 0.7, 1.0)
	var feather := StandardMaterial3D.new()
	feather.albedo_color = plume
	feather.roughness = 0.6
	feather.rim_enabled = true
	feather.rim = 0.4
	var plume_mesh := SphereMesh.new()
	plume_mesh.radius = 0.07
	plume_mesh.height = 0.34
	var feather_node := _part(pivot, plume_mesh, feather, Vector3(0.0, 0.52, -0.05), Vector3(-18.0, 0.0, 12.0))
	feather_node.scale = Vector3(0.8, 1.0, 1.4)
	for part: Node in pivot.get_children():
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

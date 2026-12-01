class_name Gear
extends RefCounted
## What the plushes wear and carry, built from a lathe and a little cloth shader: a baker's toque, the thief's flat cap and
## a loaf. Each comes back as a Node3D whose first child is the part that tilts, so a hat can be knocked crooked and set straight.

const TOQUE := preload("res://toque.gdshader")
const CRUST := preload("res://crust.gdshader")
## The loaf's length and radius, in the plush's own space (the plush is built for the hands, not for bread).
const LOAF_LENGTH := 0.9
const LOAF_RADIUS := 0.1


## The baker's hat: a band round the head and a tall pleated crown that puffs out at the top.
static func make_toque(colour: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Toque"
	var pivot := Node3D.new()
	root.add_child(pivot)
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.23, 0.0), Vector2(0.245, 0.03), Vector2(0.24, 0.1), Vector2(0.26, 0.17), Vector2(0.29, 0.26),
		Vector2(0.335, 0.37), Vector2(0.345, 0.47), Vector2(0.315, 0.55), Vector2(0.24, 0.6), Vector2(0.13, 0.62), Vector2(0.0, 0.63),
	])
	var crown := MeshInstance3D.new()
	crown.mesh = Lathe.mesh(profile, 48, true)
	var cloth := ShaderMaterial.new()
	cloth.shader = TOQUE
	cloth.set_shader_parameter(&"tint", colour)
	crown.material_override = cloth
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(crown)
	return root


## The thief's flat cap: a low round crown with a short peak at the front.
static func make_cap() -> Node3D:
	var root := Node3D.new()
	root.name = "Cap"
	var pivot := Node3D.new()
	root.add_child(pivot)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.13, 0.13, 0.17)
	cloth.roughness = 0.9
	cloth.rim_enabled = true
	cloth.rim = 0.35
	cloth.rim_tint = 0.4
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.365, 0.03), Vector2(0.37, 0.09), Vector2(0.35, 0.15), Vector2(0.27, 0.19),
		Vector2(0.14, 0.21), Vector2(0.0, 0.215),
	])
	var crown := MeshInstance3D.new()
	crown.mesh = Lathe.mesh(profile, 40, true)
	crown.material_override = cloth
	crown.scale = Vector3(1.0, 1.0, 1.08)
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(crown)
	var peak := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.26
	disc.bottom_radius = 0.26
	disc.height = 0.025
	disc.radial_segments = 32
	peak.mesh = disc
	peak.material_override = cloth
	peak.position = Vector3(0.0, 0.015, 0.3)
	peak.scale = Vector3(1.0, 1.0, 0.55)
	peak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(peak)
	return root


## A long loaf lying along the node's X axis, centred on the node.
static func make_loaf() -> Node3D:
	var root := Node3D.new()
	root.name = "Loaf"
	var half := LOAF_LENGTH * 0.5
	var r := LOAF_RADIUS
	var profile := PackedVector2Array([
		Vector2(0.0, -half), Vector2(r * 0.45, -half + 0.015), Vector2(r * 0.82, -half + 0.07), Vector2(r * 0.98, -half + 0.16),
		Vector2(r, -half * 0.5), Vector2(r, 0.0), Vector2(r, half * 0.5), Vector2(r * 0.98, half - 0.16), Vector2(r * 0.82, half - 0.07),
		Vector2(r * 0.45, half - 0.015), Vector2(0.0, half),
	])
	var body := MeshInstance3D.new()
	body.mesh = Lathe.mesh(profile, 36, true)
	var crust := ShaderMaterial.new()
	crust.shader = CRUST
	body.material_override = crust
	body.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)
	return root

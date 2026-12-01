class_name Hat
extends RefCounted
## The ringmaster's top hat: a tall silk crown, a rolled brim, a red ribbon and a gold buckle. It comes back as a Node3D whose
## first child is the pivot that tilts, so the hat can be knocked crooked and set straight again without touching the node
## that rides on the head.


static func make_top_hat() -> Node3D:
	var root := Node3D.new()
	root.name = "TopHat"
	var pivot := Node3D.new()
	root.add_child(pivot)
	var silk := StandardMaterial3D.new()
	silk.albedo_color = Color(0.1, 0.07, 0.09)
	silk.roughness = 0.42
	silk.metallic = 0.1
	silk.rim_enabled = true
	silk.rim = 0.5
	silk.rim_tint = 0.5
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.4, 0.0), Vector2(0.45, 0.012), Vector2(0.455, 0.04), Vector2(0.42, 0.058), Vector2(0.3, 0.05),
		Vector2(0.272, 0.2), Vector2(0.27, 0.36), Vector2(0.285, 0.5), Vector2(0.27, 0.535), Vector2(0.18, 0.545), Vector2(0.0, 0.545),
	])
	var crown := MeshInstance3D.new()
	crown.mesh = Lathe.mesh(profile, 40, true)
	crown.material_override = silk
	pivot.add_child(crown)
	var ribbon_material := StandardMaterial3D.new()
	ribbon_material.albedo_color = Color(0.78, 0.07, 0.1)
	ribbon_material.roughness = 0.5
	var ribbon := TorusMesh.new()
	ribbon.inner_radius = 0.262
	ribbon.outer_radius = 0.31
	ribbon.rings = 40
	ribbon.ring_segments = 12
	var ribbon_node := MeshInstance3D.new()
	ribbon_node.mesh = ribbon
	ribbon_node.material_override = ribbon_material
	ribbon_node.position = Vector3(0.0, 0.14, 0.0)
	ribbon_node.scale = Vector3(1.0, 1.9, 1.0)
	pivot.add_child(ribbon_node)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#e9b44c")
	gold.metallic = 0.7
	gold.roughness = 0.3
	var buckle := MeshInstance3D.new()
	var buckle_mesh := BoxMesh.new()
	buckle_mesh.size = Vector3(0.1, 0.1, 0.03)
	buckle.mesh = buckle_mesh
	buckle.material_override = gold
	buckle.position = Vector3(0.0, 0.14, 0.29)
	pivot.add_child(buckle)
	var star := MeshInstance3D.new()
	var star_mesh := BoxMesh.new()
	star_mesh.size = Vector3(0.05, 0.05, 0.04)
	star.mesh = star_mesh
	star.material_override = silk
	star.position = Vector3(0.0, 0.14, 0.29)
	pivot.add_child(star)
	for part: Node in pivot.get_children():
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

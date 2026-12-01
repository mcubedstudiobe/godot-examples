class_name Gear
extends RefCounted
## What the plushes wear and the ring they stand in, built from a lathe and a few primitives: a boxing glove for
## each hand, a head guard and a sweat band.


static func gloss(color: Color, roughness := 0.32, clearcoat := 0.7) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.clearcoat_enabled = true
	material.clearcoat = clearcoat
	material.clearcoat_roughness = 0.25
	material.rim_enabled = true
	material.rim = 0.35
	material.rim_tint = 0.5
	return material


static func cloth(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	material.rim_enabled = true
	material.rim = 0.3
	material.rim_tint = 0.6
	return material


static func part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, turn := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if mesh is ArrayMesh:
		mesh.surface_set_material(0, material)
	else:
		mesh.material = material
	node.mesh = mesh
	node.position = at
	node.rotation_degrees = turn
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func sphere(radius: float, squash := 1.0) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 * squash
	mesh.radial_segments = 40
	mesh.rings = 24
	return mesh


## The glove's body and its cuff, turned on a lathe about the hand bone's own Y axis, which is the way the arm runs.
const GLOVE_BODY := [
	[0.0, 0.02], [0.05, 0.022], [0.088, 0.045], [0.118, 0.085], [0.134, 0.14], [0.136, 0.2], [0.12, 0.255],
	[0.082, 0.292], [0.036, 0.308], [0.0, 0.31],
]
const GLOVE_CUFF := [[0.0, -0.05], [0.072, -0.05], [0.082, -0.03], [0.082, 0.04], [0.07, 0.056], [0.0, 0.056]]


## A boxing glove in the hand bone's frame: the fist runs along +Y, and the thumb sits on the bone's +X side
## (the side the fight points at the face, set by PlushMotion's thumb).
static func make_glove(colour: Color, cuff: Color, left: bool) -> Node3D:
	var glove := Node3D.new()
	glove.name = "GloveL" if left else "GloveR"
	var body := PackedVector2Array()
	for p in GLOVE_BODY:
		body.append(Vector2(p[0], p[1]))
	var skin := gloss(colour)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(glove, Lathe.revolve(body, 40), skin, Vector3(0.0, 0.0, 0.0))
	var strap := PackedVector2Array()
	for p in GLOVE_CUFF:
		strap.append(Vector2(p[0], p[1]))
	var band := cloth(cuff)
	band.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(glove, Lathe.revolve(strap, 32), band, Vector3(0.0, 0.0, 0.0))
	# The thumb is a small rounded bulge on the inner side, tucked along the fist.
	var thumb := part(glove, sphere(0.058, 1.9), skin, Vector3(0.115, 0.12, 0.0), Vector3(0.0, 0.0, 14.0))
	thumb.name = "Thumb"
	# A white stripe round the fist.
	var stripe := CylinderMesh.new()
	stripe.top_radius = 0.1371
	stripe.bottom_radius = 0.1371
	stripe.height = 0.018
	stripe.radial_segments = 40
	stripe.rings = 1
	part(glove, stripe, cloth(cuff), Vector3(0.0, 0.17, 0.0))
	return glove


## A sweat band round the boxer's forehead, in the plush's own space (+Y up, +Z to the front).
static func make_headband() -> Node3D:
	var band := Node3D.new()
	band.name = "Headband"
	band.position = Vector3(0.0, 0.985, 0.0)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.425
	ring.outer_radius = 0.505
	ring.rings = 48
	ring.ring_segments = 20
	var strip := part(band, ring, cloth(Color("#f6f1e6")), Vector3.ZERO, Vector3(-8.0, 0.0, 0.0), false)
	strip.scale = Vector3(1.0, 1.0, 0.68)
	return band


## The partner's head guard: a padded pad across the forehead, a pad on each cheek and a trim round the brow. The cog
## teeth of the head stay out above it. In the plush's own space.
static func make_head_guard() -> Node3D:
	var guard := Node3D.new()
	guard.name = "HeadGuard"
	var leather := gloss(Color("#26272f"), 0.45, 0.4)
	var brow := part(guard, sphere(0.5, 1.0), leather, Vector3(0.0, 1.02, 0.0), Vector3(-8.0, 0.0, 0.0))
	brow.scale = Vector3(1.0, 0.2, 0.7)
	for side in [-1.0, 1.0]:
		var pad := part(guard, sphere(0.5, 1.0), leather, Vector3(side * 0.5, 0.8, 0.0))
		pad.scale = Vector3(0.24, 0.42, 0.5)
	var trim := TorusMesh.new()
	trim.inner_radius = 0.425
	trim.outer_radius = 0.505
	trim.rings = 48
	trim.ring_segments = 20
	var edge := part(guard, trim, gloss(Color("#ffc233"), 0.4, 0.4), Vector3(0.0, 0.985, 0.0), Vector3(-8.0, 0.0, 0.0), false)
	edge.scale = Vector3(1.0, 0.6, 0.68)
	return guard


## Boxing trunks or padded shorts, flared round the legs under the body, in the plush's own space.
static func make_trunks(colour: Color, trim: Color, padded: bool) -> Node3D:
	var shorts := Node3D.new()
	shorts.name = "Trunks"
	var profile := PackedVector2Array()
	var pad := 0.03 if padded else 0.0
	for p in [[0.3 + pad, 0.26], [0.325 + pad, 0.3], [0.322 + pad, 0.35], [0.3 + pad, 0.41], [0.285 + pad, 0.455]]:
		profile.append(Vector2(p[0], p[1]))
	var skin := gloss(colour, 0.5, 0.3) if not padded else cloth(colour)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(shorts, Lathe.revolve(profile, 40), skin, Vector3.ZERO)
	var band := CylinderMesh.new()
	band.top_radius = 0.3 + pad
	band.bottom_radius = 0.3 + pad
	band.height = 0.045
	band.radial_segments = 40
	band.rings = 1
	part(shorts, band, cloth(trim), Vector3(0.0, 0.455, 0.0))
	var hem := CylinderMesh.new()
	hem.top_radius = 0.302 + pad
	hem.bottom_radius = 0.302 + pad
	hem.height = 0.03
	hem.radial_segments = 40
	hem.rings = 1
	part(shorts, hem, cloth(trim), Vector3(0.0, 0.275, 0.0))
	return shorts

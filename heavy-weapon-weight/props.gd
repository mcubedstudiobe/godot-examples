extends RefCounted
## Everything the plushes carry and wear and everything in the ice-fishing camp, built from
## primitives with a few good materials: the giant mallet, the woolly hats, the fish, the bucket,
## the stool, the hut and the pines. Every surface is a smooth mesh with plenty of segments.

const KNIT := preload("res://knit.gdshader")
const FUR := preload("res://fur.gdshader")


static func material(colour: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


static func gloss(colour: Color, rough := 0.28) -> StandardMaterial3D:
	var m := material(colour, rough)
	m.clearcoat_enabled = true
	m.clearcoat = 0.7
	m.clearcoat_roughness = 0.18
	return m


static func glow(colour: Color, energy: float) -> StandardMaterial3D:
	var m := material(colour, 0.4)
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy
	return m


static func metal(colour: Color, rough := 0.28) -> StandardMaterial3D:
	var m := material(colour, rough, 1.0)
	m.metallic_specular = 0.9
	return m


static func part(parent: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO,
		turn := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	mesh.material = mat
	node.mesh = mesh
	node.position = at
	node.rotation_degrees = turn
	node.scale = scale
	parent.add_child(node)
	return node


static func cylinder(radius: float, height: float, top := -1.0, segments := 48) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = radius
	m.top_radius = radius if top < 0.0 else top
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return m


static func sphere(radius: float, segments := 48) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = segments / 2
	return m


static func torus(inner: float, outer: float, segments := 64) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = segments
	m.ring_segments = 24
	return m


## The giant mallet, in its own space: the handle runs along +Y from the butt (the origin), the
## head's striking faces look along +Z and -Z. Both holders carry one built by this function, so
## the hammer is the same one. The Face marker sits in the middle of the face that hits.
static func make_mallet() -> Node3D:
	var mallet := Node3D.new()
	mallet.name = "Mallet"
	var wood := gloss(Color("#b5703a"), 0.38)
	var dark := gloss(Color("#5a3217"), 0.34)
	var leather := material(Color("#2a2f3a"), 0.62)
	var brass := metal(Color("#e8b44d"), 0.22)
	var cap := material(Color("#d4412a"), 0.7)
	part(mallet, cylinder(0.034, 1.22), wood, Vector3(0.0, 0.61, 0.0))
	# A wrapped grip over the hands' part of the handle, and a knob and a rope loop at the butt.
	part(mallet, cylinder(0.044, 0.62), leather, Vector3(0.0, 0.4, 0.0))
	for i in 7:
		part(mallet, torus(0.043, 0.049), dark, Vector3(0.0, 0.14 + i * 0.085, 0.0))
	part(mallet, sphere(0.062), dark, Vector3(0.0, -0.005, 0.0))
	var loop := part(mallet, torus(0.05, 0.07), leather, Vector3(0.0, 0.0, -0.05), Vector3(90.0, 0.0, 0.0))
	loop.name = "Loop"
	# The head: a fat barrel whose axis is Z, with brass bands and red rubber faces.
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, 1.12, 0.0) # Lane.HEAD_AT
	mallet.add_child(head)
	part(head, cylinder(0.255, 0.62, -1.0, 64), dark, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	part(head, cylinder(0.262, 0.1, -1.0, 64), wood, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		part(head, torus(0.252, 0.282), brass, Vector3(0.0, 0.0, 0.215 * side), Vector3(90.0, 0.0, 0.0))
		part(head, cylinder(0.24, 0.09, -1.0, 64), cap, Vector3(0.0, 0.0, 0.325 * side), Vector3(90.0, 0.0, 0.0))
		part(head, sphere(0.045), brass, Vector3(0.0, 0.282, 0.215 * side))
	part(head, sphere(0.06), wood, Vector3(0.0, 0.265, 0.0))
	var face := Marker3D.new()
	face.name = "Face"
	face.position = Vector3(0.0, 0.0, 0.37) # Lane.FACE_AT
	head.add_child(face)
	return mallet


## A woolly hat for the head bone: a knitted dome with a rolled cuff and a bobble. The head bone's Y
## runs up and Z runs to the front.
static func make_woolly_hat(body: Color, stripe: Color, bobble: Color) -> Node3D:
	var hat := Node3D.new()
	hat.name = "WoollyHat"
	hat.position = Vector3(0.0, 0.5, 0.02)
	hat.rotation_degrees.x = -7.0
	var knit := ShaderMaterial.new()
	knit.shader = KNIT
	knit.set_shader_parameter(&"wool", body)
	knit.set_shader_parameter(&"band", stripe)
	var dome := sphere(0.4, 64)
	dome.height = 0.8
	part(hat, dome, knit, Vector3(0.0, 0.1, 0.0), Vector3.ZERO, Vector3(1.0, 0.92, 1.0))
	var cuff_mat := ShaderMaterial.new()
	cuff_mat.shader = KNIT
	cuff_mat.set_shader_parameter(&"wool", stripe)
	cuff_mat.set_shader_parameter(&"band", stripe)
	cuff_mat.set_shader_parameter(&"ribs", 54.0)
	part(hat, torus(0.34, 0.47, 72), cuff_mat, Vector3(0.0, -0.08, 0.0), Vector3.ZERO, Vector3(1.0, 1.15, 1.0))
	var pom_mat := ShaderMaterial.new()
	pom_mat.shader = FUR
	pom_mat.set_shader_parameter(&"fluff", bobble)
	part(hat, sphere(0.13, 48), pom_mat, Vector3(0.0, 0.5, 0.0))
	return hat


## A fish for a hole in the ice, upright, nose up, its tail at the origin. Its Eyes node holds the
## two eyes so they can widen when it is startled.
static func make_fish(body: Color, belly: Color) -> Node3D:
	var fish := Node3D.new()
	fish.name = "Fish"
	var skin := gloss(body, 0.2)
	var pale := gloss(belly, 0.25)
	var fin := gloss(body.darkened(0.12), 0.3)
	part(fish, sphere(0.11), skin, Vector3(0.0, 0.17, 0.0), Vector3.ZERO, Vector3(0.82, 1.65, 0.7))
	part(fish, sphere(0.09), pale, Vector3(0.0, 0.14, 0.035), Vector3.ZERO, Vector3(0.7, 1.35, 0.55))
	# The tail: a flat fan and a narrow wrist where it meets the body.
	var tail := Node3D.new()
	tail.name = "Tail"
	tail.position = Vector3(0.0, 0.0, 0.0)
	fish.add_child(tail)
	part(tail, sphere(0.09), fin, Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3(1.25, 1.1, 0.12))
	part(tail, sphere(0.05), skin, Vector3(0.0, 0.1, 0.0), Vector3.ZERO, Vector3(0.7, 1.3, 0.5))
	for side in [-1.0, 1.0]:
		part(fish, sphere(0.05), fin, Vector3(0.1 * side, 0.18, 0.0), Vector3(0.0, 0.0, 30.0 * side), Vector3(0.55, 1.05, 0.2))
	part(fish, sphere(0.06), fin, Vector3(0.0, 0.3, -0.07), Vector3(-15.0, 0.0, 0.0), Vector3(0.2, 1.3, 0.7))
	var eyes := Node3D.new()
	eyes.name = "Eyes"
	eyes.position = Vector3(0.0, 0.3, 0.035)
	fish.add_child(eyes)
	for side in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(0.066 * side, 0.0, 0.015)
		eyes.add_child(eye)
		part(eye, sphere(0.05), material(Color.WHITE, 0.15), Vector3.ZERO)
		part(eye, sphere(0.032), material(Color("#101418"), 0.1), Vector3(0.0, 0.004, 0.024))
		part(eye, sphere(0.011), glow(Color.WHITE, 1.5), Vector3(0.008 * side, 0.016, 0.047))
	return fish


static func make_bucket(colour: Color) -> Node3D:
	var bucket := Node3D.new()
	bucket.name = "Bucket"
	var shell := gloss(colour, 0.35)
	var steel := metal(Color("#c9d1dc"), 0.3)
	part(bucket, cylinder(0.2, 0.36, 0.25), shell, Vector3(0.0, 0.18, 0.0))
	part(bucket, torus(0.235, 0.265), steel, Vector3(0.0, 0.36, 0.0))
	part(bucket, torus(0.185, 0.205), steel, Vector3(0.0, 0.015, 0.0))
	# A bail handle: half a ring, standing up.
	var bail := part(bucket, torus(0.245, 0.25, 48), steel, Vector3(0.0, 0.36, 0.0), Vector3(90.0, 0.0, 90.0))
	bail.scale = Vector3(1.0, 1.0, 0.55)
	# Two fish heads' tails sticking out: a catch from the morning.
	var catch := make_fish(Color("#7fb6d6"), Color("#e8f2f8"))
	catch.position = Vector3(0.03, 0.18, 0.0)
	catch.rotation_degrees = Vector3(8.0, 0.0, -5.0)
	catch.scale = Vector3.ONE * 0.8
	bucket.add_child(catch)
	return bucket


static func make_stool(colour: Color) -> Node3D:
	var stool := Node3D.new()
	stool.name = "Stool"
	var wood := gloss(colour, 0.5)
	var dark := material(colour.darkened(0.35), 0.6)
	part(stool, cylinder(0.24, 0.07, -1.0, 56), wood, Vector3(0.0, 0.42, 0.0))
	for i in 3:
		var yaw := deg_to_rad(120.0 * i + 20.0)
		var leg := part(stool, cylinder(0.03, 0.46), dark, Vector3(sin(yaw) * 0.14, 0.22, cos(yaw) * 0.14))
		leg.rotation = Vector3(cos(yaw) * 0.22, 0.0, -sin(yaw) * 0.22)
	return stool


## A snow-dusted pine: a short trunk and tiers of cones that overlap like boughs, each with a
## cap of snow on its upper half.
static func make_pine(height: float, tiers := 6) -> Node3D:
	var pine := Node3D.new()
	pine.name = "Pine"
	var needles := material(Color("#14543f"), 0.85)
	needles.rim_enabled = true
	needles.rim = 0.3
	needles.rim_tint = 0.7
	var snow := material(Color("#e6eefb"), 0.8)
	var bark := material(Color("#3a2a22"), 0.9)
	part(pine, cylinder(height * 0.025, height * 0.2, height * 0.02, 20), bark, Vector3(0.0, height * 0.1, 0.0))
	for i in tiers:
		var t := float(i) / float(tiers)
		var radius := height * 0.26 * (1.0 - t * 0.82)
		var tier_h := height * 0.32
		var y := height * (0.12 + t * 0.66)
		part(pine, cylinder(radius, tier_h, 0.0, 40), needles, Vector3(0.0, y + tier_h * 0.5, 0.0))
		var cap_h := tier_h * 0.5
		part(pine, cylinder(radius * 0.52, cap_h, 0.0, 40), snow, Vector3(0.0, y + tier_h - cap_h * 0.5 + 0.01, 0.0))
	return pine


## An ice-fishing hut: a boxy shed with a pitched roof, a door, a stove pipe and a window with
## the warm light of a stove inside. Its front looks along +Z.
static func make_hut() -> Node3D:
	var hut := Node3D.new()
	hut.name = "Hut"
	var wall := gloss(Color("#d4523f"), 0.55)
	var trim := gloss(Color("#f3e8d4"), 0.5)
	var roof := material(Color("#35414f"), 0.5, 0.4)
	var snow := material(Color("#eef4ff"), 0.8)
	var box := BoxMesh.new()
	box.size = Vector3(1.7, 1.25, 1.4)
	part(hut, box, wall, Vector3(0.0, 0.625, 0.0))
	for x in [-0.85, 0.85]:
		var post := BoxMesh.new()
		post.size = Vector3(0.09, 1.3, 1.5)
		part(hut, post, trim, Vector3(x, 0.65, 0.0))
	var pitch := PrismMesh.new()
	pitch.size = Vector3(1.9, 0.55, 1.6)
	part(hut, pitch, roof, Vector3(0.0, 1.5, 0.0))
	var cap := PrismMesh.new()
	cap.size = Vector3(1.95, 0.32, 1.66)
	part(hut, cap, snow, Vector3(0.0, 1.67, 0.0))
	var door := BoxMesh.new()
	door.size = Vector3(0.46, 0.85, 0.05)
	part(hut, door, material(Color("#5c3a24"), 0.5), Vector3(-0.38, 0.45, 0.71))
	var window := BoxMesh.new()
	window.size = Vector3(0.4, 0.34, 0.05)
	part(hut, window, glow(Color("#ffc66b"), 3.2), Vector3(0.38, 0.72, 0.71))
	var frame := BoxMesh.new()
	frame.size = Vector3(0.48, 0.42, 0.04)
	part(hut, frame, trim, Vector3(0.38, 0.72, 0.7))
	part(hut, cylinder(0.07, 0.6, -1.0, 24), metal(Color("#59616d"), 0.4), Vector3(0.55, 1.9, -0.3))
	part(hut, cylinder(0.095, 0.08, -1.0, 24), metal(Color("#59616d"), 0.4), Vector3(0.55, 2.2, -0.3))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ffb45a")
	lamp.light_energy = 1.6
	lamp.omni_range = 4.0
	lamp.position = Vector3(0.38, 0.7, 1.1)
	hut.add_child(lamp)
	return hut

class_name Course
extends Node3D
## The set: a toy-like clockwork garden at dusk. A cobbled path runs between two clipped hedges, past the hazards (hazards.gd), to a small round stone
## landing with a lantern post: the checkpoint. Everything is built from primitives and a few shaders, from one seed, so every run is the same garden.
## This file is the place, not the lesson: the lesson is checkpoint.gd.

const SEED := 20261202
## The landing: its middle, its radius and how high its stone stands.
const LANDING_AT := Vector3.ZERO
const LANDING_RADIUS := 1.8
const LANDING_HEIGHT := 0.1
## The path runs from here to the landing, this wide (half-width), between hedges.
const PATH_START_Z := -10.5
const PATH_HALF := 0.95
const HEDGE_OFFSET := 1.6
## The lantern post: where it stands and how tall, and where the lantern hangs on it.
const POST_AT := Vector3(0.95, 0.0, -0.45)
const POST_HEIGHT := 0.78
## The lantern is drawn this much bigger than its natural size, so it reads on a phone.
const LANTERN_SCALE := 1.4
const LANTERN_AT := Vector3(0.95, 1.0, -0.45)
## Where a plush sits on the landing's front step, and which way it faces (radians about Y).
const SEAT_AT := Vector3(0.0, 0.0, -0.1)
const SEAT_YAW := 0.1

var rng := RandomNumberGenerator.new()
## What the lesson drives: the lantern's glass, its flame and its halo.
var glass_material := StandardMaterial3D.new()
var flame_material := StandardMaterial3D.new()
var halo_material := StandardMaterial3D.new()
var halo := MeshInstance3D.new()
var clock_hand: Node3D


func build() -> void:
	rng.seed = SEED
	_ground()
	_path()
	_landing()
	_hedges()
	_garden()
	_tower()
	_post()


func shader_material(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


func plain(colour: Color, rough := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	return m


func _ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(120.0, 120.0)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = shader_material("res://lawn.gdshader")
	add_child(ground)


func _path() -> void:
	var length := absf(PATH_START_Z) + 0.5
	var strip := PlaneMesh.new()
	strip.size = Vector2(PATH_HALF * 2.0, length + 8.0)
	var cobbles := MeshInstance3D.new()
	cobbles.mesh = strip
	cobbles.material_override = shader_material("res://cobble.gdshader")
	cobbles.position = Vector3(0.0, 0.012, PATH_START_Z * 0.5 - 3.5)
	add_child(cobbles)
	# A kerb of low stones down each side.
	for side in [-1.0, 1.0]:
		var kerb := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.14, 0.09, length + 8.0)
		kerb.mesh = box
		kerb.position = Vector3(side * (PATH_HALF + 0.06), 0.045, PATH_START_Z * 0.5 - 3.5)
		kerb.material_override = plain(Color("#b9a79a"), 0.8)
		add_child(kerb)


func _landing() -> void:
	var stone := shader_material("res://cobble.gdshader")
	stone.set_shader_parameter(&"stone_w", 0.42)
	stone.set_shader_parameter(&"stone_l", 0.42)
	var step := MeshInstance3D.new()
	var lower := CylinderMesh.new()
	lower.top_radius = LANDING_RADIUS + 0.38
	lower.bottom_radius = LANDING_RADIUS + 0.42
	lower.height = LANDING_HEIGHT * 0.55
	lower.radial_segments = 64
	step.mesh = lower
	step.position.y = LANDING_HEIGHT * 0.275
	step.material_override = plain(Color("#a79488"), 0.85)
	add_child(step)
	var top := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = LANDING_RADIUS
	disc.bottom_radius = LANDING_RADIUS + 0.05
	disc.height = LANDING_HEIGHT
	disc.radial_segments = 64
	top.mesh = disc
	top.position.y = LANDING_HEIGHT * 0.5
	top.material_override = stone
	add_child(top)
	# A ring of paler stones round the rim.
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = LANDING_RADIUS - 0.07
	torus.outer_radius = LANDING_RADIUS + 0.07
	torus.rings = 64
	torus.ring_segments = 10
	rim.mesh = torus
	rim.position.y = LANDING_HEIGHT
	rim.material_override = plain(Color("#cdbfb2"), 0.75)
	add_child(rim)


func _hedges() -> void:
	var leaf := shader_material("res://hedge.gdshader")
	var z := PATH_START_Z - 0.4
	while z < 1.2:
		for side in [-1.0, 1.0]:
			var piece := MeshInstance3D.new()
			var capsule := CapsuleMesh.new()
			capsule.radius = 0.55
			capsule.height = 2.2
			capsule.radial_segments = 28
			capsule.rings = 8
			piece.mesh = capsule
			piece.rotation_degrees.x = 90.0
			piece.scale = Vector3(1.0, 1.0, 1.15)
			piece.position = Vector3(side * (PATH_HALF + HEDGE_OFFSET * 0.5 + 0.1), 0.52, z)
			piece.material_override = leaf
			add_child(piece)
		z += 2.0
	# Round topiary balls on short trunks stand at the corners of the landing's end of the hedge.
	for spot in [Vector3(2.55, 0.0, 0.2), Vector3(-2.5, 0.0, -2.6), Vector3(2.6, 0.0, -4.0), Vector3(-2.55, 0.0, -7.2), Vector3(2.6, 0.0, -8.8)]:
		_topiary(spot, rng.randf_range(0.5, 0.7))


func _topiary(at: Vector3, size: float) -> void:
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.06
	cylinder.bottom_radius = 0.08
	cylinder.height = 0.7
	trunk.mesh = cylinder
	trunk.position = at + Vector3(0.0, 0.35, 0.0)
	trunk.material_override = plain(Color("#6b4a36"), 0.85)
	add_child(trunk)
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = size
	sphere.height = size * 2.0
	sphere.radial_segments = 28
	sphere.rings = 14
	ball.mesh = sphere
	ball.position = at + Vector3(0.0, 0.7 + size * 0.8, 0.0)
	ball.material_override = shader_material("res://hedge.gdshader")
	add_child(ball)


## Round trees and flower beds beyond the hedges, so the lawn has an edge and the eye has something to read depth by.
func _garden() -> void:
	var leaf := shader_material("res://hedge.gdshader")
	for i in 22:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * rng.randf_range(4.5, 11.0), 0.0, rng.randf_range(-24.0, 3.0))
		var size := rng.randf_range(0.9, 1.6)
		var trunk := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.1 * size
		cylinder.bottom_radius = 0.14 * size
		cylinder.height = 1.6 * size
		trunk.mesh = cylinder
		trunk.position = at + Vector3(0.0, 0.8 * size, 0.0)
		trunk.material_override = plain(Color("#6b4a36"), 0.85)
		add_child(trunk)
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 24
		sphere.rings = 12
		crown.mesh = sphere
		crown.scale = Vector3(size, size * 1.05, size)
		crown.position = at + Vector3(0.0, 1.6 * size + size * 0.7, 0.0)
		crown.material_override = leaf
		add_child(crown)
	# Flower beds: low mounds of blossoms along the outside of each hedge.
	for k in 10:
		for side in [-1.0, 1.0]:
			var mound := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 1.0
			sphere.height = 2.0
			sphere.radial_segments = 16
			sphere.rings = 8
			mound.mesh = sphere
			var s := rng.randf_range(0.25, 0.4)
			mound.scale = Vector3(s * 1.6, s * 0.8, s * 1.2)
			mound.position = Vector3(side * rng.randf_range(2.9, 3.6), s * 0.5, -k * 1.15 + rng.randf_range(-0.2, 0.9) - 0.5)
			var m := StandardMaterial3D.new()
			m.albedo_color = [Color("#ff7a90"), Color("#ffd24d"), Color("#f4f0ff"), Color("#ff9d4a")][rng.randi() % 4]
			m.roughness = 0.9
			mound.material_override = m
			add_child(mound)


## A clock tower at the far end of the path: a stone shaft, a clock face whose hand follows the course's clock, and a red cone of a roof.
func _tower() -> void:
	var base := Vector3(0.0, 0.0, -24.0)
	var shaft := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3.4, 9.0, 3.4)
	shaft.mesh = box
	shaft.position = base + Vector3(0.0, 4.5, 0.0)
	shaft.material_override = plain(Color("#d9b8a3"), 0.85)
	add_child(shaft)
	var roof := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 2.6
	cone.height = 4.0
	cone.radial_segments = 4
	roof.mesh = cone
	roof.rotation_degrees.y = 45.0
	roof.position = base + Vector3(0.0, 11.0, 0.0)
	roof.material_override = plain(Color("#c8453f"), 0.6)
	add_child(roof)
	var face := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.2
	disc.bottom_radius = 1.2
	disc.height = 0.12
	disc.radial_segments = 40
	face.mesh = disc
	face.rotation_degrees.x = 90.0
	face.position = base + Vector3(0.0, 6.6, 1.72)
	var face_mat := StandardMaterial3D.new()
	face_mat.albedo_color = Color("#fff3d6")
	face_mat.emission_enabled = true
	face_mat.emission = Color("#ffd89a")
	face_mat.emission_energy_multiplier = 0.5
	face.material_override = face_mat
	add_child(face)
	clock_hand = Node3D.new()
	clock_hand.position = base + Vector3(0.0, 6.6, 1.82)
	var hand := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(0.1, 0.95, 0.06)
	hand.mesh = bar
	hand.position.y = 0.45
	hand.material_override = plain(Color("#3a2a3a"), 0.5)
	clock_hand.add_child(hand)
	add_child(clock_hand)


func _post() -> void:
	var iron := plain(Color("#2c3a3a"), 0.4)
	iron.metallic = 0.6
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.2, 0.06), Vector2(0.13, 0.12), Vector2(0.08, 0.24), Vector2(0.055, 0.5),
		Vector2(0.05, POST_HEIGHT * 0.9), Vector2(0.09, POST_HEIGHT * 0.94), Vector2(0.0, POST_HEIGHT * 0.96),
	])
	var pole := MeshInstance3D.new()
	pole.mesh = Lathe.mesh(profile, 28, true)
	pole.material_override = iron
	pole.position = POST_AT
	add_child(pole)
	# The lantern: an iron cap and base, four corner bars, a glass box with a flame inside, and a ring to hang it by.
	var lantern := Node3D.new()
	lantern.position = LANTERN_AT
	lantern.scale = Vector3.ONE * LANTERN_SCALE
	add_child(lantern)
	glass_material.albedo_color = Color(0.95, 0.88, 0.72, 0.28)
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.roughness = 0.1
	glass_material.emission_enabled = true
	glass_material.emission = Color("#ffb04a")
	glass_material.emission_energy_multiplier = 0.0
	var glass := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.26, 0.34, 0.26)
	glass.mesh = box
	glass.material_override = glass_material
	lantern.add_child(glass)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var bar := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.026, 0.36, 0.026)
		bar.mesh = b
		bar.position = Vector3(corner.x * 0.132, 0.0, corner.y * 0.132)
		bar.material_override = iron
		lantern.add_child(bar)
	var cap := MeshInstance3D.new()
	var roof := CylinderMesh.new()
	roof.top_radius = 0.02
	roof.bottom_radius = 0.22
	roof.height = 0.14
	roof.radial_segments = 4
	cap.mesh = roof
	cap.rotation_degrees.y = 45.0
	cap.position.y = 0.25
	cap.material_override = iron
	lantern.add_child(cap)
	var floor_plate := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(0.3, 0.04, 0.3)
	floor_plate.mesh = plate
	floor_plate.position.y = -0.19
	floor_plate.material_override = iron
	lantern.add_child(floor_plate)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.035
	torus.outer_radius = 0.06
	ring.mesh = torus
	ring.rotation_degrees.x = 90.0
	ring.position.y = 0.36
	ring.material_override = iron
	lantern.add_child(ring)
	flame_material.albedo_color = Color("#ffe3a0")
	flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var flame := MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = 0.055
	bulb.height = 0.15
	flame.mesh = bulb
	flame.position.y = -0.04
	flame.material_override = flame_material
	flame.name = "Flame"
	lantern.add_child(flame)
	# The halo: a soft additive disc that always faces the camera, behind the glass.
	halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_material.albedo_texture = _glow_texture()
	halo_material.albedo_color = Color(1.0, 0.62, 0.25, 0.0)
	halo_material.disable_fog = true
	halo_material.no_depth_test = false
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	halo.mesh = quad
	halo.material_override = halo_material
	halo.position = Vector3(0.0, 0.0, 0.0)
	halo.scale = Vector3.ONE * 1.6
	lantern.add_child(halo)


func _glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	return texture


## The tower's clock hand follows the course's clock, so the clock keeps time while the hazards go on.
func set_time(seconds: float) -> void:
	clock_hand.rotation.z = -seconds * TAU / 60.0

class_name Rooftop
extends Node3D
## The set: a city rooftop on New Year's Eve, built in code from boxes, cylinders and a few shaders. A plank deck with a low parapet, two wooden
## water tanks on iron legs, a stair hut with a lamp over its door, strings of fairy lights across the sky and a skyline behind. Nothing here moves
## and nothing here is part of the lesson.

const DECK_X := 9.5
const DECK_FRONT := 6.0
const DECK_BACK := -6.6
const PARAPET_HEIGHT := 0.95
## The fairy lights hang between these two points, and sag this much between them.
const STRING_A := Vector3(-5.8, 2.9, -3.3)
const STRING_B := Vector3(4.3, 3.15, -2.6)
const STRING_SAG := 0.75
const BULB_EVERY := 0.28
const CONFETTI := 260

var lamps: Array[OmniLight3D] = []
var rng := RandomNumberGenerator.new()


func build() -> void:
	rng.seed = 20261231
	_deck()
	_parapet()
	_skyline()
	_tank(Vector3(-5.6, 0.0, -3.3), 1.25, 2.3, 2.8, 0.0)
	_tank(Vector3(5.7, 0.0, -4.7), 0.95, 1.8, 2.2, 1.0)
	_hut(Vector3(7.3, 0.0, -2.6))
	_vents()
	_poles()
	_fairy_lights(STRING_A, STRING_B, STRING_SAG)
	_fairy_lights(Vector3(4.3, 3.15, -2.6), Vector3(7.0, 2.6, -2.2), 0.35)
	_confetti()
	_streamers()
	_party_table(Vector3(2.9, 0.0, -0.9))


func _material(colour: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = roughness
	m.metallic = metallic
	return m


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material, shadow := true) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material, sides := 24, top_radius := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node


func _deck() -> void:
	var shader := ShaderMaterial.new()
	shader.shader = load("res://deck.gdshader")
	var floor_box := _box(self, Vector3(DECK_X * 2.0, 0.3, DECK_FRONT - DECK_BACK), Vector3(0.0, -0.15, (DECK_FRONT + DECK_BACK) * 0.5), shader, false)
	floor_box.name = "Deck"
	# Sparks that reach the deck go out: a collider as wide as the deck, its top face level with the planks (the trail's material hides a spark on contact).
	var collider := GPUParticlesCollisionBox3D.new()
	collider.name = "DeckCollider"
	collider.size = Vector3(DECK_X * 2.0, 2.0, DECK_FRONT - DECK_BACK + 8.0)
	collider.position = Vector3(0.0, -1.0, (DECK_FRONT + DECK_BACK) * 0.5)
	add_child(collider)


func _parapet() -> void:
	var concrete := _material(Color("#2c2c3a"), 0.9)
	var cap := _material(Color("#3b3c4d"), 0.8)
	var width := DECK_X * 2.0
	var z := DECK_BACK - 0.2
	_box(self, Vector3(width, PARAPET_HEIGHT, 0.4), Vector3(0.0, PARAPET_HEIGHT * 0.5, z), concrete)
	_box(self, Vector3(width, 0.09, 0.56), Vector3(0.0, PARAPET_HEIGHT + 0.045, z), cap)
	# Pilasters every few metres, and a darker course along the foot, so the wall is not one flat slab.
	for i in 9:
		var x := -DECK_X + 1.2 + i * 2.35
		_box(self, Vector3(0.34, PARAPET_HEIGHT + 0.14, 0.5), Vector3(x, (PARAPET_HEIGHT + 0.14) * 0.5, z + 0.05), cap)
	_box(self, Vector3(width, 0.14, 0.46), Vector3(0.0, 0.07, z + 0.03), _material(Color("#1c1d28"), 0.9), false)
	# The side walls run forward from the parapet's ends.
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.4, PARAPET_HEIGHT, DECK_FRONT - DECK_BACK + 0.4), Vector3(side * (DECK_X + 0.2), PARAPET_HEIGHT * 0.5, (DECK_FRONT + DECK_BACK) * 0.5), concrete)


## The skyline: blocks in three depth rows, each with its own window pattern, some with a setback on top.
func _skyline() -> void:
	var rows := [[-16.0, 5, 9.0, 4.0], [-30.0, 8, 15.0, 7.0], [-52.0, 11, 22.0, 11.0], [-85.0, 14, 34.0, 16.0]]
	for row in rows:
		var z: float = row[0]
		var count: int = row[1]
		var spread := absf(z) * 1.3 + 8.0
		for i in count:
			var x := lerpf(-spread, spread, (float(i) + rng.randf_range(0.1, 0.9)) / float(count))
			var width: float = rng.randf_range(4.0, 9.0) * (0.6 + absf(z) / 60.0)
			var height: float = rng.randf_range(row[2] * 0.45, row[2])
			var depth: float = rng.randf_range(5.0, 11.0)
			_building(Vector3(x, 0.0, z + rng.randf_range(-3.0, 3.0)), Vector3(width, height, depth))


func _building(at: Vector3, size: Vector3) -> void:
	var shader := ShaderMaterial.new()
	shader.shader = load("res://building.gdshader")
	shader.set_shader_parameter(&"seed", rng.randf_range(1.0, 90.0))
	shader.set_shader_parameter(&"lit_share", rng.randf_range(0.2, 0.5))
	shader.set_shader_parameter(&"floor_height", rng.randf_range(0.85, 1.15) * (1.0 + absf(at.z) / 90.0))
	shader.set_shader_parameter(&"bay_width", rng.randf_range(0.8, 1.2) * (1.0 + absf(at.z) / 90.0))
	var node := _box(self, size, at + Vector3(0.0, size.y * 0.5, 0.0), shader, false)
	node.name = "Building"
	# A setback on the roof, and now and then a mast with a red light on it.
	if rng.randf() < 0.65:
		var top := Vector3(size.x * rng.randf_range(0.4, 0.7), size.y * rng.randf_range(0.08, 0.16), size.z * rng.randf_range(0.4, 0.7))
		_box(self, top, at + Vector3(rng.randf_range(-0.2, 0.2) * size.x, size.y + top.y * 0.5, 0.0), shader, false)
	if rng.randf() < 0.3:
		var lamp := _material(Color("#ff3a2a"), 0.4)
		lamp.emission_enabled = true
		lamp.emission = Color("#ff2a1a")
		lamp.emission_energy_multiplier = 3.0
		var mast := _cylinder(self, 0.06, 3.0, at + Vector3(size.x * 0.2, size.y + 1.5, 0.0), _material(Color("#15151d")), 6)
		mast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bulb := SphereMesh.new()
		bulb.radius = 0.16
		bulb.height = 0.32
		bulb.radial_segments = 8
		bulb.rings = 4
		var bulb_node := MeshInstance3D.new()
		bulb_node.mesh = bulb
		bulb_node.material_override = lamp
		bulb_node.position = at + Vector3(size.x * 0.2, size.y + 3.0, 0.0)
		bulb_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bulb_node)


## A wooden water tank on iron legs, with a conical roof.
func _tank(at: Vector3, radius: float, height: float, leg_height: float, seed: float) -> void:
	var root := Node3D.new()
	root.name = "Tank"
	root.position = at
	add_child(root)
	var shader := ShaderMaterial.new()
	shader.shader = load("res://tank.gdshader")
	shader.set_shader_parameter(&"seed", seed)
	shader.set_shader_parameter(&"height_m", height)
	_cylinder(root, radius, height, Vector3(0.0, leg_height + height * 0.5, 0.0), shader, 40, radius * 0.97)
	var iron := _material(Color("#14151c"), 0.55, 0.55)
	var roof := _cylinder(root, radius * 1.06, 0.7, Vector3(0.0, leg_height + height + 0.35, 0.0), _material(Color("#22232e"), 0.7, 0.3), 40, 0.04)
	roof.name = "Roof"
	_cylinder(root, 0.05, 0.22, Vector3(0.0, leg_height + height + 0.78, 0.0), iron, 8)
	# Four iron legs, braced by two rings of cross bars.
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var p := Vector3(cos(a), 0.0, sin(a)) * radius * 0.78
		_cylinder(root, 0.055, leg_height, p + Vector3(0.0, leg_height * 0.5, 0.0), iron, 8)
		var b := TAU * (k + 1.5) / 4.0
		var q := Vector3(cos(b), 0.0, sin(b)) * radius * 0.78
		for level in [0.3, 0.62]:
			var mid := (p + q) * 0.5 + Vector3(0.0, leg_height * level, 0.0)
			var bar := _box(root, Vector3((q - p).length(), 0.035, 0.035), mid, iron, false)
			bar.rotation.y = -atan2(q.z - p.z, q.x - p.x)
	_cylinder(root, radius * 0.9, 0.08, Vector3(0.0, leg_height - 0.04, 0.0), _material(Color("#2a2a35"), 0.8), 32)


func _hut(at: Vector3) -> void:
	var root := Node3D.new()
	root.name = "StairHut"
	root.position = at
	add_child(root)
	var wall := _material(Color("#34343f"), 0.9)
	_box(root, Vector3(2.6, 2.7, 2.2), Vector3(0.0, 1.35, 0.0), wall)
	_box(root, Vector3(2.9, 0.16, 2.5), Vector3(0.0, 2.78, 0.0), _material(Color("#23232d"), 0.85))
	var door := _material(Color("#5c2a2a"), 0.6)
	_box(root, Vector3(0.95, 1.9, 0.07), Vector3(-0.35, 0.95, 1.12), door, false)
	_box(root, Vector3(1.1, 0.07, 0.12), Vector3(-0.35, 1.93, 1.14), _material(Color("#bfbfc9"), 0.5), false)
	var knob := _material(Color("#e0b252"), 0.3, 0.8)
	var ball := SphereMesh.new()
	ball.radius = 0.045
	ball.height = 0.09
	var knob_node := MeshInstance3D.new()
	knob_node.mesh = ball
	knob_node.material_override = knob
	knob_node.position = Vector3(-0.0, 0.95, 1.18)
	root.add_child(knob_node)
	# The lamp over the door: a warm bulb in a cage, and a pool of its light on the deck.
	var glow := _material(Color("#fff0c8"), 0.4)
	glow.emission_enabled = true
	glow.emission = Color("#ffd58a")
	glow.emission_energy_multiplier = 3.0
	var bulb := SphereMesh.new()
	bulb.radius = 0.1
	bulb.height = 0.2
	var bulb_node := MeshInstance3D.new()
	bulb_node.mesh = bulb
	bulb_node.material_override = glow
	bulb_node.position = Vector3(-0.35, 2.15, 1.3)
	bulb_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bulb_node)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffb766")
	light.light_energy = 1.1
	light.omni_range = 5.0
	light.shadow_enabled = false
	light.position = Vector3(-0.35, 2.15, 1.5)
	root.add_child(light)
	lamps.append(light)


## Vents, an air-conditioning box and a chimney along the back, to break up the parapet's line.
func _vents() -> void:
	var metal := _material(Color("#4a4c5c"), 0.45, 0.6)
	var dark := _material(Color("#20212b"), 0.8)
	_box(self, Vector3(1.6, 0.9, 1.0), Vector3(1.8, 0.45, -5.3), metal)
	_box(self, Vector3(1.64, 0.06, 1.04), Vector3(1.8, 0.93, -5.3), dark, false)
	for k in 5:
		_box(self, Vector3(0.04, 0.55, 0.02), Vector3(1.2 + k * 0.3, 0.45, -4.78), dark, false)
	_cylinder(self, 0.16, 1.5, Vector3(-1.4, 0.75, -5.6), metal, 14)
	_cylinder(self, 0.26, 0.08, Vector3(-1.4, 1.53, -5.6), dark, 14)
	_box(self, Vector3(0.9, 1.7, 0.9), Vector3(-7.2, 0.85, -4.4), _material(Color("#3d2c2c"), 0.95))
	_box(self, Vector3(1.05, 0.12, 1.05), Vector3(-7.2, 1.76, -4.4), dark)


## Two lamp poles carry the fairy lights.
func _poles() -> void:
	var iron := _material(Color("#17181f"), 0.55, 0.5)
	for end in [STRING_B, Vector3(7.0, 2.6, -2.2)]:
		var e: Vector3 = end
		_cylinder(self, 0.04, e.y + 0.1, Vector3(e.x, (e.y + 0.1) * 0.5, e.z), iron, 8)
		_cylinder(self, 0.16, 0.06, Vector3(e.x, 0.03, e.z), iron, 12)


## A string of bulbs: a thin wire along a sagging curve, and a bulb every BULB_EVERY metres drawn as one MultiMesh. A few real lights along it
## give the deck and the plush a warm glow.
func _fairy_lights(a: Vector3, b: Vector3, sag: float, bulb_radius := 0.055, glow := 2.4, with_lights := true) -> void:
	var length := a.distance_to(b)
	var count := int(length / BULB_EVERY)
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in count + 1:
		var t := float(i) / float(count)
		var p := a.lerp(b, t)
		p.y -= sag * 4.0 * t * (1.0 - t)
		points.append(p)
		radii.append(0.008)
	var wire := MeshInstance3D.new()
	wire.mesh = Lathe.tube(points, radii, 5)
	wire.material_override = _material(Color("#0c0c10"), 0.6)
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire)
	var bulb := SphereMesh.new()
	bulb.radius = bulb_radius
	bulb.height = bulb_radius * 2.0
	bulb.radial_segments = 8
	bulb.rings = 4
	var bulb_material := StandardMaterial3D.new()
	bulb_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb_material.vertex_color_use_as_albedo = true
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = bulb
	multi.instance_count = count
	var tints := [Color(1.0, 0.82, 0.5), Color(1.0, 0.6, 0.55), Color(0.65, 0.85, 1.0), Color(1.0, 0.93, 0.7), Color(0.75, 1.0, 0.75)]
	for i in count:
		var t := (float(i) + 0.5) / float(count)
		var p := a.lerp(b, t)
		p.y -= sag * 4.0 * t * (1.0 - t) + 0.07
		multi.set_instance_transform(i, Transform3D(Basis(), p))
		var tint: Color = tints[i % tints.size()]
		multi.set_instance_color(i, Color(tint.r * glow, tint.g * glow, tint.b * glow))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = bulb_material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	for k in (3 if with_lights else 0):
		var t := (k + 0.5) / 3.0
		var p := a.lerp(b, t)
		p.y -= sag * 4.0 * t * (1.0 - t) + 0.15
		var light := OmniLight3D.new()
		light.light_color = Color("#ffc47a")
		light.light_energy = 0.55
		light.omni_range = 4.6
		light.shadow_enabled = false
		light.position = p
		add_child(light)
		lamps.append(light)


## Confetti on the deck: small flat flecks of paper in party colours, scattered with a fixed seed.
func _confetti() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.075, 0.032)
	quad.orientation = PlaneMesh.FACE_Y
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.6
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = quad
	multi.instance_count = CONFETTI
	var colours := [Color("#ff4d6d"), Color("#ffd23f"), Color("#3ddc97"), Color("#4cc9f0"), Color("#c77dff"), Color("#ffffff")]
	for i in CONFETTI:
		var p := Vector3(rng.randf_range(-3.2, 3.2), 0.004 + i * 0.00002, rng.randf_range(-1.6, 3.4))
		multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p))
		multi.set_instance_color(i, colours[rng.randi() % colours.size()])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## Paper streamers lying in loose curls on the deck in front of the plushes, so the foreground has something in it.
func _streamers() -> void:
	var colours := [Color("#ff4d6d"), Color("#ffd23f"), Color("#4cc9f0"), Color("#c77dff"), Color("#3ddc97")]
	for k in 7:
		var start := Vector3(rng.randf_range(-3.0, 3.2), 0.012, rng.randf_range(0.9, 3.3))
		var heading := rng.randf() * TAU
		var points := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 40:
			var t := float(i) / 39.0
			var turn := heading + sin(t * 5.0 + k) * 1.1
			start += Vector3(cos(turn), 0.0, sin(turn)) * 0.055
			points.append(start + Vector3(0.0, 0.006 * sin(t * 30.0), 0.0))
			radii.append(0.011)
		var ribbon := MeshInstance3D.new()
		ribbon.mesh = Lathe.tube(points, radii, 4)
		ribbon.material_override = _material(colours[k % colours.size()], 0.55)
		ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ribbon.scale = Vector3(1.0, 0.35, 1.0)
		add_child(ribbon)


## A low table with paper cups, a bowl and spare party hats, off to one side.
func _party_table(at: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Table"
	root.position = at
	add_child(root)
	var top := _material(Color("#6b4a2e"), 0.6)
	_box(root, Vector3(1.3, 0.07, 0.7), Vector3(0.0, 0.62, 0.0), top)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(root, Vector3(0.07, 0.62, 0.07), Vector3(sx * 0.58, 0.31, sz * 0.28), _material(Color("#2c2018"), 0.7), false)
	var colours := [Color("#ff4d6d"), Color("#ffd23f"), Color("#4cc9f0")]
	for i in 3:
		var cup := _cylinder(root, 0.06, 0.1, Vector3(-0.35 + i * 0.12, 0.71, 0.1), _material(colours[i], 0.5), 14, 0.075)
		cup.rotation.z = 0.0
	var bowl := _cylinder(root, 0.16, 0.12, Vector3(0.28, 0.72, -0.05), _material(Color("#e8e4ef"), 0.35, 0.2), 20, 0.2)
	bowl.name = "Bowl"
	for i in 3:
		var hat_profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.0, 0.2)])
		var hat := MeshInstance3D.new()
		hat.mesh = Lathe.mesh(hat_profile, 18, true)
		hat.material_override = _material(colours[(i + 1) % 3], 0.5)
		hat.position = Vector3(0.1 + i * 0.1, 0.655, 0.2)
		hat.rotation_degrees = Vector3(0.0, 0.0, 70.0 - i * 12.0)
		root.add_child(hat)

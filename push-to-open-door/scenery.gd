class_name Scenery
extends Node3D
## The old attic at night and the small storage room behind its door. The attic runs from the camera's end (+Z) to the wall with
## the door in it (Z = 0); the storage room goes on behind the wall (-Z). Everything here is built from primitives and three shaders:
## the wood, the dust motes in the moonbeam and the plush's own. This file is the set, not the lesson: the door's physics are in door.gd.

const SEED := 20261201
## Visual layers, so the lights of the attic and the lights of the storage room each keep to their own place: layer 1 is the attic, layer 2 the
## door casing (which the moon does not rake, so it cannot glow like a pillar), layer 3 the storage room and the plush.
const LAYER_ATTIC := 1
const LAYER_CASING := 2
const CASING_ENERGY := 0.7
const LAYER_FAR := 4
## The attic: half its width, the height of the knee walls, the ridge, and how far it runs from the door wall.
const HALF := 2.3
const KNEE := 1.1
const RIDGE := 3.2
const LENGTH := 7.4
const WALL_THICK := 0.3
## The doorway in the wall, and where the door's hinge is: the left edge of the leaf.
const OPENING_WIDTH := 0.98
const OPENING_HEIGHT := 2.0
const HINGE_AT := Vector3(-0.47, 0.01, 0.0)
## The round window beside the door.
const WINDOW_AT := Vector3(-2.4, 1.6, 0.0)
const WINDOW_RADIUS := 0.3
## The storage room behind the wall: half its width, how deep it goes and how high it is.
const FAR_HALF := 1.7
const FAR_DEPTH := 3.0
const FAR_HEIGHT := 2.5
## The crate the plush sits on, its footprint and its height.
const CRATE_AT := Vector3(0.1, 0.0, -1.5)
const CRATE_SIZE := Vector3(0.84, 0.52, 0.64)

var rng := RandomNumberGenerator.new()
## What the lights need from the set.
var moon := SpotLight3D.new()
var candle_light := OmniLight3D.new()
var far_fill := OmniLight3D.new()
var face_fill := SpotLight3D.new()
var attic_fill := OmniLight3D.new()
var flame_material := StandardMaterial3D.new()
var door_leaf: Node3D
var knob_at := Vector3.ZERO


## Everything under this node is seen, and lit, as part of the storage room.
func put_on_far_layer(node: Node) -> void:
	var visual := node as GeometryInstance3D
	if visual != null:
		visual.layers = LAYER_FAR
	for child in node.get_children():
		put_on_far_layer(child)


func wood(tint: Color, along: Vector3, across: Vector3, plank: float, grain := 0.45, dust := 0.35, edge := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://attic_wood.gdshader")
	m.set_shader_parameter(&"tint", tint)
	m.set_shader_parameter(&"along", along)
	m.set_shader_parameter(&"across", across)
	m.set_shader_parameter(&"plank", plank)
	m.set_shader_parameter(&"grain", grain)
	m.set_shader_parameter(&"dust", dust)
	m.set_shader_parameter(&"edge_light", edge)
	return m


func plain(colour: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func box(parent: Node, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation_degrees = rot
	parent.add_child(node)
	return node


func build() -> void:
	rng.seed = SEED
	_attic_shell()
	_gable_wall()
	_window()
	_beams()
	_props()
	_far_room()
	_moon()
	_motes()
	for child in get_children():
		if child is Node3D and child.position.z < -0.2:
			put_on_far_layer(child)


## The floor, the knee walls and the two roof slopes.
func _attic_shell() -> void:
	var floor_mat := wood(Color("#3a2716"), Vector3(0, 0, 1), Vector3(1, 0, 0), 0.22, 0.5, 0.5)
	box(self, Vector3(0, -0.05, LENGTH * 0.5 - 0.3), Vector3(HALF * 2.0 + 0.2, 0.1, LENGTH + 0.6), floor_mat)
	var wall_mat := wood(Color("#2a1c12"), Vector3(0, 0, 1), Vector3(0, 1, 0), 0.2, 0.4, 0.4)
	for side in [-1.0, 1.0]:
		box(self, Vector3(side * (HALF + 0.05), KNEE * 0.5, LENGTH * 0.5 - 0.3), Vector3(0.1, KNEE, LENGTH + 0.6), wall_mat)
	var slope := rad_to_deg(atan2(RIDGE - KNEE, HALF))
	var length := Vector2(HALF, RIDGE - KNEE).length() + 0.25
	var roof_mat := wood(Color("#2e1f14"), Vector3(0, 0, 1), Vector3(1, 0, 0), 0.26, 0.45, 0.45)
	for side in [-1.0, 1.0]:
		var mid := Vector3(side * HALF * 0.5, (KNEE + RIDGE) * 0.5 + 0.04, LENGTH * 0.5 - 0.3)
		box(self, mid, Vector3(length, 0.06, LENGTH + 0.6), roof_mat, Vector3(0, 0, -side * slope))


## The wall with the door and the window in it, carved out of one thick slab.
func _gable_wall() -> void:
	var combiner := CSGCombiner3D.new()
	combiner.use_collision = false
	add_child(combiner)
	var slab := CSGBox3D.new()
	slab.size = Vector3(HALF * 2.0 + 0.2, RIDGE + 0.4, WALL_THICK)
	slab.position = Vector3(0, (RIDGE + 0.4) * 0.5, 0)
	slab.material = wood(Color("#33231a"), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.19, 0.4, 0.45)
	combiner.add_child(slab)
	var opening := CSGBox3D.new()
	opening.operation = CSGShape3D.OPERATION_SUBTRACTION
	opening.size = Vector3(OPENING_WIDTH, OPENING_HEIGHT, WALL_THICK + 0.2)
	opening.position = Vector3(0.0, OPENING_HEIGHT * 0.5, 0)
	combiner.add_child(opening)
	var round_hole := CSGCylinder3D.new()
	round_hole.operation = CSGShape3D.OPERATION_SUBTRACTION
	round_hole.radius = WINDOW_RADIUS
	round_hole.height = WALL_THICK + 0.2
	round_hole.sides = 64
	round_hole.rotation_degrees = Vector3(90, 0, 0)
	round_hole.position = WINDOW_AT
	combiner.add_child(round_hole)
	# The casing round the doorway, on the attic side: two uprights and a head, a little proud of the wall.
	var trim := wood(Color("#4a3a2c"), Vector3(0, 1, 0), Vector3(1, 0, 0), 0.0, 0.35, 0.3, 0.05)
	var z := WALL_THICK * 0.5 + 0.02
	for side in [-1.0, 1.0]:
		box(self, Vector3(side * (OPENING_WIDTH * 0.5 + 0.06), OPENING_HEIGHT * 0.5 + 0.04, z), Vector3(0.12, OPENING_HEIGHT + 0.08, 0.04), trim).layers = LAYER_CASING
	box(self, Vector3(0, OPENING_HEIGHT + 0.1, z), Vector3(OPENING_WIDTH + 0.36, 0.12, 0.05), trim).layers = LAYER_CASING
	# A thin lining on each side of the opening and under its head, so the faces the open door shows are lit like the casing: a dim,
	# nearly neutral light, not the cool fill that lights the wall (which made them glow like a pillar).
	for side in [-1.0, 1.0]:
		box(self, Vector3(side * (OPENING_WIDTH * 0.5 - 0.006), OPENING_HEIGHT * 0.5, 0.0), Vector3(0.012, OPENING_HEIGHT, WALL_THICK), trim).layers = LAYER_CASING
	box(self, Vector3(0, OPENING_HEIGHT - 0.006, 0.0), Vector3(OPENING_WIDTH, 0.012, WALL_THICK), trim).layers = LAYER_CASING
	# The sill: a worn step in the doorway.
	box(self, Vector3(0, 0.02, 0.0), Vector3(OPENING_WIDTH, 0.04, WALL_THICK + 0.02), wood(Color("#2c1d12"), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.0, 0.3, 0.5))


## The small round window: a ring, two bars and a pane that glows pale blue with the moon behind it.
func _window() -> void:
	var holder := Node3D.new()
	holder.position = WINDOW_AT + Vector3(0, 0, 0.02)
	add_child(holder)
	var ring := TorusMesh.new()
	ring.inner_radius = WINDOW_RADIUS - 0.015
	ring.outer_radius = WINDOW_RADIUS + 0.075
	ring.rings = 48
	ring.ring_segments = 12
	var ring_node := MeshInstance3D.new()
	ring_node.mesh = ring
	ring_node.rotation_degrees = Vector3(90, 0, 0)
	ring_node.material_override = wood(Color("#4a3320"), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.0, 0.3, 0.3, 0.4)
	holder.add_child(ring_node)
	var bar_mat := wood(Color("#3b281a"), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.0, 0.3, 0.4, 0.3)
	box(holder, Vector3.ZERO, Vector3(WINDOW_RADIUS * 2.0, 0.035, 0.04), bar_mat)
	box(holder, Vector3.ZERO, Vector3(0.035, WINDOW_RADIUS * 2.0, 0.04), bar_mat)
	var glass := CylinderMesh.new()
	glass.top_radius = WINDOW_RADIUS
	glass.bottom_radius = WINDOW_RADIUS
	glass.height = 0.01
	glass.radial_segments = 64
	var pane := MeshInstance3D.new()
	pane.mesh = glass
	pane.rotation_degrees = Vector3(90, 0, 0)
	pane.position = Vector3(0, 0, -0.05)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.2, 0.27, 0.45)
	glow.emission_enabled = true
	glow.emission = Color(0.3, 0.4, 0.66)
	glow.emission_energy_multiplier = 0.5
	pane.material_override = glow
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(pane)


## Rafters every metre or so, a ridge beam and collar ties: the depth that recedes toward the door.
func _beams() -> void:
	var beam := wood(Color("#3a2716"), Vector3(0, 0, 1), Vector3(1, 0, 0), 0.0, 0.5, 0.5, 0.25)
	var slope := rad_to_deg(atan2(RIDGE - KNEE, HALF))
	var length := Vector2(HALF, RIDGE - KNEE).length()
	var z := 0.55
	while z < LENGTH - 0.2:
		for side in [-1.0, 1.0]:
			var mid := Vector3(side * HALF * 0.5, (KNEE + RIDGE) * 0.5 - 0.06, z)
			var rafter := box(self, mid, Vector3(length, 0.17, 0.09), beam, Vector3(0, 0, -side * slope))
			rafter.name = "Rafter"
		var tie_y := 2.45
		var reach := HALF - (tie_y - KNEE) / (RIDGE - KNEE) * HALF
		box(self, Vector3(0, tie_y, z), Vector3(reach * 2.0, 0.1, 0.08), beam)
		z += 1.05
	box(self, Vector3(0, RIDGE - 0.1, LENGTH * 0.5 - 0.3), Vector3(0.16, 0.2, LENGTH + 0.4), beam)
	# A wall plate along each knee wall.
	for side in [-1.0, 1.0]:
		box(self, Vector3(side * (HALF - 0.05), KNEE + 0.02, LENGTH * 0.5 - 0.3), Vector3(0.12, 0.12, LENGTH + 0.4), beam)


func _props() -> void:
	var card := plain(Color("#8a6a46"), 0.95)
	var card_dark := plain(Color("#6e5236"), 0.95)
	var tape := plain(Color("#c9b88a"), 0.6)
	var dust := plain(Color("#b9b3a6"), 1.0)
	# A stack of cartons against the left knee wall, a small one on top with a dusty lid.
	var stack := [
		[Vector3(-1.78, 0.27, 1.05), Vector3(0.7, 0.54, 0.55), 6.0, card],
		[Vector3(-1.82, 0.78, 1.0), Vector3(0.58, 0.44, 0.5), -8.0, card_dark],
		[Vector3(-1.5, 0.2, 2.05), Vector3(0.5, 0.4, 0.42), 14.0, card_dark],
		[Vector3(-1.9, 0.24, 2.7), Vector3(0.6, 0.48, 0.48), -4.0, card],
		[Vector3(1.68, 0.22, 3.1), Vector3(0.55, 0.44, 0.45), 11.0, card],
	]
	for item in stack:
		var node := box(self, item[0], item[1], item[3], Vector3(0, item[2], 0))
		var size: Vector3 = item[1]
		box(node, Vector3(0, size.y * 0.5 + 0.004, 0), Vector3(size.x * 0.98, 0.012, size.z * 0.98), dust)
		box(node, Vector3(0, size.y * 0.5 + 0.012, 0), Vector3(0.07, 0.006, size.z * 1.0), tape)
	# A trunk with brass corners against the right wall.
	var trunk := wood(Color("#2c2016"), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.0, 0.4, 0.5)
	var brass := plain(Color("#b08a3c"), 0.35, 0.9)
	var trunk_node := box(self, Vector3(1.66, 0.3, 1.2), Vector3(0.62, 0.6, 1.05), trunk, Vector3(0, -4, 0))
	box(trunk_node, Vector3(0, 0.33, 0), Vector3(0.64, 0.08, 1.07), trunk)
	for dz in [-0.5, 0.5]:
		for dx in [-0.3, 0.3]:
			box(trunk_node, Vector3(dx, 0.33, dz), Vector3(0.05, 0.1, 0.05), brass)
	box(trunk_node, Vector3(-0.32, 0.06, 0), Vector3(0.015, 0.05, 0.12), brass)
	# A rolled rug leaning in the corner.
	var rug_roll := CylinderMesh.new()
	rug_roll.top_radius = 0.14
	rug_roll.bottom_radius = 0.14
	rug_roll.height = 1.5
	var roll := MeshInstance3D.new()
	roll.mesh = rug_roll
	roll.material_override = plain(Color("#5a2c2a"), 0.95)
	roll.position = Vector3(1.9, 0.78, 2.3)
	roll.rotation_degrees = Vector3(0, 0, 6)
	add_child(roll)
	# A tall lamp standing unlit on the other side of the door.
	var lamp_pole := CylinderMesh.new()
	lamp_pole.top_radius = 0.018
	lamp_pole.bottom_radius = 0.03
	lamp_pole.height = 1.5
	var pole := MeshInstance3D.new()
	pole.mesh = lamp_pole
	pole.material_override = brass
	pole.position = Vector3(1.45, 0.75, 0.7)
	add_child(pole)
	var shade := CylinderMesh.new()
	shade.top_radius = 0.1
	shade.bottom_radius = 0.2
	shade.height = 0.28
	var shade_node := MeshInstance3D.new()
	shade_node.mesh = shade
	shade_node.material_override = plain(Color("#6b5e48"), 0.95)
	shade_node.position = Vector3(1.45, 1.62, 0.7)
	add_child(shade_node)


## The storage room: a floor, three walls, a ceiling, the crate, a shelf of jars and the candle.
func _far_room() -> void:
	var floor_mat := wood(Color("#3a2a1c"), Vector3(0, 0, 1), Vector3(1, 0, 0), 0.2, 0.5, 0.4)
	box(self, Vector3(0, -0.05, -FAR_DEPTH * 0.5 - 0.1), Vector3(FAR_HALF * 2.0, 0.1, FAR_DEPTH), floor_mat)
	var wall_mat := plain(Color("#6a5a4a"), 0.95)
	box(self, Vector3(0, FAR_HEIGHT * 0.5, -FAR_DEPTH - 0.15), Vector3(FAR_HALF * 2.0, FAR_HEIGHT, 0.1), wall_mat)
	for side in [-1.0, 1.0]:
		box(self, Vector3(side * (FAR_HALF + 0.05), FAR_HEIGHT * 0.5, -FAR_DEPTH * 0.5 - 0.1), Vector3(0.1, FAR_HEIGHT, FAR_DEPTH), wall_mat)
	box(self, Vector3(0, FAR_HEIGHT + 0.05, -FAR_DEPTH * 0.5 - 0.1), Vector3(FAR_HALF * 2.0 + 0.2, 0.1, FAR_DEPTH), plain(Color("#3a3028"), 0.95))
	# Planks over the back wall, so it reads as boards and not as a flat colour.
	var boards := wood(Color("#4a3a2a"), Vector3(0, 1, 0), Vector3(1, 0, 0), 0.24, 0.4, 0.5)
	box(self, Vector3(0, FAR_HEIGHT * 0.5, -FAR_DEPTH - 0.09), Vector3(FAR_HALF * 2.0, FAR_HEIGHT, 0.04), boards)
	var crate_mat := wood(Color("#5a3d22"), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.17, 0.5, 0.4)
	var crate := box(self, CRATE_AT + Vector3(0, CRATE_SIZE.y * 0.5, 0), CRATE_SIZE, crate_mat)
	crate.name = "Crate"
	var slat := wood(Color("#3a2614"), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.0, 0.4, 0.3)
	for dx in [-0.4, 0.4]:
		box(crate, Vector3(dx, 0, 0), Vector3(0.05, CRATE_SIZE.y + 0.02, CRATE_SIZE.z + 0.02), slat)
	# A shelf along the right wall with a few jars and tins.
	var shelf := wood(Color("#3a2a1c"), Vector3(0, 0, 1), Vector3(1, 0, 0), 0.0, 0.4, 0.4)
	box(self, Vector3(FAR_HALF - 0.17, 1.15, -1.7), Vector3(0.3, 0.04, 1.8), shelf)
	box(self, Vector3(FAR_HALF - 0.17, 1.75, -1.7), Vector3(0.3, 0.04, 1.8), shelf)
	var jar := CylinderMesh.new()
	jar.top_radius = 0.07
	jar.bottom_radius = 0.07
	jar.height = 0.2
	var colours := [Color("#a86a2a"), Color("#6a8a4a"), Color("#8a3a3a"), Color("#c9b070")]
	for row in 2:
		for k in 5:
			var node := MeshInstance3D.new()
			node.mesh = jar
			node.material_override = plain(colours[(k + row) % 4], 0.35)
			node.position = Vector3(FAR_HALF - 0.17, 1.27 + row * 0.6, -1.0 - k * 0.32 - rng.randf() * 0.04)
			add_child(node)
	# Stacked boxes at the back left.
	var card := plain(Color("#7a5c3c"), 0.95)
	box(self, Vector3(-1.1, 0.3, -2.6), Vector3(0.8, 0.6, 0.6), card, Vector3(0, 8, 0))
	box(self, Vector3(-1.05, 0.8, -2.6), Vector3(0.6, 0.4, 0.5), card, Vector3(0, -6, 0))
	_candle()


## A candle in a brass dish at the back corner of the crate, beside the plush and not on it, with the lights of the storage room.
func _candle() -> void:
	var holder := Node3D.new()
	holder.position = CRATE_AT + Vector3(0.36, CRATE_SIZE.y, -0.12)
	add_child(holder)
	var dish := CylinderMesh.new()
	dish.top_radius = 0.075
	dish.bottom_radius = 0.055
	dish.height = 0.02
	var dish_node := MeshInstance3D.new()
	dish_node.mesh = dish
	dish_node.material_override = plain(Color("#b8923f"), 0.3, 0.95)
	dish_node.position = Vector3(0, 0.01, 0)
	holder.add_child(dish_node)
	var wax := CylinderMesh.new()
	wax.top_radius = 0.026
	wax.bottom_radius = 0.03
	wax.height = 0.13
	var wax_node := MeshInstance3D.new()
	wax_node.mesh = wax
	wax_node.material_override = plain(Color("#d8c9a4"), 0.7)
	wax_node.position = Vector3(0, 0.085, 0)
	holder.add_child(wax_node)
	var flame := SphereMesh.new()
	flame.radius = 0.016
	flame.height = 0.05
	var flame_node := MeshInstance3D.new()
	flame_node.mesh = flame
	flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_material.albedo_color = Color(1.0, 0.8, 0.5)
	flame_material.emission_enabled = true
	flame_material.emission = Color(1.0, 0.7, 0.35)
	flame_material.emission_energy_multiplier = 1.4
	flame_node.material_override = flame_material
	flame_node.position = Vector3(0, 0.178, 0)
	flame_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(flame_node)
	# Its light: warm, small and soft, from beside and behind the plush, so it lights the wall and the crate and the plush's edge, and
	# never the plush's eyes head on.
	candle_light.light_color = Color(1.0, 0.7, 0.4)
	candle_light.omni_range = 3.0
	candle_light.omni_attenuation = 1.6
	candle_light.shadow_enabled = true
	candle_light.position = holder.position + Vector3(0, 0.22, 0)
	add_child(candle_light)
	# A weak cool fill, so the room has a shape when it is lit at all.
	far_fill.light_color = Color(0.62, 0.7, 0.95)
	far_fill.omni_range = 4.2
	far_fill.light_cull_mask = LAYER_ATTIC | LAYER_FAR
	far_fill.position = Vector3(0.0, 2.1, -1.3)
	add_child(far_fill)
	# A soft warm light on the plush's face, from the doorway side and well above its eyes, so its face reads when it is lit.
	face_fill.light_color = Color(1.0, 0.84, 0.66)
	face_fill.spot_angle = 30.0
	face_fill.spot_range = 5.0
	face_fill.position = Vector3(-0.35, 1.9, -0.2)
	add_child(face_fill)
	face_fill.look_at_from_position(face_fill.position, CRATE_AT + Vector3(0.0, 0.9, 0.0), Vector3.UP)


## The moon, behind the round window: a spot light whose shadow the wall cuts to the window's shape. It shines in and down onto the floor.
const MOON_TARGET := Vector3(-0.5, 0.0, 1.7)


func _moon() -> void:
	moon.light_color = Color(0.55, 0.68, 1.0)
	moon.light_energy = 7.0
	moon.spot_angle = 24.0
	moon.spot_range = 9.0
	moon.spot_attenuation = 0.6
	moon.shadow_enabled = true
	moon.light_cull_mask = LAYER_ATTIC
	moon.light_volumetric_fog_energy = 1.0
	var dir := (MOON_TARGET - WINDOW_AT).normalized()
	moon.position = WINDOW_AT - dir * 2.2
	add_child(moon)
	moon.look_at_from_position(moon.position, MOON_TARGET, Vector3.UP)
	# A soft cool fill from above the camera, so the wall, the door and the floor read: the moonlight that gets in through the roof.
	attic_fill.light_color = Color(0.56, 0.66, 1.0)
	attic_fill.omni_range = 10.0
	attic_fill.light_energy = 1.7
	attic_fill.light_cull_mask = LAYER_ATTIC
	attic_fill.position = Vector3(0.3, 2.7, 2.2)
	add_child(attic_fill)
	# And one low from the camera's end, so the wall and the door face it. Neither fill reaches the storage room, which is lit only by
	# its own lights: with the door shut and those lights off, it is black.
	var low_fill := OmniLight3D.new()
	low_fill.light_color = Color(0.6, 0.68, 0.95)
	low_fill.omni_range = 9.0
	low_fill.light_energy = 0.9
	low_fill.light_cull_mask = LAYER_ATTIC
	low_fill.position = Vector3(0.0, 1.1, 5.2)
	add_child(low_fill)
	# The casing gets its own faint, nearly neutral light: enough that the door's edge reads against the wall, nothing like a glowing pillar.
	var casing_fill := OmniLight3D.new()
	casing_fill.light_color = Color(0.72, 0.74, 0.82)
	casing_fill.omni_range = 10.0
	casing_fill.light_energy = CASING_ENERGY
	casing_fill.light_cull_mask = LAYER_CASING
	casing_fill.position = Vector3(0.3, 2.7, 2.2)
	add_child(casing_fill)


## Dust motes in the moonbeam: a few hundred small quads that the shader moves, so they keep drifting while the game is held.
func _motes() -> void:
	var count := 260
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multi.mesh = quad
	multi.instance_count = count
	var from := moon.position
	var dir := (MOON_TARGET - WINDOW_AT).normalized()
	for i in count:
		var along := rng.randf_range(1.0, 7.0)
		var spread := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * (0.5 + along * 0.14)
		var at := from + dir * along + spread
		at.y = clampf(at.y, 0.25, 3.0)
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		multi.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 1.0))
	var material := ShaderMaterial.new()
	material.shader = preload("res://motes.gdshader")
	material.set_shader_parameter(&"beam_from", from)
	material.set_shader_parameter(&"beam_dir", dir)
	material.set_shader_parameter(&"beam_radius", 0.42)
	material.set_shader_parameter(&"beam_spread", 0.2)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 20.0
	add_child(node)


## The door leaf and its fittings, as children of the door's rigid body: boards, ledges, strap hinges and a brass knob.
func dress_door(body: Node3D) -> void:
	var w := Door.DOOR_WIDTH
	var h := Door.DOOR_HEIGHT
	var t := Door.DOOR_THICKNESS
	var leaf_mat := wood(Color("#5e4028"), Vector3(0, 1, 0), Vector3(1, 0, 0), 0.157, 0.5, 0.4, 0.2)
	door_leaf = Node3D.new()
	body.add_child(door_leaf)
	box(door_leaf, Vector3(w * 0.5, h * 0.5, 0), Vector3(w, h, t), leaf_mat)
	var ledge := wood(Color("#3a2616"), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.0, 0.4, 0.4, 0.4)
	for y in [0.3, h * 0.5, h - 0.3]:
		box(door_leaf, Vector3(w * 0.5, y, t * 0.5 + 0.012), Vector3(w - 0.06, 0.13, 0.026), ledge)
	var iron := plain(Color("#1c1b1d"), 0.55, 0.8)
	for y in [0.3, h - 0.3]:
		box(door_leaf, Vector3(0.2, y, t * 0.5 + 0.034), Vector3(0.4, 0.05, 0.016), iron)
		box(door_leaf, Vector3(0.01, y, 0.0), Vector3(0.05, 0.11, t + 0.02), iron)
	var brass := plain(Color("#b8923f"), 0.28, 0.95)
	knob_at = Vector3(w - 0.11, 1.0, t * 0.5)
	var plate := CylinderMesh.new()
	plate.top_radius = 0.045
	plate.bottom_radius = 0.045
	plate.height = 0.012
	var plate_node := MeshInstance3D.new()
	plate_node.mesh = plate
	plate_node.material_override = brass
	plate_node.position = knob_at + Vector3(0, 0, 0.034)
	plate_node.rotation_degrees = Vector3(90, 0, 0)
	door_leaf.add_child(plate_node)
	var neck := CylinderMesh.new()
	neck.top_radius = 0.012
	neck.bottom_radius = 0.015
	neck.height = 0.05
	var neck_node := MeshInstance3D.new()
	neck_node.mesh = neck
	neck_node.material_override = brass
	neck_node.position = knob_at + Vector3(0, 0, 0.06)
	neck_node.rotation_degrees = Vector3(90, 0, 0)
	door_leaf.add_child(neck_node)
	var ball := SphereMesh.new()
	ball.radius = 0.04
	ball.height = 0.08
	ball.radial_segments = 32
	ball.rings = 16
	var ball_node := MeshInstance3D.new()
	ball_node.mesh = ball
	ball_node.material_override = brass
	ball_node.position = knob_at + Vector3(0, 0, 0.1)
	door_leaf.add_child(ball_node)

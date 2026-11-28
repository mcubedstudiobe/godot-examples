class_name Props
extends RefCounted
## The desk and everything on the course, built from meshes and shaders with no textures: painted
## wooden toy blocks, a toy drum, a stack of books and a glossy rubber duck.

const WOOD := preload("res://wood.gdshader")
const TOY_BLOCK := preload("res://toy_block.gdshader")
const DRUM_BODY := preload("res://drum_body.gdshader")
const DRUM_SKIN := preload("res://drum_skin.gdshader")
const BOOK := preload("res://book.gdshader")

const BLOCK_PAINT := [Color(0.86, 0.17, 0.13), Color(0.12, 0.4, 0.82), Color(0.98, 0.72, 0.1), Color(0.18, 0.62, 0.3), Color(0.9, 0.42, 0.12)]
const BOOK_CLOTH := [Color(0.45, 0.06, 0.1), Color(0.07, 0.3, 0.2), Color(0.08, 0.14, 0.38), Color(0.62, 0.42, 0.06)]
const BOOK_HEIGHTS := [0.26, 0.22, 0.24, 0.18]
const BOOK_WIDTHS := [2.5, 2.3, 2.15, 2.0]
const BOOK_SHIFTS := [0.04, -0.07, 0.05, 0.0]


static func _instance(mesh: Mesh, material: Material, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	if not shadow:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _shader(shader: Shader, values := {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	return material


static func _prop(kind: StringName, spec: Dictionary) -> Prop:
	var prop := Prop.new()
	prop.kind = kind
	prop.spec = spec
	prop.name = String(spec.get("name", kind))
	# Their springs stop when the game is held, like everything else in the lesson.
	prop.process_mode = Node.PROCESS_MODE_PAUSABLE
	return prop


static func make(spec: Dictionary) -> Prop:
	var prop: Prop
	match spec["kind"]:
		&"block": prop = _block(spec)
		&"drum": prop = _drum(spec)
		&"books": prop = _books(spec)
		_: prop = _duck(spec)
	prop.position.x = (float(spec["x0"]) + float(spec["x1"])) * 0.5
	return prop


## The desk: a thick varnished top, a front with drawers and brass knobs, across the whole course.
static func make_desk() -> Prop:
	var prop := _prop(&"desk", {"name": &"desk"})
	var x0 := Course.DESK_X0
	var x1 := Course.DESK_X1
	var top := _shader(WOOD, {"seed": 3.0, "gloss": 0.42})
	var slab := _instance(Shapes.rounded_box(Vector3(x1 - x0, Course.PLATFORM_THICKNESS, 3.8), 0.05), top, Vector3((x0 + x1) * 0.5, -Course.PLATFORM_THICKNESS * 0.5, -0.7))
	prop.add_child(slab)
	var front := _shader(WOOD, {"seed": 9.0, "gloss": 0.3, "dark": Color(0.2, 0.09, 0.04), "light": Color(0.5, 0.28, 0.12), "plank_width": 1.2})
	prop.add_child(_instance(Shapes.rounded_box(Vector3(x1 - x0, 1.7, 0.3), 0.04), front, Vector3((x0 + x1) * 0.5, -1.15, 1.0)))
	var knob_mesh := SphereMesh.new()
	knob_mesh.radius = 0.09
	knob_mesh.height = 0.18
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.85, 0.62, 0.22)
	brass.metallic = 0.9
	brass.roughness = 0.3
	var drawer_mesh := Shapes.rounded_box(Vector3(2.9, 1.25, 0.12), 0.05)
	var drawer_material := _shader(WOOD, {"seed": 14.0, "gloss": 0.5, "plank_width": 0.7, "dark": Color(0.3, 0.14, 0.065), "light": Color(0.7, 0.42, 0.2)})
	var x := x0 + 1.9
	while x < x1 - 1.0:
		prop.add_child(_instance(drawer_mesh, drawer_material, Vector3(x, -1.1, 1.2)))
		prop.add_child(_instance(knob_mesh, brass, Vector3(x, -0.95, 1.31), false))
		x += 3.2
	return prop


static func _block(spec: Dictionary) -> Prop:
	var prop := _prop(&"block", spec)
	var width := float(spec["x1"]) - float(spec["x0"])
	var top := float(spec["top"])
	var index: int = spec["colour"]
	var pivot := Node3D.new()
	prop.add_child(pivot)
	prop.parts["pivot"] = pivot
	var material := _shader(TOY_BLOCK, {"paint": BLOCK_PAINT[index], "shape": index, "seed": float(index) * 1.7})
	pivot.add_child(_instance(Shapes.rounded_box(Vector3(width, top, 1.3), 0.09), material, Vector3(0.0, top * 0.5, 0.0)))
	return prop


static func _drum(spec: Dictionary) -> Prop:
	var prop := _prop(&"drum", spec)
	var radius := (float(spec["x1"]) - float(spec["x0"])) * 0.5
	var top := float(spec["top"])
	var shell := Node3D.new()
	prop.add_child(shell)
	prop.parts["shell"] = shell
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius * 0.965
	cylinder.bottom_radius = radius * 0.965
	cylinder.height = top - 0.06
	cylinder.radial_segments = 112
	cylinder.rings = 1
	cylinder.cap_top = false
	cylinder.cap_bottom = false
	shell.add_child(_instance(cylinder, _shader(DRUM_BODY), Vector3(0.0, (top - 0.06) * 0.5 + 0.015, 0.0)))
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.9, 0.7, 0.28)
	gold.metallic = 0.85
	gold.roughness = 0.26
	for y in [0.055, top - 0.075]:
		var hoop := TorusMesh.new()
		hoop.inner_radius = radius * 0.965
		hoop.outer_radius = radius * 1.045
		hoop.rings = 112
		hoop.ring_segments = 16
		shell.add_child(_instance(hoop, gold, Vector3(0.0, y, 0.0)))
	var lug := Shapes.rounded_box(Vector3(0.1, top - 0.2, 0.07), 0.025, 3)
	for i in 14:
		var a := float(i) / 14.0 * TAU
		var node := _instance(lug, gold, Vector3(sin(a) * radius * 0.985, (top - 0.06) * 0.5 + 0.015, cos(a) * radius * 0.985), false)
		node.rotation.y = a
		shell.add_child(node)
	# The drumhead.
	var skin_mat := _shader(DRUM_SKIN, {"radius": radius * 1.0})
	prop.skin_material = skin_mat
	var skin := _instance(Shapes.disc(radius * 0.99, 40, 96), skin_mat, Vector3(0.0, top - 0.012, 0.0), false)
	shell.add_child(skin)
	# Two drumsticks leaning on the drum's far side.
	var sticks := Node3D.new()
	prop.add_child(sticks)
	prop.parts["sticks"] = sticks
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.9, 0.72, 0.45)
	wood.roughness = 0.4
	wood.clearcoat = 0.6
	var stick_mesh := CylinderMesh.new()
	stick_mesh.top_radius = 0.03
	stick_mesh.bottom_radius = 0.042
	stick_mesh.height = 1.15
	var tip := SphereMesh.new()
	tip.radius = 0.062
	tip.height = 0.124
	for k in 2:
		var stick := Node3D.new()
		stick.position = Vector3(radius + 0.55 + 0.32 * k, 0.0, 0.5 + 0.18 * k)
		stick.rotation.z = 0.75 + 0.1 * k
		stick.add_child(_instance(stick_mesh, wood, Vector3(0.0, 0.575, 0.0)))
		stick.add_child(_instance(tip, wood, Vector3(0.0, 1.17, 0.0)))
		sticks.add_child(stick)
	return prop


static func _books(spec: Dictionary) -> Prop:
	var prop := _prop(&"books", spec)
	var stack := Node3D.new()
	prop.add_child(stack)
	prop.parts["stack"] = stack
	var y := 0.0
	for i in 4:
		var size := Vector3(BOOK_WIDTHS[i], BOOK_HEIGHTS[i], 1.4 - 0.05 * float(i % 2))
		var material := _shader(BOOK, {"cloth": BOOK_CLOTH[i], "half_size": size * 0.5, "emblem": i % 3, "seed": float(i)})
		var book := _instance(Shapes.rounded_box(size, 0.04), material, Vector3(BOOK_SHIFTS[i], y + size.y * 0.5, 0.0))
		book.set_meta(&"rest_x", BOOK_SHIFTS[i])
		stack.add_child(book)
		y += size.y
	return prop


static func _duck(spec: Dictionary) -> Prop:
	var prop := _prop(&"duck", spec)
	var duck := Node3D.new()
	prop.add_child(duck)
	prop.parts["duck"] = duck
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color(1.0, 0.8, 0.07)
	yellow.roughness = 0.17
	yellow.clearcoat = 1.0
	yellow.clearcoat_roughness = 0.08
	yellow.emission_enabled = true
	yellow.emission = Color(1.0, 0.7, 0.05)
	yellow.emission_energy_multiplier = 0.06
	yellow.rim_enabled = true
	yellow.rim = 0.25
	yellow.rim_tint = 0.6
	var orange := yellow.duplicate() as StandardMaterial3D
	orange.albedo_color = Color(1.0, 0.42, 0.04)
	orange.emission = Color(1.0, 0.3, 0.02)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.02, 0.02, 0.03)
	black.roughness = 0.08
	black.clearcoat = 1.0
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(1, 1, 1)
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Body, neck, head, tail, wing, beak and eyes are all stretched spheres.
	duck.add_child(_ellipsoid(Vector3(0.0, 0.5, 0.0), Vector3(1.0, 0.52, 0.74), 0.0, yellow))
	duck.add_child(_ellipsoid(Vector3(0.5, 0.98, 0.0), Vector3(0.55, 0.5, 0.5), 0.0, yellow))
	duck.add_child(_ellipsoid(Vector3(-0.98, 0.78, 0.0), Vector3(0.46, 0.2, 0.3), 0.55, yellow))
	duck.add_child(_ellipsoid(Vector3(-0.1, 0.52, 0.64), Vector3(0.52, 0.3, 0.14), 0.12, yellow))
	duck.add_child(_ellipsoid(Vector3(-0.1, 0.52, -0.64), Vector3(0.52, 0.3, 0.14), 0.12, yellow))
	var head := Node3D.new()
	head.position = Vector3(0.8, 1.32, 0.0)
	duck.add_child(head)
	prop.parts["head"] = head
	head.add_child(_ellipsoid(Vector3.ZERO, Vector3(0.47, 0.45, 0.45), 0.0, yellow))
	head.add_child(_ellipsoid(Vector3(0.48, -0.06, 0.0), Vector3(0.3, 0.095, 0.24), -0.05, orange))
	head.add_child(_ellipsoid(Vector3(0.44, -0.16, 0.0), Vector3(0.24, 0.07, 0.2), -0.05, orange))
	for side in [-1.0, 1.0]:
		head.add_child(_ellipsoid(Vector3(0.19, 0.1, 0.39 * side), Vector3(0.075, 0.085, 0.05), 0.0, black))
		head.add_child(_ellipsoid(Vector3(0.215, 0.135, 0.425 * side), Vector3(0.022, 0.022, 0.015), 0.0, white))
	return prop


static func _ellipsoid(at: Vector3, radii: Vector3, tilt: float, material: Material) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 64
	sphere.rings = 32
	var instance := _instance(sphere, material, at)
	instance.scale = radii
	instance.rotation.z = tilt
	return instance

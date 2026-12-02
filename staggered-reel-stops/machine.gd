class_name Machine
extends Node3D
## The daily treat machine: a rounded honey-wood cabinet with brass trim, a glass window over three drum wheels, one big round
## button and a hatch with a little tray. It knows how to look and how to move its parts, and nothing about the lesson: the shop
## gives it a wheel angle, a button depth and a hatch opening every tick.
##
## Everything is in the machine's own space: the floor under its middle is the origin, +Y is up and +Z is the front.

const WOOD_SHADER := preload("res://wood.gdshader")
const GLASS_SHADER := preload("res://glass_pane.gdshader")
const STRIPES_SHADER := preload("res://stripes.gdshader")

const WIDTH := 1.64
const DEPTH := 0.84
const FRONT := DEPTH * 0.5
const DRUM_RADIUS := 0.31
const DRUM_WIDTH := 0.41
const DRUM_PITCH := 0.45
const DRUM_AT := Vector3(0.0, 1.07, 0.0)
## The glass and the opening it covers.
const WINDOW := Vector2(1.4, 0.72)
const WINDOW_BOTTOM := 0.71
const GLASS_Z := 0.395
## The button, and how far it sinks when pressed.
const BUTTON_AT := Vector3(-0.56, 0.42, FRONT)
const BUTTON_SINK := 0.035
## The hatch's opening, and the tray in front of it.
const HATCH_AT := Vector3(0.02, 0.4, FRONT)
const HATCH_SIZE := Vector2(0.4, 0.22)
const TRAY_TOP := 0.2
## How high the plate on the tray lifts the treat.
const PLATE_TOP := 0.1

var drums: Array[Drum] = []
var button_dome := MeshInstance3D.new()
var flap := Node3D.new()
var interior_light := OmniLight3D.new()


func build() -> void:
	var wood := _wood(Color("#e08b3e"), Color("#a5521e"))
	var dark := _wood(Color("#9a5527"), Color("#5b2c12"))
	var brass := _brass()
	# The plinth, the body and the brass ledge under the window.
	_add(RoundedBox.mesh(Vector3(WIDTH + 0.12, 0.16, 0.92), 0.05, 6), dark, Vector3(0.0, 0.08, 0.0))
	_add(RoundedBox.mesh(Vector3(WIDTH, 0.56, DEPTH), 0.07), wood, Vector3(0.0, 0.43, 0.0))
	_add(RoundedBox.mesh(Vector3(WIDTH + 0.04, 0.05, DEPTH + 0.05), 0.02, 4), brass, Vector3(0.0, 0.715, 0.0))
	# A panel of lighter wood on the front of the body, with a brass line round it.
	var panel := StandardMaterial3D.new()
	panel.albedo_color = Color("#ffc2d4")
	panel.roughness = 0.3
	panel.clearcoat_enabled = true
	panel.clearcoat = 0.5
	_add(RoundedBox.mesh(Vector3(1.4, 0.4, 0.04), 0.02, 4), panel, Vector3(0.0, 0.43, FRONT - 0.005))
	# The pillars either side of the window and the rail above it.
	for side in [-1.0, 1.0]:
		_add(RoundedBox.mesh(Vector3(0.18, WINDOW.y + 0.12, DEPTH), 0.06), wood, Vector3(side * (WINDOW.x * 0.5 + 0.09), WINDOW_BOTTOM + (WINDOW.y + 0.12) * 0.5, 0.0))
	_add(RoundedBox.mesh(Vector3(WIDTH, 0.14, DEPTH), 0.06), wood, Vector3(0.0, WINDOW_BOTTOM + WINDOW.y + 0.07, 0.0))
	# A striped canopy over the window, like the shop's own awning.
	var top := WINDOW_BOTTOM + WINDOW.y + 0.14
	_add(_canopy(WIDTH + 0.04, 0.6, 0.17), _striped(Color("#ef5b86"), Color("#fff1e4"), 12.0, 12.0), Vector3(0.0, top + 0.0, 0.0))
	# The window: a dark cream cavity lit from inside, the drums, a brass bezel and the glass.
	_build_cavity()
	for i in 3:
		var drum := Drum.new()
		drum.position = DRUM_AT + Vector3((i - 1) * DRUM_PITCH, 0.0, 0.0)
		add_child(drum)
		drum.build(DRUM_RADIUS, DRUM_WIDTH)
		drums.append(drum)
	_build_bezel(brass)
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = WINDOW
	glass.mesh = quad
	var glass_mat := ShaderMaterial.new()
	glass_mat.shader = GLASS_SHADER
	glass.material_override = glass_mat
	glass.position = Vector3(0.0, WINDOW_BOTTOM + WINDOW.y * 0.5, GLASS_Z)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	_build_button(brass)
	_build_hatch(brass, dark)
	interior_light.position = Vector3(0.0, WINDOW_BOTTOM + WINDOW.y - 0.1, 0.2)
	interior_light.light_color = Color("#ffe2b0")
	interior_light.light_energy = 0.75
	interior_light.omni_range = 1.6
	interior_light.shadow_enabled = false
	add_child(interior_light)


func _build_cavity() -> void:
	var cream := StandardMaterial3D.new()
	cream.albedo_color = Color("#ffe8c4")
	cream.roughness = 0.9
	cream.cull_mode = BaseMaterial3D.CULL_FRONT
	cream.emission_enabled = true
	cream.emission = Color("#ffd9a0")
	cream.emission_energy_multiplier = 0.22
	var box := BoxMesh.new()
	box.size = Vector3(WINDOW.x, WINDOW.y, DEPTH - 0.1)
	_add(box, cream, Vector3(0.0, WINDOW_BOTTOM + WINDOW.y * 0.5, -0.04)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_bezel(brass: Material) -> void:
	var cy := WINDOW_BOTTOM + WINDOW.y * 0.5
	for side in [-1.0, 1.0]:
		_add(RoundedBox.mesh(Vector3(0.035, WINDOW.y + 0.04, 0.05), 0.012, 3), brass, Vector3(side * (WINDOW.x * 0.5 + 0.005), cy, GLASS_Z + 0.015))
	for level in [-1.0, 1.0]:
		_add(RoundedBox.mesh(Vector3(WINDOW.x + 0.075, 0.035, 0.05), 0.012, 3), brass, Vector3(0.0, cy + level * (WINDOW.y * 0.5 + 0.005), GLASS_Z + 0.015))


func _build_button(brass: Material) -> void:
	# A brass collar, and a deep pink dome of candy lacquer that sinks into it.
	var collar := TorusMesh.new()
	collar.inner_radius = 0.105
	collar.outer_radius = 0.15
	collar.rings = 32
	collar.ring_segments = 12
	var ring := _add(collar, brass, BUTTON_AT + Vector3(0.0, 0.0, 0.0))
	ring.rotation.x = PI * 0.5
	ring.scale = Vector3(1.0, 1.0, 0.7)
	var well := CylinderMesh.new()
	well.top_radius = 0.108
	well.bottom_radius = 0.108
	well.height = 0.03
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#3a1a14")
	dark.roughness = 0.8
	var base := _add(well, dark, BUTTON_AT + Vector3(0.0, 0.0, -0.005))
	base.rotation.x = PI * 0.5
	var dome := SphereMesh.new()
	dome.radius = 0.11
	dome.height = 0.22
	dome.radial_segments = 40
	dome.rings = 20
	var candy := StandardMaterial3D.new()
	candy.albedo_color = Color("#ff3d7a")
	candy.roughness = 0.22
	candy.clearcoat_enabled = true
	candy.clearcoat = 0.8
	candy.clearcoat_roughness = 0.12
	button_dome.mesh = dome
	button_dome.material_override = candy
	button_dome.scale = Vector3(1.0, 1.0, 0.55)
	button_dome.position = BUTTON_AT + Vector3(0.0, 0.0, 0.0)
	add_child(button_dome)


func _build_hatch(brass: Material, dark: Material) -> void:
	var inside := StandardMaterial3D.new()
	inside.albedo_color = Color("#4a2412")
	inside.roughness = 0.9
	var hole := BoxMesh.new()
	hole.size = Vector3(HATCH_SIZE.x, HATCH_SIZE.y, 0.08)
	_add(hole, inside, HATCH_AT + Vector3(0.0, 0.0, -0.03))
	# A brass frame round the opening.
	for side in [-1.0, 1.0]:
		_add(RoundedBox.mesh(Vector3(0.035, HATCH_SIZE.y + 0.07, 0.04), 0.012, 3), brass, HATCH_AT + Vector3(side * (HATCH_SIZE.x * 0.5 + 0.018), 0.0, 0.005))
	for level in [-1.0, 1.0]:
		_add(RoundedBox.mesh(Vector3(HATCH_SIZE.x + 0.1, 0.035, 0.04), 0.012, 3), brass, HATCH_AT + Vector3(0.0, level * (HATCH_SIZE.y * 0.5 + 0.018), 0.005))
	# The flap hangs from the top edge and swings up and out when the treat comes.
	flap.position = HATCH_AT + Vector3(0.0, HATCH_SIZE.y * 0.5, 0.012)
	add_child(flap)
	var leaf := MeshInstance3D.new()
	leaf.mesh = RoundedBox.mesh(Vector3(HATCH_SIZE.x - 0.01, HATCH_SIZE.y - 0.01, 0.025), 0.01, 3)
	leaf.material_override = _wood(Color("#c7782f"), Color("#8a4318"))
	leaf.position = Vector3(0.0, -HATCH_SIZE.y * 0.5, 0.0)
	flap.add_child(leaf)
	var knob_mesh := SphereMesh.new()
	knob_mesh.radius = 0.022
	knob_mesh.height = 0.044
	var knob := MeshInstance3D.new()
	knob.mesh = knob_mesh
	knob.material_override = brass
	knob.position = Vector3(0.0, -HATCH_SIZE.y + 0.05, 0.02)
	flap.add_child(knob)
	# The tray: a shallow brass dish the treat slides onto.
	var tray := MeshInstance3D.new()
	tray.mesh = RoundedBox.mesh(Vector3(0.62, 0.05, 0.4), 0.02, 4)
	tray.material_override = brass
	tray.position = Vector3(HATCH_AT.x, TRAY_TOP - 0.025, FRONT + 0.19)
	add_child(tray)
	var lip := MeshInstance3D.new()
	lip.mesh = RoundedBox.mesh(Vector3(0.62, 0.05, 0.03), 0.012, 3)
	lip.material_override = brass
	lip.position = Vector3(HATCH_AT.x, TRAY_TOP + 0.005, FRONT + 0.385)
	add_child(lip)
	# A little cake-stand plate on the tray: the treat is presented on it, high enough to read from the camera.
	var plate := MeshInstance3D.new()
	plate.mesh = Lathe.mesh(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.13, 0.012), Vector2(0.055, 0.035), Vector2(0.055, 0.07), Vector2(0.25, 0.085), Vector2(0.26, 0.1), Vector2(0.0, 0.092)]), 40, true)
	var china := StandardMaterial3D.new()
	china.albedo_color = Color("#fff6e8")
	china.roughness = 0.25
	china.clearcoat_enabled = true
	china.clearcoat = 0.6
	plate.material_override = china
	plate.position = Vector3(HATCH_AT.x, TRAY_TOP, FRONT + 0.19)
	add_child(plate)


func _add(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
	return node


func _striped(colour_a: Color, colour_b: Color, bands: float, scallops: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STRIPES_SHADER
	m.set_shader_parameter(&"colour_a", colour_a)
	m.set_shader_parameter(&"colour_b", colour_b)
	m.set_shader_parameter(&"bands", bands)
	m.set_shader_parameter(&"scallops", scallops)
	m.set_shader_parameter(&"scallop_depth", 0.14)
	return m


## A canopy sloping down and out from its top edge: `width` wide, `reach` out front and `drop` lower at the front, in a flat sheet
## whose U runs along the width and V from the top edge to the scalloped front edge.
func _canopy(width: float, reach: float, drop: float) -> Mesh:
	var back := Vector3(0.0, drop, -0.1)
	var front := Vector3(0.0, 0.0, reach - 0.1)
	var verts := PackedVector3Array([back + Vector3(-width * 0.5, 0, 0), back + Vector3(width * 0.5, 0, 0), front + Vector3(width * 0.5, 0, 0), front + Vector3(-width * 0.5, 0, 0)])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var n := (verts[3] - verts[0]).cross(verts[1] - verts[0]).normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([n, n, n, n])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func _wood(light: Color, dark: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WOOD_SHADER
	m.set_shader_parameter(&"light_wood", light)
	m.set_shader_parameter(&"dark_wood", dark)
	return m


func _brass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#e0a23e")
	m.metallic = 0.85
	m.roughness = 0.3
	return m


## Turn wheel `i` to `angle` radians at `speed` radians a second.
func set_wheel(i: int, angle: float, speed: float) -> void:
	drums[i].set_angle(angle, speed)


## `depth` 0 to 1: how far the button is pressed in.
func set_button(depth: float) -> void:
	button_dome.position = BUTTON_AT + Vector3(0.0, 0.0, -BUTTON_SINK * depth)


## `amount` 0 to 1: how far the flap has swung up and out.
func set_hatch(amount: float) -> void:
	flap.rotation.x = -deg_to_rad(78.0) * amount


## World positions the plush and the treat need.
func button_world() -> Vector3:
	return to_global(BUTTON_AT + Vector3(0.0, 0.0, 0.05))


func tray_world() -> Vector3:
	return to_global(Vector3(HATCH_AT.x, TRAY_TOP + PLATE_TOP, FRONT + 0.19))


func hatch_world() -> Vector3:
	return to_global(HATCH_AT + Vector3(0.0, -0.05, -0.1))


func wheel_world(i: int) -> Vector3:
	return to_global(DRUM_AT + Vector3((i - 1) * DRUM_PITCH, 0.0, GLASS_Z))

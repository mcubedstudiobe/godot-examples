class_name Cart
extends Node3D
## A wooden soapbox cart: a painted plank body with a raked back board, a sloping nose, four hard wooden wheels on two
## axles, a steering rope and a pennant. The plush sits inside it. The cart faces +Z, like the plush.

const WOOD_SHADER := preload("res://wood.gdshader")
const PAINT_SHADER := preload("res://paint.gdshader")
const WHEEL_RADIUS := 0.24
const AXLE_Z := 0.62
const TRACK_X := 0.6

var paint := Color.WHITE
var wheels: Array[Node3D] = []
var pennant: MeshInstance3D
var rope_l: MeshInstance3D
var rope_r: MeshInstance3D
var spin := 0.0


func build(colour: Color) -> void:
	paint = colour
	var body := _painted(colour)
	var trim := _painted(Color("#e9d3a2"), 0.18)
	var dark := _standard(Color("#3a2a20"), 0.8)
	var metal := _standard(Color("#c9ced6"), 0.35, 0.9)
	# The floor and the sides, a little splayed like a box made of planks.
	_box(Vector3(0.96, 0.07, 1.78), Vector3(0.0, 0.27, -0.02), trim)
	for side in [-1.0, 1.0]:
		var wall := _box(Vector3(0.07, 0.34, 1.7), Vector3(side * 0.5, 0.45, -0.04), body)
		wall.rotation_degrees = Vector3(0.0, 0.0, -side * 7.0)
		var rail := _box(Vector3(0.1, 0.05, 1.72), Vector3(side * 0.54, 0.63, -0.04), trim)
		rail.rotation_degrees = Vector3(0.0, 0.0, -side * 7.0)
	# The nose slopes down and forward; the back board stands tall behind the seat.
	var nose := _box(Vector3(0.94, 0.07, 0.6), Vector3(0.0, 0.5, 0.86), body)
	nose.rotation_degrees = Vector3(-24.0, 0.0, 0.0)
	var cap := _box(Vector3(0.9, 0.1, 0.16), Vector3(0.0, 0.35, 1.2), trim)
	cap.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	_box(Vector3(0.98, 0.5, 0.07), Vector3(0.0, 0.52, -0.9), body)
	_box(Vector3(1.04, 0.07, 0.1), Vector3(0.0, 0.8, -0.9), trim)
	# A round number plate on the nose.
	var plate := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.17
	disc.bottom_radius = 0.17
	disc.height = 0.02
	disc.radial_segments = 28
	plate.mesh = disc
	plate.material_override = _standard(Color("#fffaf0"), 0.5)
	plate.position = Vector3(0.0, 0.5, 1.02)
	plate.rotation_degrees = Vector3(66.0, 0.0, 0.0)
	add_child(plate)
	var dot := MeshInstance3D.new()
	var dot_mesh := CylinderMesh.new()
	dot_mesh.top_radius = 0.09
	dot_mesh.bottom_radius = 0.09
	dot_mesh.height = 0.025
	dot_mesh.radial_segments = 24
	dot.mesh = dot_mesh
	dot.material_override = _standard(colour, 0.5)
	dot.position = Vector3(0.0, 0.5, 1.025)
	dot.rotation_degrees = Vector3(66.0, 0.0, 0.0)
	add_child(dot)
	# Two axles and four wheels.
	for z in [AXLE_Z, -AXLE_Z]:
		var axle := MeshInstance3D.new()
		var rod := CylinderMesh.new()
		rod.top_radius = 0.035
		rod.bottom_radius = 0.035
		rod.height = TRACK_X * 2.0 + 0.1
		rod.radial_segments = 12
		axle.mesh = rod
		axle.material_override = metal
		axle.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		axle.position = Vector3(0.0, WHEEL_RADIUS, z)
		add_child(axle)
		for side in [-1.0, 1.0]:
			var hub := Node3D.new()
			hub.position = Vector3(side * TRACK_X, WHEEL_RADIUS, z)
			add_child(hub)
			var wheel := MeshInstance3D.new()
			var tyre := CylinderMesh.new()
			tyre.top_radius = WHEEL_RADIUS
			tyre.bottom_radius = WHEEL_RADIUS
			tyre.height = 0.15
			tyre.radial_segments = 28
			tyre.rings = 1
			wheel.mesh = tyre
			wheel.material_override = _wood(Color("#f0c27d"))
			wheel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			hub.add_child(wheel)
			var cap_mesh := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.06
			cone.bottom_radius = 0.07
			cone.height = 0.03
			cone.radial_segments = 16
			cap_mesh.mesh = cone
			cap_mesh.material_override = metal
			cap_mesh.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			cap_mesh.position = Vector3(side * 0.085, 0.0, 0.0)
			hub.add_child(cap_mesh)
			# A dark band round the rim, so the spin reads.
			var band := MeshInstance3D.new()
			var ring := CylinderMesh.new()
			ring.top_radius = WHEEL_RADIUS + 0.004
			ring.bottom_radius = WHEEL_RADIUS + 0.004
			ring.height = 0.03
			ring.radial_segments = 28
			band.mesh = ring
			band.material_override = dark
			band.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			hub.add_child(band)
			wheels.append(hub)
	# A pennant on a thin pole at the back.
	var pole := _box(Vector3(0.02, 0.8, 0.02), Vector3(-0.42, 1.2, -0.92), metal)
	pole.name = "Pole"
	pennant = MeshInstance3D.new()
	var tri := PrismMesh.new()
	tri.size = Vector3(0.36, 0.2, 0.012)
	pennant.mesh = tri
	pennant.material_override = _standard(colour, 0.6)
	pennant.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	pennant.position = Vector3(-0.42, 1.52, -0.92)
	add_child(pennant)
	# The steering rope: a thin line from each end of the front axle back toward the paws.
	rope_l = _rope(dark)
	rope_r = _rope(dark)


func _rope(material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.012
	c.bottom_radius = 0.012
	c.height = 1.0
	c.radial_segments = 6
	m.mesh = c
	m.material_override = material
	add_child(m)
	return m


## Stretch a rope between two points in the cart's own space.
func tie(rope: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var mid := (a + b) * 0.5
	var d := b - a
	rope.position = mid
	rope.scale = Vector3(1.0, maxf(d.length(), 0.01), 1.0)
	rope.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1.0, maxf(d.length(), 0.01), 1.0))


## Wheels turn with the distance driven, and the pennant flutters.
func roll(distance: float, clock: float) -> void:
	for w in wheels:
		w.rotation.x = distance / WHEEL_RADIUS
	if pennant != null:
		pennant.rotation_degrees.y = sin(clock * 9.0 + distance * 0.05) * 14.0


func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = material
	m.position = at
	add_child(m)
	return m


func _standard(c: Color, roughness := 0.6, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = roughness
	m.metallic = metallic
	return m


func _painted(c: Color, grain := 0.12) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PAINT_SHADER
	m.set_shader_parameter(&"tint", c)
	m.set_shader_parameter(&"grain", grain)
	m.set_shader_parameter(&"plank", 0.16)
	return m


func _wood(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WOOD_SHADER
	m.set_shader_parameter(&"tint", c)
	m.set_shader_parameter(&"grain", 0.4)
	m.set_shader_parameter(&"plank", 0.16)
	return m

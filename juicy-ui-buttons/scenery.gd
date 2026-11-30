class_name Scenery
extends Node3D
## The station: a wall with a big round window, a slowly turning planet and a moon outside, stars,
## a floor and a rug, warm cabin lamps inside and cool light coming in from outside. The plush
## stands at the origin, facing +Z, and the camera looks at it from +Z.

const WALL := preload("res://wall.gdshader")
const PLANET := preload("res://planet.gdshader")
const STARS := preload("res://stars.gdshader")

const WALL_Z := -2.4
const WINDOW_CENTRE := Vector2(0.0, 1.5)
const WINDOW_RADIUS := 2.0
## The planet: where it sits, how big it is, how fast it turns (degrees a second) and its tilt.
const PLANET_POSITION := Vector3(-3.0, -5.5, -34.0)
const PLANET_RADIUS := 15.0
const PLANET_TURN := 4.0
const PLANET_TILT := 18.0
const MOON_POSITION := Vector3(8.5, 6.0, -40.0)
const MOON_RADIUS := 1.6
const MOON_ORBIT := Vector3(1.4, 0.5, 0.0)
const MOON_SPEED := 0.05

var planet: MeshInstance3D
var moon: MeshInstance3D
var key_light := SpotLight3D.new()
var clock := 0.0


func _ready() -> void:
	_build_sky()
	_build_wall()
	_build_floor()
	_build_lights()
	_build_props()


func _material(colour: Color, metallic := 0.0, roughness := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.metallic = metallic
	m.roughness = roughness
	return m


func _glow(colour: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m


func _mesh(parent: Node, mesh: Mesh, material: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	mesh.material = material
	node.mesh = mesh
	node.position = at
	node.rotation_degrees = turn
	parent.add_child(node)
	return node


func _build_sky() -> void:
	var dome := SphereMesh.new()
	dome.radius = 120.0
	dome.height = 240.0
	var sky := ShaderMaterial.new()
	sky.shader = STARS
	_mesh(self, dome, sky)
	var ball := SphereMesh.new()
	ball.radius = PLANET_RADIUS
	ball.height = PLANET_RADIUS * 2.0
	ball.radial_segments = 128
	ball.rings = 64
	var surface := ShaderMaterial.new()
	surface.shader = PLANET
	var axis := Node3D.new()
	axis.position = PLANET_POSITION
	axis.rotation_degrees.z = PLANET_TILT
	add_child(axis)
	planet = _mesh(axis, ball, surface)
	var rock := SphereMesh.new()
	rock.radius = MOON_RADIUS
	rock.height = MOON_RADIUS * 2.0
	var dust := _material(Color("#c9c3d6"), 0.0, 0.9)
	moon = _mesh(self, rock, dust, MOON_POSITION)


func _build_wall() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(40.0, 16.0)
	var skin := ShaderMaterial.new()
	skin.shader = WALL
	skin.set_shader_parameter(&"window_centre", WINDOW_CENTRE)
	skin.set_shader_parameter(&"window_radius", WINDOW_RADIUS)
	_mesh(self, quad, skin, Vector3(0.0, 5.0, WALL_Z))
	var centre := Vector3(WINDOW_CENTRE.x, WINDOW_CENTRE.y, WALL_Z + 0.02)
	var steel := _material(Color("#aab6cf"), 0.9, 0.24)
	var frame := TorusMesh.new()
	frame.inner_radius = WINDOW_RADIUS - 0.04
	frame.outer_radius = WINDOW_RADIUS + 0.30
	frame.rings = 128
	frame.ring_segments = 32
	var rim := _mesh(self, frame, steel, centre, Vector3(90.0, 0.0, 0.0))
	rim.scale = Vector3(1.0, 0.45, 1.0)
	var inner := TorusMesh.new()
	inner.inner_radius = WINDOW_RADIUS - 0.10
	inner.outer_radius = WINDOW_RADIUS + 0.02
	inner.rings = 128
	inner.ring_segments = 16
	var edge := _mesh(self, inner, _material(Color("#2a3552"), 0.7, 0.35), centre + Vector3(0.0, 0.0, 0.03), Vector3(90.0, 0.0, 0.0))
	edge.scale = Vector3(1.0, 0.6, 1.0)
	# Bolts round the frame and warm bulbs round the wall: the cosy part.
	var bolt := CylinderMesh.new()
	bolt.top_radius = 0.07
	bolt.bottom_radius = 0.07
	bolt.height = 0.06
	var bulb := SphereMesh.new()
	bulb.radius = 0.04
	bulb.height = 0.08
	var warm := _glow(Color("#ffc680"), 2.4)
	var bolt_material := _material(Color("#d7deee"), 0.9, 0.3)
	bolt.material = bolt_material
	bulb.material = warm
	for i in 28:
		var a := TAU * float(i) / 28.0
		var b := MeshInstance3D.new()
		b.mesh = bolt
		b.position = centre + Vector3(cos(a), sin(a), 0.0) * (WINDOW_RADIUS + 0.17) + Vector3(0.0, 0.0, 0.02)
		b.rotation_degrees.x = 90.0
		add_child(b)
	for i in 22:
		var a := TAU * float(i) / 22.0 + 0.05
		var l := MeshInstance3D.new()
		l.mesh = bulb
		l.position = Vector3(cos(a) * (WINDOW_RADIUS + 0.65), WINDOW_CENTRE.y + sin(a) * (WINDOW_RADIUS + 0.65), WALL_Z + 0.06)
		add_child(l)


func _build_floor() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(40.0, 24.0)
	var deck := _material(Color("#080d1b"), 0.35, 0.6)
	_mesh(self, plane, deck, Vector3(0.0, 0.0, 6.0))
	var rug := CylinderMesh.new()
	rug.top_radius = 1.15
	rug.bottom_radius = 1.15
	rug.height = 0.04
	rug.radial_segments = 96
	_mesh(self, rug, _material(Color("#1f6f86"), 0.0, 0.85), Vector3(0.0, 0.02, 0.0))
	var ring := TorusMesh.new()
	ring.inner_radius = 1.05
	ring.outer_radius = 1.15
	ring.rings = 96
	ring.ring_segments = 8
	var halo := _mesh(self, ring, _glow(Color("#7fe7ff"), 1.1), Vector3(0.0, 0.045, 0.0))
	halo.scale = Vector3(1.0, 0.25, 1.0)
	# A skirting strip where the wall meets the floor.
	var strip := BoxMesh.new()
	strip.size = Vector3(40.0, 0.18, 0.12)
	_mesh(self, strip, _material(Color("#2c3a5c"), 0.7, 0.3), Vector3(0.0, 0.09, WALL_Z + 0.06))


func _build_lights() -> void:
	# Warm key from the front left, with soft shadows.
	key_light.light_color = Color("#ffd2a0")
	key_light.light_energy = 6.0
	key_light.spot_range = 16.0
	key_light.spot_angle = 38.0
	key_light.spot_attenuation = 0.6
	key_light.shadow_enabled = true
	key_light.shadow_blur = 2.5
	key_light.position = Vector3(-3.4, 3.6, 4.6)
	add_child(key_light)
	key_light.look_at(Vector3(0.0, 0.9, 0.0), Vector3.UP)
	# A gentler warm fill from the right.
	var fill := OmniLight3D.new()
	fill.light_color = Color("#ffb98a")
	fill.light_energy = 1.4
	fill.omni_range = 12.0
	fill.position = Vector3(4.0, 1.8, 3.6)
	add_child(fill)
	# The cool light from outside: a rim from behind and above, and a spill from the window itself.
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#8cc4ff")
	rim.light_energy = 2.4
	rim.position = Vector3(4.0, 4.0, -6.0)
	add_child(rim)
	rim.look_at(Vector3(-0.6, 0.8, 1.0), Vector3.UP)
	var spill := OmniLight3D.new()
	spill.light_color = Color("#6fb4ff")
	spill.light_energy = 3.0
	spill.omni_range = 9.0
	spill.position = Vector3(0.6, 1.8, -1.6)
	add_child(spill)
	# Two wall lamps, warm.
	for x in [-5.2, 5.2]:
		var lamp := CapsuleMesh.new()
		lamp.radius = 0.12
		lamp.height = 0.7
		_mesh(self, lamp, _glow(Color("#ffd29a"), 2.6), Vector3(x, 2.5, WALL_Z + 0.2))
		var l := OmniLight3D.new()
		l.light_color = Color("#ffbf80")
		l.light_energy = 1.6
		l.omni_range = 5.0
		l.position = Vector3(x, 2.5, WALL_Z + 0.7)
		add_child(l)


func _build_props() -> void:
	# A low console against the wall on the right, with a mug and a little plant.
	var console := BoxMesh.new()
	console.size = Vector3(2.4, 0.7, 0.7)
	_mesh(self, console, _material(Color("#1b2640"), 0.6, 0.3), Vector3(4.2, 0.35, WALL_Z + 0.5))
	var top := BoxMesh.new()
	top.size = Vector3(2.5, 0.06, 0.78)
	_mesh(self, top, _material(Color("#b8c4dc"), 0.85, 0.22), Vector3(4.2, 0.73, WALL_Z + 0.5))
	for i in 5:
		var knob := SphereMesh.new()
		knob.radius = 0.045
		knob.height = 0.09
		var colours := [Color("#ff6f61"), Color("#ffd24a"), Color("#6fe8a8"), Color("#6fb4ff"), Color("#c795ff")]
		_mesh(self, knob, _glow(colours[i], 2.0), Vector3(3.35 + i * 0.18, 0.55, WALL_Z + 0.86))
	var mug := CylinderMesh.new()
	mug.top_radius = 0.13
	mug.bottom_radius = 0.11
	mug.height = 0.2
	_mesh(self, mug, _material(Color("#f4efe6"), 0.0, 0.35), Vector3(4.9, 0.86, WALL_Z + 0.5))
	var pot := CylinderMesh.new()
	pot.top_radius = 0.17
	pot.bottom_radius = 0.12
	pot.height = 0.24
	_mesh(self, pot, _material(Color("#c8643c"), 0.0, 0.7), Vector3(3.6, 0.88, WALL_Z + 0.5))
	for i in 6:
		var leaf := SphereMesh.new()
		leaf.radius = 0.11
		leaf.height = 0.34
		var a := TAU * float(i) / 6.0
		_mesh(self, leaf, _material(Color("#4fbf7a"), 0.0, 0.5), Vector3(3.6 + cos(a) * 0.1, 1.15, WALL_Z + 0.5 + sin(a) * 0.1), Vector3(sin(a) * 28.0, 0.0, -cos(a) * 28.0))


func _process(delta: float) -> void:
	clock += delta
	planet.rotation_degrees.y += PLANET_TURN * delta
	moon.position = MOON_POSITION + Vector3(cos(clock * MOON_SPEED) * MOON_ORBIT.x, sin(clock * MOON_SPEED) * MOON_ORBIT.y, 0.0)

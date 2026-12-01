class_name Drum
extends Node3D
## The pad's body: a base plate on the floor, a steel coil, and a drum on top of it with a taut skin. The base never moves. The
## drum (shell, hoop and skin) rides up and down with the pad's `top`, and the coil is squeezed between the two. The skin
## dents under a load, bulges when the pad snaps up, and, with the finishing touches on, carries a ripple.

const SKIN := preload("res://skin.gdshader")
const SHELL := preload("res://drum_shell.gdshader")
const SPRING := preload("res://spring.gdshader")

const RADIUS := 0.82
const SKIN_RADIUS := 0.8
const BASE_HEIGHT := 0.1
const SPRING_HEIGHT := 0.46
const SHELL_HEIGHT := 0.3
## Where the skin sits when the pad is at rest, above the floor. The plush stands on this.
const REST_TOP := BASE_HEIGHT + SPRING_HEIGHT + SHELL_HEIGHT - 0.04
const COILS := 4.0
const WIRE := 0.062
const COIL_RADIUS := 0.44
## How hard the ripple is, in metres of skin movement, and how long a launch's ripple is allowed to run.
const RIPPLE_AMPLITUDE := 0.16
const RIPPLE_SECONDS := 1.6

var pad: JumpPad
var steps := Steps.new()
var drum := Node3D.new()
var coil := MeshInstance3D.new()
var skin_material := ShaderMaterial.new()
var coil_material := ShaderMaterial.new()
var ripple_age := 10.0
var ripple_tween: Tween
## The skin's movement from the ripple right now, for the logs: the shader's own envelope.
var ripple_envelope := 0.0


func _ready() -> void:
	_build()


func _build() -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#e9b44c")
	gold.metallic = 0.75
	gold.roughness = 0.3
	var base_material := ShaderMaterial.new()
	base_material.shader = SHELL
	base_material.set_shader_parameter(&"height", BASE_HEIGHT)
	var base := MeshInstance3D.new()
	base.mesh = Lathe.mesh(PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.88, 0.0), Vector2(0.97, 0.02), Vector2(1.0, 0.05), Vector2(0.96, 0.095), Vector2(0.9, BASE_HEIGHT),
		Vector2(0.0, BASE_HEIGHT),
	]), 48, true)
	base.material_override = base_material
	add_child(base)
	# The coil, built at its rest height with each vertex carrying its place along the wire.
	coil.mesh = _coil_mesh()
	coil_material.shader = SPRING
	coil_material.set_shader_parameter(&"rest_height", SPRING_HEIGHT)
	coil.material_override = coil_material
	coil.position.y = BASE_HEIGHT - 0.03
	add_child(coil)
	# The drum: shell, a gold hoop at each end and the skin.
	add_child(drum)
	var shell := MeshInstance3D.new()
	shell.mesh = Lathe.mesh(PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.72, 0.0), Vector2(0.78, 0.015), Vector2(0.8, 0.045), Vector2(0.76, 0.07), Vector2(0.75, 0.15),
		Vector2(0.76, 0.23), Vector2(0.8, 0.255), Vector2(0.82, SHELL_HEIGHT - 0.02), Vector2(0.79, SHELL_HEIGHT),
		Vector2(0.74, SHELL_HEIGHT - 0.03), Vector2(0.0, SHELL_HEIGHT - 0.03),
	]), 56, true)
	var shell_material := ShaderMaterial.new()
	shell_material.shader = SHELL
	shell_material.set_shader_parameter(&"height", SHELL_HEIGHT)
	shell.material_override = shell_material
	drum.add_child(shell)
	for y in [0.025, SHELL_HEIGHT - 0.025]:
		var hoop := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.79
		torus.outer_radius = 0.855
		torus.rings = 56
		torus.ring_segments = 14
		hoop.mesh = torus
		hoop.material_override = gold
		hoop.position.y = y
		hoop.scale = Vector3(1.0, 1.0, 1.0)
		drum.add_child(hoop)
	# Tension lugs: a gold bolt head every thirtieth of a turn round the shell.
	for k in 14:
		var angle := TAU * float(k) / 14.0
		var lug := MeshInstance3D.new()
		var lug_mesh := CapsuleMesh.new()
		lug_mesh.radius = 0.028
		lug_mesh.height = 0.2
		lug.mesh = lug_mesh
		lug.material_override = gold
		lug.position = Vector3(cos(angle) * 0.84, SHELL_HEIGHT * 0.5, sin(angle) * 0.84)
		drum.add_child(lug)
	var skin := MeshInstance3D.new()
	skin.mesh = Shapes.disc(SKIN_RADIUS, 36, 96)
	skin_material.shader = SKIN
	skin_material.set_shader_parameter(&"radius", SKIN_RADIUS)
	skin_material.set_shader_parameter(&"amp", RIPPLE_AMPLITUDE)
	skin_material.set_shader_parameter(&"age", ripple_age)
	skin.material_override = skin_material
	skin.position.y = SHELL_HEIGHT
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drum.add_child(skin)
	_apply()


## The skin's rest height is REST_TOP, and the shell stands with its bottom (REST_TOP - SHELL_HEIGHT) above the floor.
func _apply() -> void:
	var top := 0.0 if pad == null else pad.top
	drum.position.y = BASE_HEIGHT + SPRING_HEIGHT - 0.04 + top
	var squeeze := (SPRING_HEIGHT + top) / SPRING_HEIGHT
	coil_material.set_shader_parameter(&"squeeze", squeeze)
	var dent := clampf(-top / JumpPad.SINK_DEPTH, -1.0, 1.0)
	skin_material.set_shader_parameter(&"dent", dent if steps.sink else 0.0)
	skin_material.set_shader_parameter(&"age", ripple_age)
	ripple_envelope = RIPPLE_AMPLITUDE * exp(-ripple_age * 3.0) * smoothstep(0.0, 0.03, ripple_age)


func _physics_process(_delta: float) -> void:
	_apply()


## A launch sets a ripple running out from the middle of the skin.
func ripple() -> void:
	if ripple_tween != null:
		ripple_tween.kill()
	ripple_age = 0.0
	ripple_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	ripple_tween.tween_property(self, "ripple_age", RIPPLE_SECONDS, RIPPLE_SECONDS)


func reset() -> void:
	if ripple_tween != null:
		ripple_tween.kill()
	ripple_tween = null
	ripple_age = 10.0
	_apply()


## A helix of wire as one mesh: round wire swept along it. Each vertex's COLOR.r is the height of the wire's centre there as a
## fraction of the coil, for spring.gdshader.
func _coil_mesh() -> ArrayMesh:
	var along := 30 * int(COILS)
	var around := 12
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	for i in along + 1:
		var u := float(i) / float(along)
		var a := u * COILS * TAU
		var centre := Vector3(cos(a) * COIL_RADIUS, 0.03 + u * (SPRING_HEIGHT - 0.06), sin(a) * COIL_RADIUS)
		var outward := Vector3(cos(a), 0.0, sin(a))
		# The wire climbs, so its cross-section is tilted a little with the pitch of the helix.
		var tangent := Vector3(-sin(a) * COIL_RADIUS * COILS * TAU, (SPRING_HEIGHT - 0.06), cos(a) * COIL_RADIUS * COILS * TAU).normalized()
		var side := tangent.cross(outward).normalized()
		var out_dir := side.cross(tangent).normalized()
		for j in around:
			var b := TAU * float(j) / float(around)
			var n := out_dir * cos(b) + side * sin(b)
			vertices.append(centre + n * WIRE)
			normals.append(n)
			colours.append(Color((centre.y - 0.03) / (SPRING_HEIGHT - 0.06), 0.0, 0.0))
	for i in along:
		for j in around:
			var a0 := i * around + j
			var a1 := i * around + (j + 1) % around
			var b0 := (i + 1) * around + j
			var b1 := (i + 1) * around + (j + 1) % around
			# Godot's front faces are clockwise seen from outside, so each quad runs (a0, b0, a1) and (a1, b0, b1).
			indices.append_array([a0, b0, a1, a1, b0, b1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

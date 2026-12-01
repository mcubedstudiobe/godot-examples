class_name Turnip
extends Node3D
## One turnip, built in code: a bulb turned on a lathe (purple at the shoulders, cream below, with a root tail) and a
## crown of leaves, each a curved ribbon that sways in the wind. The node's origin is the tip of the root, so a planted
## turnip sits with its origin below the soil. Sizes are in bulb radii (`radius`), so a giant one is the same shape.

const BULB_SHADER := preload("res://turnip.gdshader")
const LEAF_SHADER := preload("res://leaf.gdshader")
## The bulb's profile, as (radius, height) in bulb radii from the root's tip to the crown.
const PROFILE := [
	[0.0, 0.0], [0.05, 0.08], [0.09, 0.24], [0.2, 0.42], [0.5, 0.64], [0.84, 0.9], [0.99, 1.15], [0.97, 1.4],
	[0.83, 1.62], [0.56, 1.8], [0.26, 1.9], [0.0, 1.93],
]
const CROWN_HEIGHT := 1.93
## The widest part of the bulb: where the paws hold it, and the height of its middle.
const MIDDLE_HEIGHT := 1.15
## How much of the bulb is above the soil when it is planted: the soil line cuts the bulb at this many radii.
const SOIL_LINE := 1.38
const LEAF_SEGMENTS := 9

var radius := 0.15
## Where the turnip stands in the bed, in the world: its root's tip, below the soil line.
var home := Vector3.ZERO
var leaf_count := 5
var leaf_size := 1.0
var seed_value := 1
var bulb := MeshInstance3D.new()
var leaves := MeshInstance3D.new()
var leaf_material := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()


## `leaf_scale` shortens or lengthens the leaves against the bulb: a giant turnip has a giant bulb and ordinary-sized leaves.
func setup(bulb_radius: float, leaves_total: int, seed_in: int, leaf_scale := 1.0) -> Turnip:
	radius = bulb_radius
	leaf_size = leaf_scale
	leaf_count = leaves_total
	seed_value = seed_in
	rng.seed = seed_in
	_build_bulb()
	_build_leaves()
	return self


## The point in the world where the leaves meet the bulb.
func crown() -> Vector3:
	return to_global(Vector3(0.0, CROWN_HEIGHT * radius, 0.0))


## Where a paw takes hold of the leaves: a little above the crown, where the stems are still thin and bunched.
func grip_point() -> Vector3:
	return to_global(Vector3(0.0, (CROWN_HEIGHT + 0.35) * radius, 0.0))


## The middle of the bulb, where a paw holds it from the side.
func middle() -> Vector3:
	return to_global(Vector3(0.0, MIDDLE_HEIGHT * radius, 0.0))


## How far above its origin the soil line is, so the planted turnip stands with this much of it buried.
func buried_depth() -> float:
	return SOIL_LINE * radius


## How hard the leaves tremble, 0 to 1: the strain of being pulled.
func set_shake(amount: float) -> void:
	leaf_material.set_shader_parameter(&"shake", amount)


func _build_bulb() -> void:
	var profile := PackedVector2Array()
	for p in PROFILE:
		profile.append(Vector2(p[0] * radius, p[1] * radius))
	bulb.mesh = Lathe.mesh(profile, 48, true)
	var material := ShaderMaterial.new()
	material.shader = BULB_SHADER
	material.set_shader_parameter(&"radius", radius)
	material.set_shader_parameter(&"seed_value", float(seed_value) * 1.37)
	bulb.material_override = material
	add_child(bulb)


func _build_leaves() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 2.35 * radius * leaf_size
	var base := Vector3(0.0, (CROWN_HEIGHT - 0.12) * radius, 0.0)
	var index := 0
	for i in leaf_count:
		var turn := TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / float(leaf_count)
		var dir := Vector3(cos(turn), 0.0, sin(turn))
		var side := Vector3.UP.cross(dir).normalized()
		var long := length * rng.randf_range(0.85, 1.12)
		var lift := rng.randf_range(0.8, 1.15)
		var fold := rng.randf_range(0.18, 0.3)
		for s in LEAF_SEGMENTS + 1:
			var t := float(s) / float(LEAF_SEGMENTS)
			var out := long * (0.5 * t + 0.32 * t * t)
			var height := long * lift * (0.95 * t - 0.62 * t * t)
			var centre := base + dir * out + Vector3.UP * height
			var width := radius * 0.07 + long * 0.19 * smoothstep(0.12, 0.5, t) * (1.0 - pow(t, 3.2))
			for edge in [-1.0, 1.0]:
				var lifted := width * width * fold * 5.0
				var p: Vector3 = centre + side * width * edge + Vector3.UP * lifted * 0.35
				st.set_uv(Vector2(edge, t))
				st.add_vertex(p)
		for s in LEAF_SEGMENTS:
			var a := index + s * 2
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(a + 2)
			st.add_index(a + 1)
			st.add_index(a + 3)
			st.add_index(a + 2)
		index += (LEAF_SEGMENTS + 1) * 2
	st.generate_normals()
	leaves.mesh = st.commit()
	leaf_material.shader = LEAF_SHADER
	leaf_material.set_shader_parameter(&"seed_value", float(seed_value) * 2.11)
	leaf_material.set_shader_parameter(&"radius", radius)
	leaves.material_override = leaf_material
	add_child(leaves)

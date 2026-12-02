class_name Spectator
extends Node3D
## One spectator: a plush in a scarf, sitting in its seat. The steps that build one are small jobs of their own, `appear()` first and then whatever it hands back, so a
## queue can stop between any two of them. What every spectator shares (the tagged mesh, the shaders, the scarf's geometry) is made once, in `Kit`; what is
## different about this one (its fabric colour, its scarf colours, the moment it was seated) is set on its own instance, so the crowd stays one material.

const MODEL := preload("res://plush/godot_plush_model.glb")
## How big a spectator is next to the plush the other demos use.
const SCALE := 0.58
## Where the plush's neck is, in the plush's own space, and how big a scarf round it is.
const NECK_Y := 0.44
const NECK_RADIUS := Vector2(0.41, 0.37)
const SCARF_THICKNESS := 0.115
const SCARF_SEGMENTS := 28
const SCARF_SIDES := 8
## The size of the pattern texture each scarf is baked into, and how many rows of it one job bakes.
const PATTERN_SIZE := Vector2i(128, 20)
const BAKE_ROWS := 2
## The fabric colours a spectator may be dyed.
const DYES: Array[Color] = [Color("#f4efe4"), Color("#f2c9a8"), Color("#e8b4c4"), Color("#bfe3d0"), Color("#c9d4f2"), Color("#f2e29a"), Color("#d9c6ee"), Color("#b9c2cc")]

## What every spectator shares, built once before the show (it is not part of the set-up the queue spreads over frames).
class Kit:
	var plush_mesh: ArrayMesh
	var plush_material := ShaderMaterial.new()
	var knit_shader: Shader
	var wool_material := ShaderMaterial.new()
	var hat_mesh: ArrayMesh


	func _init() -> void:
		var model: Node = MODEL.instantiate()
		var source: ArrayMesh = (model.get_node("Rig/Skeleton3D/GodotPlushMesh") as MeshInstance3D).mesh
		plush_mesh = _tag_rest_pose(source)
		model.free()
		plush_material.shader = preload("res://crowd_plush.gdshader")
		plush_material.set_shader_parameter(&"albedo_texture", preload("res://plush/godot_plush_albedo.png"))
		plush_material.set_shader_parameter(&"normal_texture", preload("res://plush/godot_plush_normal.png"))
		knit_shader = preload("res://knit.gdshader")
		wool_material.shader = preload("res://bobble.gdshader")
		hat_mesh = _bake_hat()


	## The hat's three parts, each moved to where it sits on the plush and given a vertex colour (0 for the crown, 1 for the band and the bobble), joined into one mesh whose
	## origin is the plush's, so it pops up with the spectator.
	static func _bake_hat() -> ArrayMesh:
		var dome := SphereMesh.new()
		dome.radius = 0.36
		dome.height = 0.5
		dome.is_hemisphere = true
		dome.radial_segments = 24
		dome.rings = 10
		var band := TorusMesh.new()
		band.inner_radius = 0.345
		band.outer_radius = 0.4
		band.rings = 24
		band.ring_segments = 8
		var bobble := SphereMesh.new()
		bobble.radius = 0.1
		bobble.height = 0.2
		bobble.radial_segments = 14
		bobble.rings = 8
		var baked := ArrayMesh.new()
		var parts := [[dome, Vector3(0.0, 1.0, 0.0), 0.0], [band, Vector3(0.0, 1.0, 0.0), 1.0], [bobble, Vector3(0.0, 1.43, 0.0), 1.0]]
		for p: Array in parts:
			var arrays: Array = (p[0] as Mesh).surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colours := PackedColorArray()
			colours.resize(vertices.size())
			for i in vertices.size():
				vertices[i] = Vector3(vertices[i].x * 0.8, vertices[i].y, vertices[i].z) + (p[1] as Vector3)
				colours[i] = Color(p[2], 0.0, 0.0)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_COLOR] = colours
			baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		baked.custom_aabb = AABB(Vector3(-0.7, 0.0, -0.7), Vector3(1.4, 1.8, 1.4))
		return baked


	## The plush's own trick (plush.gd): keep each vertex's place in the rest pose in its colour, so the shader can tell the arms from the body.
	static func _tag_rest_pose(source: ArrayMesh) -> ArrayMesh:
		var tagged := ArrayMesh.new()
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colours := PackedColorArray()
			colours.resize(vertices.size())
			for i in vertices.size():
				var v := vertices[i]
				colours[i] = Color(v.x * 0.5 + 0.5, v.y / 1.4, v.z + 0.5)
			arrays[Mesh.ARRAY_COLOR] = colours
			tagged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tagged.custom_aabb = source.get_aabb()
		return tagged


var index := 0
var scene := 0
var model: Node3D
var player: AnimationPlayer
var hasher := 0
var scarf_mesh: ArrayMesh
## Every mesh this spectator has put on, so one can be sent back to "not seated yet".
var meshes: Array[MeshInstance3D] = []
var pattern := PackedByteArray()
var palette: Array[Color] = []


## A small stable hash of the spectator's number, so every run dresses the same people the same way.
static func hash_of(i: int, salt: int) -> int:
	var h := (i * 73856093) ^ (salt * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return (h ^ (h >> 16)) & 0x7fffffff


## Step one: the plush itself, in its seat and already popping up.
func appear(stand: Stand, at: Transform3D, i: int, scene_id: int) -> void:
	var kit := stand.kit
	var clock := stand.clock
	index = i
	scene = scene_id
	hasher = hash_of(i, 1)
	transform = at
	scale = Vector3.ONE * SCALE * (0.94 + 0.12 * float(hash_of(i, 2) % 100) / 100.0)
	model = MODEL.instantiate()
	var mesh := model.get_node("Rig/Skeleton3D/GodotPlushMesh") as MeshInstance3D
	mesh.mesh = kit.plush_mesh
	mesh.material_override = kit.plush_material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_instance_shader_parameter(&"dye", DYES[hash_of(i, 3) % DYES.size()])
	mesh.set_instance_shader_parameter(&"born", clock)
	mesh.set_instance_shader_parameter(&"phase", float(hash_of(i, 4) % 628) / 100.0)
	meshes.append(mesh)
	add_child(model)
	stand.crowd.add_child(self)
	player = model.get_node("AnimationPlayer")


## Step two: the pose. Most sit with their arms down; one in four waves.
func pose() -> void:
	if not is_inside_tree():
		return
	var waving := hasher % 4 == 0
	player.play(&"wave" if waving else &"idle")
	player.seek(float(hash_of(index, 5) % 1000) / 1000.0, true)
	if waving:
		player.get_animation(&"wave").loop_mode = Animation.LOOP_LINEAR
		player.speed_scale = 0.85 + 0.3 * float(hash_of(index, 6) % 100) / 100.0
	else:
		player.pause()


## Step three: knit the scarf. Its ring and its tail are built here, vertex by vertex, so no two are quite the same length or wave. The scarf's pattern is a texture that takes a
## few more jobs to bake, so this hands them back and the scarf is hung on only when the last one has run.
func knit_scarf(colours: Array[Color]) -> Array:
	if not is_inside_tree():
		return []
	palette = colours
	var wobble := 0.02 + 0.03 * float(hash_of(index, 7) % 100) / 100.0
	var tail_length := 0.28 + 0.18 * float(hash_of(index, 8) % 100) / 100.0
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var sides := SCARF_SIDES
	for i in SCARF_SEGMENTS + 1:
		var u := float(i) / SCARF_SEGMENTS
		var around := u * TAU
		var centre := Vector3(sin(around) * NECK_RADIUS.x, NECK_Y + sin(around * 3.0) * wobble, cos(around) * NECK_RADIUS.y)
		var outward := Vector3(sin(around), 0.0, cos(around)).normalized()
		for j in sides + 1:
			var v := float(j) / sides
			var angle := v * TAU
			var n := outward * cos(angle) + Vector3.UP * sin(angle)
			vertices.append(centre + n * SCARF_THICKNESS)
			normals.append(n)
			uvs.append(Vector2(u, v))
	for i in SCARF_SEGMENTS:
		for j in sides:
			var a := i * (sides + 1) + j
			var b := a + sides + 1
			indices.append_array([a, b, a + 1, a + 1, b, b + 1])
	# The tail hangs from the front, over the chest.
	var base := vertices.size()
	var steps := 7
	for k in steps + 1:
		var t := float(k) / steps
		for side in 2:
			var x := (-0.07 + 0.14 * side) + 0.1
			vertices.append(Vector3(x, NECK_Y - 0.02 - t * tail_length, NECK_RADIUS.y + SCARF_THICKNESS + 0.02 + sin(t * 3.0) * 0.015))
			normals.append(Vector3(0.0, 0.0, 1.0))
			uvs.append(Vector2(0.5 + 0.25 * side, t))
	for k in steps:
		var a := base + k * 2
		indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	scarf_mesh = ArrayMesh.new()
	scarf_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	scarf_mesh.custom_aabb = AABB(Vector3(-0.7, -0.2, -0.7), Vector3(1.4, 1.6, 1.4))
	pattern.resize(PATTERN_SIZE.x * PATTERN_SIZE.y * 4)
	var jobs: Array[Callable] = []
	for y in range(0, PATTERN_SIZE.y, BAKE_ROWS):
		jobs.append(bake_rows.bind(y, mini(y + BAKE_ROWS, PATTERN_SIZE.y)))
	jobs.append(hang_scarf)
	return jobs


## Bake some rows of this scarf's pattern: wide stripes of the two colours with a rib and a knit's slant over them, pixel by pixel.
func bake_rows(from_row: int, to_row: int) -> void:
	var stripe := 6 + hash_of(index, 11) % 5
	var a := palette[0]
	var b := palette[1]
	for y in range(from_row, to_row):
		for x in PATTERN_SIZE.x:
			var colour := a if (x / stripe) % 2 == 0 else b
			var shade := 0.8 + 0.2 * sin(float(y) * 2.4 + float(x) * 0.3) + 0.06 * float((x + y) % 3)
			var at := (y * PATTERN_SIZE.x + x) * 4
			pattern[at] = clampi(int(colour.r * shade * 255.0), 0, 255)
			pattern[at + 1] = clampi(int(colour.g * shade * 255.0), 0, 255)
			pattern[at + 2] = clampi(int(colour.b * shade * 255.0), 0, 255)
			pattern[at + 3] = 255


## The last job of a scarf: the baked pattern becomes a texture, and the scarf is hung on the plush and pops up.
func hang_scarf() -> void:
	if not is_inside_tree():
		return
	var stand: Stand = get_parent().get_parent()
	var material := ShaderMaterial.new()
	material.shader = stand.kit.knit_shader
	material.set_shader_parameter(&"pattern", ImageTexture.create_from_image(Image.create_from_data(PATTERN_SIZE.x, PATTERN_SIZE.y, false, Image.FORMAT_RGBA8, pattern)))
	var scarf := MeshInstance3D.new()
	scarf.mesh = scarf_mesh
	scarf.material_override = material
	scarf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scarf.set_instance_shader_parameter(&"born", stand.clock)
	scarf.set_instance_shader_parameter(&"phase", float(hash_of(index, 4) % 628) / 100.0)
	meshes.append(scarf)
	add_child(scarf)


## Step four: a bobble hat for about half of them, in the scarf's colours.
func put_on_hat(stand: Stand, colours: Array[Color]) -> void:
	if not is_inside_tree():
		return
	if hash_of(index, 9) % 2 == 0:
		return
	var kit := stand.kit
	var hat := MeshInstance3D.new()
	hat.mesh = kit.hat_mesh
	hat.material_override = kit.wool_material
	hat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hat.set_instance_shader_parameter(&"colour_a", colours[0])
	hat.set_instance_shader_parameter(&"colour_b", colours[1])
	hat.set_instance_shader_parameter(&"born", stand.clock)
	hat.set_instance_shader_parameter(&"phase", float(hash_of(index, 4) % 628) / 100.0)
	meshes.append(hat)
	add_child(hat)


## Send every part back to "not seated yet": drawn, but not there.
func unseat() -> void:
	for mesh in meshes:
		mesh.set_instance_shader_parameter(&"born", 1.0e6)

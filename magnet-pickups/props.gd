class_name Props
extends RefCounted
## The things lying on the path: coins and gems, each with a glint and a soft spot on the ground
## beneath it. Everything is built from code, so the folder holds no models.

const COIN_SHADER := preload("res://coin.gdshader")
const GEM_SHADER := preload("res://gem.gdshader")
const GLINT_SHADER := preload("res://glint.gdshader")
const BLOB_SHADER := preload("res://blob.gdshader")

## What the pickups are and how big (metres).
const COIN_RADIUS := 0.2
## Pickups are drawn at this fraction of their modelled size.
const DRAW_SCALE := 0.78
const GEM_COLOURS: Array[Color] = [Color(1.0, 0.12, 0.38), Color(0.12, 0.95, 0.55), Color(0.62, 0.3, 1.0)]
## The shape of a coin's side, from the middle of the back to the middle of the front: (radius, height).
const COIN_PROFILE: Array[Vector2] = [
	Vector2(0.0, -0.026), Vector2(0.19, -0.026), Vector2(0.222, -0.040), Vector2(0.252, -0.040),
	Vector2(0.262, -0.028), Vector2(0.262, 0.028), Vector2(0.252, 0.040), Vector2(0.222, 0.040),
	Vector2(0.19, 0.026), Vector2(0.0, 0.026),
]
const GEM_PROFILE: Array[Vector2] = [
	Vector2(0.0, -0.34), Vector2(0.25, 0.02), Vector2(0.25, 0.08), Vector2(0.15, 0.2), Vector2(0.0, 0.2),
]

static var coin_mesh: ArrayMesh
static var gem_mesh: ArrayMesh
static var blob_mesh: QuadMesh
static var glint_mesh: QuadMesh


## A new pickup, `phase` seconds into its glint and bob.
static func make(gem: int, phase: float) -> Pickup:
	if coin_mesh == null:
		coin_mesh = Lathe.mesh(PackedVector2Array(COIN_PROFILE), 48, true)
		gem_mesh = Lathe.mesh(PackedVector2Array(GEM_PROFILE), 8, false)
		blob_mesh = QuadMesh.new()
		blob_mesh.orientation = PlaneMesh.FACE_Y
		blob_mesh.size = Vector2.ONE
		glint_mesh = QuadMesh.new()
		glint_mesh.size = Vector2.ONE
	var pickup := Pickup.new()
	pickup.gem = gem
	pickup.phase = phase
	pickup.collision_layer = 1 << 1
	pickup.collision_mask = 0
	pickup.monitoring = false
	pickup.monitorable = true
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.3
	shape.shape = sphere
	pickup.add_child(shape)
	# The visual spins about the vertical; a coin stands on its edge.
	var visual := Node3D.new()
	pickup.add_child(visual)
	pickup.visual = visual
	var body := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	if gem < 0:
		body.mesh = coin_mesh
		body.rotation_degrees.x = 90.0
		mat.shader = COIN_SHADER
	else:
		body.mesh = gem_mesh
		mat.shader = GEM_SHADER
		mat.set_shader_parameter(&"colour", GEM_COLOURS[gem])
	mat.set_shader_parameter(&"phase", phase)
	body.material_override = mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.scale = Vector3.ONE * DRAW_SCALE
	visual.add_child(body)
	pickup.body_material = mat
	var spark := MeshInstance3D.new()
	spark.mesh = glint_mesh
	var spark_mat := ShaderMaterial.new()
	spark_mat.shader = GLINT_SHADER
	spark_mat.set_shader_parameter(&"phase", phase * 0.37)
	spark_mat.set_shader_parameter(&"size", 0.85 if gem < 0 else 0.7)
	if gem >= 0:
		spark_mat.set_shader_parameter(&"tint", Color(1.0, 1.0, 1.0).lerp(GEM_COLOURS[gem], 0.35))
	spark.material_override = spark_mat
	spark.position = Vector3(0.12, 0.14, 0.1)
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pickup.add_child(spark)
	pickup.glint = spark
	var blob := MeshInstance3D.new()
	blob.mesh = blob_mesh
	var blob_mat := ShaderMaterial.new()
	blob_mat.shader = BLOB_SHADER
	blob.material_override = blob_mat
	blob.top_level = true
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.scale = Vector3(0.7, 1.0, 0.7)
	pickup.add_child(blob)
	pickup.shadow = blob
	return pickup

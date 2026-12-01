class_name Capsule
extends Node3D
## Our own capsule: a rounded glass jar shaped like a pill, with a brass band round its neck and a cork in its mouth. Everything is
## turned on a lathe from a short profile, so there are no facets. The node's origin is the middle of the base, standing on the
## grass.
##
## The cork is the capsule's whole story. It sits loose in the neck while the cloud pushes at it (`cork_lift` is how far it stands
## proud of the neck), light seeps round it (`glow`), a catch presses it home, and an escape throws it off.

const GLASS_SHADER := preload("res://glass.gdshader")
const INNER_SHADER := preload("res://glass_inner.gdshader")
const CORK_SHADER := preload("res://cork.gdshader")
const LEAK_SHADER := preload("res://leak.gdshader")

const BODY_RADIUS := 0.17
const HEIGHT := 0.5
## Where the cork's base sits when it is pressed home, and how high its top is above that.
const NECK_TOP := 0.47
const CORK_HEIGHT := 0.095
## The outside of the glass, as (radius, height) from the bottom of the axis to the lip of the mouth.
const PROFILE: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.118, 0.012), Vector2(0.152, 0.042), Vector2(0.168, 0.092),
	Vector2(0.172, 0.16), Vector2(0.172, 0.3), Vector2(0.166, 0.345), Vector2(0.148, 0.39), Vector2(0.118, 0.425),
	Vector2(0.094, 0.447), Vector2(0.088, 0.47), Vector2(0.088, 0.488), Vector2(0.098, 0.496), Vector2(0.1, 0.506),
]
const WALL := 0.014

## The body holds everything that rocks. It turns about the edge of the base that stays on the grass.
var body := Node3D.new()
var cork := Node3D.new()
var leak := MeshInstance3D.new()
var band := MeshInstance3D.new()
var glass := MeshInstance3D.new()
var film := MeshInstance3D.new()
var leak_material := ShaderMaterial.new()
var band_material := StandardMaterial3D.new()
var cork_lift := 0.0
var cork_tilt := Vector2.ZERO
var cork_offset := Vector3.ZERO
var glow := 0.0
var band_shine := 0.0


func _ready() -> void:
	add_child(body)
	_build_glass()
	_build_band()
	_build_cork()
	_build_leak()
	reset()


func reset() -> void:
	cork_lift = 0.0
	cork_tilt = Vector2.ZERO
	cork_offset = Vector3.ZERO
	glow = 0.0
	band_shine = 0.0
	cork.visible = true
	rock(0.0)
	apply()


func _build_glass() -> void:
	var outer := PackedVector2Array(PROFILE)
	glass.mesh = Lathe.mesh(outer, 64, true)
	var material := ShaderMaterial.new()
	material.shader = GLASS_SHADER
	glass.material_override = material
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(glass)
	# The inside wall: the same shape, a wall's thickness smaller, seen from within.
	var inner := PackedVector2Array()
	for p in PROFILE:
		inner.append(Vector2(maxf(p.x - WALL, 0.0), p.y + (WALL if p.x == 0.0 else 0.0)))
	film.mesh = Lathe.mesh(inner, 48, true)
	var film_material := ShaderMaterial.new()
	film_material.shader = INNER_SHADER
	film.material_override = film_material
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(film)


## The brass band: a short collar that bulges round the neck.
func _build_band() -> void:
	var ring := PackedVector2Array([
		Vector2(0.091, 0.43), Vector2(0.104, 0.436), Vector2(0.11, 0.45), Vector2(0.11, 0.466), Vector2(0.104, 0.48), Vector2(0.091, 0.486),
	])
	band.mesh = Lathe.mesh(ring, 48, true)
	band_material.albedo_color = Color("#d9a441")
	band_material.metallic = 1.0
	band_material.roughness = 0.28
	band_material.emission_enabled = true
	band_material.emission = Color("#ffcf7a")
	band_material.emission_energy_multiplier = 0.0
	band.material_override = band_material
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(band)


## The cork is a stopper: narrow at the foot, wider at the top, with a rounded edge.
func _build_cork() -> void:
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.066, 0.0), Vector2(0.072, 0.02), Vector2(0.079, 0.052), Vector2(0.09, 0.078),
		Vector2(0.097, 0.088), Vector2(0.09, 0.096), Vector2(0.06, 0.1), Vector2(0.0, 0.1),
	])
	var mesh := MeshInstance3D.new()
	mesh.mesh = Lathe.mesh(profile, 40, true)
	var material := ShaderMaterial.new()
	material.shader = CORK_SHADER
	mesh.material_override = material
	cork.add_child(mesh)
	body.add_child(cork)


func _build_leak() -> void:
	var ring := PackedVector2Array([Vector2(0.093, NECK_TOP - 0.012), Vector2(0.093, NECK_TOP + 0.03)])
	leak.mesh = Lathe.mesh(ring, 40, true)
	leak_material.shader = LEAK_SHADER
	leak.material_override = leak_material
	leak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(leak)


## Turn the capsule by `angle` radians about the edge of its base that stays on the grass: a positive angle leans the top to the
## left as the camera sees it, and the right edge of the base lifts.
func rock(angle: float) -> void:
	var edge := Vector3(-signf(angle) * BODY_RADIUS * 0.92, 0.0, 0.0)
	var turn := Basis(Vector3.BACK, angle)
	body.basis = turn
	body.position = edge - turn * edge


## The cork, the glow of the seep and the band's gleam, from the numbers above.
func apply() -> void:
	if not cork.top_level:
		cork.position = Vector3(0.0, NECK_TOP + cork_lift, 0.0) + cork_offset
		cork.basis = Basis.from_euler(Vector3(cork_tilt.x, 0.0, cork_tilt.y))
	leak_material.set_shader_parameter(&"glow", glow)
	band_material.emission_energy_multiplier = band_shine


## The centre of the inside of the jar, in the world: where a calm cloud sits.
func inside_world() -> Vector3:
	return body.to_global(Vector3(0.0, 0.215, 0.0))


## The middle of the mouth, in the world: where a cloud is sucked in.
func mouth_world() -> Vector3:
	return body.to_global(Vector3(0.0, NECK_TOP + 0.02, 0.0))


func cork_world() -> Vector3:
	return cork.to_global(Vector3(0.0, CORK_HEIGHT * 0.5, 0.0))

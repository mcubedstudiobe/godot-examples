class_name Card
extends Node3D
## One card. It is a flat, rounded card with two looks (a back and a face) and a halo behind it. The flip is the
## lesson of step five: tween the card's width (scale.x) to zero, swap the face while it is paper thin, and grow it back.

signal swapped(card: Card)

const SIZE := Vector2(0.34, 0.476)
const CORNER := 0.026
const CORNER_SEGMENTS := 10
const SHADER := preload("res://card.gdshader")
const HALO_SHADER := preload("res://halo.gdshader")

## The flip: each half is this long, and the card is held at zero width for one physics tick while the face swaps.
const FLIP_HALF_SECONDS := 0.2
const FLIP_HOLD_SECONDS := 1.0 / 60.0

var tier := 0
var creature := 0
var face_up := false
var coloured := false
var material := ShaderMaterial.new()
var halo_material := ShaderMaterial.new()
var body := MeshInstance3D.new()
var halo := MeshInstance3D.new()
var flip_tween: Tween
## The glow's strength, 0 to 1: set by the reveal and fading after it.
var glow := 0.0


func _ready() -> void:
	material.shader = SHADER
	material.set_shader_parameter(&"card_size", SIZE)
	material.set_shader_parameter(&"corner", CORNER)
	body.mesh = rounded_rectangle()
	body.material_override = material
	add_child(body)
	halo_material.shader = HALO_SHADER
	halo.mesh = QuadMesh.new()
	(halo.mesh as QuadMesh).size = SIZE * 2.1
	halo.material_override = halo_material
	halo.position = Vector3(0.0, 0.0, -0.004)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	apply()


func setup(new_tier: int, new_creature: int) -> void:
	tier = new_tier
	creature = new_creature
	if is_inside_tree():
		apply()


## Push the card's state into its materials. The rim uses the tier's colour once the colour step is on.
func apply() -> void:
	material.set_shader_parameter(&"face_up", 1.0 if face_up else 0.0)
	material.set_shader_parameter(&"creature", creature)
	material.set_shader_parameter(&"tier", tier)
	material.set_shader_parameter(&"rim_colour", Tiers.colour(tier, coloured))
	halo_material.set_shader_parameter(&"tint", Tiers.colour(tier, coloured))
	halo_material.set_shader_parameter(&"strength", glow)
	halo.visible = glow > 0.001


func set_glow(value: float) -> void:
	glow = value
	if is_inside_tree():
		halo_material.set_shader_parameter(&"strength", glow)
		halo.visible = glow > 0.001


## Show the face at once, with no turn: what the plain reveal does.
func show_face() -> void:
	face_up = true
	apply()


## Turn the card over: width to zero, swap the face, width back to one.
func flip() -> void:
	if flip_tween != null and flip_tween.is_valid():
		flip_tween.kill()
	flip_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	flip_tween.tween_property(self, "scale:x", 0.0, FLIP_HALF_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	flip_tween.tween_callback(_swap)
	flip_tween.tween_interval(FLIP_HOLD_SECONDS)
	flip_tween.tween_property(self, "scale:x", 1.0, FLIP_HALF_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _swap() -> void:
	face_up = true
	apply()
	swapped.emit(self)


## A flat card with rounded corners, as a mesh, so its edge is smooth at any size. UVs run 0 to 1 across the card.
static func rounded_rectangle() -> ArrayMesh:
	var outline := PackedVector2Array()
	var half := SIZE * 0.5
	var corners := [Vector2(half.x, half.y) - Vector2.ONE * CORNER, Vector2(-half.x, half.y) + Vector2(CORNER, -CORNER),
			Vector2(-half.x, -half.y) + Vector2.ONE * CORNER, Vector2(half.x, -half.y) + Vector2(-CORNER, CORNER)]
	for c in 4:
		for s in CORNER_SEGMENTS + 1:
			var a := (float(c) + float(s) / CORNER_SEGMENTS) * PI * 0.5
			outline.append(corners[c] + Vector2(cos(a), sin(a)) * CORNER)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		for v: Vector2 in [Vector2.ZERO, b, a]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(v.x / SIZE.x + 0.5, 0.5 - v.y / SIZE.y))
			st.add_vertex(Vector3(v.x, v.y, 0.0))
	return st.commit()

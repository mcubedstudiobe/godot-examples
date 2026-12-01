class_name Trail
extends MeshInstance3D
## A swing's trail: a soft band of light that follows the club head, so the arc of a sweep is drawn on the screen
## for a moment after the club has passed. Each physics tick adds a point (the club head); the band stands upright
## around the arc, BAND_HALF metres above and below it, so a camera near the floor sees it from the side as a swirl
## and not edge-on as a flat ring. It joins the last SAMPLES points and fades toward its tail. When the swing is over
## the band is left to fade out.

const SHADER := preload("res://trail.gdshader")
## How many ticks of the swing the ribbon remembers.
const SAMPLES := 22
## How far the band reaches above and below the club head, in metres.
const BAND_HALF := 0.6
## How quickly the ribbon fades after the swing, in strengths per second.
const FADE_RATE := 3.5

var points: Array[Vector3] = []
var strength := 0.0
var drawing := false
var mesh_data := ImmediateMesh.new()


func _init() -> void:
	mesh = mesh_data
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


## Add this tick's points while `swinging`; otherwise the ribbon fades and drops its tail.
func record(head: Vector3, swinging: bool, delta: float) -> void:
	drawing = swinging
	if swinging:
		points.append(head)
		strength = 1.0
	else:
		strength = move_toward(strength, 0.0, delta * FADE_RATE)
		if not points.is_empty():
			points.remove_at(0)
	while points.size() > SAMPLES:
		points.remove_at(0)
	_draw()


func clear() -> void:
	points.clear()
	strength = 0.0
	mesh_data.clear_surfaces()


func _draw() -> void:
	mesh_data.clear_surfaces()
	if points.size() < 2 or strength <= 0.0:
		return
	var last := float(points.size() - 1)
	var up := Vector3.UP * BAND_HALF
	# Two strips, one above the arc and one below it: bright along the arc itself, nothing at the band's edges, and
	# brightest at the club (the newest point), nothing at the oldest.
	for half in [1.0, -1.0]:
		mesh_data.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in points.size():
			var age := float(i) / last
			var level := pow(age, 1.3) * strength
			mesh_data.surface_set_color(Color(1.0, 1.0, 1.0, level))
			mesh_data.surface_add_vertex(points[i])
			mesh_data.surface_set_color(Color(1.0, 1.0, 1.0, 0.0))
			mesh_data.surface_add_vertex(points[i] + up * half)
		mesh_data.surface_end()

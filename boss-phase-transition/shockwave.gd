class_name Shockwave
extends MeshInstance3D
## A shockwave along the floor: a soft ring of light that grows from a point to `max_radius` and fades as it goes.
## The ring is a shader on a big flat quad (ring.gdshader); the quad is never visible because the band is faded out
## well inside its edge.

const SHADER := preload("res://ring.gdshader")
## The flat quad's half size, in metres: bigger than any ring.
const HALF_SIZE := 14.0

var speed := 5.0
var max_radius := 4.0
var radius := 0.0
var alive := false
var material := ShaderMaterial.new()
## Whether this wave has already pushed the knight.
var pushed := false


func _init() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * HALF_SIZE * 2.0
	mesh = quad
	material.shader = SHADER
	material.set_shader_parameter(&"half_size", HALF_SIZE)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func launch(origin: Vector3, ring_speed: float, ring_max: float, colour := Color(1.0, 0.62, 0.28), bands := 1) -> void:
	global_position = Vector3(origin.x, 0.04, origin.z)
	speed = ring_speed
	max_radius = ring_max
	radius = 0.0
	alive = true
	pushed = false
	material.set_shader_parameter(&"colour", colour)
	material.set_shader_parameter(&"bands", bands)
	visible = true
	_draw_ring()


func stop() -> void:
	alive = false
	visible = false


func step(delta: float) -> void:
	if not alive:
		return
	radius += speed * delta
	if radius >= max_radius:
		stop()
		return
	_draw_ring()


func _draw_ring() -> void:
	var life := radius / max_radius
	material.set_shader_parameter(&"radius", radius)
	material.set_shader_parameter(&"width", 0.4 + 0.5 * life)
	material.set_shader_parameter(&"fade", (1.0 - life) * minf(radius * 2.0, 1.0))

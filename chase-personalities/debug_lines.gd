class_name DebugLines
extends Node3D
## Draws where each baker is heading: a thin line from the baker to its target, and a soft marker on the target. The circler also
## gets its ring and the interceptor the short line from the thief to the point it is aiming at. Everything is laid on the
## ground as flat ribbons, so it reads from above and never hides a face. It is a teaching aid: H hides it.

const LINE := preload("res://debug_line.gdshader")
const MARKER := preload("res://marker.gdshader")
const HEIGHT := 0.07
const LINE_WIDTH := 0.16
const RING_WIDTH := 0.16
const MARKER_SIZE := 0.85
const RING_SEGMENTS := 120

var square: Square
var mesh := ImmediateMesh.new()
var materials: Array[ShaderMaterial] = []
var marker_materials: Array[ShaderMaterial] = []
var markers: Array[MeshInstance3D] = []
var holder := MeshInstance3D.new()


func _ready() -> void:
	holder.mesh = mesh
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holder)
	for i in square.bakers.size():
		var m := ShaderMaterial.new()
		m.shader = LINE
		m.set_shader_parameter(&"colour", Square.BAKER_COLOURS[i])
		materials.append(m)
		var mm := ShaderMaterial.new()
		mm.shader = MARKER
		mm.set_shader_parameter(&"colour", Square.BAKER_COLOURS[i])
		marker_materials.append(mm)
		var quad := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(MARKER_SIZE, MARKER_SIZE)
		quad.mesh = plane
		quad.material_override = mm
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		quad.visible = false
		add_child(quad)
		markers.append(quad)


## Redraw for this tick. A line is drawn only for a baker that is chasing.
func refresh() -> void:
	mesh.clear_surfaces()
	for i in square.bakers.size():
		var baker := square.bakers[i]
		# The lines and the ring fade out once the thief has been caught, so the hand-off is clean.
		var strength := 1.0 - smoothstep(0.0, 0.5, square.payoff)
		materials[i].set_shader_parameter(&"colour", Color(Square.BAKER_COLOURS[i], strength))
		marker_materials[i].set_shader_parameter(&"colour", Color(Square.BAKER_COLOURS[i], strength))
		var live := visible and square.lines_on and square.stage >= 2 and baker.personality != Chaser.Personality.WAIT and strength > 0.01
		markers[i].visible = live
		if not live:
			continue
		var from := Vector3(baker.position.x, HEIGHT, baker.position.z)
		var to := Vector3(baker.final_goal.x, HEIGHT, baker.final_goal.z)
		_ribbon(i, from, to, LINE_WIDTH, true)
		markers[i].position = to
		if baker.personality == Chaser.Personality.INTERCEPTOR:
			var thief := Vector3(square.thief.position.x, HEIGHT, square.thief.position.z)
			_ribbon(i, thief, to, LINE_WIDTH * 0.7, true)
		if baker.personality == Chaser.Personality.CIRCLER:
			_ring(i, Vector3(square.thief.position.x, HEIGHT, square.thief.position.z), Chaser.RING_RADIUS)


func _ribbon(index: int, a: Vector3, b: Vector3, width: float, fade: bool) -> void:
	var along := b - a
	along.y = 0.0
	var length := along.length()
	if length < 0.05:
		return
	along /= length
	var side := Vector3(-along.z, 0.0, along.x) * width * 0.5
	materials[index].set_shader_parameter(&"fade_ends", 1.0 if fade else 0.0)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, materials[index])
	var corners := [[a - side, Vector2(-1.0, 0.0)], [a + side, Vector2(1.0, 0.0)], [b + side, Vector2(1.0, 1.0)], [b - side, Vector2(-1.0, 1.0)]]
	for k in [0, 1, 2, 0, 2, 3]:
		mesh.surface_set_uv(corners[k][1])
		mesh.surface_add_vertex(corners[k][0])
	mesh.surface_end()


func _ring(index: int, centre: Vector3, radius: float) -> void:
	materials[index].set_shader_parameter(&"fade_ends", 0.0)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, materials[index])
	var half := RING_WIDTH * 0.5
	for k in RING_SEGMENTS:
		var a0 := TAU * k / RING_SEGMENTS
		var a1 := TAU * (k + 1) / RING_SEGMENTS
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var p00 := centre + d0 * (radius - half)
		var p01 := centre + d0 * (radius + half)
		var p10 := centre + d1 * (radius - half)
		var p11 := centre + d1 * (radius + half)
		var quad := [[p00, Vector2(-1.0, 0.0)], [p01, Vector2(1.0, 0.0)], [p11, Vector2(1.0, 1.0)], [p10, Vector2(-1.0, 1.0)]]
		for j in [0, 1, 2, 0, 2, 3]:
			mesh.surface_set_uv(quad[j][1])
			mesh.surface_add_vertex(quad[j][0])
	mesh.surface_end()

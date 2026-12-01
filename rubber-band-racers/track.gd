class_name Track
extends Node3D
## The race track: one closed `Path3D` loop. Every racer is a `PathFollow3D` on it, and `progress` (metres along the path) is
## the number the rope compares. The loop runs clockwise seen from above, so the infield is on each racer's right, and the
## finish line is at progress 0, in the middle of a boardwalk straight. The road is a wet, packed-sand strip with a kerb on each
## side; the fences, flags and gate that frame it are the scenery's.

const TRACK_SHADER := preload("res://track.gdshader")
## Half the width of the packed-sand strip, and the lengths the loop is built to.
const HALF_WIDTH := 5.6
const LAP_METRES := 480.0
const BOARDWALK_HALF := 60.0
## The kerb along each edge of the strip (the ribbon is this much wider than the strip), and how far the road sits above the beach.
const KERB_WIDTH := 0.7
const ROAD_LIFT := 0.02
## The loop is a stadium: two long straights joined by two half circles. The finish line is the middle of the near straight.
const STRAIGHT_METRES := 146.0
const END_RADIUS := 30.0
const ARC_STEP_DEGREES := 15.0
const STRAIGHT_STEP := 24.0

var path := Path3D.new()
var curve := Curve3D.new()
var lap := 0.0
var centre := Vector3.ZERO
var finish_frame := Transform3D.IDENTITY


func build() -> void:
	var pts := _stadium()
	curve = _bake(pts, 1.0)
	var scale_to := LAP_METRES / curve.get_baked_length()
	curve = _bake(pts, scale_to)
	lap = curve.get_baked_length()
	path.curve = curve
	add_child(path)
	centre = Vector3.ZERO
	for p in pts:
		centre += p * scale_to
	centre /= float(pts.size())
	finish_frame = frame_at(0.0, 0.0)
	_ribbon()


## The control points of the stadium, clockwise seen from above, starting at the middle of the near straight.
func _stadium() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var half := STRAIGHT_METRES * 0.5
	var r := END_RADIUS
	var n := int(ceil(half / STRAIGHT_STEP))
	for i in n:
		pts.append(Vector3(-half * float(i) / float(n), 0.0, r))
	var arcs := int(180.0 / ARC_STEP_DEGREES)
	for i in arcs:
		var a := deg_to_rad(90.0 + ARC_STEP_DEGREES * float(i))
		pts.append(Vector3(-half + r * cos(a), 0.0, r * sin(a)))
	for i in 2 * n:
		pts.append(Vector3(-half + STRAIGHT_METRES * float(i) / float(2 * n), 0.0, -r))
	for i in arcs:
		var a := deg_to_rad(270.0 + ARC_STEP_DEGREES * float(i))
		pts.append(Vector3(half + r * cos(a), 0.0, r * sin(a)))
	for i in n:
		pts.append(Vector3(half - half * float(i) / float(n), 0.0, r))
	return pts


## A closed Catmull-Rom loop through the points, as a Curve3D whose last point is its first.
func _bake(pts: Array[Vector3], factor: float) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.25
	var n := pts.size()
	for i in n + 1:
		var p := pts[i % n] * factor
		var prev := pts[(i - 1 + n) % n] * factor
		var next := pts[(i + 1) % n] * factor
		var tangent := (next - prev) / 6.0
		c.add_point(p, -tangent, tangent)
	return c


## Where progress `at` is on the path and which way it faces: +Z forward, +Y up, +X to the left of the way of travel.
func frame_at(at: float, lateral: float) -> Transform3D:
	var o := fposmod(at, lap)
	var here := curve.sample_baked(o, true)
	var ahead := curve.sample_baked(fposmod(o + 0.6, lap), true)
	var forward := ahead - here
	forward.y = 0.0
	forward = forward.normalized()
	var left := Vector3.UP.cross(forward)
	return Transform3D(Basis(left, Vector3.UP, forward), here + left * lateral)


## The road: one ribbon of the whole loop, the packed-sand strip with a kerb on each side. The shader draws everything from two
## numbers, the lateral offset across the ribbon (UV x) and the metres along the loop (UV y): the tyre grooves, the kerb blocks
## and the boardwalk on the finish straight, so nothing here depends on how finely the ribbon is cut.
func _ribbon() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := HALF_WIDTH + KERB_WIDTH
	var count := int(ceil(lap / 1.0))
	var rows: Array = []
	for i in count + 1:
		var o := lap * float(i) / float(count)
		var f := frame_at(o, 0.0)
		var lift := Vector3.UP * ROAD_LIFT
		rows.append([f.origin - f.basis.x * half + lift, f.origin + f.basis.x * half + lift, o])
	for i in count:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var corners := [[a[1], 0.0, a[2]], [a[0], 1.0, a[2]], [b[0], 1.0, b[2]], [b[1], 0.0, b[2]]]
		for idx in [0, 2, 1, 0, 3, 2]:
			var v: Array = corners[idx]
			st.set_uv(Vector2(v[1], v[2]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	var mesh := st.commit()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = TRACK_SHADER
	mat.set_shader_parameter(&"half_width", HALF_WIDTH)
	mat.set_shader_parameter(&"kerb_width", KERB_WIDTH)
	mat.set_shader_parameter(&"boardwalk_half", BOARDWALK_HALF)
	mat.set_shader_parameter(&"lap", lap)
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)

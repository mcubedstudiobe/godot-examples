class_name Track
extends Node3D
## The race track: one closed `Path3D` loop. Every racer is a `PathFollow3D` on it, and `progress` (metres along the path) is
## the number the rope compares. The loop runs clockwise seen from above, so the infield is on each racer's right, and the
## finish line is at progress 0, in the middle of a boardwalk straight.

const TRACK_SHADER := preload("res://track.gdshader")
## Half the width of the packed-sand strip, and the lengths the loop is scaled to.
const HALF_WIDTH := 5.6
const LAP_METRES := 360.0
const BOARDWALK_HALF := 46.0
## The loop's shape: a rounded rectangle (a squircle) with a gentle wobble, as semi-axes in metres before scaling.
const SHAPE_A := 62.0
const SHAPE_B := 38.0
const POINTS := 28
## Where the finish line is, as an angle round the loop: the middle of the straight nearest the camera's side of the beach.
const FINISH_ANGLE := 90.0

var path := Path3D.new()
var curve := Curve3D.new()
var lap := 0.0
var centre := Vector3.ZERO
var finish_frame := Transform3D.IDENTITY


func build() -> void:
	var pts: Array[Vector3] = []
	for i in POINTS:
		var a := deg_to_rad(FINISH_ANGLE) + TAU * float(i) / float(POINTS)
		var c := cos(a)
		var s := sin(a)
		var n := 3.0
		var x := SHAPE_A * signf(c) * pow(absf(c), 2.0 / n)
		var z := SHAPE_B * signf(s) * pow(absf(s), 2.0 / n)
		var wobble := 1.0 + 0.05 * sin(2.0 * a + 1.0) + 0.035 * sin(3.0 * a + 0.4)
		pts.append(Vector3(x, 0.0, z) * wobble)
	# A first rough bake to find the length, then scale the whole loop to the lap length.
	var rough := _bake(pts, 1.0)
	var scale_to := LAP_METRES / rough.get_baked_length()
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


func _ribbon() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 1.0
	var count := int(lap / step)
	var rows: Array = []
	for i in count + 1:
		var o := float(i) * step
		var f := frame_at(o, 0.0)
		var d := minf(absf(o), absf(lap - o))
		var board := 1.0 if d < BOARDWALK_HALF else 0.0
		var blend := clampf((BOARDWALK_HALF + 3.0 - d) / 6.0, 0.0, 1.0)
		rows.append([f.origin - f.basis.x * HALF_WIDTH + Vector3.UP * 0.02, f.origin + f.basis.x * HALF_WIDTH + Vector3.UP * 0.02, o, blend])
	for i in count:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var corners := [[a[1], 0.0, a[2], a[3]], [a[0], 1.0, a[2], a[3]], [b[0], 1.0, b[2], b[3]], [b[1], 0.0, b[2], b[3]]]
		for idx in [0, 2, 1, 0, 3, 2]:
			var v: Array = corners[idx]
			st.set_color(Color(v[3], 0.0, 0.0))
			st.set_uv(Vector2(v[1], v[2]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	var mesh := st.commit()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = TRACK_SHADER
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)

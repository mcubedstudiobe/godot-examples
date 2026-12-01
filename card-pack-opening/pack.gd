class_name Pack
extends Node3D
## A foil pack made of two halves. Step one shakes it harder and harder while light leaks from its seam and edge;
## step two tears it into its two halves, which are tweened apart.

const SIZE := Vector2(0.46, 0.64)
const THICKNESS := 0.075
const GRID := Vector2i(40, 56)
const SHADER := preload("res://pack.gdshader")
const HALO_SHADER := preload("res://glow_radial.gdshader")

## Step one. The shake grows from SHAKE_FROM to SHAKE_TO (metres) over SHAKE_SECONDS, and the light grows with it.
const SHAKE_SECONDS := 2.6
const SHAKE_FROM := 0.002
const SHAKE_TO := 0.028
const SHAKE_HZ := 9.0
const SHAKE_TURN_DEGREES := 9.0
const SHAKE_GROWTH := 2.0 ## the amplitude follows (t / SHAKE_SECONDS) to this power
const LEAK_GROWTH := 1.5 ## the leak follows (t / SHAKE_SECONDS) to this power

## Step two. Each half travels this far apart, turns and falls over RIP_SECONDS.
const RIP_SECONDS := 0.6
const RIP_APART := 0.8 ## the left half flies this far left
const RIP_APART_RIGHT := 0.15 ## the right half drifts left and forward: the plush sits to its right, so it goes the other way
const RIP_TURN_DEGREES := 26.0
const RIP_FALL := 0.42
const RIP_RIGHT_TOWARD := 0.7 ## the right half comes toward the camera and drops while it dissolves, clear of the plush

var left := MeshInstance3D.new()
var right := MeshInstance3D.new()
var left_material := ShaderMaterial.new()
var right_material := ShaderMaterial.new()
var halo := MeshInstance3D.new()
var halo_material := ShaderMaterial.new()
var leak := 0.0
var amplitude := 0.0
var shake_offset := Vector3.ZERO
var apart := 0.0
var rest_position := Vector3.ZERO


func _ready() -> void:
	var mesh := pillow()
	for side in 2:
		var half := left if side == 0 else right
		var material := left_material if side == 0 else right_material
		material.shader = SHADER
		material.set_shader_parameter(&"half_side", -1.0 if side == 0 else 1.0)
		material.set_shader_parameter(&"pack_size", SIZE)
		half.mesh = mesh
		half.material_override = material
		add_child(half)
	halo_material.shader = HALO_SHADER
	halo_material.set_shader_parameter(&"radii", Vector2(0.62, 0.78))
	halo_material.set_shader_parameter(&"tint", Color(1.0, 0.82, 0.45))
	halo.mesh = QuadMesh.new()
	(halo.mesh as QuadMesh).size = Vector2(1.8, 2.0)
	halo.material_override = halo_material
	halo.position = Vector3(0.0, 0.0, -0.06)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	reset()


func reset() -> void:
	leak = 0.0
	amplitude = 0.0
	apart = 0.0
	shake_offset = Vector3.ZERO
	position = rest_position
	rotation = Vector3.ZERO
	left.position = Vector3.ZERO
	right.position = Vector3.ZERO
	left.rotation = Vector3.ZERO
	right.rotation = Vector3.ZERO
	visible = true
	for material in [left_material, right_material]:
		(material as ShaderMaterial).set_shader_parameter(&"dissolve", 0.0)
	_light()


## Shake for `t` seconds into step one: a wiggle whose size grows, with light leaking from the seam and edge.
func shake_at(t: float) -> void:
	var u := clampf(t / SHAKE_SECONDS, 0.0, 1.0)
	amplitude = lerpf(SHAKE_FROM, SHAKE_TO, pow(u, SHAKE_GROWTH))
	leak = pow(u, LEAK_GROWTH)
	var phase := t * SHAKE_HZ * TAU
	shake_offset = Vector3(sin(phase), 0.35 * sin(phase * 1.37 + 1.0), 0.0) * amplitude
	position = rest_position + shake_offset
	rotation_degrees.z = sin(phase * 0.81 + 0.6) * SHAKE_TURN_DEGREES * amplitude / SHAKE_TO
	_light()


## Step two: the halves go apart. `u` is 0 when it starts and 1 when it is done.
func rip_at(u: float) -> void:
	var e := ease(clampf(u, 0.0, 1.0), -2.2)
	apart = e * RIP_APART
	left.position = Vector3(-apart, -RIP_FALL * e * e, 0.0)
	right.position = Vector3(-RIP_APART_RIGHT * e, -0.3 * e, RIP_RIGHT_TOWARD * e)
	left.rotation_degrees.z = RIP_TURN_DEGREES * e
	right.rotation_degrees.z = -RIP_TURN_DEGREES * e
	leak = 1.0
	# The halves break up into light as they go, so nothing is left lying on the table.
	var dissolve := smoothstep(0.2, 0.85, u)
	for material in [left_material, right_material]:
		(material as ShaderMaterial).set_shader_parameter(&"dissolve", dissolve)
	_light(1.0, 1.0 - dissolve)


func _light(inside := 0.0, halo_share := 1.0) -> void:
	for material in [left_material, right_material]:
		(material as ShaderMaterial).set_shader_parameter(&"leak", leak)
		(material as ShaderMaterial).set_shader_parameter(&"inside_glow", inside)
	halo_material.set_shader_parameter(&"strength", leak * 0.6 * halo_share)
	halo.visible = leak * halo_share > 0.001


## A puffy pillow: a grid over the pack's face, lifted into a dome at the middle and flat at the edges and crimped
## ends, drawn front and back so the inside of a torn half is a surface too.
static func pillow() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1.0]:  # one sheet: a torn half shows what is behind it, so the glow behind the pack is the inside
		for j in GRID.y:
			for i in GRID.x:
				var corners := [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
				var order := [0, 1, 2, 0, 2, 3] if side > 0.0 else [0, 2, 1, 0, 3, 2]
				for k: int in order:
					var c: Vector2i = corners[k]
					var uv := Vector2(float(c.x) / GRID.x, float(c.y) / GRID.y)
					var pos := _surface(uv, side)
					st.set_uv(uv)
					st.set_normal(_normal(uv, side))
					st.add_vertex(pos)
	return st.commit()


static func _height(uv: Vector2) -> float:
	var s := absf(uv.x * 2.0 - 1.0)
	var t := absf(uv.y * 2.0 - 1.0)
	var across := sqrt(maxf(1.0 - pow(s, 5.0), 0.0))
	var along := sqrt(maxf(1.0 - pow(t, 6.0), 0.0))
	var crimp := 1.0 - 0.82 * smoothstep(0.8, 0.9, t)
	return THICKNESS * across * along * crimp


static func _surface(uv: Vector2, side: float) -> Vector3:
	return Vector3((uv.x - 0.5) * SIZE.x, (0.5 - uv.y) * SIZE.y, _height(uv) * side)


static func _normal(uv: Vector2, side: float) -> Vector3:
	var e := 0.002
	var dx := _surface(uv + Vector2(e, 0.0), side) - _surface(uv - Vector2(e, 0.0), side)
	var dy := _surface(uv + Vector2(0.0, e), side) - _surface(uv - Vector2(0.0, e), side)
	var n := dy.cross(dx).normalized() * side
	return n if n.z * side > 0.0 else -n

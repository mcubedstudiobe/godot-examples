class_name Props
extends RefCounted
## The small things on and around the table, built from code: a rounded die, a stool, a mug, a lamp. Every surface is
## smooth, with plenty of segments, so nothing shows facets at phone size.

const DIE_SHADER := preload("res://die.gdshader")


static func material(colour: Color, rough := 0.6, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = emit
	return m


static func part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.rotation_degrees = turn
	parent.add_child(m)
	return m


static func cylinder(top: float, bottom: float, height: float, segments := 56) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = segments
	c.rings = 1
	return c


static func sphere(radius: float, segments := 40) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = segments
	s.rings = segments / 2
	return s


## A cube with rounded edges and corners: a subdivided cube whose points are pushed onto a rounded box.
static func rounded_box(size: Vector3, radius: float, segments := 14) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size * 0.5
	var inner := half - Vector3.ONE * radius
	var faces := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	for n: Vector3 in faces:
		var u := n.cross(Vector3.UP) if absf(n.y) < 0.9 else Vector3.RIGHT
		var v := n.cross(u)
		for j in segments:
			for i in segments:
				var corners := [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
				for k: int in [0, 1, 2, 0, 2, 3]:
					var c: Vector2i = corners[k]
					var s := float(c.x) / segments * 2.0 - 1.0
					var t := float(c.y) / segments * 2.0 - 1.0
					var p := n + u * s + v * t
					p *= half
					var q := p.clamp(-inner, inner)
					var dir := (p - q).normalized()
					st.set_normal(dir)
					st.add_vertex(q + dir * radius)
	st.generate_normals()
	var mesh := st.commit()
	return mesh


static func make_die(face: float, body: Color, pip: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = rounded_box(Vector3.ONE * face, face * 0.16)
	var mat := ShaderMaterial.new()
	mat.shader = DIE_SHADER
	mat.set_shader_parameter(&"body", body)
	mat.set_shader_parameter(&"pip", pip)
	mat.set_shader_parameter(&"half_size", face * 0.5)
	m.material_override = mat
	return m


## A round stool: a padded seat on a ring, four splayed legs and a foot rung.
static func make_stool(seat_colour: Color, leg_colour: Color, seat_height: float) -> Node3D:
	var stool := Node3D.new()
	stool.name = "Stool"
	var cushion := material(seat_colour, 0.7)
	var wood := material(leg_colour, 0.45)
	part(stool, cylinder(0.27, 0.27, 0.07, 72), cushion, Vector3(0.0, seat_height - 0.035, 0.0))
	part(stool, sphere(0.27, 48), cushion, Vector3(0.0, seat_height - 0.06, 0.0)).scale = Vector3(1.0, 0.2, 1.0)
	part(stool, cylinder(0.25, 0.25, 0.03, 72), wood, Vector3(0.0, seat_height - 0.09, 0.0))
	for k in 4:
		var yaw := PI * 0.5 * float(k) + PI * 0.25
		var leg := part(stool, cylinder(0.022, 0.028, seat_height, 24), wood,
				Vector3(sin(yaw) * 0.16, seat_height * 0.5 - 0.04, cos(yaw) * 0.16))
		leg.rotation = Vector3(-cos(yaw) * 0.12, 0.0, sin(yaw) * 0.12)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.2
	ring.outer_radius = 0.226
	ring.rings = 64
	ring.ring_segments = 16
	part(stool, ring, wood, Vector3(0.0, seat_height * 0.38, 0.0))
	return stool


static func make_mug(colour: Color) -> Node3D:
	var mug := Node3D.new()
	var ceramic := material(colour, 0.3)
	part(mug, cylinder(0.075, 0.068, 0.17, 48), ceramic, Vector3(0.0, 0.085, 0.0))
	part(mug, cylinder(0.064, 0.064, 0.005, 48), material(Color("#3a1d10"), 0.2, 0.0, 0.12), Vector3(0.0, 0.158, 0.0))
	var handle := TorusMesh.new()
	handle.inner_radius = 0.04
	handle.outer_radius = 0.058
	handle.rings = 32
	handle.ring_segments = 14
	part(mug, handle, ceramic, Vector3(0.088, 0.09, 0.0), Vector3(90.0, 0.0, 0.0))
	return mug


## A desk lamp: a round base, two arms and a cone shade, with a warm bulb inside. The shade is open toward `aim`.
static func make_lamp() -> Node3D:
	var lamp := Node3D.new()
	lamp.name = "Lamp"
	var metal_dark := material(Color("#23303a"), 0.35, 0.8)
	var shade_mat := material(Color("#e2a23c"), 0.4, 0.5)
	part(lamp, cylinder(0.16, 0.18, 0.04, 56), metal_dark, Vector3(0.0, 0.02, 0.0))
	part(lamp, cylinder(0.018, 0.018, 0.62, 20), metal_dark, Vector3(0.0, 0.33, 0.0))
	part(lamp, sphere(0.034, 24), metal_dark, Vector3(0.0, 0.64, 0.0))
	part(lamp, cylinder(0.016, 0.016, 0.48, 20), metal_dark, Vector3(0.12, 0.8, 0.0), Vector3(0.0, 0.0, 58.0))
	var head := Node3D.new()
	head.position = Vector3(0.32, 0.9, 0.0)
	head.rotation_degrees = Vector3(0.0, 0.0, -52.0)
	lamp.add_child(head)
	head.name = "Head"
	var shade := part(head, cylinder(0.05, 0.19, 0.2, 56), shade_mat, Vector3(0.0, 0.0, 0.0))
	shade.name = "Shade"
	var inner := material(Color("#fff2c8"), 0.9, 0.0, 3.0)
	inner.cull_mode = BaseMaterial3D.CULL_FRONT
	part(head, cylinder(0.046, 0.184, 0.196, 56), inner, Vector3(0.0, 0.0, 0.0))
	for child in lamp.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bulb := part(head, sphere(0.06, 28), material(Color("#fff2c8"), 0.9, 0.0, 6.0), Vector3(0.0, -0.06, 0.0))
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lamp

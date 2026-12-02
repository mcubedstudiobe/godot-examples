class_name Treats
extends RefCounted
## The treats the machine gives out, built from a few primitives: a cupcake with a cherry, a star cookie, a wrapped gift and a
## taster plate with a little of each. Each one stands on its own base point, about a quarter of a metre tall.


static func make(reward: ReelStops.Reward) -> Node3D:
	match reward:
		ReelStops.Reward.CUPCAKE:
			return cupcake()
		ReelStops.Reward.STAR:
			return star_cookie()
		ReelStops.Reward.GIFT:
			return gift()
	return taster()


static func _mat(colour: Color, rough := 0.35, clear := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	if clear > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = clear
		m.clearcoat_roughness = 0.2
	return m


static func _node(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material
	n.position = at
	parent.add_child(n)
	return n


static func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 36
	s.rings = 18
	return s


static func cupcake() -> Node3D:
	var root := Node3D.new()
	# A fluted case, wider at the top.
	var case_profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.105, 0.1), Vector2(0.0, 0.1)])
	_node(root, Lathe.mesh(case_profile, 18, false), _mat(Color("#8f5cef"), 0.5), Vector3.ZERO)
	var frost := _mat(Color("#ff8fb8"), 0.3, 0.5)
	for tier in [[0.118, 0.07, 0.115], [0.092, 0.058, 0.165], [0.064, 0.05, 0.208]]:
		var n := _node(root, _sphere(tier[0]), frost, Vector3(0.0, tier[2], 0.0))
		n.scale = Vector3(1.0, tier[1] / tier[0], 1.0)
	_node(root, _sphere(0.032), _mat(Color("#e8213a"), 0.2, 0.8), Vector3(0.0, 0.255, 0.0))
	return root


## A star cookie: a rounded five-point star with a domed top, built ring by ring.
static func star_cookie() -> Node3D:
	var root := Node3D.new()
	var rings: Array[Vector2] = [Vector2(0.0, 0.058), Vector2(0.45, 0.056), Vector2(0.8, 0.05), Vector2(0.94, 0.04), Vector2(1.0, 0.026), Vector2(1.0, 0.012), Vector2(0.94, 0.0), Vector2(0.0, 0.0)]
	var steps := 100
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings.size():
		for k in steps:
			var a := TAU * k / steps
			var reach := _star_radius(a) * rings[r].x
			st.set_uv(Vector2(float(k) / steps, float(r) / (rings.size() - 1)))
			st.add_vertex(Vector3(reach * sin(a), rings[r].y, reach * cos(a)))
	for r in rings.size() - 1:
		for k in steps:
			var a := r * steps + k
			var b := r * steps + (k + 1) % steps
			var c := (r + 1) * steps + k
			var d := (r + 1) * steps + (k + 1) % steps
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	st.generate_normals()
	var cookie := _mat(Color("#f2b13a"), 0.55)
	var n := _node(root, st.commit(), cookie, Vector3(0.0, 0.0, 0.0))
	# Icing: a smaller, lighter star laid on the top.
	var icing := _node(root, st.commit(), _mat(Color("#ffe48a"), 0.3, 0.5), Vector3(0.0, 0.02, 0.0))
	icing.scale = Vector3(0.62, 0.7, 0.62)
	# Stood up on edge, leaning back a little, so the star faces the camera.
	root.rotation.x = deg_to_rad(72.0)
	var holder := Node3D.new()
	holder.add_child(root)
	root.position = Vector3(0.0, 0.06, 0.0)
	holder.scale = Vector3.ONE * 1.35
	return holder


static func _star_radius(a: float) -> float:
	# Five rounded points: radius swings between the inner and the outer radius.
	var t := absf(cos(a * 2.5))
	return lerpf(0.082, 0.165, pow(t, 2.2))


static func gift() -> Node3D:
	var root := Node3D.new()
	var teal := _mat(Color("#25c4b8"), 0.3, 0.5)
	var red := _mat(Color("#f0384f"), 0.3, 0.4)
	_node(root, RoundedBox.mesh(Vector3(0.2, 0.17, 0.2), 0.02, 5), teal, Vector3(0.0, 0.085, 0.0))
	_node(root, RoundedBox.mesh(Vector3(0.22, 0.05, 0.22), 0.018, 5), teal, Vector3(0.0, 0.19, 0.0))
	_node(root, RoundedBox.mesh(Vector3(0.04, 0.215, 0.205), 0.008, 3), red, Vector3(0.0, 0.1, 0.0))
	_node(root, RoundedBox.mesh(Vector3(0.205, 0.215, 0.04), 0.008, 3), red, Vector3(0.0, 0.1, 0.0))
	for side in [-1.0, 1.0]:
		var loop := _node(root, _sphere(0.055), red, Vector3(side * 0.05, 0.245, 0.0))
		loop.scale = Vector3(1.0, 0.6, 0.45)
		loop.rotation.z = side * deg_to_rad(-28.0)
	_node(root, _sphere(0.03), red, Vector3(0.0, 0.225, 0.0))
	return root


static func taster() -> Node3D:
	var root := Node3D.new()
	var plate_profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.2, 0.018), Vector2(0.215, 0.032), Vector2(0.2, 0.032), Vector2(0.12, 0.014), Vector2(0.0, 0.014)])
	_node(root, Lathe.mesh(plate_profile, 48, true), _mat(Color("#fff6e6"), 0.3, 0.5), Vector3.ZERO)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.205
	rim.outer_radius = 0.218
	rim.rings = 48
	rim.ring_segments = 8
	_node(root, rim, _mat(Color("#e0a23e"), 0.3), Vector3(0.0, 0.032, 0.0))
	var items: Array[Node3D] = [cupcake(), star_cookie(), gift()]
	var at := [Vector3(-0.1, 0.02, 0.03), Vector3(0.0, 0.02, -0.06), Vector3(0.1, 0.02, 0.03)]
	for i in 3:
		items[i].scale = Vector3.ONE * 0.62
		items[i].position = at[i]
		root.add_child(items[i])
	return root

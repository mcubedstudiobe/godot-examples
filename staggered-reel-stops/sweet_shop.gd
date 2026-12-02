class_name SweetShop
extends Node3D
## The sweet shop around the machine, built from primitives: a tiled floor, a striped wainscot, a big window onto a sunny street
## under a striped awning, shelves of sweet jars, cakes under glass domes, bunting and warm pendant lamps. Everything here is a
## set: it moves only with the wind of the camera's depth of field. Looks use one seeded generator of their own, never the
## lesson's.

const FLOOR_SHADER := preload("res://floor.gdshader")
const STRIPES_SHADER := preload("res://stripes.gdshader")
const STREET_SHADER := preload("res://street.gdshader")
const RUG_SHADER := preload("res://rug.gdshader")
const SEED := 20261202
## The back wall's plane, the window in it and the machine's own spot in front of it.
const WALL_Z := -1.5
const WINDOW_X := Vector2(-2.5, 2.7)
const WINDOW_Y := Vector2(0.9, 3.6)

var rng := RandomNumberGenerator.new()
var lamps: Array[Node3D] = []
var floor_node: MeshInstance3D
var rug_node: MeshInstance3D


func build() -> void:
	rng.seed = SEED
	_floor()
	_rug()
	_wall()
	_window()
	_street()
	_awning()
	_bunting()
	_shelves()
	_cake_counter()
	_lamps()


func _std(colour: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _glass(alpha := 0.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.95, 0.95, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	return m


func _box(size: Vector3, at: Vector3, material: Material, radius := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if radius > 0.0:
		node.mesh = RoundedBox.mesh(size, radius, 4)
	else:
		var b := BoxMesh.new()
		b.size = size
		node.mesh = b
	node.material_override = material
	node.position = at
	add_child(node)
	return node


func _floor() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(16.0, 12.0)
	var node := MeshInstance3D.new()
	node.mesh = plane
	var m := ShaderMaterial.new()
	m.shader = FLOOR_SHADER
	node.material_override = m
	node.position = Vector3(0.0, 0.0, 2.0)
	add_child(node)
	floor_node = node
	_box(Vector3(16.0, 0.12, 0.05), Vector3(0.0, 0.06, WALL_Z + 0.03), _std(Color("#fff3e2"), 0.5))


func _rug() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.45
	disc.bottom_radius = 1.45
	disc.height = 0.012
	disc.radial_segments = 64
	disc.rings = 1
	var node := MeshInstance3D.new()
	node.mesh = disc
	var m := ShaderMaterial.new()
	m.shader = RUG_SHADER
	node.material_override = m
	node.position = Vector3(-0.2, 0.006, 1.25)
	node.scale = Vector3(1.0, 1.0, 0.82)
	add_child(node)
	rug_node = node


func _striped(colour_a: Color, colour_b: Color, bands: float, scallops := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STRIPES_SHADER
	m.set_shader_parameter(&"colour_a", colour_a)
	m.set_shader_parameter(&"colour_b", colour_b)
	m.set_shader_parameter(&"bands", bands)
	m.set_shader_parameter(&"scallops", scallops)
	return m


func _wall() -> void:
	var cream := _std(Color("#fbd9b6"), 0.85)
	var wain := _striped(Color("#ef5b86"), Color("#fff1e4"), 110.0)
	var wood := _std(Color("#8a4a24"), 0.45)
	# The wainscot runs all the way along; above it, wall either side of and above the window.
	var wall := _box(Vector3(16.0, 0.9, 0.12), Vector3(0.0, 0.45, WALL_Z), wain)
	wall.mesh = _quad_wall(16.0, 0.9)
	_box(Vector3(16.0, 0.06, 0.16), Vector3(0.0, 0.93, WALL_Z + 0.03), wood)
	var left_w := WINDOW_X.x - (-8.0)
	_box(Vector3(left_w, 4.4, 0.12), Vector3(-8.0 + left_w * 0.5, 0.9 + 2.2, WALL_Z), cream)
	var right_w := 8.0 - WINDOW_X.y
	_box(Vector3(right_w, 4.4, 0.12), Vector3(WINDOW_X.y + right_w * 0.5, 0.9 + 2.2, WALL_Z), cream)
	_box(Vector3(WINDOW_X.y - WINDOW_X.x, 1.5, 0.12), Vector3((WINDOW_X.x + WINDOW_X.y) * 0.5, WINDOW_Y.y + 0.75, WALL_Z), cream)


func _quad_wall(w: float, h: float) -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	return q


func _window() -> void:
	var white := _std(Color("#fff7ec"), 0.4)
	var cx := (WINDOW_X.x + WINDOW_X.y) * 0.5
	var width := WINDOW_X.y - WINDOW_X.x
	var cy := (WINDOW_Y.x + WINDOW_Y.y) * 0.5
	var height := WINDOW_Y.y - WINDOW_Y.x
	# The frame, the sill and the mullions.
	for x in [WINDOW_X.x, WINDOW_X.y]:
		_box(Vector3(0.14, height + 0.1, 0.16), Vector3(x, cy, WALL_Z + 0.04), white, 0.03)
	for y in [WINDOW_Y.x, WINDOW_Y.y]:
		_box(Vector3(width + 0.14, 0.14, 0.16), Vector3(cx, y, WALL_Z + 0.04), white, 0.03)
	for x in [-1.0, 0.6, 2.0]:
		_box(Vector3(0.07, height, 0.1), Vector3(x, cy, WALL_Z + 0.02), white, 0.02)
	_box(Vector3(width, 0.06, 0.1), Vector3(cx, 2.4, WALL_Z + 0.02), white, 0.02)
	_box(Vector3(width + 0.4, 0.07, 0.4), Vector3(cx, WINDOW_Y.x - 0.02, WALL_Z + 0.12), _std(Color("#8a4a24"), 0.4), 0.02)


func _street() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(46.0, 15.0)
	var node := MeshInstance3D.new()
	node.mesh = quad
	var m := ShaderMaterial.new()
	m.shader = STREET_SHADER
	node.material_override = m
	node.position = Vector3(0.0, 4.0, -11.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _awning() -> void:
	# A striped canopy over the window, sloping out and down, scalloped along its lower edge.
	var mesh := ArrayMesh.new()
	var w := WINDOW_X.y - WINDOW_X.x + 0.5
	var top := Vector3(0.0, 4.15, WALL_Z - 0.08)
	var low := Vector3(0.0, 3.62, WALL_Z + 0.82)
	var verts := PackedVector3Array([top + Vector3(-w * 0.5, 0, 0), top + Vector3(w * 0.5, 0, 0), low + Vector3(w * 0.5, 0, 0), low + Vector3(-w * 0.5, 0, 0)])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var n := (verts[1] - verts[0]).cross(verts[3] - verts[0]).normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([n, n, n, n])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _striped(Color("#e8487a"), Color("#fff4e6"), 18.0, 18.0)
	node.position = Vector3((WINDOW_X.x + WINDOW_X.y) * 0.5, 0.0, 0.0)
	add_child(node)


func _bunting() -> void:
	# A string of little flags across the room above the machine, sagging in the middle.
	var tri := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.1, 0.0, 0.0), Vector3(0.1, 0.0, 0.0), Vector3(0.0, -0.22, 0.0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	tri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = tri
	var count := 24
	multi.instance_count = count
	var palette := [Color("#ff6f91"), Color("#ffc93c"), Color("#4fd0c4"), Color("#8f7cf0"), Color("#ff9a52")]
	for i in count:
		var u := float(i) / (count - 1)
		var x := lerpf(-2.7, 2.9, u)
		var sag := 0.32 * sin(u * PI)
		var y := 3.28 - sag
		var slope := 0.32 * PI * cos(u * PI) / 5.6 * 5.6 / 2.8
		multi.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, -slope * 0.6)), Vector3(x, y, -0.85)))
		multi.set_instance_color(i, palette[i % palette.size()])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	node.material_override = m
	add_child(node)
	# The string.
	var string := _box(Vector3(5.6, 0.012, 0.012), Vector3(0.1, 3.3, -0.85), _std(Color("#7a4a2c"), 0.8))
	string.scale = Vector3(1.0, 1.0, 1.0)


func _shelves() -> void:
	var wood := _std(Color("#9a5527"), 0.45)
	var x0 := -2.35
	var width := 1.5
	var z := WALL_Z + 0.36
	for side in [0.0, 1.0]:
		_box(Vector3(0.07, 2.7, 0.4), Vector3(x0 + side * width, 1.35 + 0.0, z), wood, 0.02)
	var candy := MultiMesh.new()
	candy.transform_format = MultiMesh.TRANSFORM_3D
	candy.use_colors = true
	var ball := SphereMesh.new()
	ball.radius = 0.028
	ball.height = 0.056
	ball.radial_segments = 10
	ball.rings = 6
	candy.mesh = ball
	var jars: Array[Vector3] = []
	var boards := [0.7, 1.28, 1.86, 2.44]
	for y in boards:
		_box(Vector3(width + 0.1, 0.05, 0.4), Vector3(x0 + width * 0.5, y, z), wood, 0.015)
		for k in 3:
			jars.append(Vector3(x0 + 0.25 + k * 0.5, y + 0.025, z))
	var palettes := [
		[Color("#ff5d8f"), Color("#ffd1dc")], [Color("#ffbf3c"), Color("#ff8a3c")], [Color("#4fd0c4"), Color("#b8f3ea")],
		[Color("#8f7cf0"), Color("#d9d0ff")], [Color("#ff7a3c"), Color("#ffe0a8")], [Color("#7bd957"), Color("#d6f5b0")],
	]
	var per_jar := 30
	candy.instance_count = jars.size() * per_jar
	var idx := 0
	for j in jars.size():
		var base := jars[j]
		var pal: Array = palettes[rng.randi() % palettes.size()]
		var jar := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.15
		cyl.bottom_radius = 0.15
		cyl.height = 0.34
		jar.mesh = cyl
		jar.material_override = _glass(0.16)
		jar.position = base + Vector3(0.0, 0.17, 0.0)
		add_child(jar)
		var lid := MeshInstance3D.new()
		var lid_mesh := CylinderMesh.new()
		lid_mesh.top_radius = 0.125
		lid_mesh.bottom_radius = 0.135
		lid_mesh.height = 0.05
		lid.mesh = lid_mesh
		lid.material_override = _std(pal[0], 0.35, 0.2)
		lid.position = base + Vector3(0.0, 0.36, 0.0)
		add_child(lid)
		for s in per_jar:
			var layer := s / 10
			var angle := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 0.115
			var p := base + Vector3(cos(angle) * r, 0.045 + layer * 0.075 + rng.randf() * 0.02, sin(angle) * r)
			candy.set_instance_transform(idx, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(0.85, 1.2)), p))
			candy.set_instance_color(idx, pal[rng.randi() % 2])
			idx += 1
	var node := MultiMeshInstance3D.new()
	node.multimesh = candy
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.3
	m.clearcoat_enabled = true
	m.clearcoat = 0.6
	node.material_override = m
	add_child(node)


func _cake_counter() -> void:
	var cream := _std(Color("#fff0dc"), 0.5)
	var pink := _std(Color("#ef6f98"), 0.45)
	var x0 := 1.45
	var z := WALL_Z + 0.5
	_box(Vector3(1.7, 0.9, 0.6), Vector3(x0 + 0.5, 0.45, z), cream, 0.05)
	_box(Vector3(1.78, 0.06, 0.66), Vector3(x0 + 0.5, 0.92, z), _std(Color("#8a4a24"), 0.4), 0.02)
	_box(Vector3(1.64, 0.2, 0.62), Vector3(x0 + 0.5, 0.62, z + 0.01), pink, 0.04)
	for k in 2:
		var cx := x0 + 0.1 + k * 0.78
		var plate := MeshInstance3D.new()
		plate.mesh = Lathe.mesh(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.06, 0.1), Vector2(0.26, 0.12), Vector2(0.26, 0.135), Vector2(0.0, 0.135)]), 36, true)
		plate.material_override = _std(Color("#fff7ec"), 0.3)
		plate.position = Vector3(cx, 0.95, z)
		add_child(plate)
		# The cake: two sponge layers, cream between, a strawberry on top.
		var sponge := _std(Color("#f3c987") if k == 0 else Color("#7a3d28"), 0.7)
		var frosting := _std(Color("#ffe6ef") if k == 0 else Color("#ffd6e2"), 0.35)
		for layer in 2:
			var c := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.2
			cm.bottom_radius = 0.2
			cm.height = 0.08
			c.mesh = cm
			c.material_override = sponge
			c.position = Vector3(cx, 1.1 + layer * 0.115, z)
			add_child(c)
			var f := MeshInstance3D.new()
			var fm := CylinderMesh.new()
			fm.top_radius = 0.205
			fm.bottom_radius = 0.205
			fm.height = 0.035
			f.mesh = fm
			f.material_override = frosting
			f.position = Vector3(cx, 1.155 + layer * 0.115, z)
			add_child(f)
		var berry := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.05
		bm.height = 0.1
		berry.mesh = bm
		berry.material_override = _std(Color("#e8213a"), 0.25)
		berry.position = Vector3(cx, 1.4, z)
		add_child(berry)
		var dome := MeshInstance3D.new()
		var profile := PackedVector2Array([Vector2(0.0, 0.0)])
		for s in 13:
			var a := PI * 0.5 * s / 12.0
			profile.append(Vector2(0.27 * cos(a), 0.4 * sin(a)))
		profile.append(Vector2(0.0, 0.4))
		dome.mesh = Lathe.mesh(profile, 36, true)
		dome.material_override = _glass(0.14)
		dome.position = Vector3(cx, 1.0, z)
		add_child(dome)


func _lamps() -> void:
	var cords := _std(Color("#7a4a2c"), 0.8)
	for spec in [[Vector3(-1.4, 2.95, 0.4), Color("#ffd9a0")], [Vector3(0.9, 3.1, 0.2), Color("#ffe4b5")], [Vector3(-0.2, 3.25, -0.9), Color("#ffd2a0")]]:
		var at: Vector3 = spec[0]
		var shade := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.17
		s.height = 0.34
		shade.mesh = s
		var m := StandardMaterial3D.new()
		m.albedo_color = spec[1]
		m.emission_enabled = true
		m.emission = spec[1]
		m.emission_energy_multiplier = 1.2
		m.roughness = 0.4
		shade.material_override = m
		shade.position = at
		add_child(shade)
		var cord := _box(Vector3(0.012, 1.2, 0.012), at + Vector3(0.0, 0.7, 0.0), cords)
		cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var light := OmniLight3D.new()
		light.position = at
		light.light_color = spec[1]
		light.light_energy = 0.3
		light.omni_range = 3.2
		light.shadow_enabled = false
		add_child(light)
		lamps.append(shade)

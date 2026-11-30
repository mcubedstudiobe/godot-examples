class_name Scenery
extends Node3D
## The pirate's cave, built in code from a few meshes and one rock shader: a lumpy dome of damp
## stone with a hole in the roof for the shaft of light, a floor of wet rock, stalactites and
## stalagmites, still heaps of gold coins, a few barrels, and puddles under the drips. Everything
## is seeded, so the cave is the same every time.

const Props := preload("res://props.gd")
const ROCK := preload("res://rock.gdshader")
const SEED := 20261130

## The dome: its radii along x, y and z, where its middle is, how hard the noise pushes the rock in
## and out, and the polar angle (from straight up) that is left open for the shaft of light.
const DOME := Vector3(9.5, 7.2, 9.5)
const DOME_CENTRE := Vector3(-0.2, 0.0, -2.0)
const DOME_LUMPS := 1.7
const HOLE_POLAR := 0.13
const FLOOR_RADIUS := 11.0
const FLOOR_LUMPS := 0.14
## Heaps of gold: where, how wide, how tall and how many coins.
const HEAPS := [
	[Vector3(-3.4, 0.0, -1.2), 0.75, 0.55, 360],
	[Vector3(3.5, 0.0, -1.6), 0.85, 0.65, 440],
	[Vector3(-2.1, 0.0, -3.8), 0.8, 0.5, 280],
	[Vector3(2.6, 0.0, -4.0), 0.9, 0.6, 380],
	[Vector3(-1.5, 0.0, 2.2), 0.45, 0.16, 90],
	[Vector3(1.7, 0.0, 2.1), 0.5, 0.18, 110],
	[Vector3(-3.0, 0.0, 1.6), 0.5, 0.2, 100],
	[Vector3(3.2, 0.0, 1.4), 0.5, 0.2, 100],
]
const COIN_RADIUS := 0.058
const COIN_THICKNESS := 0.013
const SCATTERED_COINS := 150
## Puddles, and the stone around them.
const PUDDLES := [Vector3(-1.75, 0.0, -1.15), Vector3(1.3, 0.0, -1.25), Vector3(-0.1, 0.0, -1.85)]

var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var stone := ShaderMaterial.new()
var floor_stone := ShaderMaterial.new()


func _ready() -> void:
	rng.seed = SEED
	noise.seed = SEED
	noise.frequency = 0.16
	noise.fractal_octaves = 4
	stone.shader = ROCK
	floor_stone.shader = ROCK
	floor_stone.set_shader_parameter(&"stone_a", Color(0.17, 0.15, 0.12))
	floor_stone.set_shader_parameter(&"stone_b", Color(0.32, 0.28, 0.2))
	floor_stone.set_shader_parameter(&"wetness", 0.85)
	floor_stone.set_shader_parameter(&"scale", 1.1)
	_dome()
	_floor()
	_stalactites()
	_heaps()
	_scatter()
	_props()
	_puddles()


## The point on the dome's inside for a polar angle and an azimuth, lumpy with noise.
func dome_point(polar: float, azimuth: float) -> Vector3:
	var dir := Vector3(sin(polar) * cos(azimuth), cos(polar), sin(polar) * sin(azimuth))
	var base := DOME_CENTRE + dir * DOME
	var lump := noise.get_noise_3d(base.x, base.y * 1.2, base.z) * DOME_LUMPS \
			+ noise.get_noise_3d(base.x * 3.1, base.y * 3.1, base.z * 3.1) * DOME_LUMPS * 0.25
	# The roof round the hole stays regular, so the light always gets in.
	return base + dir * lump * smoothstep(0.15, 0.6, polar)


func _grid(columns: int, rows: int, point: Callable, flip: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows + 1:
		for j in columns + 1:
			st.add_vertex(point.call(float(i) / rows, float(j) / columns))
	for i in rows:
		for j in columns:
			var k := i * (columns + 1) + j
			var quad := [k, k + columns + 1, k + 1, k + 1, k + columns + 1, k + columns + 2]
			if flip:
				quad.reverse()
			for idx in quad:
				st.add_index(idx)
	st.generate_normals()
	return st.commit()


func _dome() -> void:
	var point := func(u: float, v: float) -> Vector3:
		return dome_point(lerpf(HOLE_POLAR, PI * 0.5, u), v * TAU)
	var mesh := _grid(160, 64, point, false)
	var node := Props.part(self, mesh, stone)
	node.name = "Dome"
	# The sky, seen through the hole in the roof: a soft bright disc above it.
	var sky := Props.halo(self, Color("#fff0c4"), 3.4, 2.2, Vector3(-0.2, 7.8, -2.0))
	sky.name = "Sky"
	sky.set_instance_shader_parameter(&"alpha", 1.6)


func _floor() -> void:
	var point := func(u: float, v: float) -> Vector3:
		var r := u * FLOOR_RADIUS
		var a := v * TAU
		var x := cos(a) * r
		var z := sin(a) * r - 1.0
		# The ground stays flat where the chest and the hero stand and gets lumpy toward the walls.
		var calm := smoothstep(2.6, 7.0, Vector2(x, z).length())
		var y := noise.get_noise_2d(x * 2.1, z * 2.1) * FLOOR_LUMPS * calm + calm * calm * 0.5 * (0.5 + 0.5 * noise.get_noise_2d(x * 0.6, z * 0.6))
		return Vector3(x, y, z)
	var mesh := _grid(128, 48, point, true)
	var node := Props.part(self, mesh, floor_stone)
	node.name = "Floor"


func _stalactites() -> void:
	# The tips that drip, hung where ambient.gd expects them, and then a ragged fringe of others.
	for tip in Ambient.DRIP_TIPS:
		_cone(tip, 0.24, 1.9, true)
	for i in 34:
		var polar := rng.randf_range(0.5, 1.2)
		var azimuth := rng.randf_range(PI * 0.1, PI * 1.9)
		var at := dome_point(polar, azimuth)
		var length := rng.randf_range(0.8, 2.6)
		if at.z > 1.0:
			continue
		_cone(at + Vector3(0.0, -length + 0.25, 0.0), rng.randf_range(0.12, 0.3), length, true)
	# Stalagmites round the edge of the floor.
	for i in 26:
		var a := rng.randf_range(PI * 0.05, PI * 0.95) + PI
		var r := rng.randf_range(4.4, 7.4)
		var length := rng.randf_range(0.6, 2.1)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r - 1.0)
		_cone(p + Vector3(0.0, length, 0.0), rng.randf_range(0.14, 0.34), length, false)


## A stalactite or stalagmite whose tip is at `tip`: it hangs from above when `hanging`, else stands
## on the floor. The profile wobbles with noise and ripples like flowstone, so it never reads as a cone.
func _cone(tip: Vector3, radius: float, length: float, hanging: bool) -> void:
	var seed_offset := rng.randf() * 100.0
	var bend := Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12)) * length
	var point := func(u: float, v: float) -> Vector3:
		# u runs from the root (0) to the tip (1); v goes once round.
		var a := v * TAU
		var r := radius * pow(1.0 - u, 0.8) * (1.0 + 0.28 * noise.get_noise_3d(cos(a) * 4.0 + seed_offset, sin(a) * 4.0, u * 7.0)) \
				* (1.0 + 0.06 * sin(u * 34.0))
		r = maxf(r, 0.004)
		var along := length * u
		var y := -(length - along) if not hanging else (length - along)
		var sway := Vector3(bend.x, 0.0, bend.y) * sin(u * 1.6) * (1.0 if hanging else -1.0)
		return Vector3(cos(a) * r, y, sin(a) * r) + sway * (1.0 - u)
	var mesh := _grid(28, 20, point, hanging)
	Props.part(self, mesh, stone, tip)


## Heaps of gold coins: each coin sits on the surface of a smooth mound, tilted a little, so the
## heap catches the light as a mass of small mirrors.
func _heaps() -> void:
	var coin := Props.cylinder(COIN_RADIUS, COIN_THICKNESS, -1.0, 20)
	coin.material = Props.gold()
	var total := 0
	for heap in HEAPS:
		total += heap[3] as int
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = coin
	multi.instance_count = total
	var index := 0
	for heap in HEAPS:
		var centre: Vector3 = heap[0]
		var spread: float = heap[1]
		var tall: float = heap[2]
		for i in (heap[3] as int):
			var r := spread * 1.9 * sqrt(rng.randf())
			var a := rng.randf() * TAU
			var x := cos(a) * r
			var z := sin(a) * r
			var height := tall * exp(-pow(r / spread, 2.0) * 0.55)
			var slope := Vector3(x * tall * 0.35 / (spread * spread), 1.0, z * tall * 0.35 / (spread * spread)).normalized()
			var basis := Basis(Quaternion(Vector3.UP, slope)) * Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35)))
			multi.set_instance_transform(index, Transform3D(basis, centre + Vector3(x, height + rng.randf_range(0.0, 0.04), z)))
			index += 1
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.name = "GoldHeaps"
	add_child(node)
	# A few gems and a goblet or two among the coins, for colour.
	for spec in [[Color("#e0203a"), Vector3(-2.7, 0.78, -0.75)], [Color("#18b86a"), Vector3(2.9, 0.9, -1.1)], [Color("#2b7bff"), Vector3(0.4, 1.0, -3.0)],
			[Color("#e0203a"), Vector3(3.3, 0.55, -1.0)], [Color("#b04bff"), Vector3(-1.4, 0.6, -3.3)]]:
		var gem := Props.make_gem(spec[0], 0.07)
		gem.position = spec[1]
		add_child(gem)


## Coins that rolled away from the heaps and lie on the floor.
func _scatter() -> void:
	var coin := Props.cylinder(COIN_RADIUS, COIN_THICKNESS, -1.0, 20)
	coin.material = Props.gold()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = coin
	multi.instance_count = SCATTERED_COINS
	for i in SCATTERED_COINS:
		var a := rng.randf() * TAU
		var r := 1.6 + rng.randf() * 4.0
		var at := Vector3(cos(a) * r, 0.008, sin(a) * r - 0.8)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05) + (PI * 0.5 if rng.randf() < 0.04 else 0.0), rng.randf() * TAU, 0.0))
		multi.set_instance_transform(i, Transform3D(basis, at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.name = "ScatteredCoins"
	add_child(node)


func _props() -> void:
	for spec in [[Vector3(-4.2, 0.0, -2.9), Color("#8a5424"), 20.0], [Vector3(-3.4, 0.0, -3.9), Color("#6d3f1a"), -35.0], [Vector3(4.3, 0.0, -2.9), Color("#7a4a20"), 70.0]]:
		var barrel := Props.make_barrel(spec[1])
		barrel.position = spec[0]
		barrel.rotation_degrees.y = spec[2]
		add_child(barrel)
	# Big boulders at the foot of the walls frame the scene.
	for spec in [[Vector3(-4.3, 0.0, 0.8), 1.1], [Vector3(4.6, 0.0, 0.2), 1.3], [Vector3(-2.2, 0.0, -5.0), 1.4], [Vector3(2.4, 0.0, -5.4), 1.2]]:
		var boulder := Props.part(self, Props.sphere(1.0, 48), stone, spec[0] + Vector3(0.0, spec[1] * 0.3, 0.0), Vector3.ZERO,
				Vector3(spec[1], spec[1] * 0.8, spec[1] * 0.9))
		boulder.rotation_degrees.y = rng.randf() * 90.0


func _puddles() -> void:
	var water := Props.material(Color(0.01, 0.025, 0.03), 0.2)
	water.metallic_specular = 0.08
	for at in PUDDLES:
		Props.part(self, Props.cylinder(0.62, 0.006, -1.0, 64), water, at + Vector3(0.0, 0.004, 0.0))

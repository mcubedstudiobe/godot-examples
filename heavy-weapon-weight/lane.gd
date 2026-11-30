class_name Lane
extends Node3D
## One holder, its mallet and the ice tile in front of it: everything that is on one side of the
## lake. It knows how a mallet looks at every point of a swing, and how a tile looks as it cracks,
## but never how long anything takes: lake.gd decides the timing and tweens this lane's
## properties (phase, lift, bury, heave, crack).
##
## The mallet's pose is two numbers. `phase` runs from 0 (guarding) to 1 (the face on the ice);
## `lift` adds the wind-up on top, and fades out by itself as the swing comes down, so a swing
## that starts from the wind-up and one that starts from the guard travel the same way.

const Props := preload("res://props.gd")
const PUFF := preload("res://puff.gdshader")

## The mallet's pose, in the holder's own space (Y up, Z forward). The grip is the middle of the
## two hands in metres (height, forward); the angle is how far the handle has turned from straight
## up toward the front, in degrees.
const GUARD_ANGLE := 4.0
const CONTACT_ANGLE := 100.0
const WINDUP_ANGLE := -4.0
const GUARD_GRIP := Vector2(0.62, 0.32)
const CONTACT_GRIP := Vector2(0.52, 0.55)
const WINDUP_GRIP := Vector2(1.28, 0.5)
## At rest the mallet leans out over the outer shoulder: the handle tips this many degrees out
## to the side, so the head sits beside the holder's hat and the face stays clear. The roll is
## undone as the swing starts.
const GUARD_ROLL := 78.0
## Where the middle of the hands is along the handle, from the butt.
const GRIP_ALONG := 0.4
## How far the head sinks into the ice when it is stuck (metres), and how far it tips.
const BURY_DEPTH := 0.13
const BURY_TILT := 9.0
## The body: leans back and rises on its toes in the wind-up, leans into the blow.
const LEAN_WINDUP := -9.0
const LEAN_BLOW := 11.0
const RISE_WINDUP := 0.13
const RISE_BLOW := -0.035
## The tile the face lands on, and the hole in it (metres).
const TILE_SIZE := 1.15
const TILE_TOP := 0.07
const HOLE_RADIUS := 0.15
## The head's centre along the handle and the face's distance from it, in the mallet's space.
const HEAD_AT := Vector3(0.0, 1.12, 0.0)
const FACE_AT := 0.37
## How the tile looks at its most cracked: how far the cracks reach and how deep the crater is.
const CRACK_REACH := 0.86
const FISH_DEPTH := 0.27

var plush: Plush
var mallet: Node3D
var face: Marker3D
var tile: MeshInstance3D
var tile_ice: ShaderMaterial
var hole: Node3D
var fish: Node3D
var fish_eyes: Node3D
var fish_tail: Node3D
var readout: Label3D
## Where the damage number appears, over the tile's far edge, before it floats up.
var readout_home := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var head_rest := Transform3D.IDENTITY
var tween: Tween
## -1 for the lane on the left, 1 for the right: which way is out.
var outward := 0.0
var puffs: Array[MeshInstance3D] = []
var shards: Array[MeshInstance3D] = []

var phase := 0.0:
	set(value):
		phase = value
		_pose()
var lift := 0.0:
	set(value):
		lift = value
		_pose()
var bury := 0.0:
	set(value):
		bury = value
		_pose()
## 0 to 1: the holder strains and sways against a stuck head.
var heave := 0.0:
	set(value):
		heave = value
		_pose()
## 0 to 1: how far the cracks have spread across the tile.
var crack := 0.0:
	set(value):
		crack = value
		tile_ice.set_shader_parameter(&"crack", crack)
		tile_ice.set_shader_parameter(&"dent", clampf(crack * 1.6, 0.0, 1.0))


## Build the lane. `side` is -1 for the left holder, 1 for the right; `inward` turns it towards
## the middle of the lake.
func setup(side: float, plush_scene: PackedScene, hue: float, hat: Node3D, seed_value: int, scenery: Node) -> void:
	rng.seed = seed_value
	outward = side
	plush = plush_scene.instantiate()
	plush.hue_shift = hue
	add_child(plush)
	var sk := plush.skeleton
	var head_bone := sk.find_bone(&"DEF-head")
	head_rest = sk.get_bone_global_rest(head_bone)
	# The mallet and the hat ride a BoneAttachment3D on DEF-head, the bone both arms hang off.
	var grip := BoneAttachment3D.new()
	grip.bone_name = &"DEF-head"
	sk.add_child(grip)
	mallet = Props.make_mallet()
	grip.add_child(mallet)
	face = mallet.get_node("Head/Face")
	grip.add_child(hat)
	# The tile, the hole and the fish stand in the world, not in the holder's frame.
	_build_tile(scenery)
	_pose()


func _build_tile(scenery: Node) -> void:
	tile = MeshInstance3D.new()
	tile.top_level = true
	var slab := BoxMesh.new()
	slab.size = Vector3(TILE_SIZE, 0.16, TILE_SIZE)
	tile_ice = scenery.make_ice(CRACK_REACH)
	tile_ice.set_shader_parameter(&"shallow", Color(0.4, 0.82, 0.95))
	tile_ice.set_shader_parameter(&"deep", Color(0.06, 0.34, 0.56))
	tile_ice.set_shader_parameter(&"depth_amount", 0.4)
	tile_ice.set_shader_parameter(&"pattern_scale", 0.9)
	tile_ice.set_shader_parameter(&"glow_amount", 0.14)
	tile_ice.set_shader_parameter(&"tile_half", TILE_SIZE * 0.5)
	slab.material = tile_ice
	tile.mesh = slab
	tile.name = "Tile"
	add_child(tile)
	# A frosted lip round the hole, and the dark water inside it.
	hole = Node3D.new()
	hole.top_level = true
	hole.name = "Hole"
	add_child(hole)
	var lip := Props.part(hole, Props.torus(HOLE_RADIUS, HOLE_RADIUS + 0.06, 64), Props.gloss(Color("#dff1fa"), 0.35), Vector3(0.0, 0.0, 0.0))
	lip.scale = Vector3(1.0, 0.45, 1.0)
	var water := Props.part(hole, Props.cylinder(HOLE_RADIUS + 0.01, 0.004, -1.0, 64), Props.gloss(Color("#06182b"), 0.06), Vector3(0.0, -0.002, 0.0))
	water.name = "Water"
	fish = Props.make_fish(Color("#ff8a3d"), Color("#ffe3a6"))
	fish.top_level = true
	fish.name = "Fish"
	add_child(fish)
	fish_eyes = fish.get_node("Eyes")
	fish_tail = fish.get_node("Tail")
	readout = Label3D.new()
	readout.top_level = true
	readout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	readout.font_size = 64
	readout.pixel_size = 0.0042
	readout.outline_size = 22
	readout.outline_modulate = Color(0.05, 0.1, 0.2, 0.9)
	readout.modulate = Color("#ffe27a")
	readout.no_depth_test = true
	readout.visible = false
	readout.name = "Readout"
	add_child(readout)


## Put the tile where the face lands: its centre is `centre`, the hole `hole_at` and the strike
## point `strike`, all in the world.
func place_tile(strike: Vector3, centre: Vector3, hole_at: Vector3) -> void:
	tile.global_position = Vector3(centre.x, TILE_TOP - 0.08, centre.z)
	hole.global_position = Vector3(hole_at.x, TILE_TOP + 0.002, hole_at.z)
	# The strike, in the tile's own frame, flipped on the left so both tiles crack alike.
	var mirror := -1.0 if global_position.x > 0.0 else 1.0
	tile_ice.set_shader_parameter(&"crack_mirror", mirror)
	tile_ice.set_shader_parameter(&"hit_point", Vector2((strike.x - centre.x) * mirror, strike.z - centre.z))
	fish.global_position = Vector3(hole_at.x, TILE_TOP - FISH_DEPTH, hole_at.z)
	readout_home = Vector3(centre.x, 0.62, centre.z - 0.5)
	readout.global_position = readout_home


## The point on the ice the face lands on, in the world.
func strike_point() -> Vector3:
	# The middle of the face that hits, where the swing ends (the holder's own forward distance).
	var at := pose_at(1.0, 0.0, 0.0) * (HEAD_AT + Vector3(0.0, 0.0, FACE_AT))
	return global_transform * Vector3(0.0, 0.0, at.z)


## Everything back to the holder standing guard, an uncracked tile and a fish at home.
func reset_lane() -> void:
	if tween != null:
		tween.kill()
	phase = 0.0
	lift = 0.0
	bury = 0.0
	heave = 0.0
	crack = 0.0
	readout.visible = false
	clear_effects()
	fish.position.y = TILE_TOP - FISH_DEPTH
	fish.rotation = Vector3.ZERO
	fish.scale = Vector3.ONE
	fish_eyes.scale = Vector3.ONE


func clear_effects() -> void:
	for node in puffs + shards:
		if is_instance_valid(node):
			node.queue_free()
	puffs.clear()
	shards.clear()


## Where the mallet is for the current phase, lift and bury: its transform in the holder's own
## space, and the body that goes with it.
func mallet_pose() -> Transform3D:
	return pose_at(phase, lift, bury, outward)


## The mallet's transform for any phase, lift and bury.
static func pose_at(at_phase: float, at_lift: float, at_bury: float, at_side := 0.0) -> Transform3D:
	var wind := at_lift * (1.0 - at_phase)
	var angle := lerpf(GUARD_ANGLE, CONTACT_ANGLE, at_phase) + wind * (WINDUP_ANGLE - GUARD_ANGLE) + at_bury * BURY_TILT
	var grip := GUARD_GRIP.lerp(CONTACT_GRIP, at_phase) + wind * (WINDUP_GRIP - GUARD_GRIP)
	grip.x -= at_bury * BURY_DEPTH
	var a := deg_to_rad(angle)
	var up := Vector3(0.0, cos(a), sin(a))
	var swing := Vector3(0.0, -sin(a), cos(a))
	var roll := Basis(Vector3.BACK, -at_side * deg_to_rad(GUARD_ROLL) * (1.0 - at_phase) * (1.0 - at_lift))
	up = roll * up
	swing = roll * swing
	var right := roll * Vector3.RIGHT
	var butt := Vector3(0.0, grip.x, grip.y) - up * GRIP_ALONG
	return Transform3D(Basis(right, up, swing), butt)


func _pose() -> void:
	if plush == null:
		return
	var wind := lift * (1.0 - phase)
	var local := mallet_pose()
	var in_bone := head_rest.affine_inverse() * local
	mallet.transform = in_bone
	var motion := plush.motion
	motion.mallet_local = in_bone
	motion.lean = wind * LEAN_WINDUP + phase * LEAN_BLOW - heave * 7.0 * phase
	motion.rise = wind * RISE_WINDUP + phase * RISE_BLOW
	motion.strain = wind * 0.9 + heave * 0.8
	motion.wobble = heave
	motion.twist = heave * 5.0
	motion.squint = clampf(wind * 0.7 + bury * 0.5 + heave * 0.5, 0.0, 1.0)


## The fish under the hole twitches: its eyes bulge and it bobs. A light swing barely stirs it.
func fish_twitch(strength: float) -> Tween:
	var t := create_tween()
	t.set_parallel()
	t.tween_property(fish_eyes, "scale", Vector3.ONE * (1.0 + 0.35 * strength), 0.08)
	t.tween_property(fish, "position:y", TILE_TOP - FISH_DEPTH + 0.03 * strength, 0.08)
	t.chain().set_parallel()
	t.tween_property(fish_eyes, "scale", Vector3.ONE, 0.25)
	t.tween_property(fish, "position:y", TILE_TOP - FISH_DEPTH, 0.25)
	return t


## The startled fish leaps out of the hole in an arc, turns over in the air and plops back in.
func fish_leap(height: float, seconds: float, drift: Vector3) -> Tween:
	var home := fish.global_position
	var t := create_tween()
	t.tween_property(fish_eyes, "scale", Vector3.ONE * 1.45, 0.05)
	t.tween_method(func(u: float) -> void:
		var arc := 4.0 * u * (1.0 - u)
		fish.global_position = home + drift * u + Vector3.UP * (height * arc)
		fish.rotation = Vector3(deg_to_rad(-540.0 * u), deg_to_rad(40.0 * u), deg_to_rad(18.0 * sin(u * TAU * 2.0)))
		fish_tail.rotation.z = sin(u * TAU * 5.0) * 0.45, 0.0, 1.0, seconds)
	t.tween_callback(func() -> void:
		fish.global_position = home
		fish.rotation = Vector3.ZERO
		fish_tail.rotation = Vector3.ZERO)
	t.tween_property(fish_eyes, "scale", Vector3.ONE, 0.5)
	return t


## A ring of snow powder from the point the face landed: `count` puffs on a circle that grows
## and thins as it rises. Every jitter comes from the lane's own seeded generator.
func dust_ring(at: Vector3, count: int, radius: float, seconds: float) -> Tween:
	var tex := _puff_texture()
	var made: Array[MeshInstance3D] = []
	var jitter: Array[Vector3] = []
	for i in count:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var material := ShaderMaterial.new()
		material.shader = PUFF
		material.set_shader_parameter(&"tex", tex)
		material.set_shader_parameter(&"tint", Color(0.96, 0.98, 1.0, 1.0))
		quad.material = material
		var puff := MeshInstance3D.new()
		puff.mesh = quad
		puff.top_level = true
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		puff.global_position = at
		made.append(puff)
		puffs.append(puff)
		jitter.append(Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(0.8, 1.2), rng.randf_range(0.9, 1.1)))
	var t := create_tween()
	t.tween_method(func(u: float) -> void:
		var out := 1.0 - pow(1.0 - u, 2.4)
		for i in count:
			if not is_instance_valid(made[i]):
				return
			var angle := TAU * (float(i) + jitter[i].x * 4.0) / float(count)
			var r := lerpf(0.12, radius * jitter[i].z, out)
			made[i].global_position = at + Vector3(cos(angle) * r, 0.1 + 0.34 * out * jitter[i].y, sin(angle) * r)
			var size := lerpf(0.2, 0.52, out) * jitter[i].y
			made[i].scale = Vector3(size, size, size)
			(made[i].mesh.material as ShaderMaterial).set_shader_parameter(&"alpha", 0.95 * pow(1.0 - u, 1.4)), 0.0, 1.0, seconds)
	t.tween_callback(func() -> void:
		for puff in made:
			if is_instance_valid(puff):
				puff.queue_free())
	return t


## Chips of ice thrown out of the crater: each one a small glossy shard on its own seeded arc.
func ice_chips(at: Vector3, count: int, seconds: float) -> Tween:
	var made: Array[MeshInstance3D] = []
	var launch: Array[Vector3] = []
	var spin: Array[Vector3] = []
	var shard_mat := Props.gloss(Color(0.78, 0.94, 1.0), 0.1)
	shard_mat.emission_enabled = true
	shard_mat.emission = Color(0.4, 0.7, 0.9)
	shard_mat.emission_energy_multiplier = 0.4
	for i in count:
		var prism := PrismMesh.new()
		var s := rng.randf_range(0.035, 0.08)
		prism.size = Vector3(s, s * 1.4, s * 0.7)
		prism.material = shard_mat
		var shard := MeshInstance3D.new()
		shard.mesh = prism
		shard.top_level = true
		add_child(shard)
		shard.global_position = at + Vector3(0.0, 0.1, 0.0)
		made.append(shard)
		shards.append(shard)
		var angle := rng.randf() * TAU
		var speed := rng.randf_range(0.8, 1.9)
		launch.append(Vector3(cos(angle) * speed, rng.randf_range(1.7, 3.0), sin(angle) * speed))
		spin.append(Vector3(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0)))
	var t := create_tween()
	t.tween_method(func(u: float) -> void:
		var elapsed := u * seconds
		for i in count:
			if not is_instance_valid(made[i]):
				return
			var p := at + Vector3(0.0, 0.1, 0.0) + launch[i] * elapsed + Vector3(0.0, -4.9 * elapsed * elapsed, 0.0)
			p.y = maxf(p.y, TILE_TOP + 0.015)
			made[i].global_position = p
			made[i].rotation = spin[i] * elapsed
			made[i].scale = Vector3.ONE * clampf((1.0 - u) * 3.0, 0.0, 1.0), 0.0, 1.0, seconds)
	t.tween_callback(func() -> void:
		for shard in made:
			if is_instance_valid(shard):
				shard.queue_free())
	return t


static var _puff_tex: GradientTexture2D


## A soft round puff: white in the middle, clear at the rim.
static func _puff_texture() -> GradientTexture2D:
	if _puff_tex == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		gradient.add_point(0.55, Color(1.0, 1.0, 1.0, 0.75))
		_puff_tex = GradientTexture2D.new()
		_puff_tex.gradient = gradient
		_puff_tex.fill = GradientTexture2D.FILL_RADIAL
		_puff_tex.fill_from = Vector2(0.5, 0.5)
		_puff_tex.fill_to = Vector2(1.0, 0.5)
		_puff_tex.width = 128
		_puff_tex.height = 128
	return _puff_tex

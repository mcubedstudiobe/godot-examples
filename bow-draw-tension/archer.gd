class_name Archer
extends Plush
## The archer: a plush in a green camp shirt, a yellow neckerchief and a straw sun hat, holding a bow in its left paw. The bow
## rides on a BoneAttachment3D on the left hand bone, so it stays in the paw through every pose. The right paw holds the string:
## it draws it back to the cheek as `draw` rises, and the string, drawn as two thin cylinders from the bow's tips to that paw,
## follows it. After the shot the paw goes down for the next arrow and brings it up to the string. Between shots the archer
## breathes and blinks; it never dances, and its face stays toward the camera.
##
## Poses are written in the "stance frame": +x is down the range, +z toward the camera's side of the lawn, y up, the origin at the
## archer's feet. The archer is turned a little toward the camera (STANCE_YAW), so the poses are turned back into the plush's own
## space before they reach the hands.

signal nock_ready

enum State { READY, DRAWING, LOOSE, RESET, NOCK }

## How far the archer's body is turned about the vertical, in degrees, to open its chest toward the camera.
const STANCE_YAW := 6.0
## The bow hand (left): where the wrist is, in the stance frame.
const GRIP := Vector3(0.84, 0.64, 0.55)
## How far behind the grip the string rests, and where the string paw holds it at rest and at full draw.
const BRACE := 0.17
const NOCK_REST := Vector3(0.67, 0.62, 0.58)
const ANCHOR := Vector3(-0.42, 0.55, 0.58)
## Where the string paw waits for the next arrow, down at the hip.
const HIP_R := Vector3(-0.2, 0.34, 0.22)
## The bow's size: its half length, how far its grip bulges forward of the string, and how far the tips are pulled back at full draw.
const BOW_HALF := 0.55
const BOW_BELLY := 0.13
const BOW_FLEX := 0.2
const BOW_SIDES := 10
const BOW_POINTS := 24
const STRING_RADIUS := 0.008
## Seconds for each part of a shot: the loose, the paw going down, and the paw bringing the next arrow up.
const LOOSE_SECONDS := 0.22
const RESET_SECONDS := 0.3
const NOCK_SECONDS := 0.4
## The moment in the nock (as a share of NOCK_SECONDS) the new arrow shows on the string.
const NOCK_APPEARS := 0.55
const POSE_RATE := 14.0
## How far past the paw's wrist the string is held and the bow is gripped (the paw's own y axis runs along the forearm).
const PAW_REACH := 0.07
const SIGHT_RADIUS := 0.0

var state := State.READY
var timer := 0.0
var clock := 0.0
## The draw the range hands in each frame (0 to 1).
var draw := 0.0
var look_toward := 0.0
var goal_hand_l := Vector3.ZERO
var goal_hand_r := Vector3.ZERO
var goal_lean := 0.0
var goal_shift := Vector3.ZERO
var goal_strain := 0.0
var goal_lid := 0.0
var goal_mouth := Vector3.ZERO
var goal_pitch := 0.0
var goal_stretch := 2.1
var bow: Node3D
var bow_mesh: MeshInstance3D
var tip_top: Node3D
var tip_bottom: Node3D
var string_top: MeshInstance3D
var string_bottom: MeshInstance3D
var nocked: Node3D
var nock_point := Vector3.ZERO
var flex_shown := -1.0


func _dress() -> void:
	tint.set_shader_parameter(&"outfit", 1)
	rotation_degrees.y = STANCE_YAW
	motion.thumb_l = Vector3.UP
	motion.thumb_r = Vector3.UP
	motion.elbow_l = Vector3(0.4, -1.0, -0.7)
	motion.elbow_r = Vector3(-0.4, -1.0, -0.7)
	_make_bow()
	_make_hat()
	skeleton.skeleton_updated.connect(follow_paws)
	reset_pose()


## The stance frame to the plush's own space.
func local_of(stance: Vector3) -> Vector3:
	return Basis(Vector3.UP, -deg_to_rad(STANCE_YAW)) * stance


func reset_pose() -> void:
	state = State.READY
	timer = 0.0
	clock = 0.0
	draw = 0.0
	goal_hand_l = GRIP
	goal_hand_r = NOCK_REST
	goal_lean = 0.0
	goal_shift = Vector3.ZERO
	goal_strain = 0.0
	goal_lid = 0.0
	goal_mouth = Vector3.ZERO
	goal_pitch = 0.0
	goal_stretch = 2.1
	motion.reset()
	motion.arm_stretch = goal_stretch
	motion.hand_l = local_of(GRIP)
	motion.hand_r = local_of(NOCK_REST)
	motion.look_yaw = look_toward
	mouth_now = Vector3.ZERO
	update_mouth()
	nocked.visible = true
	nocked.scale = Vector3.ONE
	_set_flex(0.0)


func is_ready() -> bool:
	return state == State.READY


## The button went down: the archer starts to draw.
func begin_draw() -> void:
	state = State.DRAWING
	timer = 0.0


## The string is let go. The paw flies back and the arrow is gone from the string.
func loose() -> void:
	state = State.LOOSE
	timer = 0.0
	nocked.visible = false
	_set_flex(0.0)


func step(d: float) -> void:
	clock += d
	timer += d
	_goals()
	var k := 1.0 - exp(-POSE_RATE * d)
	motion.hand_l = motion.hand_l.lerp(local_of(goal_hand_l), k)
	motion.hand_r = motion.hand_r.lerp(local_of(goal_hand_r), k)
	motion.lean = lerpf(motion.lean, goal_lean, k)
	motion.shift = motion.shift.lerp(goal_shift, k)
	motion.strain = lerpf(motion.strain, goal_strain, k)
	motion.lid = lerpf(motion.lid, goal_lid, k)
	motion.pitch = lerpf(motion.pitch, goal_pitch, k)
	motion.arm_stretch = lerpf(motion.arm_stretch, goal_stretch, k)
	motion.look_yaw = look_toward
	mouth_now = mouth_now.lerp(goal_mouth, 1.0 - exp(-16.0 * d))
	update_mouth()


## Run after the skeleton has moved: the string and the nocked arrow follow the paws and the bow's tips.
func follow_paws() -> void:
	var holds_string := state == State.READY or state == State.DRAWING or (state == State.NOCK and timer > NOCK_SECONDS * NOCK_APPEARS)
	var rest := bow.global_transform * Vector3(0.0, 0.0, -BOW_BELLY)
	if holds_string:
		var paw := motion.hand_world_r
		nock_point = paw.origin + paw.basis.y.normalized() * PAW_REACH
	else:
		nock_point = rest
	_set_flex(draw if state == State.DRAWING else 0.0)
	_place_string(string_top, tip_top.global_position, nock_point)
	_place_string(string_bottom, tip_bottom.global_position, nock_point)
	# The arrow lies from the string toward the bow's arrow rest, its tail on the string.
	var arrow_rest := bow.global_transform * Vector3(0.0, 0.0, 0.03)
	var toward := (arrow_rest - nock_point).normalized()
	nocked.global_transform = Transform3D(Basis.looking_at(toward, Vector3.UP), nock_point + toward * Arrow.LENGTH)


func _goals() -> void:
	match state:
		State.READY:
			goal_hand_l = GRIP
			goal_hand_r = NOCK_REST
			goal_lean = 0.0
			goal_shift = Vector3.ZERO
			goal_strain = 0.0
			goal_lid = 0.0
			goal_mouth = Vector3.ZERO
			goal_pitch = 0.0
		State.DRAWING:
			var d := draw
			goal_hand_l = GRIP + Vector3(0.0, 0.02 * d, 0.0)
			goal_hand_r = NOCK_REST.lerp(ANCHOR, d)
			goal_lean = -4.0 * d
			goal_shift = Vector3(-0.03 * d, 0.0, 0.0)
			goal_strain = 0.1 + 0.9 * d * d
			goal_lid = 0.34 * smoothstep(0.2, 1.0, d)
			goal_mouth = Vector3(0.14, 0.028, 1.0) * smoothstep(0.35, 0.9, d)
			goal_pitch = 3.0 * d
		State.LOOSE:
			var t := clampf(timer / LOOSE_SECONDS, 0.0, 1.0)
			goal_hand_r = ANCHOR + Vector3(-0.22, 0.05, -0.06)
			goal_hand_l = GRIP + Vector3(0.0, 0.07, 0.0)
			goal_lean = lerpf(-4.0, 2.0, t)
			goal_shift = Vector3(-0.04, 0.0, 0.0)
			goal_strain = 0.45
			goal_lid = 0.0
			goal_mouth = Vector3(0.17, 0.07, 0.9) * (1.0 - t)
			goal_pitch = 0.0
			if timer >= LOOSE_SECONDS:
				state = State.RESET
				timer = 0.0
		State.RESET:
			goal_hand_r = HIP_R
			goal_hand_l = GRIP + Vector3(0.0, 0.0, 0.0)
			goal_lean = 0.0
			goal_shift = Vector3.ZERO
			goal_strain = 0.0
			goal_mouth = Vector3.ZERO
			if timer >= RESET_SECONDS:
				state = State.NOCK
				timer = 0.0
		State.NOCK:
			goal_hand_r = NOCK_REST
			if timer > NOCK_SECONDS * NOCK_APPEARS and not nocked.visible:
				nocked.visible = true
			if timer >= NOCK_SECONDS:
				state = State.READY
				timer = 0.0
				nock_ready.emit()


func _make_bow() -> void:
	bow = Node3D.new()
	bow.name = "Bow"
	paw_l.add_child(bow)
	# The bow's frame: up along its limbs, forward toward the target, the grip a little way along the paw. The hand bone's own
	# frame has x along the thumb (up here) and y along the forearm (toward the target), so the bow's up is the bone's x and its
	# forward is the bone's y.
	bow.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0)), Vector3(0.0, PAW_REACH, 0.0))
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#8a5a2b")
	wood.roughness = 0.45
	wood.rim_enabled = true
	wood.rim = 0.3
	wood.rim_tint = 0.5
	bow_mesh = MeshInstance3D.new()
	bow_mesh.material_override = wood
	bow.add_child(bow_mesh)
	var grip := MeshInstance3D.new()
	var wrap := CylinderMesh.new()
	wrap.top_radius = 0.03
	wrap.bottom_radius = 0.03
	wrap.height = 0.17
	wrap.radial_segments = 14
	wrap.rings = 1
	grip.mesh = wrap
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color("#4a2a14")
	leather.roughness = 0.7
	grip.material_override = leather
	grip.position = Vector3(0.0, 0.0, BOW_BELLY)
	bow.add_child(grip)
	var cream := StandardMaterial3D.new()
	cream.albedo_color = Color("#f3ead0")
	cream.roughness = 0.6
	tip_top = Node3D.new()
	tip_bottom = Node3D.new()
	bow.add_child(tip_top)
	bow.add_child(tip_bottom)
	for tip: Node3D in [tip_top, tip_bottom]:
		var cap := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.016
		ball.height = 0.032
		ball.radial_segments = 10
		ball.rings = 5
		cap.mesh = ball
		cap.material_override = cream
		tip.add_child(cap)
	string_top = _string_segment(cream)
	string_bottom = _string_segment(cream)
	# The string and the nocked arrow are not on the bone: they follow the paws and the tips each frame.
	nocked = Arrow.make_visual()
	add_child(nocked)
	nocked.top_level = true
	for part: Node in bow.get_children():
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_set_flex(0.0)


func _string_segment(material: Material) -> MeshInstance3D:
	var segment := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = STRING_RADIUS
	cylinder.bottom_radius = STRING_RADIUS
	cylinder.height = 1.0
	cylinder.radial_segments = 6
	cylinder.rings = 1
	segment.mesh = cylinder
	segment.material_override = material
	segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(segment)
	segment.top_level = true
	return segment


## Stretch a one-metre cylinder between two world points.
func _place_string(segment: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var along := to - from
	var length := along.length()
	if length < 0.001:
		return
	var y := along / length
	var x := y.cross(Vector3.UP if absf(y.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	segment.global_transform = Transform3D(Basis(x, y * length, z), from.lerp(to, 0.5))


## The bow's limbs: a smooth curve from tip to tip that bulges forward at the grip, its tips pulled back as the string is drawn.
func _set_flex(flex: float) -> void:
	if absf(flex - flex_shown) < 0.004:
		return
	flex_shown = flex
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in BOW_POINTS + 1:
		var t := float(i) / float(BOW_POINTS) * 2.0 - 1.0
		var y := BOW_HALF * t * (1.0 - 0.05 * flex * t * t)
		var z := BOW_BELLY * (1.0 - t * t) - BOW_FLEX * flex * t * t
		points.append(Vector3(0.0, y, z))
		radii.append(lerpf(0.026, 0.011, pow(absf(t), 1.4)))
	bow_mesh.mesh = Lathe.tube(points, radii, BOW_SIDES)
	tip_top.position = points[BOW_POINTS]
	tip_bottom.position = points[0]


## The sun hat: a wide straw brim, a soft crown and a red band, riding on the head bone.
func _make_hat() -> void:
	var hat := Node3D.new()
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Color("#e8c466")
	straw.roughness = 0.85
	var band := StandardMaterial3D.new()
	band.albedo_color = Color("#d9402e")
	band.roughness = 0.7
	var brim_profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.4, 0.0), Vector2(0.5, 0.025), Vector2(0.505, 0.045), Vector2(0.4, 0.04), Vector2(0.0, 0.04),
	])
	var brim := MeshInstance3D.new()
	brim.mesh = Lathe.mesh(brim_profile, 36, true)
	brim.material_override = straw
	hat.add_child(brim)
	var crown_profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.285, 0.07), Vector2(0.27, 0.15), Vector2(0.22, 0.2), Vector2(0.0, 0.215),
	])
	var crown := MeshInstance3D.new()
	crown.mesh = Lathe.mesh(crown_profile, 28, true)
	crown.material_override = straw
	crown.position = Vector3(0.0, 0.02, 0.0)
	hat.add_child(crown)
	var ribbon := MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 0.29
	ring.bottom_radius = 0.29
	ring.height = 0.05
	ring.radial_segments = 28
	ring.rings = 1
	ribbon.mesh = ring
	ribbon.material_override = band
	ribbon.position = Vector3(0.0, 0.065, 0.0)
	hat.add_child(ribbon)
	add_child(hat)
	hat.position = Vector3(0.0, 1.14, -0.02)
	hat.rotation_degrees = Vector3(-8.0, 0.0, 4.0)
	motion.follow(&"DEF-head", hat)

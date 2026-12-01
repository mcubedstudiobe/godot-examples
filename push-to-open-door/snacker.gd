class_name Snacker
extends Plush
## The plush behind the door: in pyjamas and a nightcap, sitting on a crate with a cookie and a candle, having a midnight snack. It
## chews on its own, glad of the quiet. When the door has opened far enough it freezes mid-bite and stares into the light, and after
## a moment it gives a tiny sheepish wave. It never dances: it breathes, blinks and reacts to what happens to it, and its face
## stays toward the camera.

enum State { MUNCHING, FROZEN, WAVING }

## The plush's size, and where its feet are on the crate (its hips sit a little above the crate's top).
const SCALE := 0.8
const SIT_LIFT := -0.3
## How long the bite lasts: one cycle of the snack is this many seconds, and how long it stays frozen before it waves.
const BITE_SECONDS := 1.9
const FREEZE_SECONDS := 1.5
const DYE := Color("#a7c8ff")
## Where its paws are, in the plush's own space: the cookie in its lap, up at its mouth, and the other paw on its knee.
const COOKIE_LAP := Vector3(-0.3, 0.52, 0.34)
const COOKIE_MOUTH := Vector3(-0.1, 0.62, 0.47)
const PAW_KNEE := Vector3(0.34, 0.5, 0.28)
const PAW_WAVE := Vector3(0.66, 0.98, 0.3)
const WAVE_HZ := 2.2
const WAVE_SWAY := 0.07

var state := State.MUNCHING
var clock := 0.0
var state_clock := 0.0
var cookie := Node3D.new()
var gulp_player := AudioStreamPlayer3D.new()
var goal_hand_l := PAW_KNEE
var look_toward := 0.0
## How far through the freeze and the wave, 0 to 1 each, so the face and paws ease and never snap.
var shock := 0.0
var sheepish := 0.0


func _dress() -> void:
	scale = Vector3.ONE * SCALE
	tint.set_shader_parameter(&"outfit", 3)
	tint.set_shader_parameter(&"dye", DYE)
	tint.set_shader_parameter(&"dye_amount", 0.0)
	tint.set_shader_parameter(&"rim_colour", Vector3(1.0, 0.8, 0.55))
	motion.arm_stretch = 1.6
	motion.thumb_l = Vector3.UP
	motion.thumb_r = Vector3.UP
	motion.elbow_l = Vector3(0.6, -1.0, -0.2)
	motion.elbow_r = Vector3(-0.6, -1.0, -0.2)
	var sit := SitModifier.new()
	skeleton.add_child(sit)
	sit.process_mode = Node.PROCESS_MODE_ALWAYS
	_make_cap()
	_make_cookie()
	gulp_player.stream = preload("res://sounds/gulp.wav")
	gulp_player.volume_db = -4.0
	gulp_player.unit_size = 4.0
	add_child(gulp_player)
	gulp_player.position = Vector3(0.0, 0.6, 0.4)
	reset_pose()


func reset_pose() -> void:
	state = State.MUNCHING
	clock = 0.0
	state_clock = 0.0
	shock = 0.0
	sheepish = 0.0
	look_toward = 0.0
	motion.reset()
	motion.arm_stretch = 1.6
	motion.shift = Vector3(0.0, SIT_LIFT, 0.0)
	motion.hand_l = PAW_KNEE + Vector3(0.0, SIT_LIFT, 0.0)
	motion.hand_r = COOKIE_LAP + Vector3(0.0, SIT_LIFT, 0.0)
	motion.strain = 0.0
	mouth_now = Vector3.ZERO
	update_mouth()


func is_frozen() -> bool:
	return state != State.MUNCHING


## The door has opened far enough: it stops mid-bite, wide-eyed, with the cookie at its lips.
func freeze() -> void:
	if state != State.MUNCHING:
		return
	state = State.FROZEN
	state_clock = 0.0
	gulp_player.play()


func step(d: float) -> void:
	clock += d
	state_clock += d
	var k := 1.0 - exp(-10.0 * d)
	var cookie_goal := COOKIE_LAP
	var paw_goal := PAW_KNEE
	var mouth_goal := Vector3.ZERO
	var wide_goal := 0.0
	var lid_goal := 0.0
	var tilt_goal := 0.0
	var pitch_goal := 0.0
	match state:
		State.MUNCHING:
			# One bite: the cookie goes up, the mouth opens and shuts on it, the cookie comes down and the plush chews.
			var p := fposmod(clock, BITE_SECONDS) / BITE_SECONDS
			var lift := smoothstep(0.0, 0.2, p) * (1.0 - smoothstep(0.42, 0.62, p))
			cookie_goal = COOKIE_LAP.lerp(COOKIE_MOUTH, lift)
			var bite := smoothstep(0.16, 0.24, p) * (1.0 - smoothstep(0.28, 0.36, p))
			var chew := maxf(0.0, sin((p - 0.4) * TAU * 3.0)) * smoothstep(0.4, 0.46, p) * (1.0 - smoothstep(0.9, 1.0, p))
			mouth_goal = Vector3(0.14 + 0.04 * bite, 0.02 + 0.075 * bite + 0.03 * chew, 0.0)
			pitch_goal = 2.0 * chew
			tilt_goal = 3.0
		State.FROZEN:
			# Mid-bite: the cookie stays at its lips, the mouth hangs open, the eyes go wide and it stares at the camera.
			cookie_goal = COOKIE_MOUTH
			mouth_goal = Vector3(0.17, 0.09, 0.0)
			wide_goal = 1.0
			pitch_goal = -3.0
			if state_clock >= FREEZE_SECONDS:
				state = State.WAVING
				state_clock = 0.0
		State.WAVING:
			# A tiny sheepish wave with the free paw, the cookie lowered, the head tipped and the eyes half shut.
			cookie_goal = COOKIE_LAP.lerp(COOKIE_MOUTH, 0.35)
			paw_goal = PAW_WAVE + Vector3(sin(state_clock * TAU * WAVE_HZ) * WAVE_SWAY, 0.0, 0.0)
			mouth_goal = Vector3(0.12, 0.018, 0.0)
			lid_goal = 0.28
			tilt_goal = 9.0
			wide_goal = 0.0
	# The paws' goals are for a standing plush; the sitting plush's body is lower by SIT_LIFT, and so are they.
	var lower := Vector3(0.0, SIT_LIFT, 0.0)
	motion.hand_r = motion.hand_r.lerp(cookie_goal + lower, k)
	motion.hand_l = motion.hand_l.lerp(paw_goal + lower, k)
	motion.wide = lerpf(motion.wide, wide_goal, k)
	motion.lid = lerpf(motion.lid, lid_goal, k)
	motion.tilt = lerpf(motion.tilt, tilt_goal, k)
	motion.pitch = lerpf(motion.pitch, pitch_goal, k)
	motion.look_yaw = look_toward
	motion.strain = lerpf(motion.strain, 0.15 if state == State.FROZEN else 0.0, k)
	mouth_now = mouth_now.lerp(mouth_goal, 1.0 - exp(-16.0 * d))
	update_mouth()


## A rumpled nightcap with a bobble, riding on the head bone.
func _make_cap() -> void:
	var cap := Node3D.new()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("#3f58b0")
	cloth.roughness = 0.95
	var band := StandardMaterial3D.new()
	band.albedo_color = Color("#e8eefc")
	band.roughness = 0.95
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.36, 0.0), Vector2(0.37, 0.05), Vector2(0.32, 0.16), Vector2(0.25, 0.3), Vector2(0.17, 0.44),
		Vector2(0.09, 0.56), Vector2(0.04, 0.64), Vector2(0.0, 0.66),
	])
	var crown := MeshInstance3D.new()
	crown.mesh = Lathe.mesh(profile, 36, true)
	crown.material_override = cloth
	cap.add_child(crown)
	var ring := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.375
	cylinder.bottom_radius = 0.385
	cylinder.height = 0.075
	cylinder.radial_segments = 36
	cylinder.rings = 1
	ring.mesh = cylinder
	ring.material_override = band
	ring.position = Vector3(0.0, 0.03, 0.0)
	cap.add_child(ring)
	var bobble := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.065
	sphere.height = 0.13
	bobble.mesh = sphere
	bobble.material_override = band
	bobble.position = Vector3(0.0, 0.68, 0.0)
	cap.add_child(bobble)
	add_child(cap)
	cap.position = Vector3(0.0, 1.07, -0.04)
	cap.rotation_degrees = Vector3(-24.0, 0.0, 12.0)
	motion.follow(&"DEF-head", cap)


## A cookie with chips, held in the right paw: it follows the paw's place and keeps facing the camera.
func _make_cookie() -> void:
	var dough := StandardMaterial3D.new()
	dough.albedo_color = Color("#d99a4a")
	dough.roughness = 0.9
	dough.emission_enabled = true
	dough.emission = Color("#c98030")
	dough.emission_energy_multiplier = 0.35
	var chip := StandardMaterial3D.new()
	chip.albedo_color = Color("#3a2014")
	chip.roughness = 0.6
	var disc := CylinderMesh.new()
	disc.top_radius = 0.15
	disc.bottom_radius = 0.143
	disc.height = 0.05
	disc.radial_segments = 32
	disc.rings = 1
	var base := MeshInstance3D.new()
	base.mesh = disc
	base.material_override = dough
	cookie.add_child(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 9:
		var bit := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.026
		sphere.height = 0.034
		bit.mesh = sphere
		bit.material_override = chip
		var angle := rng.randf() * TAU
		var radius := rng.randf_range(0.0, 0.1)
		bit.position = Vector3(cos(angle) * radius, 0.025, sin(angle) * radius)
		cookie.add_child(bit)
	add_child(cookie)
	cookie.position = Vector3(-0.604, 0.515, 0.0)
	motion.follow(&"DEF-hand.R", cookie)
	motion.keep_upright(cookie, Basis.from_euler(Vector3(deg_to_rad(80.0), 0.0, deg_to_rad(-10.0))), Vector3(-0.02, 0.04, 0.17))

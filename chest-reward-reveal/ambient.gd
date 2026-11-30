class_name Ambient
extends Node3D
## The cave's small motions: water drips that fall from the stalactites into puddles, and dust
## motes that drift through the shaft of light. They run on the default process mode, so when the
## tree is paused they stop where they are, in mid-air, and carry on when it is unpaused. They are
## what makes "everything else waits" visible. Both are driven by this node's own clock and seeded,
## so every run drifts and drips the same way.

const Props := preload("res://props.gd")
const RIPPLE := preload("res://ripple.gdshader")
const DRIP_SOUND := preload("res://sounds/drip.wav")

## Where each drip hangs (the tip of a stalactite), how long its cycle is and where in the cycle
## it starts. The floor is at y = 0.
const DRIP_TIPS: Array[Vector3] = [Vector3(-1.75, 3.3, -1.15), Vector3(1.3, 3.8, -1.25), Vector3(-0.1, 3.5, -1.85)]
const DRIP_PERIODS: Array[float] = [2.3, 2.9, 3.4]
const DRIP_OFFSETS: Array[float] = [0.4, 1.6, 2.4]
const DRIP_RADIUS := 0.034
## A bead grows at the tip for this long before it lets go, then falls under gravity.
const HANG_SECONDS := 0.8
const GRAVITY := 9.8
const RIPPLE_SECONDS := 0.9
const RIPPLE_SIZE := 0.8
## The dust motes: how many, the column of light they drift through and how fast they sink.
const MOTES := 42
const SHAFT_CENTRE := Vector3(-0.2, 0.0, 0.2)
const SHAFT_RADIUS := 1.15
const SHAFT_BOTTOM := 0.15
const SHAFT_TOP := 4.2
const MOTE_SINK := 0.06
const MOTE_SIZE := 0.05
const SEED := 20261130

var time := 0.0
var drops: Array[MeshInstance3D] = []
var ripples: Array[MeshInstance3D] = []
var plinks: Array[AudioStreamPlayer3D] = []
var landed: Array[bool] = []
var motes: Array[MeshInstance3D] = []
var mote_seeds: Array[Vector4] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var drop_mat := Props.glow(Color("#bfe6ff"), 2.4)
	drop_mat.roughness = 0.05
	for i in DRIP_TIPS.size():
		var drop := Props.part(self, Props.sphere(DRIP_RADIUS, 20), drop_mat, DRIP_TIPS[i])
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drops.append(drop)
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * RIPPLE_SIZE
		quad.orientation = PlaneMesh.FACE_Y
		var ripple_mat := ShaderMaterial.new()
		ripple_mat.shader = RIPPLE
		var ring := Props.part(self, quad, ripple_mat, Vector3(DRIP_TIPS[i].x, 0.012, DRIP_TIPS[i].z))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.set_instance_shader_parameter(&"age", 1.0)
		ripples.append(ring)
		var plink := AudioStreamPlayer3D.new()
		plink.stream = DRIP_SOUND
		plink.volume_db = -6.0
		plink.position = Vector3(DRIP_TIPS[i].x, 0.05, DRIP_TIPS[i].z)
		add_child(plink)
		plinks.append(plink)
		landed.append(false)
	var glow_quad := QuadMesh.new()
	glow_quad.size = Vector2.ONE * MOTE_SIZE
	var mote_mat := ShaderMaterial.new()
	mote_mat.shader = Props.GLOW
	mote_mat.set_shader_parameter(&"tint", Color("#ffe9b8"))
	mote_mat.set_shader_parameter(&"power", 1.6)
	for i in MOTES:
		var mote := Props.part(self, glow_quad, mote_mat)
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		motes.append(mote)
		# angle, radius, start height (0 to 1 of the column), twinkle phase
		mote_seeds.append(Vector4(rng.randf() * TAU, sqrt(rng.randf()) * SHAFT_RADIUS, rng.randf(), rng.randf() * TAU))
	_update()


func _process(delta: float) -> void:
	time += delta
	_update()


func _update() -> void:
	for i in drops.size():
		_drip(i)
	for i in motes.size():
		_mote(i)


func _drip(i: int) -> void:
	var tip := DRIP_TIPS[i]
	var cycle := fposmod(time + DRIP_OFFSETS[i], DRIP_PERIODS[i])
	var drop := drops[i]
	var ring := ripples[i]
	var fall_time := sqrt(2.0 * (tip.y - 0.03) / GRAVITY)
	if cycle < HANG_SECONDS:
		# A bead swells at the tip.
		var grow := cycle / HANG_SECONDS
		drop.visible = true
		drop.position = tip - Vector3(0.0, grow * 0.04, 0.0)
		drop.scale = Vector3.ONE * (0.25 + 0.75 * grow) * Vector3(1.0, 1.0 + grow * 0.5, 1.0)
		landed[i] = false
		ring.set_instance_shader_parameter(&"age", 1.0)
		return
	var fall := cycle - HANG_SECONDS
	if fall < fall_time:
		var speed := GRAVITY * fall
		drop.visible = true
		drop.position = tip - Vector3(0.0, 0.04 + 0.5 * GRAVITY * fall * fall, 0.0)
		drop.scale = Vector3(1.0, 1.0 + minf(speed * 0.16, 2.4), 1.0)
		return
	drop.visible = false
	if not landed[i]:
		landed[i] = true
		plinks[i].play()
	ring.set_instance_shader_parameter(&"age", clampf((fall - fall_time) / RIPPLE_SECONDS, 0.0, 1.0))


func _mote(i: int) -> void:
	var s := mote_seeds[i]
	var span := SHAFT_TOP - SHAFT_BOTTOM
	var rise := fposmod(s.z - time * MOTE_SINK / span, 1.0)
	var around := s.x + time * 0.09 * (1.0 if i % 2 == 0 else -1.0)
	var drift := Vector3(sin(time * 0.7 + s.w) * 0.08, 0.0, cos(time * 0.55 + s.w * 2.0) * 0.08)
	mote_pos(motes[i], SHAFT_CENTRE + Vector3(cos(around) * s.y, SHAFT_BOTTOM + rise * span, sin(around) * s.y) + drift)
	var edge := smoothstep(0.0, 0.12, rise) * smoothstep(1.0, 0.8, rise)
	var twinkle := 0.65 + 0.35 * sin(time * 1.9 + s.w * 3.0)
	motes[i].set_instance_shader_parameter(&"alpha", edge * twinkle * (1.0 - 0.5 * s.y / SHAFT_RADIUS))


func mote_pos(mote: MeshInstance3D, at: Vector3) -> void:
	mote.position = at

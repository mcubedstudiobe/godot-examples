class_name Watcher
extends Plush
## The plush on its stool, watching the pack. It breathes and blinks the whole time and never dances. It leans
## closer with every rarer card, and for the rarest it gasps (eyes wide, mouth open) and hugs its knees.

## How quickly each pose chases its goal, per second.
const LEAN_RATE := 5.0
const EYE_RATE := 14.0
const MOUTH_RATE := 16.0
const HUG_RATE := 6.0
const SETTLE_RATE := 1.6
## How far the plush bends toward the cards and nods, for a full lean (the tier's own lean is a share of it).
const NOD_DEGREES := 14.0
const SHIFT_FORWARD := 0.1
const BORED_LID := 0.5
## The gasp pulls back a little from the lean: a share of the full lean.
const GASP_LEAN := 0.4
## Where the mouth sits on the head bone's side of the plush (the plush's own space) and how big it opens, in metres.
const MOUTH_AT := Vector3(0.0, 0.64, 0.415)
const MOUTH_SIZE := Vector3(0.1, 0.095, 0.02)

var lean_goal := 0.0
var wide_goal := 0.0
var mouth_goal := 0.0
var hug_goal := 0.0
var lid_goal := 0.1
var tension := 0.0
var look_goal := 0.0
var clock := 0.0
var gasped := false
var leaned_tier := -1
## The open mouth of a gasp: a dark oval on the face that grows with the gasp, riding on the head bone.
var mouth_node := Node3D.new()
var mouth_hole := MeshInstance3D.new()
var mouth_tongue := MeshInstance3D.new()


func _ready() -> void:
	super._ready()
	motion.sit = 1.0
	_make_mouth()
	reset_pose()


func reset_pose() -> void:
	lean_goal = 0.0
	wide_goal = 0.0
	mouth_goal = 0.0
	hug_goal = 0.0
	lid_goal = 0.1
	tension = 0.0
	gasped = false
	leaned_tier = -1
	motion.lean = 0.0
	motion.wide = 0.0
	motion.mouth = 0.0
	motion.hug = 0.0
	motion.lid = lid_goal
	motion.pitch = 0.0
	motion.shift = Vector3.ZERO


## Bored: heavy lids, a slow breath. The plain pop-in gives it nothing to react to.
func be_bored(on: bool) -> void:
	lid_goal = BORED_LID if on else 0.1
	motion.breath_depth = 1.5 if on else 1.0


## Something is about to happen: the pack shakes. `amount` is 0 to 1 (the pack's own leak).
func watch_pack(amount: float) -> void:
	tension = amount
	lean_goal = maxf(lean_goal, amount * 0.35)
	lid_goal = 0.1 * (1.0 - amount)


## The pack is open and the cards are out: sit back a little.
func settle() -> void:
	tension = 0.0
	lean_goal = 0.0


## A card of this tier has turned over: lean closer, more for a rarer one. The rarest is a gasp.
func react(tier: int) -> void:
	leaned_tier = maxi(leaned_tier, tier)
	lean_goal = maxf(lean_goal, Tiers.LEAN_DEGREES[tier] / Tiers.LEAN_DEGREES[Tiers.LEAN_DEGREES.size() - 1])
	lid_goal = 0.0
	wide_goal = maxf(wide_goal, 0.12 * float(tier))
	motion.blink = 0.0
	if tier == Tiers.NAMES.size() - 1:
		gasp()


func gasp() -> void:
	gasped = true
	lid_goal = 0.0
	wide_goal = 1.0
	mouth_goal = 1.0
	hug_goal = 1.0
	lean_goal = GASP_LEAN


func step(delta: float) -> void:
	clock += delta
	motion.lean = lerpf(motion.lean, lean_goal * NOD_DEGREES + tension * 3.0, 1.0 - exp(-delta * LEAN_RATE))
	motion.shift.z = lerpf(motion.shift.z, lean_goal * SHIFT_FORWARD, 1.0 - exp(-delta * LEAN_RATE))
	motion.wide = lerpf(motion.wide, wide_goal, 1.0 - exp(-delta * EYE_RATE))
	motion.mouth = lerpf(motion.mouth, mouth_goal, 1.0 - exp(-delta * MOUTH_RATE))
	motion.hug = lerpf(motion.hug, hug_goal, 1.0 - exp(-delta * HUG_RATE))
	motion.lid = lerpf(motion.lid, lid_goal, 1.0 - exp(-delta * 4.0))
	# The head: it nods down toward the cards as it leans, sways a little, and tips when it gasps.
	motion.pitch = lerpf(motion.pitch, 4.0 + lean_goal * 8.0 - 6.0 * motion.mouth, 1.0 - exp(-delta * LEAN_RATE))
	motion.look_yaw = sin(clock * 0.7) * 2.0
	_update_mouth()
	motion.tilt = sin(clock * 0.45 + 1.3) * 2.0 + sin(clock * 21.0) * tension * 0.8 + motion.mouth * 3.0


## The Godot plush's mouth is a line on its fabric, so the open mouth is a small dark oval laid on top of it.
func _make_mouth() -> void:
	add_child(mouth_node)
	mouth_node.position = MOUTH_AT
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#2a0d1c")
	dark.roughness = 0.9
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color("#ff6f8f")
	pink.roughness = 0.8
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 40
	sphere.rings = 20
	mouth_hole.mesh = sphere
	mouth_hole.material_override = dark
	mouth_node.add_child(mouth_hole)
	mouth_tongue.mesh = sphere
	mouth_tongue.material_override = pink
	mouth_node.add_child(mouth_tongue)
	motion.follow(&"DEF-head", mouth_node)
	mouth_node.visible = false


func _update_mouth() -> void:
	var open := motion.mouth
	mouth_node.visible = open > 0.02
	mouth_hole.scale = Vector3(MOUTH_SIZE.x * (0.7 + 0.3 * open), MOUTH_SIZE.y * open, MOUTH_SIZE.z)
	mouth_tongue.scale = mouth_hole.scale * Vector3(0.62, 0.45, 0.8)
	mouth_tongue.position = Vector3(0.0, -mouth_hole.scale.y * 0.4, 0.004)

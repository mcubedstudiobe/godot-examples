class_name SitModifier
extends SkeletonModifier3D
## Sits a plush down: each thigh points forward, each shin hangs down and each foot points forward again, so the plush perches on
## a log with its legs dangling. `weight` blends from the pose the clip gives (0) to the seated pose (1), so a plush can lower
## itself onto the log. It runs after PlushMotion, so it sees the hips where the body has put them. Directions are in the plush's
## own space (+Y up, +Z in front of it), and a limb is moved by its joints, never scaled.

const THIGH := Vector3(0.14, -0.1, 1.0)
const SHIN := Vector3(0.0, -1.0, 0.18)
const FOOT := Vector3(0.0, -0.3, 1.0)

var weight := 1.0
var lengths := {}


func _process_modification_with_delta(_delta: float) -> void:
	if weight <= 0.0001:
		return
	var skeleton := get_skeleton()
	if lengths.is_empty():
		for side in ["L", "R"]:
			var a := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-thigh." + side)).origin
			var b := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-shin." + side)).origin
			var c := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-foot." + side)).origin
			lengths[side] = [a.distance_to(b), b.distance_to(c)]
	for side in ["L", "R"]:
		var sign := 1.0 if side == "L" else -1.0
		var hip := skeleton.get_bone_global_pose(skeleton.find_bone("DEF-thigh." + side)).origin
		# Where each joint is now, so a partly seated plush bends from the pose it was in.
		var thigh_now := _direction(skeleton, "DEF-thigh." + side)
		var shin_now := _direction(skeleton, "DEF-shin." + side)
		var foot_now := _direction(skeleton, "DEF-foot." + side)
		var thigh_dir := thigh_now.slerp(Vector3(THIGH.x * sign, THIGH.y, THIGH.z).normalized(), weight).normalized()
		var shin_dir := shin_now.slerp(SHIN.normalized(), weight).normalized()
		var foot_dir := foot_now.slerp(FOOT.normalized(), weight).normalized()
		var knee: Vector3 = hip + thigh_dir * lengths[side][0]
		var ankle: Vector3 = knee + shin_dir * lengths[side][1]
		_aim(skeleton, "DEF-thigh." + side, thigh_dir, hip)
		_aim(skeleton, "DEF-shin." + side, shin_dir, knee)
		_aim(skeleton, "DEF-foot." + side, foot_dir, ankle)
		var toe := skeleton.find_bone("DEF-toe." + side)
		var foot_pose := skeleton.get_bone_global_pose(skeleton.find_bone("DEF-foot." + side))
		skeleton.set_bone_global_pose(toe, Transform3D(foot_pose.basis, ankle + foot_dir * 0.1))


func _direction(skeleton: Skeleton3D, bone: StringName) -> Vector3:
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone)).basis.orthonormalized().y


func _aim(skeleton: Skeleton3D, bone: StringName, direction: Vector3, origin: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	var basis := pose.basis.orthonormalized()
	pose.basis = Basis(Quaternion(basis.y, direction.normalized())) * basis
	pose.origin = origin
	skeleton.set_bone_global_pose(i, pose)

class_name Prop
extends Node3D
## One thing on the desk. It stands where the course puts it, answers a landing (the drum skin
## rings, the duck squashes, the blocks rock, the books slide) and can say how far its top gives
## under the plush. The answer is one number, `kick`, that a tween throws up and springs back to
## rest; each kind turns that number into its own movement.

var kind: StringName = &"desk"
var spec := {}
## 0 at rest; a landing throws it up towards 1 and a spring settles it back.
var kick := 0.0:
	set(value):
		kick = value
		_apply()
## Named pieces a kind moves: "pivot", "skin", "sticks", "books", "head".
var parts := {}
var tween: Tween
var skin_material: ShaderMaterial
var ripple_age := 10.0


func reset() -> void:
	if tween != null:
		tween.kill()
	kick = 0.0
	ripple_age = 10.0
	if skin_material != null:
		skin_material.set_shader_parameter(&"age", 10.0)
		skin_material.set_shader_parameter(&"amp", 0.0)


## The plush came down on this prop at `impact` metres a second.
func react(impact: float) -> void:
	var strength := clampf(impact / 9.0, 0.25, 1.0)
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "kick", strength, 0.05).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "kick", 0.0, 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if skin_material != null:
		ripple_age = 0.0
		skin_material.set_shader_parameter(&"amp", strength * 0.16)


## Called every frame the game is running.
func animate(delta: float) -> void:
	if skin_material != null:
		ripple_age += delta
		skin_material.set_shader_parameter(&"age", ripple_age)


## How far the top has given under the plush, in metres (negative when it springs up past rest).
func surface_drop() -> float:
	match kind:
		&"duck":
			return float(spec["top"]) * 0.36 * kick
		&"drum":
			return 0.07 * kick
		&"books":
			return 0.03 * kick
	return 0.0


func _apply() -> void:
	match kind:
		&"block":
			var pivot: Node3D = parts.get("pivot")
			if pivot != null:
				pivot.rotation.z = 0.05 * kick
		&"drum":
			var shell: Node3D = parts.get("shell")
			if shell != null:
				shell.scale.y = 1.0 - 0.04 * kick
			var sticks: Node3D = parts.get("sticks")
			if sticks != null:
				sticks.position.y = 0.12 * maxf(kick, 0.0)
				sticks.rotation.z = -0.1 * kick
		&"books":
			var stack: Node3D = parts.get("stack")
			if stack != null:
				stack.scale.y = 1.0 - 0.035 * kick
				for i in stack.get_child_count():
					var book := stack.get_child(i) as Node3D
					book.position.x = float(book.get_meta(&"rest_x")) + 0.1 * kick * float(i)
					book.rotation.z = 0.025 * kick * float(i % 2 * 2 - 1)
		&"duck":
			var duck: Node3D = parts.get("duck")
			if duck != null:
				duck.scale = Vector3(1.0 + 0.22 * kick, 1.0 - 0.38 * kick, 1.0 + 0.22 * kick)
			var head: Node3D = parts.get("head")
			if head != null:
				head.rotation.z = -0.22 * kick

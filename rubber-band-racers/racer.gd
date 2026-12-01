class_name Racer
extends PathFollow3D
## One racer: a `PathFollow3D` on the track's loop, so `progress` is how far along the path it is, with a soapbox cart and a
## plush driver riding on it. The numbers the rope reads and writes live here; the race steps them in `race.gd`.

enum Role { YOU, LEADER, MID, TAIL }

const DRIVER_SCENE := preload("res://driver.tscn")

var role := Role.YOU
var colour := Color.WHITE
var label := ""
## Metres from the middle of the track: positive to the left of the way of travel.
var lane := 0.0
## This racer's own pace in metres per second, before the rope.
var base_pace := 12.0
## Metres driven since the start line (progress wraps every lap; this does not).
var distance := 0.0
var speed := 0.0
var speed_target := 0.0
## The rope's bonus as a fraction of base pace: what it wants, and what the racer really drives with.
var bonus_target := 0.0
var bonus := 0.0
var gap := 0.0
var finished := false
var finish_time := -1.0
var cart: Cart
var driver: Driver


func setup(r: Role, c: Color, name_: String, lane_: float, pace: float) -> void:
	role = r
	colour = c
	label = name_
	lane = lane_
	base_pace = pace
	loop = true
	use_model_front = true
	rotation_mode = PathFollow3D.ROTATION_ORIENTED
	h_offset = lane_
	cart = Cart.new()
	add_child(cart)
	cart.build(c)
	driver = DRIVER_SCENE.instantiate()
	add_child(driver)
	driver.position = Vector3(0.0, 0.3, -0.1)
	driver.dress_as(c)
	cart.tie(cart.rope_l, Vector3(0.6, 0.24, 0.62), Vector3(0.3, 0.74, 0.34))
	cart.tie(cart.rope_r, Vector3(-0.6, 0.24, 0.62), Vector3(-0.3, 0.74, 0.34))


func start_over() -> void:
	distance = 0.0
	speed = 0.0
	speed_target = 0.0
	bonus = 0.0
	bonus_target = 0.0
	gap = 0.0
	finished = false
	finish_time = -1.0
	progress = 0.0


## The point a bar or a tag floats over, above the helmet.
func head_point(extra := 0.62) -> Vector3:
	return driver.global_position + Vector3(0.0, 1.35 + extra, 0.0)

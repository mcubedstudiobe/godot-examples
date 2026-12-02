class_name Nugget
extends Node3D
## The gold nugget: a small, chunky lump with a bright sheen. It drops out of the rock, lands with one small hop and slides
## along the floor to the plush's feet, slowing as it goes: each tick its speed shrinks by the same share, so it eases to a stop.
## Once the plush has hold of it, the paw carries it (see Miner) and a sparkle flares on it.

const GLINT := preload("res://glint.gdshader")
const GRAVITY := 9.8
const RADIUS := 0.085
## How long the drop out of the rock takes before the first landing, the hop's height as a share of the landing speed, and the
## share of its speed the slide keeps each second (smaller stops sooner).
const FLIGHT_SECONDS := 0.34
const HOP_KEEP := 0.34
const SLIDE_KEEP_PER_SECOND := 0.0067

enum State { GONE, FLIGHT, SLIDE, REST, HELD }

signal landed
signal stopped

var state := State.GONE
var velocity := Vector3.ZERO
var floor_y := 0.0
var spin := Vector3.ZERO
var body := MeshInstance3D.new()
var glint := MeshInstance3D.new()
var glint_material := ShaderMaterial.new()
var hops := 0
var slide_from := Vector3.ZERO
var slide_to := Vector3.ZERO
var flare := 0.0
var flare_target := 0.0
var clock := 0.0


func _ready() -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#ffbf2e")
	gold.metallic = 1.0
	gold.metallic_specular = 0.8
	gold.roughness = 0.34
	gold.clearcoat_enabled = true
	gold.clearcoat = 0.25
	gold.clearcoat_roughness = 0.12
	gold.emission_enabled = true
	gold.emission = Color("#7a4a08")
	gold.emission_energy_multiplier = 0.55
	body.mesh = Shapes.lump(3, 12, Vector3(RADIUS * 1.15, RADIUS * 0.85, RADIUS), 0.32, 0.12, 0.0)
	body.material_override = gold
	body.position.y = -RADIUS * 0.85
	add_child(body)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	glint.mesh = quad
	glint_material.shader = GLINT
	glint.material_override = glint_material
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glint.position = Vector3(0.0, 0.0, 0.0)
	add_child(glint)
	glint.scale = Vector3.ONE * 0.3
	hide_now()


func hide_now() -> void:
	state = State.GONE
	visible = false
	flare = 0.0
	flare_target = 0.0
	glint_material.set_shader_parameter(&"strength", 0.0)


## Drop out of the rock at `from` and slide to a stop at `stop` (a point on the floor).
func drop(from: Vector3, stop: Vector3) -> void:
	visible = true
	state = State.FLIGHT
	hops = 0
	global_position = from
	slide_from = from
	slide_to = Vector3(stop.x, floor_y + RADIUS * 0.85, stop.z)
	var landing := Vector3(from.x, 0.0, from.z).lerp(Vector3(stop.x, 0.0, stop.z), 0.34)
	var flight := Vector3(landing.x - from.x, 0.0, landing.z - from.z) / FLIGHT_SECONDS
	var rise := (floor_y + RADIUS * 0.85 - from.y + 0.5 * GRAVITY * FLIGHT_SECONDS * FLIGHT_SECONDS) / FLIGHT_SECONDS
	velocity = flight + Vector3(0.0, rise, 0.0)
	spin = Vector3(7.0, 3.0, 5.0)
	rotation = Vector3.ZERO


func step(delta: float) -> void:
	clock += delta
	flare = move_toward(flare, flare_target, delta * 6.0)
	glint_material.set_shader_parameter(&"strength", flare * (0.75 + 0.25 * sin(clock * 14.0)))
	glint.scale = Vector3.ONE * (0.2 + 0.14 * flare)
	match state:
		State.FLIGHT, State.SLIDE:
			_move(delta)
		_:
			pass


func _move(delta: float) -> void:
	var ground := floor_y + RADIUS * 0.85
	if state == State.FLIGHT:
		velocity.y -= GRAVITY * delta
		global_position += velocity * delta
		rotation += spin * delta
		if global_position.y <= ground and velocity.y < 0.0:
			global_position.y = ground
			hops += 1
			if hops == 1:
				# The first landing: a small hop on the way, so it does not stick to the floor.
				landed.emit()
				velocity.y = -velocity.y * HOP_KEEP
				velocity.x *= 0.6
				velocity.z *= 0.6
				spin *= 0.6
			else:
				# The second landing starts the slide: the horizontal speed is chosen so the slide's own slowing ends at the stop point.
				var toward := Vector3(slide_to.x - global_position.x, 0.0, slide_to.z - global_position.z)
				var rate := -log(SLIDE_KEEP_PER_SECOND)
				var horizontal := toward.normalized() * toward.length() * rate / (1.0 + rate * delta * 0.5)
				velocity = Vector3(horizontal.x, 0.0, horizontal.z)
				state = State.SLIDE
				spin *= 0.2
	else:
		var rate := -log(SLIDE_KEEP_PER_SECOND)
		velocity *= exp(-rate * delta)
		global_position += velocity * delta
		global_position.y = ground
		spin *= exp(-6.0 * delta)
		rotation += spin * delta
		if velocity.length() < 0.04:
			velocity = Vector3.ZERO
			state = State.REST
			stopped.emit()


## Sparkle on or off (the paw holds it up to the lamp).
func sparkle(on: bool) -> void:
	flare_target = 1.0 if on else 0.0

class_name Sfx
extends Node
## The table's sounds: a crinkle while the pack shakes, a rip when it tears, a flick for each dealt card, a flip for
## each turn and a chime for a rare card (a bigger one for the rarest). All are short CC0 recordings (sounds/CREDITS.md).

const FILES := {
	&"crinkle": "res://sounds/crinkle.wav",
	&"rip": "res://sounds/rip.wav",
	&"flick": "res://sounds/flick.wav",
	&"turn": "res://sounds/turn.wav",
	&"chime": "res://sounds/chime.wav",
	&"chime_big": "res://sounds/chime_big.wav",
}
## How loud each one sits, in dB.
const VOLUME_DB := {
	&"crinkle": -8.0,
	&"rip": -6.0,
	&"flick": -10.0,
	&"turn": -9.0,
	&"chime": -8.0,
	&"chime_big": -5.0,
}
## The crinkle swells and rises in pitch with the leak.
const CRINKLE_QUIET_DB := -24.0
const CRINKLE_LOUD_DB := -7.0
const CRINKLE_PITCH_FROM := 0.9
const CRINKLE_PITCH_TO := 1.25

var players := {}
## The crinkle is cut to join up with itself, so it plays again as soon as it ends, until it is stopped.
var crinkling := false


func _ready() -> void:
	for name: StringName in FILES:
		var player := AudioStreamPlayer.new()
		if ResourceLoader.exists(FILES[name]):
			player.stream = load(FILES[name])
		player.volume_db = VOLUME_DB[name]
		player.bus = &"Master"
		add_child(player)
		players[name] = player
	(players[&"crinkle"] as AudioStreamPlayer).finished.connect(_loop_crinkle)


func play(name: StringName, pitch := 1.0) -> void:
	var player: AudioStreamPlayer = players.get(name)
	if player == null or player.stream == null:
		return
	player.pitch_scale = pitch
	player.play()
	crinkling = crinkling or name == &"crinkle"


func stop(name: StringName) -> void:
	var player: AudioStreamPlayer = players.get(name)
	if player != null:
		player.stop()
	if name == &"crinkle":
		crinkling = false


## The shake's crinkle follows the leak: louder and a little higher as the light grows.
func set_crinkle(leak: float) -> void:
	var player: AudioStreamPlayer = players[&"crinkle"]
	player.volume_db = lerpf(CRINKLE_QUIET_DB, CRINKLE_LOUD_DB, leak)
	player.pitch_scale = lerpf(CRINKLE_PITCH_FROM, CRINKLE_PITCH_TO, leak)


func _loop_crinkle() -> void:
	if crinkling:
		players[&"crinkle"].play()

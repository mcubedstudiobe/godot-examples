class_name Tiers
extends RefCounted
## The five rarity tiers and the one colour each one has. The card's rim, its glow and its particles all read
## COLOURS and nothing else, so a tier always looks the same everywhere it shows up.

const NAMES: Array[StringName] = [&"common", &"uncommon", &"rare", &"epic", &"legendary"]
## One colour per tier. Rim, glow and particles all use this table.
const COLOURS: Array[Color] = [
	Color("#c9d2e0"),
	Color("#4fe08a"),
	Color("#4ea8ff"),
	Color("#b86bff"),
	Color("#ffb52e"),
]
## What a rim, a glow and a particle look like before the colour step is on.
const NEUTRAL := Color("#d8dce4")
## How big the reveal is for each tier: the glow's strength, the sparks it throws, how far the plush leans in.
const GLOW: Array[float] = [0.35, 0.5, 0.7, 0.85, 1.0]
const SPARKS: Array[int] = [8, 14, 22, 32, 52]
const LEAN_DEGREES: Array[float] = [3.0, 7.0, 12.0, 18.0, 26.0]


static func colour(tier: int, coloured: bool) -> Color:
	return COLOURS[tier] if coloured else NEUTRAL

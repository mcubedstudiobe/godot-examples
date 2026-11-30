class_name CoinIcon
extends Control
## A flat coin or gem, drawn in the corner of the screen: the counter's icon, and the copy of a
## pickup that flies to it. It draws a circle of `radius` pixels around its own centre.

const GOLD := Color(1.0, 0.74, 0.18)
const DEEP := Color(0.62, 0.3, 0.04)
const LIGHT := Color(1.0, 0.92, 0.55)

var radius := 30.0:
	set(value):
		radius = value
		queue_redraw()
## -1 draws a coin, 0 to 2 a gem of that colour.
var gem := -1:
	set(value):
		gem = value
		queue_redraw()


func _draw() -> void:
	var c := Vector2.ZERO
	var r := radius
	# A soft halo, so the copy glows as it flies.
	draw_circle(c, r * 1.35, Color(1.0, 0.8, 0.3, 0.16))
	if gem < 0:
		draw_circle(c, r, DEEP, true, -1.0, true)
		draw_circle(c, r * 0.93, GOLD, true, -1.0, true)
		draw_circle(c, r * 0.74, Color(0.98, 0.66, 0.12), true, -1.0, true)
		draw_arc(c, r * 0.74, 0.0, TAU, 40, DEEP, maxf(r * 0.07, 1.0), true)
		var star := PackedVector2Array()
		for i in 10:
			var a := -PI / 2.0 + i * PI / 5.0
			star.append(c + Vector2(cos(a), sin(a)) * r * (0.5 if i % 2 == 0 else 0.22))
		draw_colored_polygon(star, LIGHT)
		draw_arc(c + Vector2(-r * 0.05, -r * 0.05), r * 0.8, PI * 1.05, PI * 1.55, 14, Color(1.0, 1.0, 1.0, 0.7), maxf(r * 0.1, 1.5), true)
	else:
		var base := Props.GEM_COLOURS[gem]
		var top := Vector2(0.0, -r)
		var pts := PackedVector2Array([top, c + Vector2(r * 0.85, -r * 0.25), c + Vector2(r * 0.55, r * 0.85),
				c + Vector2(-r * 0.55, r * 0.85), c + Vector2(-r * 0.85, -r * 0.25)])
		draw_colored_polygon(pts, base.darkened(0.3))
		draw_colored_polygon(PackedVector2Array([top, c + Vector2(r * 0.85, -r * 0.25), c + Vector2(0.0, r * 0.1),
				c + Vector2(-r * 0.85, -r * 0.25)]), base.lightened(0.25))
		draw_colored_polygon(PackedVector2Array([top, c + Vector2(r * 0.3, -r * 0.2), c + Vector2(0.0, r * 0.1),
				c + Vector2(-r * 0.3, -r * 0.2)]), Color(1.0, 1.0, 1.0, 0.55))
		draw_polyline(PackedVector2Array([top, c + Vector2(r * 0.85, -r * 0.25), c + Vector2(r * 0.55, r * 0.85),
				c + Vector2(-r * 0.55, r * 0.85), c + Vector2(-r * 0.85, -r * 0.25), top]), base.darkened(0.55), maxf(r * 0.07, 1.0), true)

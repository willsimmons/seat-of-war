class_name PortraitControl
extends Control

## Procedural 19th-century sepia daguerreotype / steel-engraving portrait Control
## for historical Civil War commanders (100% offline, zero external textures).

var commander: Dictionary = {}

func _init(cmd: Dictionary = {}) -> void:
	commander = cmd
	custom_minimum_size = Vector2(56, 68)

func set_commander(cmd: Dictionary) -> void:
	commander = cmd
	queue_redraw()

func _draw() -> void:
	if commander.is_empty():
		return
	var w := size.x
	var h := size.y
	var cx := w * 0.5
	var cy := h * 0.5
	var sx := w / 80.0
	var sy := h / 96.0

	var is_usa: bool = commander.get("faction", "USA") == "USA"
	var coat := Color(0.13, 0.21, 0.30) if is_usa else Color(0.43, 0.41, 0.36)
	var coat_dark := Color(0.09, 0.14, 0.21) if is_usa else Color(0.31, 0.29, 0.25)
	var trim := Color(0.78, 0.66, 0.34) if is_usa else Color(0.72, 0.58, 0.27)
	var cid: String = commander.get("id", "")
	var seed_val: int = int(commander.get("portrait_seed", 100))

	var has_beard := cid in ["grant", "lee", "jackson", "longstreet", "meade", "thomas", "stuart", "pemberton"]
	var has_mustache := cid in ["mcclellan", "sheridan", "beauregard", "bragg", "forrest", "je_johnston", "as_johnston"]
	var has_hat := cid in ["grant", "jackson", "stuart", "sheridan", "buford"]
	var hair := Color(0.60, 0.58, 0.53) if cid in ["lee", "scott", "je_johnston", "price"] else (Color(0.30, 0.23, 0.16) if seed_val % 3 == 0 else Color(0.18, 0.13, 0.09))

	# Sepia daguerreotype oval backdrop
	draw_circle(Vector2(cx, cy), minf(w, h) * 0.48, Color(0.84, 0.77, 0.64))
	draw_circle(Vector2(cx, cy), minf(w, h) * 0.42, Color(0.90, 0.85, 0.74))

	# Shoulders & period frock coat
	var coat_poly := PackedVector2Array([
		Vector2(14 * sx, 84 * sy), Vector2(18 * sx, 68 * sy), Vector2(40 * sx, 62 * sy),
		Vector2(62 * sx, 68 * sy), Vector2(66 * sx, 84 * sy), Vector2(40 * sx, 90 * sy),
	])
	draw_colored_polygon(coat_poly, coat)
	draw_line(Vector2(40 * sx, 62 * sy), Vector2(40 * sx, 89 * sy), coat_dark, 1.5)
	# Epaulettes & brass buttons
	draw_rect(Rect2(17 * sx, 66 * sy, 11 * sx, 4 * sy), trim, true)
	draw_rect(Rect2(52 * sx, 66 * sy, 11 * sx, 4 * sy), trim, true)
	draw_circle(Vector2(34 * sx, 74 * sy), 1.5 * sx, trim)
	draw_circle(Vector2(46 * sx, 74 * sy), 1.5 * sx, trim)
	draw_circle(Vector2(34 * sx, 81 * sy), 1.5 * sx, trim)
	draw_circle(Vector2(46 * sx, 81 * sy), 1.5 * sx, trim)

	# Neck & face
	draw_rect(Rect2(34 * sx, 53 * sy, 12 * sx, 10 * sy), Color(0.84, 0.74, 0.59), true)
	draw_circle(Vector2(40 * sx, 41 * sy), 14.5 * sx, Color(0.90, 0.80, 0.66))

	# Hair crown
	draw_arc(Vector2(40 * sx, 38 * sy), 14.0 * sx, PI * 1.05, PI * 1.95, 16, hair, 5.5 * sx, true)

	if has_hat:
		draw_rect(Rect2(24 * sx, 22 * sy, 32 * sx, 8 * sy), coat, true)
		draw_line(Vector2(18 * sx, 30 * sy), Vector2(62 * sx, 30 * sy), coat_dark, 3.0 * sy)

	# Eyes
	draw_circle(Vector2(34.5 * sx, 40 * sy), 1.5 * sx, Color(0.14, 0.09, 0.05))
	draw_circle(Vector2(45.5 * sx, 40 * sy), 1.5 * sx, Color(0.14, 0.09, 0.05))

	# Beard / Mustache
	if has_beard:
		var beard := PackedVector2Array([
			Vector2(27 * sx, 44 * sy), Vector2(31 * sx, 59 * sy), Vector2(40 * sx, 63 * sy),
			Vector2(49 * sx, 59 * sy), Vector2(53 * sx, 44 * sy), Vector2(40 * sx, 49 * sy),
		])
		draw_colored_polygon(beard, hair)
	elif has_mustache:
		draw_line(Vector2(33 * sx, 49 * sy), Vector2(47 * sx, 49 * sy), hair, 2.8 * sy, true)
	else:
		draw_line(Vector2(36 * sx, 50 * sy), Vector2(44 * sx, 50 * sy), Color(0.36, 0.24, 0.16), 1.2)

	# Brass oval daguerreotype frame
	draw_arc(Vector2(cx, cy), minf(w, h) * 0.48, 0.0, TAU, 36, Color(0.54, 0.42, 0.23), 2.6, true)
	draw_arc(Vector2(cx, cy), minf(w, h) * 0.50, 0.0, TAU, 36, Color(0.17, 0.12, 0.07), 1.0, true)

class_name BattleMapView
extends Control

## Topographical Engineers 12x8 hex battlefield renderer & pointer handler for Godot 4.

signal hex_clicked(col: int, row: int)

const Tac = preload("res://scripts/TacticalEngine.gd")

var tb: Dictionary = {}
var gunboat_targeting: bool = false
var hovered_hex: Vector2i = Vector2i(-1, -1)
var _font: Font

func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_battle(state: Dictionary) -> void:
	tb = state
	queue_redraw()

func _process(_delta: float) -> void:
	if not tb.is_empty():
		queue_redraw()

func _compute_metrics() -> Dictionary:
	var cols: int = int(tb.get("cols", 12))
	var rows: int = int(tb.get("rows", 8))
	var pad_x := 36.0
	var pad_y := 38.0
	var max_rw := (size.x - pad_x * 2.0) / ((float(cols) + 0.5) * sqrt(3.0))
	var max_rh := (size.y - pad_y * 2.0) / (float(rows) * 1.5 + 0.5)
	var radius := clampf(minf(max_rw, max_rh), 18.0, 42.0)
	var grid_w := (float(cols) + 0.5) * sqrt(3.0) * radius
	var grid_h := (float(rows) * 1.5 + 0.5) * radius
	return {
		"radius": radius,
		"offset_x": (size.x - grid_w) * 0.5 + (sqrt(3.0) * radius) * 0.5,
		"offset_y": (size.y - grid_h) * 0.5 + radius + 8.0,
	}

func _hex_center(col: int, row: int, m: Dictionary) -> Vector2:
	var r: float = m["radius"]
	var w := sqrt(3.0) * r
	var x: float = float(m["offset_x"]) + float(col) * w + (w * 0.5 if (row & 1) == 1 else 0.0)
	var y: float = float(m["offset_y"]) + float(row) * (1.5 * r)
	return Vector2(x, y)

func _screen_to_hex(pos: Vector2) -> Vector2i:
	if tb.is_empty():
		return Vector2i(-1, -1)
	var m := _compute_metrics()
	var best := Vector2i(-1, -1)
	var best_d: float = float(m["radius"]) * 0.96
	for r in range(int(tb["rows"])):
		for c in range(int(tb["cols"])):
			var d := pos.distance_to(_hex_center(c, r, m))
			if d < best_d:
				best_d = d
				best = Vector2i(c, r)
	return best

func _gui_input(event: InputEvent) -> void:
	if tb.is_empty():
		return
	if event is InputEventMouseMotion:
		hovered_hex = _screen_to_hex((event as InputEventMouseMotion).position)
		queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var h := _screen_to_hex(mb.position)
			if h.x >= 0:
				hex_clicked.emit(h.x, h.y)

func _hex_poly(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(6):
		var ang := deg_to_rad(60.0 * float(i) - 30.0)
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	return pts

func _draw() -> void:
	# Linen Topographical Engineers parchment backdrop
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.89, 0.84, 0.71), true)
	draw_rect(Rect2(Vector2(10, 10), size - Vector2(20, 20)), Color(0.24, 0.17, 0.10, 0.45), false, 2.0)
	draw_rect(Rect2(Vector2(14, 14), size - Vector2(28, 28)), Color(0.24, 0.17, 0.10, 0.30), false, 1.0)

	if tb.is_empty():
		return

	var m := _compute_metrics()
	var r: float = m["radius"]
	var t_sec := float(Time.get_ticks_msec()) * 0.001

	var sel_u: Variant = Tac.find_unit(tb, tb.get("selected_unit_id", ""))
	if sel_u is Dictionary and sel_u["routed"]:
		sel_u = null
	var reachable: Dictionary = {}
	var attackable: Dictionary = {}
	if sel_u is Dictionary and sel_u["faction"] == tb["player_faction"]:
		reachable = Tac.get_reachable_hexes(tb, sel_u)
		attackable = Tac.get_attackable_unit_ids(tb, sel_u)

	# 1. Draw hex terrain tiles
	for row_i in range(int(tb["rows"])):
		for col_i in range(int(tb["cols"])):
			var tile: Dictionary = tb["grid"][row_i][col_i]
			var center := _hex_center(col_i, row_i, m)
			var key := "%d,%d" % [col_i, row_i]
			var is_reach := (not gunboat_targeting) and reachable.has(key)
			var is_hov := hovered_hex.x == col_i and hovered_hex.y == row_i
			_draw_tile(tile, center, r, is_reach, is_hov)

	# 2. Draw tactical regiment counters
	for u in tb["units"]:
		if u["routed"] or int(u["men"]) <= 0:
			continue
		var center := _hex_center(int(u["col"]), int(u["row"]), m)
		var is_sel: bool = u["id"] == tb.get("selected_unit_id", "")
		var is_tgt: bool = (gunboat_targeting and u["faction"] != tb["player_faction"]) or attackable.has(u["id"])
		_draw_unit(u, center, r, is_sel, is_tgt, t_sec)

	# 3. Draw transient cannonade / volley smoke FX
	var now_ms := Time.get_ticks_msec()
	var alive_fx: Array = []
	for fx in tb["fx"]:
		var age := float(now_ms - int(fx["created_ms"])) / 1100.0
		if age >= 1.0:
			continue
		alive_fx.append(fx)
		var alpha := clampf(1.0 - age, 0.0, 1.0)
		var p_from := _hex_center(int(fx["from_col"]), int(fx["from_row"]), m)
		var p_to := _hex_center(int(fx["to_col"]), int(fx["to_row"]), m)
		var lcol := Color(0.72, 0.35, 0.11, alpha) if fx["type"] != "volley" else Color(0.23, 0.17, 0.11, alpha)
		draw_dashed_line(p_from, p_to, lcol, 2.5, 5.0, true)
		draw_circle(p_to, 8.0 + age * 18.0, Color(0.96, 0.94, 0.89, alpha * 0.85))
		var txt: String = fx.get("text", "")
		if txt != "":
			var fc: Color = fx["color"]
			var tpos := p_to + Vector2(-45, -16 - age * 22.0)
			draw_string_outline(_font, tpos, txt, HORIZONTAL_ALIGNMENT_CENTER, 90, 13, 3, Color(0.96, 0.92, 0.82, alpha))
			draw_string(_font, tpos, txt, HORIZONTAL_ALIGNMENT_CENTER, 90, 13, Color(fc.r, fc.g, fc.b, alpha))
	tb["fx"] = alive_fx

	# Topographical sketch title
	draw_string(_font, Vector2(24, 30), "FIELD SURVEY — %s (%s)" % [String(tb["target_city"]).to_upper(), tb["weather"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.20, 0.14, 0.08))

func _draw_tile(tile: Dictionary, c: Vector2, r: float, is_reach: bool, is_hov: bool) -> void:
	var poly := _hex_poly(c, r)
	var fills := {
		"field": Color(0.910, 0.855, 0.722),
		"woods": Color(0.788, 0.812, 0.651),
		"hill": Color(0.851, 0.765, 0.604),
		"river": Color(0.604, 0.702, 0.729),
		"bridge": Color(0.604, 0.702, 0.729),
		"fort": Color(0.831, 0.722, 0.549),
		"town": Color(0.875, 0.816, 0.678),
	}
	var terrain: String = tile["terrain"]
	draw_colored_polygon(poly, fills[terrain])

	if terrain == "woods":
		for off in [Vector2(-8, -6), Vector2(6, -7), Vector2(-2, 4), Vector2(9, 5), Vector2(-10, 6)]:
			draw_circle(c + off * (r / 34.0), 3.6, Color(0.21, 0.28, 0.16, 0.45))
	elif terrain == "hill":
		draw_arc(c, r * 0.48, 0.0, TAU, 24, Color(0.36, 0.24, 0.13, 0.48), 1.1, true)
		draw_arc(c, r * 0.26, 0.0, TAU, 20, Color(0.36, 0.24, 0.13, 0.48), 1.1, true)
	elif terrain == "river":
		for i in [-1, 0, 1]:
			draw_line(c + Vector2(-r * 0.48, float(i) * 7.0), c + Vector2(r * 0.48, float(i) * 7.0), Color(0.16, 0.29, 0.35, 0.45), 1.3)
	elif terrain == "bridge":
		var br := Rect2(c.x - r * 0.62, c.y - 5.0, r * 1.24, 10.0)
		draw_rect(br, Color(0.42, 0.31, 0.19), true)
		draw_rect(br, Color(0.18, 0.12, 0.06), false, 1.2)
	elif terrain == "fort":
		var fcol := Color(0.12, 0.29, 0.48) if tile["owner"] == "USA" else Color(0.56, 0.18, 0.14)
		var fpts := PackedVector2Array()
		for i in range(8):
			var rad := r * (0.66 if i % 2 == 0 else 0.44)
			var a := float(i) * PI * 0.25
			fpts.append(c + Vector2(cos(a), sin(a)) * rad)
		fpts.append(fpts[0])
		draw_polyline(fpts, fcol, 2.2, true)
	elif terrain == "town":
		draw_rect(Rect2(c.x - 10, c.y - 5, 8, 8), Color(0.30, 0.20, 0.13), true)
		draw_rect(Rect2(c.x + 2, c.y - 8, 9, 10), Color(0.30, 0.20, 0.13), true)
		draw_rect(Rect2(c.x - 4, c.y + 4, 8, 6), Color(0.30, 0.20, 0.13), true)

	if is_reach:
		draw_colored_polygon(_hex_poly(c, r - 1.5), Color(0.16, 0.40, 0.58, 0.26))

	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	var ocol := Color(0.72, 0.51, 0.14) if is_hov else (Color(0.13, 0.34, 0.52, 0.78) if is_reach else Color(0.28, 0.21, 0.14, 0.34))
	draw_polyline(closed, ocol, 2.2 if is_hov else (1.7 if is_reach else 1.0), true)

	# Objective label positioned cleanly near the top vertex so unit counters do not obscure it
	if tile["objective"]:
		var o_color := Color(0.12, 0.29, 0.48) if tile["owner"] == "USA" else Color(0.56, 0.18, 0.14)
		var lbl := "★ TOWN" if terrain == "town" else "★ FORT"
		draw_string(_font, c + Vector2(-24, -r * 0.62), lbl, HORIZONTAL_ALIGNMENT_CENTER, 48, 8, o_color)

func _draw_unit(u: Dictionary, c: Vector2, r: float, is_sel: bool, is_tgt: bool, t_sec: float) -> void:
	var is_usa: bool = u["faction"] == "USA"
	var base := Color(0.12, 0.31, 0.49) if is_usa else Color(0.56, 0.18, 0.14)
	var pulse := 0.5 + 0.5 * sin(t_sec * 7.5)

	if is_sel or is_tgt:
		draw_arc(c, r * 0.64 + pulse * 3.0, 0.0, TAU, 28, Color(0.74, 0.14, 0.09) if is_tgt else Color(0.79, 0.59, 0.17), 2.6, true)

	var bw := r * 1.12
	var bh := r * 0.72
	var alpha := 0.68 if (u["acted"] and u["moved"]) else 1.0
	var rect := Rect2(c.x - bw * 0.5, c.y - bh * 0.5, bw, bh)
	draw_rect(rect, Color(base.r, base.g, base.b, alpha), true)
	draw_rect(rect, Color(0.96, 0.92, 0.82), false, 1.6)

	var cream := Color(0.97, 0.93, 0.83)
	var branch: String = u["branch"]
	if branch == "infantry":
		draw_line(rect.position + Vector2(4, 3), rect.end - Vector2(4, 3), cream, 1.4)
		draw_line(Vector2(rect.end.x - 4, rect.position.y + 3), Vector2(rect.position.x + 4, rect.end.y - 3), cream, 1.4)
	elif branch == "cavalry":
		draw_line(Vector2(rect.position.x + 4, rect.end.y - 3), Vector2(rect.end.x - 4, rect.position.y + 3), cream, 1.5)
	elif branch == "artillery":
		draw_circle(c, 4.5, cream)
	else:
		var dp := PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0), c + Vector2(0, -6)])
		draw_polyline(dp, cream, 1.4)

	# Morale bar above counter
	var morale: float = float(u["morale"]) / 100.0
	var mcol := Color(0.41, 0.66, 0.42) if morale > 0.6 else (Color(0.83, 0.65, 0.27) if morale > 0.35 else Color(0.79, 0.27, 0.21))
	draw_rect(Rect2(rect.position.x + 1, rect.position.y - 4.5, (bw - 2.0) * morale, 3.0), mcol, true)

	# Strength ribbon below counter
	var men: int = int(u["men"])
	var mtxt := ("%.1fk" % (float(men) / 1000.0)) if men >= 1000 else str(men)
	var srect := Rect2(rect.position.x, rect.end.y + 1.0, bw, 11.5)
	draw_rect(srect, Color(0.14, 0.09, 0.05), true)
	draw_string(_font, Vector2(srect.position.x, srect.position.y + 9.5), mtxt, HORIZONTAL_ALIGNMENT_CENTER, bw, 9, Color(0.97, 0.93, 0.83))

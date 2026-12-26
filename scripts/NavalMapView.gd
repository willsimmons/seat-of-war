class_name NavalMapView
extends Control

## Authentic Library of Congress Harbor / River Ironclad Battlefield Renderer (10x6 hex channel)
## Uses LOC Charleston Harbor (coastal) or LOC Siege of Vicksburg (riverine) archival plates.

signal water_hex_clicked(col: int, row: int)

const Naval = preload("res://scripts/NavalEngine.gd")
const ThemeHelper = preload("res://scripts/ThemeBuilder.gd")

var nb: Dictionary = {}
var hovered_hex: Vector2i = Vector2i(-1, -1)
var _font: Font
var _font_bold: Font
var _plate_tex: Texture2D = null
var _plate_credit: String = ""

func _ready() -> void:
	_font = ThemeHelper.get_serif_font(false)
	_font_bold = ThemeHelper.get_serif_font(true)
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_naval_battle(state: Dictionary) -> void:
	nb = state
	var is_coastal: bool = bool(nb.get("is_coastal", true))
	var path := "res://assets/maps/battle_coastal.jpg" if is_coastal else "res://assets/maps/battle_river.jpg"
	_plate_tex = ThemeHelper.load_texture_safe(path)
	_plate_credit = "LOC Chart · Charleston Harbor & Forts (1863)" if is_coastal else "LOC Chart · Mississippi River & Vicksburg (1863)"
	queue_redraw()

func _process(_delta: float) -> void:
	if not nb.is_empty():
		queue_redraw()

func _compute_metrics() -> Dictionary:
	var cols: int = int(nb.get("cols", 10))
	var rows: int = int(nb.get("rows", 6))
	var pad_x := 40.0
	var pad_y := 46.0
	var max_rw := (size.x - pad_x * 2.0) / ((float(cols) + 0.5) * sqrt(3.0))
	var max_rh := (size.y - pad_y * 2.0) / (float(rows) * 1.5 + 0.5)
	var radius := clampf(minf(max_rw, max_rh), 22.0, 50.0)
	var grid_w := (float(cols) + 0.5) * sqrt(3.0) * radius
	var grid_h := (float(rows) * 1.5 + 0.5) * radius
	return {
		"radius": radius,
		"offset_x": (size.x - grid_w) * 0.5 + (sqrt(3.0) * radius) * 0.5,
		"offset_y": (size.y - grid_h) * 0.5 + radius + 10.0,
	}

func _hex_center(col: int, row: int, m: Dictionary) -> Vector2:
	var r: float = m["radius"]
	var w := sqrt(3.0) * r
	return Vector2(
		float(m["offset_x"]) + float(col) * w + (w * 0.5 if (row & 1) == 1 else 0.0),
		float(m["offset_y"]) + float(row) * (1.5 * r)
	)

func _hex_poly(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(6):
		var ang := deg_to_rad(60.0 * float(i) - 30.0)
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	return pts

func _screen_to_hex(pos: Vector2) -> Vector2i:
	if nb.is_empty():
		return Vector2i(-1, -1)
	var m := _compute_metrics()
	var best := Vector2i(-1, -1)
	var best_d: float = float(m["radius"]) * 0.96
	for r in range(int(nb["rows"])):
		for c in range(int(nb["cols"])):
			var d := pos.distance_to(_hex_center(c, r, m))
			if d < best_d:
				best_d = d
				best = Vector2i(c, r)
	return best

func _gui_input(event: InputEvent) -> void:
	if nb.is_empty():
		return
	if event is InputEventMouseMotion:
		hovered_hex = _screen_to_hex((event as InputEventMouseMotion).position)
		queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var h := _screen_to_hex(mb.position)
			if h.x >= 0:
				water_hex_clicked.emit(h.x, h.y)

func _draw() -> void:
	# 1. Real Library of Congress Naval / River Chart Plate
	if _plate_tex != null:
		var ts := _plate_tex.get_size()
		var sc := maxf(size.x / maxf(1.0, ts.x), size.y / maxf(1.0, ts.y))
		var dw := ts.x * sc
		var dh := ts.y * sc
		draw_texture_rect(_plate_tex, Rect2((size.x - dw) * 0.5, (size.y - dh) * 0.5, dw, dh), false, Color(0.92, 0.92, 0.88, 1.0))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.14, 0.24, 0.30, 0.24), true)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.72, 0.78, 0.76), true)

	draw_rect(Rect2(Vector2(10, 10), size - Vector2(20, 20)), Color(0.18, 0.14, 0.09, 0.65), false, 2.2)

	if nb.is_empty():
		return

	var m := _compute_metrics()
	var r: float = m["radius"]
	var t_sec := float(Time.get_ticks_msec()) * 0.001

	var sel: Variant = Naval.find_ship(nb, nb.get("selected_ship_id", ""))
	if sel is Dictionary and sel["sunk"]:
		sel = null
	var reach: Dictionary = {}
	var tgts: Dictionary = {}
	if sel is Dictionary and sel["faction"] == nb["player_faction"]:
		reach = Naval.get_reachable_water(nb, sel)
		tgts = Naval.get_targetable_ships(nb, sel)

	# 2. Draw Waterway Hex Grid
	for row_i in range(int(nb["rows"])):
		for col_i in range(int(nb["cols"])):
			var tile: Dictionary = nb["grid"][row_i][col_i]
			var c := _hex_center(col_i, row_i, m)
			var key := "%d,%d" % [col_i, row_i]
			var is_r := reach.has(key)
			var is_h := hovered_hex.x == col_i and hovered_hex.y == row_i
			_draw_water_tile(tile, c, r, is_r, is_h)

	# 3. Draw Ironclads & Masonry Fort Batteries
	for s in nb["ships"]:
		if s["sunk"] or int(s["hp"]) <= 0:
			continue
		var c := _hex_center(int(s["col"]), int(s["row"]), m)
		var is_sel: bool = s["id"] == nb.get("selected_ship_id", "")
		var is_tgt: bool = tgts.has(s["id"])
		_draw_ship(s, c, r, is_sel, is_tgt, t_sec)

	# 4. Draw Broadside & Torpedo FX
	var now_ms := Time.get_ticks_msec()
	var alive: Array = []
	for fx in nb["fx"]:
		var age := float(now_ms - int(fx["created_ms"])) / 1100.0
		if age >= 1.0:
			continue
		alive.append(fx)
		var a := clampf(1.0 - age, 0.0, 1.0)
		var p1 := _hex_center(int(fx["from_col"]), int(fx["from_row"]), m)
		var p2 := _hex_center(int(fx["to_col"]), int(fx["to_row"]), m)
		draw_dashed_line(p1, p2, Color(0.86, 0.48, 0.14, a), 2.8, 6.0, true)
		draw_circle(p2, 10.0 + age * 20.0, Color(0.97, 0.94, 0.88, a * 0.85))
		var tpos := p2 + Vector2(-50, -18 - age * 22.0)
		draw_string_outline(_font_bold, tpos, fx["text"], HORIZONTAL_ALIGNMENT_CENTER, 100, 13, 3, Color(0.97, 0.93, 0.83, a))
		draw_string(_font_bold, tpos, fx["text"], HORIZONTAL_ALIGNMENT_CENTER, 100, 13, Color(fx["color"].r, fx["color"].g, fx["color"].b, a))
	nb["fx"] = alive

	# Chart Title & LOC Credit
	var hdr := Rect2(20, 18, minf(size.x - 40.0, 490.0), 22)
	draw_rect(hdr, Color(0.95, 0.90, 0.79, 0.90), true)
	draw_rect(hdr, Color(0.28, 0.20, 0.12, 0.75), false, 1.0)
	draw_string(_font_bold, Vector2(28, 33), "HYDROGRAPHIC CHART — %s  |  TURN %d/%d" % [String(nb["target_city"]).to_upper(), mini(int(nb["turn"]), int(nb["max_turns"])), int(nb["max_turns"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.14, 0.10, 0.06))

	if _plate_credit != "":
		var cr := Rect2(size.x - 315.0, size.y - 36.0, 295.0, 19.0)
		draw_rect(cr, Color(0.95, 0.90, 0.79, 0.88), true)
		draw_rect(cr, Color(0.28, 0.20, 0.12, 0.65), false, 1.0)
		draw_string(_font, Vector2(cr.position.x + 8, cr.position.y + 13), _plate_credit, HORIZONTAL_ALIGNMENT_LEFT, 280, 10, Color(0.22, 0.15, 0.09))

	# Bottom-left Hydrographic Soundings & Ironclad Hover Telemetry
	if hovered_hex.x >= 0 and hovered_hex.y >= 0 and hovered_hex.y < int(nb["rows"]) and hovered_hex.x < int(nb["cols"]):
		var ht: Dictionary = nb["grid"][hovered_hex.y][hovered_hex.x]
		var ter: String = ht["terrain"]
		var label_t := "DEEP CHANNEL" if ter == "water" else ("SHALLOW SHOAL (2 MP)" if ter == "shoal" else ("TORPEDO MINEFIELD — DANGER!" if ter == "torpedo" else ("MASONRY FORT BATTERY" if ter == "fort_battery" else "RIVER BLUFF / SHORE")))
		var hs: Variant = Naval.get_ship_at(nb, hovered_hex.x, hovered_hex.y)
		if hs is Dictionary:
			label_t += "  |  %s · Hull %d/%d · Armor %d" % [hs["name"], int(hs["hp"]), int(hs["max_hp"]), int(hs["armor"])]
		var tw := minf(size.x - 345.0, maxf(260.0, float(label_t.length()) * 5.8 + 20.0))
		var t_rect := Rect2(20.0, size.y - 36.0, tw, 19.0)
		draw_rect(t_rect, Color(0.11, 0.09, 0.06, 0.90), true)
		draw_rect(t_rect, Color(0.78, 0.62, 0.28, 0.90), false, 1.0)
		draw_string(_font_bold, Vector2(t_rect.position.x + 8, t_rect.position.y + 13), label_t, HORIZONTAL_ALIGNMENT_LEFT, tw - 12, 10, Color(0.97, 0.93, 0.83))

func _draw_water_tile(tile: Dictionary, c: Vector2, r: float, is_r: bool, is_h: bool) -> void:
	var poly := _hex_poly(c, r)
	var ter: String = tile["terrain"]
	var fill := Color(0.32, 0.50, 0.56, 0.22)
	if ter == "shoal":
		fill = Color(0.84, 0.75, 0.52, 0.44)
	elif ter == "torpedo":
		fill = Color(0.58, 0.24, 0.18, 0.30)
	elif ter == "shore":
		fill = Color(0.68, 0.58, 0.42, 0.58)
	elif ter == "fort_battery":
		fill = Color(0.76, 0.62, 0.42, 0.56)
	draw_colored_polygon(poly, fill)

	if ter == "torpedo":
		draw_circle(c, 5.5, Color(0.22, 0.14, 0.10, 0.85))
		draw_string_outline(_font_bold, c + Vector2(-24, 15), "MINE", HORIZONTAL_ALIGNMENT_CENTER, 48, 8, 2, Color(0.97, 0.93, 0.83, 0.9))
		draw_string(_font_bold, c + Vector2(-24, 15), "MINE", HORIZONTAL_ALIGNMENT_CENTER, 48, 8, Color(0.62, 0.16, 0.12))
	elif ter == "shoal":
		draw_string(_font, c + Vector2(-24, 4), "SHOAL", HORIZONTAL_ALIGNMENT_CENTER, 48, 8, Color(0.34, 0.24, 0.12, 0.85))
	elif ter == "fort_battery":
		var fpts := PackedVector2Array()
		for i in range(8):
			var rad := r * (0.68 if i % 2 == 0 else 0.46)
			var a := float(i) * PI * 0.25
			fpts.append(c + Vector2(cos(a), sin(a)) * rad)
		fpts.append(fpts[0])
		draw_polyline(fpts, Color(0.96, 0.92, 0.82, 0.9), 3.4, true)
		draw_polyline(fpts, Color(0.56, 0.18, 0.14), 2.0, true)

	if is_r:
		draw_colored_polygon(_hex_poly(c, r - 1.5), Color(0.14, 0.48, 0.68, 0.32))

	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	var ocol := Color(0.84, 0.62, 0.18) if is_h else (Color(0.14, 0.42, 0.64, 0.88) if is_r else Color(0.20, 0.24, 0.26, 0.36))
	draw_polyline(closed, ocol, 2.4 if is_h else (1.8 if is_r else 1.0), true)

func _draw_ship(s: Dictionary, c: Vector2, r: float, is_sel: bool, is_tgt: bool, t_sec: float) -> void:
	var is_usa: bool = s["faction"] == "USA"
	var base := Color(0.11, 0.30, 0.50) if is_usa else Color(0.56, 0.18, 0.14)
	var pulse := 0.5 + 0.5 * sin(t_sec * 7.5)
	if is_sel or is_tgt:
		draw_arc(c, r * 0.64 + pulse * 3.0, 0.0, TAU, 28, Color(0.82, 0.16, 0.10) if is_tgt else Color(0.86, 0.66, 0.20), 2.8, true)

	var cls: String = s["ship_class"]
	var hull_w := r * 1.15
	var hull_h := r * 0.44
	var cream := Color(0.97, 0.93, 0.83)

	if cls == "fort":
		var fr := Rect2(c.x - 16, c.y - 12, 32, 24)
		draw_rect(fr, base, true)
		draw_rect(fr, cream, false, 1.6)
		draw_string(_font_bold, Vector2(fr.position.x, fr.position.y + 16), "FORT", HORIZONTAL_ALIGNMENT_CENTER, 32, 9, cream)
	else:
		# Pointed Civil War Ironclad Silhouette (Monitor turret / Casemate Ram prow)
		var dir := 1.0 if is_usa else -1.0
		var hull := PackedVector2Array([
			c + Vector2(-hull_w * 0.45 * dir, -hull_h * 0.5),
			c + Vector2(hull_w * 0.28 * dir, -hull_h * 0.5),
			c + Vector2(hull_w * 0.54 * dir, 0.0),
			c + Vector2(hull_w * 0.28 * dir, hull_h * 0.5),
			c + Vector2(-hull_w * 0.45 * dir, hull_h * 0.5),
		])
		draw_colored_polygon(hull, base)
		var cl := PackedVector2Array(hull)
		cl.append(hull[0])
		draw_polyline(cl, cream, 1.6, true)
		if cls == "monitor":
			draw_circle(c, 6.5, Color(0.22, 0.24, 0.26))
			draw_arc(c, 6.5, 0.0, TAU, 18, cream, 1.2)
		elif cls == "ram":
			draw_rect(Rect2(c.x - 10, c.y - 5, 20, 10), Color(0.28, 0.22, 0.18), true)
			draw_rect(Rect2(c.x - 10, c.y - 5, 20, 10), cream, false, 1.0)
		else:
			draw_line(c + Vector2(-8, 0), c + Vector2(8, 0), cream, 2.0)

	# Hull HP bar above & name ribbon below
	var hp_ratio := float(s["hp"]) / maxf(1.0, float(s["max_hp"]))
	var hcol := Color(0.41, 0.68, 0.42) if hp_ratio > 0.6 else (Color(0.85, 0.66, 0.26) if hp_ratio > 0.35 else Color(0.82, 0.24, 0.18))
	draw_rect(Rect2(c.x - 22, c.y - 20, 44, 4.0), Color(0.10, 0.08, 0.06, 0.9), true)
	draw_rect(Rect2(c.x - 21, c.y - 19, 42.0 * hp_ratio, 2.4), hcol, true)

	var short_n: String = String(s["name"]).replace("USS ", "").replace("CSS ", "").split(" ")[0]
	var nrect := Rect2(c.x - 28, c.y + 13, 56, 12)
	draw_rect(nrect, Color(0.12, 0.08, 0.05, 0.92), true)
	draw_string(_font_bold, Vector2(nrect.position.x, nrect.position.y + 9.5), short_n, HORIZONTAL_ALIGNMENT_CENTER, 56, 8, cream)

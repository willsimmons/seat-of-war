class_name BattleMapView
extends Control

## Authentic Library of Congress Topographical Engineers 12x8 hex battlefield renderer
## with biome-matched archival plates, multi-day lighting, and formation counters.

signal hex_clicked(col: int, row: int)

const Tac = preload("res://scripts/TacticalEngine.gd")
const ThemeHelper = preload("res://scripts/ThemeBuilder.gd")

const BIOME_PLATE_META: Dictionary = {
	"piedmont": {"path": "res://assets/maps/battle_piedmont.jpg", "credit": "LOC Survey · Battle Field of Gettysburg (1863)"},
	"valley": {"path": "res://assets/maps/battle_valley.jpg", "credit": "LOC Survey · Manassas & Vicinity (1861)"},
	"coastal": {"path": "res://assets/maps/battle_coastal.jpg", "credit": "LOC Survey · Charleston Harbor & Forts (1863)"},
	"river": {"path": "res://assets/maps/battle_river.jpg", "credit": "LOC Survey · Siege of Vicksburg (1863)"},
	"mountain": {"path": "res://assets/maps/battle_mountain.jpg", "credit": "LOC Survey · Chickamauga Relief Map (1863)"},
	"plains": {"path": "res://assets/maps/battle_plains.jpg", "credit": "NARA Survey · Field of Shiloh (1862)"},
}

var tb: Dictionary = {}
var gunboat_targeting: bool = false
var hovered_hex: Vector2i = Vector2i(-1, -1)
var _font: Font
var _font_bold: Font
var _plate_tex: Texture2D = null
var _plate_credit: String = ""

func _ready() -> void:
	_font = ThemeHelper.get_serif_font(false)
	_font_bold = ThemeHelper.get_serif_font(true)
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_battle(state: Dictionary) -> void:
	tb = state
	var biome: String = tb.get("biome", tb.get("battle", {}).get("biome", "piedmont"))
	var meta: Dictionary = BIOME_PLATE_META.get(biome, BIOME_PLATE_META["piedmont"])
	_plate_tex = ThemeHelper.load_texture_safe(meta["path"])
	_plate_credit = meta["credit"]
	queue_redraw()

func _process(_delta: float) -> void:
	if not tb.is_empty():
		queue_redraw()

func _compute_metrics() -> Dictionary:
	var cols: int = int(tb.get("cols", 12))
	var rows: int = int(tb.get("rows", 8))
	var pad_x := 36.0
	var pad_y := 42.0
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
	# 1. Authentic Library of Congress Battlefield Survey Plate (or parchment fallback)
	if _plate_tex != null:
		var tex_s := _plate_tex.get_size()
		var scale_f := maxf(size.x / maxf(1.0, tex_s.x), size.y / maxf(1.0, tex_s.y))
		var dw := tex_s.x * scale_f
		var dh := tex_s.y * scale_f
		var draw_r := Rect2((size.x - dw) * 0.5, (size.y - dh) * 0.5, dw, dh)
		draw_texture_rect(_plate_tex, draw_r, false, Color(0.96, 0.92, 0.84, 1.0))
		# Soft warm parchment veil so hexes & regiments pop effortlessly over LOC topography
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.92, 0.86, 0.73, 0.30), true)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.89, 0.84, 0.71), true)

	# Atmospheric time-of-day tint (Morning amber / Afternoon warm / Dusk shadow)
	var day_phase: String = tb.get("day_phase", "Morning")
	if day_phase == "Dusk":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.18, 0.12, 0.08, 0.24), true)
	elif day_phase == "Morning":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.96, 0.88, 0.68, 0.08), true)

	# Engraved double museum frame
	draw_rect(Rect2(Vector2(10, 10), size - Vector2(20, 20)), Color(0.22, 0.15, 0.08, 0.65), false, 2.2)
	draw_rect(Rect2(Vector2(14, 14), size - Vector2(28, 28)), Color(0.22, 0.15, 0.08, 0.40), false, 1.0)

	if tb.is_empty():
		return

	var m := _compute_metrics()
	var r: float = m["radius"]
	var t_sec := float(Time.get_ticks_msec()) * 0.001
	var has_plate := _plate_tex != null

	var sel_u: Variant = Tac.find_unit(tb, tb.get("selected_unit_id", ""))
	if sel_u is Dictionary and sel_u["routed"]:
		sel_u = null
	var reachable: Dictionary = {}
	var attackable: Dictionary = {}
	if sel_u is Dictionary and sel_u["faction"] == tb["player_faction"]:
		reachable = Tac.get_reachable_hexes(tb, sel_u)
		attackable = Tac.get_attackable_unit_ids(tb, sel_u)

	# 2. Draw semi-transparent tactical hex overlay over the LOC battlefield plate
	for row_i in range(int(tb["rows"])):
		for col_i in range(int(tb["cols"])):
			var tile: Dictionary = tb["grid"][row_i][col_i]
			var center := _hex_center(col_i, row_i, m)
			var key := "%d,%d" % [col_i, row_i]
			var is_reach := (not gunboat_targeting) and reachable.has(key)
			var is_hov := hovered_hex.x == col_i and hovered_hex.y == row_i
			_draw_tile(tile, center, r, is_reach, is_hov, has_plate)

	# 3. Draw tactical regiment counters with formation badges
	for u in tb["units"]:
		if u["routed"] or int(u["men"]) <= 0:
			continue
		var center := _hex_center(int(u["col"]), int(u["row"]), m)
		var is_sel: bool = u["id"] == tb.get("selected_unit_id", "")
		var is_tgt: bool = (gunboat_targeting and u["faction"] != tb["player_faction"]) or attackable.has(u["id"])
		_draw_unit(u, center, r, is_sel, is_tgt, t_sec)

	# 4. Draw transient cannonade / volley smoke FX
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
		var lcol := Color(0.72, 0.35, 0.11, alpha) if fx["type"] != "volley" else Color(0.20, 0.14, 0.08, alpha)
		draw_dashed_line(p_from, p_to, lcol, 2.6, 5.0, true)
		draw_circle(p_to, 8.0 + age * 18.0, Color(0.96, 0.94, 0.89, alpha * 0.85))
		var txt: String = fx.get("text", "")
		if txt != "":
			var fc: Color = fx["color"]
			var tpos := p_to + Vector2(-45, -16 - age * 22.0)
			draw_string_outline(_font_bold, tpos, txt, HORIZONTAL_ALIGNMENT_CENTER, 90, 13, 3, Color(0.96, 0.92, 0.82, alpha))
			draw_string(_font_bold, tpos, txt, HORIZONTAL_ALIGNMENT_CENTER, 90, 13, Color(fc.r, fc.g, fc.b, alpha))
	tb["fx"] = alive_fx

	# Topographical Survey Header & Archival LOC Plate Credit Banner
	var hdr_rect := Rect2(20, 18, minf(size.x - 40.0, 480.0), 22)
	draw_rect(hdr_rect, Color(0.95, 0.90, 0.79, 0.88), true)
	draw_rect(hdr_rect, Color(0.32, 0.22, 0.13, 0.75), false, 1.0)
	var day_txt := "DAY %d · %s" % [int(tb.get("day", 1)), String(tb.get("day_phase", "Morning")).to_upper()]
	draw_string(_font_bold, Vector2(28, 33), "FIELD SURVEY — %s  |  %s  (%s)" % [String(tb["target_city"]).to_upper(), day_txt, tb["weather"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.16, 0.11, 0.06))

	if _plate_credit != "":
		var cr_w := 305.0
		var cr_rect := Rect2(size.x - cr_w - 20.0, size.y - 36.0, cr_w, 19.0)
		draw_rect(cr_rect, Color(0.95, 0.90, 0.79, 0.86), true)
		draw_rect(cr_rect, Color(0.32, 0.22, 0.13, 0.65), false, 1.0)
		draw_string(_font, Vector2(cr_rect.position.x + 8, cr_rect.position.y + 13), _plate_credit, HORIZONTAL_ALIGNMENT_LEFT, cr_w - 12, 10, Color(0.24, 0.16, 0.09))

	# Bottom-left Topographical Hex Telemetry & Combat Odds Forecast
	if hovered_hex.x >= 0 and hovered_hex.y >= 0 and hovered_hex.y < int(tb["rows"]) and hovered_hex.x < int(tb["cols"]):
		var ht: Dictionary = tb["grid"][hovered_hex.y][hovered_hex.x]
		var ter_name: String = String(ht["terrain"]).to_upper()
		var def_p: int = int(round(float(Tac.TERRAIN_DEFENSE[ht["terrain"]]) * 100.0))
		var mv_c: int = int(Tac.TERRAIN_MOVE_COST[ht["terrain"]])
		var info := "%s (+%d%% Def · %s)" % [ter_name, def_p, ("Impassable" if mv_c >= 99 else "Move %d" % mv_c)]
		var hu: Variant = Tac.get_unit_at(tb, hovered_hex.x, hovered_hex.y)
		if hu is Dictionary:
			var f_lbl: String = Tac.FORMATION_LABEL.get(hu.get("formation", "line"), "Line")
			info += "  |  %s (%s · %d%% Morale)" % [hu["name"], f_lbl, int(hu["morale"])]
			if sel_u is Dictionary and attackable.has(hu["id"]):
				var prev := Tac.estimate_combat_preview(tb, sel_u["id"], hu["id"])
				if not prev.is_empty():
					info += "  ▶  EST: -%d foe%s%s" % [int(prev["est_cas"]), (" / -%d ret" % int(prev["est_ret"])) if int(prev["est_ret"]) > 0 else "", (" [FLANK!]" if prev["flanked"] else "")]
		var tw := minf(size.x - 345.0, maxf(290.0, float(info.length()) * 5.6 + 20.0))
		var t_rect := Rect2(20.0, size.y - 36.0, tw, 19.0)
		draw_rect(t_rect, Color(0.13, 0.09, 0.05, 0.90), true)
		draw_rect(t_rect, Color(0.78, 0.62, 0.28, 0.90), false, 1.0)
		draw_string(_font_bold, Vector2(t_rect.position.x + 8, t_rect.position.y + 13), info, HORIZONTAL_ALIGNMENT_LEFT, tw - 12, 10, Color(0.97, 0.93, 0.83))

func _draw_tile(tile: Dictionary, c: Vector2, r: float, is_reach: bool, is_hov: bool, has_plate: bool) -> void:
	var poly := _hex_poly(c, r)
	var a_field := 0.20 if has_plate else 1.0
	var a_feat := 0.44 if has_plate else 1.0
	var fills := {
		"field": Color(0.920, 0.865, 0.735, a_field),
		"woods": Color(0.675, 0.735, 0.545, a_feat),
		"hill": Color(0.835, 0.735, 0.555, a_feat),
		"river": Color(0.460, 0.625, 0.680, 0.62 if has_plate else 1.0),
		"bridge": Color(0.510, 0.640, 0.680, 0.58 if has_plate else 1.0),
		"fort": Color(0.840, 0.710, 0.510, 0.56 if has_plate else 1.0),
		"town": Color(0.895, 0.825, 0.675, 0.54 if has_plate else 1.0),
	}
	var terrain: String = tile["terrain"]
	draw_colored_polygon(poly, fills[terrain])

	if terrain == "woods":
		for off in [Vector2(-8, -6), Vector2(6, -7), Vector2(-2, 4), Vector2(9, 5), Vector2(-10, 6)]:
			draw_circle(c + off * (r / 34.0), 3.6, Color(0.18, 0.28, 0.14, 0.62))
	elif terrain == "hill":
		draw_arc(c, r * 0.48, 0.0, TAU, 24, Color(0.32, 0.21, 0.10, 0.65), 1.3, true)
		draw_arc(c, r * 0.26, 0.0, TAU, 20, Color(0.32, 0.21, 0.10, 0.65), 1.3, true)
	elif terrain == "river":
		for i in [-1, 0, 1]:
			draw_line(c + Vector2(-r * 0.48, float(i) * 7.0), c + Vector2(r * 0.48, float(i) * 7.0), Color(0.14, 0.28, 0.36, 0.62), 1.4)
	elif terrain == "bridge":
		var br := Rect2(c.x - r * 0.62, c.y - 5.0, r * 1.24, 10.0)
		draw_rect(br, Color(0.42, 0.30, 0.17), true)
		draw_rect(br, Color(0.16, 0.10, 0.05), false, 1.3)
	elif terrain == "fort":
		var fcol := Color(0.12, 0.29, 0.48) if tile["owner"] == "USA" else Color(0.56, 0.18, 0.14)
		var fpts := PackedVector2Array()
		for i in range(8):
			var rad := r * (0.68 if i % 2 == 0 else 0.45)
			var a := float(i) * PI * 0.25
			fpts.append(c + Vector2(cos(a), sin(a)) * rad)
		fpts.append(fpts[0])
		draw_polyline(fpts, Color(0.96, 0.92, 0.82, 0.85), 3.6, true)
		draw_polyline(fpts, fcol, 2.2, true)
	elif terrain == "town":
		draw_rect(Rect2(c.x - 10, c.y - 5, 8, 8), Color(0.28, 0.18, 0.11), true)
		draw_rect(Rect2(c.x + 2, c.y - 8, 9, 10), Color(0.28, 0.18, 0.11), true)
		draw_rect(Rect2(c.x - 4, c.y + 4, 8, 6), Color(0.28, 0.18, 0.11), true)

	if is_reach:
		draw_colored_polygon(_hex_poly(c, r - 1.5), Color(0.14, 0.42, 0.62, 0.34))

	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	var ocol := Color(0.76, 0.54, 0.14) if is_hov else (Color(0.11, 0.36, 0.56, 0.88) if is_reach else Color(0.24, 0.18, 0.11, 0.42))
	draw_polyline(closed, ocol, 2.4 if is_hov else (1.9 if is_reach else 1.0), true)

	if tile["objective"]:
		var o_color := Color(0.10, 0.28, 0.48) if tile["owner"] == "USA" else Color(0.58, 0.17, 0.13)
		var lbl := "★ TOWN" if terrain == "town" else "★ FORT"
		draw_string_outline(_font_bold, c + Vector2(-26, -r * 0.60), lbl, HORIZONTAL_ALIGNMENT_CENTER, 52, 8, 2, Color(0.97, 0.93, 0.83, 0.94))
		draw_string(_font_bold, c + Vector2(-26, -r * 0.60), lbl, HORIZONTAL_ALIGNMENT_CENTER, 52, 8, o_color)

func _draw_unit(u: Dictionary, c: Vector2, r: float, is_sel: bool, is_tgt: bool, t_sec: float) -> void:
	var is_usa: bool = u["faction"] == "USA"
	var base := Color(0.11, 0.30, 0.50) if is_usa else Color(0.58, 0.17, 0.13)
	var pulse := 0.5 + 0.5 * sin(t_sec * 7.5)

	if is_sel or is_tgt:
		draw_arc(c, r * 0.66 + pulse * 3.0, 0.0, TAU, 28, Color(0.12, 0.08, 0.04, 0.55), 4.2, true)
		draw_arc(c, r * 0.66 + pulse * 3.0, 0.0, TAU, 28, Color(0.78, 0.14, 0.09) if is_tgt else Color(0.84, 0.63, 0.18), 2.6, true)

	var bw := r * 1.14
	var bh := r * 0.72
	var alpha := 0.72 if (u["acted"] and u["moved"]) else 1.0
	var rect := Rect2(c.x - bw * 0.5, c.y - bh * 0.5, bw, bh)

	# Drop shadow for crisp readability over real LOC maps
	draw_rect(Rect2(rect.position + Vector2(2, 2), rect.size), Color(0.10, 0.07, 0.04, 0.45), true)
	draw_rect(rect, Color(base.r, base.g, base.b, alpha), true)
	draw_rect(rect, Color(0.97, 0.93, 0.83), false, 1.6)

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

	# Formation Badge Pill (L / C / S / E) in top-right corner of counter
	var form: String = u.get("formation", "line")
	var badge: String = Tac.FORMATION_BADGE.get(form, "L")
	var b_rect := Rect2(rect.end.x - 11.0, rect.position.y - 4.0, 12.0, 11.0)
	var b_col := Color(0.76, 0.58, 0.24) if form == "entrenched" else Color(0.16, 0.11, 0.07)
	draw_rect(b_rect, b_col, true)
	draw_rect(b_rect, Color(0.96, 0.92, 0.82), false, 0.8)
	draw_string(_font_bold, Vector2(b_rect.position.x, b_rect.position.y + 9.0), badge, HORIZONTAL_ALIGNMENT_CENTER, 12.0, 8, Color(0.98, 0.95, 0.86))

	# Morale bar above counter
	var morale: float = float(u["morale"]) / 100.0
	var mcol := Color(0.41, 0.68, 0.42) if morale > 0.6 else (Color(0.85, 0.66, 0.26) if morale > 0.35 else Color(0.81, 0.26, 0.20))
	draw_rect(Rect2(rect.position.x, rect.position.y - 5.5, bw, 3.6), Color(0.12, 0.08, 0.05, 0.85), true)
	draw_rect(Rect2(rect.position.x + 1, rect.position.y - 4.8, (bw - 2.0) * morale, 2.4), mcol, true)

	# Strength ribbon below counter
	var men: int = int(u["men"])
	var mtxt := ("%.1fk" % (float(men) / 1000.0)) if men >= 1000 else str(men)
	var srect := Rect2(rect.position.x, rect.end.y + 1.0, bw, 11.5)
	draw_rect(srect, Color(0.13, 0.08, 0.05, 0.94), true)
	draw_string(_font_bold, Vector2(srect.position.x, srect.position.y + 9.5), mtxt, HORIZONTAL_ALIGNMENT_CENTER, bw, 9, Color(0.97, 0.93, 0.83))

class_name EngravedMap
extends Node2D

## Authentic Library of Congress J.H. Colton 1861 "Seat of War" map renderer
## with optional Copperplate Vector fallback, watercolor political overlays,
## interactive pan/zoom, and Ken Burns documentary camera glides.

signal district_clicked(district_id: String)

const GDData = preload("res://scripts/GameData.gd")
const Sim = preload("res://scripts/Simulation.gd")
const ThemeHelper = preload("res://scripts/ThemeBuilder.gd")

const LOC_THEATER_PATH := "res://assets/maps/seat_of_war_theater.jpg"

var game_state: Dictionary = {}
var action_mode: String = "none" # none | invade | transfer | raid | scout | naval
var chronicle_owners_override: Dictionary = {}
var hovered_district_id: String = ""
var highlight_district_ids: Array = []
var ken_burns_active: bool = false
var ken_burns_keyframe: Dictionary = {}
var ken_burns_start_ms: int = 0
var ken_burns_duration_ms: float = 11500.0
var ken_burns_arrow: Dictionary = {}
var title_mode: bool = true
var use_archival_plate: bool = true

var camera: Camera2D
var _loc_plate_tex: Texture2D = null
var _parchment_tex: ImageTexture = null
var _landmass: PackedVector2Array
var _rivers: Array
var _mountains: Array
var _region_labels: Array
var _hachure_segments: Array = []
var _font: Font
var _font_bold: Font

var _dragging: bool = false
var _drag_moved: bool = false
var _drag_start_screen: Vector2 = Vector2.ZERO
var _cam_start_pos: Vector2 = Vector2.ZERO
var _right_sidebar_width: float = 400.0

func _ready() -> void:
	_font = ThemeHelper.get_serif_font(false)
	_font_bold = ThemeHelper.get_serif_font(true)
	_loc_plate_tex = ThemeHelper.load_texture_safe(LOC_THEATER_PATH)
	_landmass = GDData.get_us_landmass()
	_rivers = GDData.get_rivers()
	_mountains = GDData.get_mountain_chains()
	_region_labels = GDData.get_region_labels()
	_precompute_hachures()
	_bake_parchment_texture()

	camera = Camera2D.new()
	camera.position = Vector2(GDData.MAP_WIDTH * 0.56, GDData.MAP_HEIGHT * 0.48)
	camera.zoom = Vector2(0.85, 0.85)
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()

func toggle_map_style() -> bool:
	use_archival_plate = not use_archival_plate
	queue_redraw()
	return use_archival_plate

func has_archival_plate() -> bool:
	return _loc_plate_tex != null

func _precompute_hachures() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 18610412
	_hachure_segments.clear()
	for chain in _mountains:
		var pts: PackedVector2Array = chain
		for i in range(pts.size() - 1):
			var p1 := pts[i]
			var p2 := pts[i + 1]
			var dist := p1.distance_to(p2)
			var steps := maxi(6, int(dist / 6.0))
			var dir := (p2 - p1) / maxf(1.0, dist)
			var nrm := Vector2(-dir.y, dir.x)
			for s in range(steps + 1):
				var t := float(s) / float(steps)
				var base := p1.lerp(p2, t)
				var ln := 7.0 + rng.randf() * 9.0
				_hachure_segments.append([base - nrm * 2.0, base - nrm * ln])
				_hachure_segments.append([base + nrm * 2.0, base + nrm * (ln * 0.8)])

func _bake_parchment_texture() -> void:
	var w := 640
	var h := 444
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 18620704

	var center := Vector2(w * 0.60, h * 0.50)
	var max_d := Vector2(w, h).length() * 0.65
	for y in range(h):
		for x in range(w):
			var d := Vector2(x, y).distance_to(center) / max_d
			var c := Color(0.847, 0.835, 0.761).lerp(Color(0.725, 0.694, 0.588), clampf(d, 0.0, 1.0))
			var grain := (rng.randf() - 0.5) * 0.032
			c.r = clampf(c.r + grain, 0.0, 1.0)
			c.g = clampf(c.g + grain, 0.0, 1.0)
			c.b = clampf(c.b + grain * 0.8, 0.0, 1.0)
			if y % 3 == 0:
				c = c.darkened(0.03)
			img.set_pixel(x, y, c)

	for _i in range(42):
		var fx := rng.randi_range(16, w - 16)
		var fy := rng.randi_range(16, h - 16)
		var fr := rng.randi_range(2, 6)
		for dy in range(-fr, fr + 1):
			for dx in range(-fr, fr + 1):
				var dd := Vector2(dx, dy).length() / float(fr)
				if dd < 1.0:
					var px := clampi(fx + dx, 0, w - 1)
					var py := clampi(fy + dy, 0, h - 1)
					var cur := img.get_pixel(px, py)
					img.set_pixel(px, py, cur.lerp(Color(0.54, 0.37, 0.20), (1.0 - dd) * 0.12))

	_parchment_tex = ImageTexture.create_from_image(img)

func set_state(state: Dictionary) -> void:
	game_state = state
	queue_redraw()

func set_sidebar_width(w: float) -> void:
	_right_sidebar_width = w

func start_ken_burns(kf: Dictionary, highlight_ids: Array = [], arrow: Dictionary = {}) -> void:
	ken_burns_active = true
	ken_burns_keyframe = kf
	ken_burns_start_ms = Time.get_ticks_msec()
	highlight_district_ids = highlight_ids
	ken_burns_arrow = arrow
	queue_redraw()

func stop_ken_burns() -> void:
	if ken_burns_active and ken_burns_keyframe.has("end_x"):
		camera.position = Vector2(float(ken_burns_keyframe["end_x"]), float(ken_burns_keyframe["end_y"]))
		var z := clampf(float(ken_burns_keyframe.get("end_zoom", 1.15)), 0.72, 2.2)
		camera.zoom = Vector2(z, z)
	ken_burns_active = false
	ken_burns_arrow = {}
	highlight_district_ids = []
	queue_redraw()

func focus_district(district_id: String, target_zoom: float = 1.25) -> void:
	if game_state.has("districts") and game_state["districts"].has(district_id):
		var d: Dictionary = game_state["districts"][district_id]
		var z := clampf(target_zoom, 0.62, 2.3)
		camera.zoom = Vector2(z, z)
		camera.position = Vector2(float(d["x"]) + (_right_sidebar_width * 0.35) / z, float(d["y"]))
		queue_redraw()

func reset_view() -> void:
	var vp := get_viewport_rect().size
	var usable_w := maxf(400.0, vp.x - _right_sidebar_width)
	var fit := minf(usable_w / GDData.MAP_WIDTH, (vp.y - 58.0) / GDData.MAP_HEIGHT)
	var z := clampf(fit * 1.03, 0.56, 1.45)
	camera.zoom = Vector2(z, z)
	camera.position = Vector2(GDData.MAP_WIDTH * 0.5 + (_right_sidebar_width * 0.5) / z, GDData.MAP_HEIGHT * 0.5)
	queue_redraw()

func zoom_by(factor: float) -> void:
	var z := clampf(camera.zoom.x * factor, 0.56, 2.45)
	camera.zoom = Vector2(z, z)
	queue_redraw()

func _process(_delta: float) -> void:
	var now_ms := Time.get_ticks_msec()
	if title_mode:
		var t := (sin(float(now_ms) * 0.00010) + 1.0) * 0.5
		var eased := -(cos(PI * t) - 1.0) * 0.5
		camera.position = Vector2(lerpf(1220.0, 660.0, eased), lerpf(320.0, 560.0, eased))
		var z := lerpf(1.22, 1.02, eased)
		camera.zoom = Vector2(z, z)
	elif ken_burns_active and ken_burns_keyframe.has("start_x"):
		var t := clampf(float(now_ms - ken_burns_start_ms) / ken_burns_duration_ms, 0.0, 1.0)
		var eased := -(cos(PI * t) - 1.0) * 0.5
		var sx: float = ken_burns_keyframe["start_x"]
		var sy: float = ken_burns_keyframe["start_y"]
		var sz: float = ken_burns_keyframe["start_zoom"]
		var ex: float = ken_burns_keyframe["end_x"]
		var ey: float = ken_burns_keyframe["end_y"]
		var ez: float = ken_burns_keyframe["end_zoom"]
		camera.position = Vector2(lerpf(sx, ex, eased), lerpf(sy, ey, eased))
		var z := lerpf(sz, ez, eased)
		camera.zoom = Vector2(z, z)

	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if title_mode or ken_burns_active or game_state.is_empty():
		return
	if game_state.get("phase", "") != "strategic":
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var vp := get_viewport_rect().size
		if mb.position.x > vp.x - _right_sidebar_width or mb.position.y < 54.0:
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_by(1.12)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_by(0.89)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_moved = false
				_drag_start_screen = mb.position
				_cam_start_pos = camera.position
			else:
				if _dragging and not _drag_moved:
					var world_pt := get_global_mouse_position()
					var hit_id := _hit_test_district(world_pt)
					if hit_id != "":
						district_clicked.emit(hit_id)
				_dragging = false
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging:
			var diff := mm.position - _drag_start_screen
			if diff.length() > 5.0:
				_drag_moved = true
			camera.position = Vector2(
				clampf(_cam_start_pos.x - diff.x / camera.zoom.x, 80.0, GDData.MAP_WIDTH + 280.0),
				clampf(_cam_start_pos.y - diff.y / camera.zoom.y, 60.0, GDData.MAP_HEIGHT - 30.0)
			)
		else:
			hovered_district_id = _hit_test_district(get_global_mouse_position())

func _hit_test_district(world_pt: Vector2) -> String:
	if not game_state.has("districts"):
		return ""
	var best := ""
	var best_d := 26.0
	for d in game_state["districts"].values():
		var dist := world_pt.distance_to(Vector2(float(d["x"]), float(d["y"])))
		if dist < best_d:
			best_d = dist
			best = d["id"]
	return best

# =========================================================================
# ARCHIVAL LOC PLATE + COPPERPLATE ENGRAVED CARTOGRAPHY RENDERER
# =========================================================================

func _draw() -> void:
	var t_sec := float(Time.get_ticks_msec()) * 0.001
	var archival := use_archival_plate and _loc_plate_tex != null

	if archival:
		_draw_archival_base_plate()
	else:
		_draw_vector_copperplate_base()

	# Hand-tinted watercolor political washes (calibrated to territory ownership or Chronicle Replay frame)
	if game_state.has("districts"):
		for d in game_state["districts"].values():
			var pos := Vector2(float(d["x"]), float(d["y"]))
			var alpha_outer: float = 0.14 if archival else 0.11
			var alpha_inner: float = 0.20 if archival else 0.17
			var eff_owner: String = chronicle_owners_override.get(d["id"], d["owner"])
			var col := Color(0.12, 0.30, 0.52) if eff_owner == "USA" else Color(0.62, 0.21, 0.16)
			draw_circle(pos, 56.0, Color(col.r, col.g, col.b, alpha_outer))
			draw_circle(pos, 34.0, Color(col.r, col.g, col.b, alpha_inner))

	# Railroads, Rivers, Sea Lanes, Blockade, Campaign Ink Arrows & 47 District Pins
	if not game_state.is_empty():
		_draw_links(archival)
		_draw_blockade_line(archival)
		_draw_campaign_arrows(t_sec)
		_draw_district_markers(t_sec, archival)

	if not archival:
		_draw_title_cartouche(Rect2(1300, 886, 260, 170))
		_draw_compass_rose(Vector2(860, 995), 34.0)
		_draw_neatline_frame()
	else:
		# Subtle brass museum frame edge around Colton's real 1861 LOC plate
		draw_rect(Rect2(0, 0, GDData.MAP_WIDTH, GDData.MAP_HEIGHT), Color(0.24, 0.17, 0.10, 0.9), false, 3.0)

func _draw_archival_base_plate() -> void:
	# Authentic J.H. Colton 1861 Library of Congress "Seat of War" engraving
	draw_texture_rect(_loc_plate_tex, Rect2(0, 0, GDData.MAP_WIDTH, GDData.MAP_HEIGHT), false, Color(0.99, 0.96, 0.90, 1.0))
	# Very light warm sepia unification wash so game ink markers read effortlessly
	draw_rect(Rect2(0, 0, GDData.MAP_WIDTH, GDData.MAP_HEIGHT), Color(0.93, 0.87, 0.74, 0.12), true)

func _draw_vector_copperplate_base() -> void:
	if _parchment_tex != null:
		draw_texture_rect(_parchment_tex, Rect2(0, 0, GDData.MAP_WIDTH, GDData.MAP_HEIGHT), false)

	for ring in [4, 3, 2, 1]:
		var alpha := 0.06 + float(5 - ring) * 0.04
		draw_polyline(_landmass, Color(0.24, 0.21, 0.16, alpha), float(ring) * 6.0, true)

	draw_colored_polygon(_landmass, Color(0.914, 0.855, 0.722, 1.0))

	for gx in range(160, int(GDData.MAP_WIDTH) - 40, 160):
		draw_line(Vector2(gx, 26), Vector2(gx - 16, GDData.MAP_HEIGHT - 26), Color(0.33, 0.26, 0.18, 0.14), 0.9)
	for gy in range(140, int(GDData.MAP_HEIGHT) - 40, 140):
		draw_line(Vector2(26, gy), Vector2(GDData.MAP_WIDTH - 26, gy), Color(0.33, 0.26, 0.18, 0.14), 0.9)

	var hach_col := Color(0.28, 0.21, 0.13, 0.36)
	for seg in _hachure_segments:
		draw_line(seg[0], seg[1], hach_col, 1.0, true)
	for chain in _mountains:
		draw_polyline(chain, Color(0.42, 0.31, 0.20, 0.25), 1.3, true)

	for river in _rivers:
		var pts: PackedVector2Array = river["pts"]
		var rw: float = river["width"]
		draw_polyline(pts, Color(0.44, 0.53, 0.55, 0.45), rw + 2.4, true)
		draw_polyline(pts, Color(0.23, 0.31, 0.35, 0.92), rw, true)
		var l_idx: int = mini(int(river["label_at"]), pts.size() - 1)
		draw_string(_font, pts[l_idx] + Vector2(6, -4), river["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.18, 0.24, 0.28, 0.82))

	var closed_coast := PackedVector2Array(_landmass)
	closed_coast.append(_landmass[0])
	draw_polyline(closed_coast, Color(0.22, 0.16, 0.11, 0.95), 2.0, true)

	for lbl in _region_labels:
		var col := Color(0.19, 0.22, 0.25, 0.55) if lbl["sea"] else Color(0.26, 0.19, 0.12, 0.44)
		draw_string(_font_bold, lbl["pos"], lbl["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, int(lbl["size"]), col)

	for fx in [400.0, 800.0, 1200.0]:
		draw_line(Vector2(fx, 24), Vector2(fx, GDData.MAP_HEIGHT - 24), Color(0.21, 0.15, 0.09, 0.16), 1.2)
		draw_line(Vector2(fx + 1.5, 24), Vector2(fx + 1.5, GDData.MAP_HEIGHT - 24), Color(1.0, 0.97, 0.91, 0.25), 1.0)
	for fy in [370.0, 740.0]:
		draw_line(Vector2(24, fy), Vector2(GDData.MAP_WIDTH - 24, fy), Color(0.21, 0.15, 0.09, 0.15), 1.2)
		draw_line(Vector2(24, fy + 1.5), Vector2(GDData.MAP_WIDTH - 24, fy + 1.5), Color(1.0, 0.97, 0.91, 0.24), 1.0)

func _draw_links(archival: bool) -> void:
	var sel_id: String = game_state.get("selected_district_id", "")
	var pf: String = game_state.get("player_faction", "USA")
	for link in game_state["links"]:
		var a: Dictionary = game_state["districts"][link["from"]]
		var b: Dictionary = game_state["districts"][link["to"]]
		var pa := Vector2(float(a["x"]), float(a["y"]))
		var pb := Vector2(float(b["x"]), float(b["y"]))
		var touches: bool = (a["id"] == sel_id or b["id"] == sel_id)
		var damaged: bool = a["rail_damaged"] or b["rail_damaged"]
		var ltype: String = link["type"]

		# On Colton's real LOC map, keep non-adjacent links delicate so his 1861 engraving breathes
		var base_alpha: float = 0.26 if archival else 0.44

		if ltype == "sea":
			var mid := (pa + pb) * 0.5 + (Vector2(56, 22) if pa.x > 1050.0 else Vector2(-8, 52))
			var col := Color(0.11, 0.29, 0.46, 0.85 if touches else base_alpha)
			_draw_dashed_quad(pa, mid, pb, col, 2.2 if touches else 1.2)
		elif ltype == "rail":
			var col := Color(0.62, 0.15, 0.12, 0.78) if damaged else (Color(0.14, 0.09, 0.05, 0.92) if touches else Color(0.20, 0.14, 0.09, base_alpha))
			draw_line(pa, pb, col, 2.4 if touches else 1.25, true)
			if touches or not archival:
				var dist := pa.distance_to(pb)
				var nrm := Vector2(-(pb.y - pa.y), pb.x - pa.x) / maxf(1.0, dist)
				var step := 12.0
				var d_cur := 14.0
				while d_cur < dist - 14.0:
					var p := pa.lerp(pb, d_cur / dist)
					draw_line(p - nrm * 2.8, p + nrm * 2.8, col, 0.95, true)
					d_cur += step
		elif ltype == "river":
			var col := Color(0.10, 0.36, 0.50, 0.88 if touches else base_alpha)
			draw_dashed_line(pa, pb, col, 2.2 if touches else 1.15, 5.5, true)
		else:
			var col := Color(0.35, 0.23, 0.12, 0.86 if touches else base_alpha * 0.9)
			draw_dashed_line(pa, pb, col, 2.0 if touches else 1.05, 6.5, true)

		if touches and action_mode != "none":
			var other: Dictionary = b if a["id"] == sel_id else a
			var valid: bool = (action_mode == "transfer" and other["owner"] == pf) or (action_mode != "transfer" and other["owner"] != pf)
			if valid and ltype != "sea":
				var hi := Color(0.14, 0.38, 0.62, 0.72) if action_mode == "transfer" else Color(0.74, 0.18, 0.12, 0.82)
				draw_line(pa, pb, hi, 4.0, true)

func _draw_dashed_quad(p0: Vector2, p1: Vector2, p2: Vector2, col: Color, width: float) -> void:
	var steps := 18
	for i in range(0, steps, 2):
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var a := (1.0 - t0) * (1.0 - t0) * p0 + 2.0 * (1.0 - t0) * t0 * p1 + t0 * t0 * p2
		var b := (1.0 - t1) * (1.0 - t1) * p0 + 2.0 * (1.0 - t1) * t1 * p1 + t1 * t1 * p2
		draw_line(a, b, col, width, true)

func _draw_blockade_line(archival: bool) -> void:
	var strength: int = int(game_state["factions"]["USA"]["blockade_strength"])
	var pts := PackedVector2Array([
		Vector2(1478, 355), Vector2(1472, 468), Vector2(1382, 558), Vector2(1265, 650),
		Vector2(1176, 738), Vector2(1078, 868), Vector2(885, 922), Vector2(675, 916),
		Vector2(495, 956), Vector2(210, 925),
	])
	var col := Color(0.10, 0.26, 0.42, (0.30 if archival else 0.24) + float(strength) / 100.0 * 0.45)
	for i in range(pts.size() - 1):
		draw_dashed_line(pts[i], pts[i + 1], col, 2.2, 9.0, true)
	var lbl_pos := Vector2(688, 952)
	draw_string_outline(_font_bold, lbl_pos, "ANACONDA BLOCKADE (%d%%)" % strength, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0.96, 0.92, 0.82, 0.92))
	draw_string(_font_bold, lbl_pos, "ANACONDA BLOCKADE (%d%%)" % strength, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.10, 0.24, 0.38, 0.92))

func _draw_campaign_arrows(_t_sec: float) -> void:
	for a in game_state.get("recent_arrows", []):
		var f_d: Dictionary = game_state["districts"][a["from_id"]]
		var t_d: Dictionary = game_state["districts"][a["to_id"]]
		_draw_ink_arrow(Vector2(f_d["x"], f_d["y"]), Vector2(t_d["x"], t_d["y"]), a["faction"], 1.0, a.get("label", ""))

	if not ken_burns_arrow.is_empty():
		var f_id: String = ken_burns_arrow.get("from_id", "")
		var t_id: String = ken_burns_arrow.get("to_id", "")
		if f_id != "" and t_id != "" and game_state["districts"].has(f_id) and game_state["districts"].has(t_id):
			var f_d: Dictionary = game_state["districts"][f_id]
			var t_d: Dictionary = game_state["districts"][t_id]
			var prog := clampf(float(Time.get_ticks_msec() - ken_burns_start_ms) / 2600.0, 0.08, 1.0)
			_draw_ink_arrow(Vector2(f_d["x"], f_d["y"]), Vector2(t_d["x"], t_d["y"]), ken_burns_arrow.get("faction", "USA"), prog, "ADVANCE")

func _draw_ink_arrow(from_p: Vector2, to_p: Vector2, faction: String, progress: float, label: String) -> void:
	var dist := from_p.distance_to(to_p)
	if dist < 10.0:
		return
	var nrm := Vector2(-(to_p.y - from_p.y), to_p.x - from_p.x) / dist
	var ctrl := (from_p + to_p) * 0.5 + nrm * minf(36.0, dist * 0.22)
	var col := Color(0.11, 0.31, 0.50, 0.96) if faction == "USA" else Color(0.64, 0.17, 0.13, 0.96)

	var pts := PackedVector2Array()
	var steps := 24
	for i in range(steps + 1):
		var t := (float(i) / float(steps)) * progress
		var inv := 1.0 - t
		pts.append(inv * inv * from_p + 2.0 * inv * t * ctrl + t * t * to_p)
	draw_polyline(pts, Color(0.97, 0.93, 0.83, 0.78), 7.0, true)
	draw_polyline(pts, col, 4.2, true)

	if pts.size() >= 2:
		var tip := pts[pts.size() - 1]
		var prev := pts[pts.size() - 2]
		var ang := (tip - prev).angle()
		var hl := 14.0
		var head := PackedVector2Array([
			tip,
			tip - Vector2(cos(ang - 0.45), sin(ang - 0.45)) * hl,
			tip - Vector2(cos(ang + 0.45), sin(ang + 0.45)) * hl,
		])
		draw_colored_polygon(head, col)
	if label != "" and progress > 0.7:
		draw_string_outline(_font_bold, ctrl + Vector2(-28, -6), label.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 56, 10, 3, Color(0.97, 0.94, 0.85, 0.95))
		draw_string(_font_bold, ctrl + Vector2(-28, -6), label.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 56, 10, col)

func _draw_district_markers(t_sec: float, _archival: bool) -> void:
	var sel_id: String = game_state.get("selected_district_id", "")
	var pf: String = game_state.get("player_faction", "USA")
	var valid_targets: Dictionary = {}
	if sel_id != "" and action_mode != "none":
		for l in Sim.get_adjacent_links(game_state, sel_id):
			var nb_id := Sim.get_neighbor_id(l, sel_id)
			var nb: Dictionary = game_state["districts"][nb_id]
			if action_mode == "transfer" and nb["owner"] == pf:
				valid_targets[nb_id] = true
			elif action_mode == "naval" and nb["owner"] != pf and l["type"] in ["sea", "river"]:
				valid_targets[nb_id] = true
			elif action_mode in ["invade", "raid", "scout"] and nb["owner"] != pf:
				valid_targets[nb_id] = true

	var zoom_now: float = camera.zoom.x if camera != null else 1.0
	var pulse := 0.5 + 0.5 * sin(t_sec * 5.0)
	for d in game_state["districts"].values():
		var pos := Vector2(float(d["x"]), float(d["y"]))
		var eff_owner: String = chronicle_owners_override.get(d["id"], d["owner"])
		var is_usa: bool = eff_owner == "USA"
		var primary := Color(0.118, 0.294, 0.498) if is_usa else Color(0.580, 0.176, 0.137)
		var accent := Color(0.84, 0.90, 0.97) if is_usa else Color(0.97, 0.88, 0.83)
		var is_sel: bool = d["id"] == sel_id
		var is_hov: bool = d["id"] == hovered_district_id
		var is_tgt: bool = valid_targets.has(d["id"])
		var is_hi: bool = d["id"] in highlight_district_ids
		var is_cap: bool = d["is_capital"]

		# Pulsing brass / crimson selection or target reticle
		if is_sel or is_tgt or is_hi:
			var rr := (19.0 if is_cap else 14.5) + pulse * 3.2
			var rcol := Color(0.75, 0.17, 0.12, 0.95) if is_tgt else Color(0.82, 0.60, 0.18, 0.96)
			draw_arc(pos, rr, 0.0, TAU, 36, Color(0.12, 0.08, 0.04, 0.5), 4.0, true)
			draw_arc(pos, rr, 0.0, TAU, 36, rcol, 2.4 if is_sel else 2.0, true)

		# Miniature Woodcut Star-Fort Bastion Ring (Fort Levels 1-3)
		var fort_lvl: int = int(d["fort_level"])
		if fort_lvl > 0:
			var spikes := 4 + fort_lvl * 2
			var outer_r := 15.0 if is_cap else 11.2
			var inner_r := outer_r - 3.0
			var poly := PackedVector2Array()
			for i in range(spikes * 2):
				var rad := outer_r if i % 2 == 0 else inner_r
				var ang := float(i) * PI / float(spikes) - PI * 0.5
				poly.append(pos + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(poly, Color(0.94, 0.89, 0.78, 0.94))
			var closed := PackedVector2Array(poly)
			closed.append(poly[0])
			draw_polyline(closed, Color(0.22, 0.14, 0.08), 1.15, true)

		var in_supply: bool = d.get("in_supply", true)
		var is_depot: bool = d.get("is_depot", false)

		# Cut-Off Supply Warning Ring (Siege / Isolated Pocket!)
		if not in_supply:
			var sr := (17.5 if is_cap else 13.0) + pulse * 2.2
			draw_arc(pos, sr, 0.0, TAU, 28, Color(0.86, 0.42, 0.08, 0.92), 2.4, true)

		# Enamel & brass district disc
		var radius := 10.5 if is_cap else (8.8 if (is_hov or is_sel) else 7.4)
		draw_circle(pos, radius + 1.4, Color(0.14, 0.09, 0.05))
		draw_circle(pos, radius, primary)
		draw_arc(pos, radius, 0.0, TAU, 28, Color(0.97, 0.92, 0.82), 1.6, true)

		if is_cap:
			_draw_star(pos, 5, 5.8, 2.5, Color(0.98, 0.86, 0.52))
		elif is_depot:
			var dp := PackedVector2Array([
				pos + Vector2(0, -3.8), pos + Vector2(3.8, 0),
				pos + Vector2(0, 3.8), pos + Vector2(-3.8, 0),
			])
			draw_colored_polygon(dp, Color(0.96, 0.84, 0.46))
		else:
			draw_circle(pos, 2.2, accent)

		# Crisp city label with warm parchment halo
		var city_label: String = String(d["key_city"]).split("&")[0].strip_edges()
		var font_sz := 11 if is_cap else (10 if (is_sel or is_hov) else 9)
		var lpos := pos + Vector2(-58, radius + 11.5)
		var f_use := _font_bold if (is_cap or is_sel) else _font
		draw_string_outline(f_use, lpos, city_label, HORIZONTAL_ALIGNMENT_CENTER, 116, font_sz, 3, Color(0.97, 0.93, 0.83, 0.96))
		draw_string(f_use, lpos, city_label, HORIZONTAL_ALIGNMENT_CENTER, 116, font_sz, Color(0.11, 0.07, 0.04))

		# Compact Army Strength & Commander Ribbon above node
		var total_men := Sim.get_total_men(d["forces"])
		var visible: bool = d["owner"] == pf or int(d["intel_level"]) >= 2
		var rumored: bool = (not visible) and int(d["intel_level"]) == 1
		var troop_txt := ("%.1fk" % (float(total_men) / 1000.0)) if visible else (("~%dk" % maxi(1, int(round(float(total_men) / 2000.0)) * 2)) if rumored else "?")
		var cmds := Sim.get_district_commanders(game_state, d["id"], d["owner"])
		var show_full: bool = is_cap or is_sel or is_hov or is_hi or zoom_now >= 0.96
		var cmd_badge := (" · " + String(cmds[0]["short_name"])) if (visible and cmds.size() > 0 and show_full) else (" ★" if (visible and cmds.size() > 0) else "")
		var ribbon := troop_txt + cmd_badge
		var rw := maxf(28.0, float(ribbon.length()) * 5.2 + 8.0)
		var rrect := Rect2(pos.x - rw * 0.5, pos.y - radius - 16.0, rw, 13.0)
		var rbg := Color(0.08, 0.21, 0.36, 0.93) if is_usa else Color(0.47, 0.14, 0.10, 0.93)
		draw_rect(rrect, rbg, true)
		draw_rect(rrect, Color(0.92, 0.85, 0.70), false, 0.85)
		draw_string(_font_bold, Vector2(rrect.position.x, rrect.position.y + 9.8), ribbon, HORIZONTAL_ALIGNMENT_CENTER, rw, 8, Color(0.98, 0.95, 0.86))

		# Gunboat anchor pip, cut-off supply badge (!), & damaged rail X
		if int(d["gunboats"]) > 0 and visible:
			draw_circle(pos + Vector2(radius + 5.2, -3.5), 3.3, Color(0.15, 0.36, 0.48))
			draw_arc(pos + Vector2(radius + 5.2, -3.5), 3.3, 0.0, TAU, 14, Color(0.97, 0.93, 0.83), 0.9)
		if not in_supply:
			var wpos := pos + Vector2(-radius - 7.5, -3.5)
			draw_circle(wpos, 5.2, Color(0.82, 0.36, 0.06))
			draw_arc(wpos, 5.2, 0.0, TAU, 14, Color(0.98, 0.94, 0.84), 0.9)
			draw_string(_font_bold, wpos + Vector2(-4, 3.5), "!", HORIZONTAL_ALIGNMENT_CENTER, 8, 9, Color(0.99, 0.96, 0.88))
		elif d["rail_damaged"]:
			draw_string(_font_bold, pos + Vector2(-radius - 10, 4), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.70, 0.16, 0.11))

func _draw_star(center: Vector2, spikes: int, outer_r: float, inner_r: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for i in range(spikes * 2):
		var r := outer_r if i % 2 == 0 else inner_r
		var a := float(i) * PI / float(spikes) - PI * 0.5
		poly.append(center + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(poly, col)

func _draw_title_cartouche(rect: Rect2) -> void:
	draw_rect(rect, Color(0.94, 0.89, 0.78, 0.95), true)
	draw_rect(rect, Color(0.20, 0.14, 0.09), false, 2.2)
	draw_rect(rect.grow(-5.0), Color(0.20, 0.14, 0.09), false, 1.0)
	for corner in [
		rect.position + Vector2(8, 8),
		Vector2(rect.end.x - 8, rect.position.y + 8),
		Vector2(rect.position.x + 8, rect.end.y - 8),
		rect.end - Vector2(8, 8),
	]:
		draw_circle(corner, 2.4, Color(0.20, 0.14, 0.09))

	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var ink := Color(0.16, 0.11, 0.07)
	draw_string(_font, Vector2(x, y + 26), "MILITARY MAP OF", HORIZONTAL_ALIGNMENT_CENTER, w, 10, ink)
	draw_string(_font_bold, Vector2(x, y + 50), "THE SEAT OF WAR", HORIZONTAL_ALIGNMENT_CENTER, w, 21, ink)
	draw_string(_font, Vector2(x, y + 68), "IN THE UNITED STATES OF AMERICA", HORIZONTAL_ALIGNMENT_CENTER, w, 9, ink)
	draw_line(Vector2(x + 34, y + 78), Vector2(x + w - 34, y + 78), Color(0.29, 0.21, 0.13), 1.0)
	draw_string(_font, Vector2(x, y + 95), "Compiled from Topographical Surveys", HORIZONTAL_ALIGNMENT_CENTER, w, 9, Color(0.29, 0.21, 0.14))
	draw_string(_font, Vector2(x, y + 109), "50 Military Districts · Rails & Rivers", HORIZONTAL_ALIGNMENT_CENTER, w, 9, Color(0.29, 0.21, 0.14))

	var sx := x + 46.0
	var sy := y + 136.0
	var sw := w - 92.0
	draw_rect(Rect2(sx, sy, sw, 5.0), ink, false, 1.0)
	var seg := sw * 0.25
	for i in range(4):
		if i % 2 == 0:
			draw_rect(Rect2(sx + i * seg, sy, seg, 5.0), ink, true)
	draw_string(_font, Vector2(sx - 6, sy - 3), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)
	draw_string(_font, Vector2(sx + sw * 0.5 - 12, sy - 3), "100", HORIZONTAL_ALIGNMENT_CENTER, 24, 8, ink)
	draw_string(_font, Vector2(sx + sw - 38, sy - 3), "200 MI", HORIZONTAL_ALIGNMENT_RIGHT, 44, 8, ink)

func _draw_compass_rose(c: Vector2, r: float) -> void:
	var ink := Color(0.17, 0.12, 0.07)
	draw_arc(c, r, 0.0, TAU, 36, Color(ink.r, ink.g, ink.b, 0.72), 1.0, true)
	draw_arc(c, r * 0.72, 0.0, TAU, 32, Color(ink.r, ink.g, ink.b, 0.72), 1.0, true)
	for i in range(8):
		var ang := float(i) * PI * 0.25 - PI * 0.5
		var ln := r * (1.12 if i % 2 == 0 else 0.78)
		var tip := c + Vector2(cos(ang), sin(ang)) * ln
		var side_l := c + Vector2(cos(ang - PI * 0.5), sin(ang - PI * 0.5)) * 4.2
		var side_r := c + Vector2(cos(ang + PI * 0.5), sin(ang + PI * 0.5)) * 4.2
		draw_colored_polygon(PackedVector2Array([c, tip, side_r]), ink)
		draw_colored_polygon(PackedVector2Array([c, tip, side_l]), Color(0.94, 0.89, 0.76))
		draw_polyline(PackedVector2Array([c, tip, side_l, c]), ink, 0.7, true)
	draw_string(_font_bold, c + Vector2(-8, -r - 6), "N", HORIZONTAL_ALIGNMENT_CENTER, 16, 10, ink)

func _draw_neatline_frame() -> void:
	var m := 18.0
	var band := 7.0
	var bg := Color(0.90, 0.84, 0.71)
	var ink := Color(0.19, 0.14, 0.09)
	draw_rect(Rect2(0, 0, GDData.MAP_WIDTH, m), bg, true)
	draw_rect(Rect2(0, GDData.MAP_HEIGHT - m, GDData.MAP_WIDTH, m), bg, true)
	draw_rect(Rect2(0, 0, m, GDData.MAP_HEIGHT), bg, true)
	draw_rect(Rect2(GDData.MAP_WIDTH - m, 0, m, GDData.MAP_HEIGHT), bg, true)

	var seg := 56.0
	var x := m
	var idx := 0
	while x < GDData.MAP_WIDTH - m:
		var sw := minf(seg, GDData.MAP_WIDTH - m - x)
		var col := ink if idx % 2 == 0 else Color(0.95, 0.90, 0.79)
		draw_rect(Rect2(x, m - band, sw, band), col, true)
		draw_rect(Rect2(x, GDData.MAP_HEIGHT - m, sw, band), col, true)
		x += seg
		idx += 1

	var y := m
	idx = 0
	while y < GDData.MAP_HEIGHT - m:
		var sh := minf(seg, GDData.MAP_HEIGHT - m - y)
		var col := ink if idx % 2 == 0 else Color(0.95, 0.90, 0.79)
		draw_rect(Rect2(m - band, y, band, sh), col, true)
		draw_rect(Rect2(GDData.MAP_WIDTH - m, y, band, sh), col, true)
		y += seg
		idx += 1

	draw_rect(Rect2(m - band, m - band, GDData.MAP_WIDTH - 2.0 * (m - band), GDData.MAP_HEIGHT - 2.0 * (m - band)), ink, false, 1.6)
	draw_rect(Rect2(m, m, GDData.MAP_WIDTH - 2.0 * m, GDData.MAP_HEIGHT - 2.0 * m), ink, false, 1.0)
	for pair in [[220, "95°W"], [520, "90°W"], [820, "85°W"], [1120, "80°W"], [1400, "75°W"]]:
		draw_string(_font, Vector2(float(pair[0]) - 20, 9), pair[1], HORIZONTAL_ALIGNMENT_CENTER, 40, 8, ink)
		draw_string(_font, Vector2(float(pair[0]) - 20, GDData.MAP_HEIGHT - 2), pair[1], HORIZONTAL_ALIGNMENT_CENTER, 40, 8, ink)

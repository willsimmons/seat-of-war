extends Node2D

const GDData = preload("res://scripts/GameData.gd")
const Sim = preload("res://scripts/Simulation.gd")
const Tac = preload("res://scripts/TacticalEngine.gd")
const Naval = preload("res://scripts/NavalEngine.gd")
const EngravedMapScript = preload("res://scripts/EngravedMap.gd")
const BattleMapScript = preload("res://scripts/BattleMapView.gd")
const NavalMapScript = preload("res://scripts/NavalMapView.gd")
const PortraitScript = preload("res://scripts/PortraitControl.gd")
const ThemeLib = preload("res://scripts/ThemeBuilder.gd")
const AudioScript = preload("res://scripts/PeriodAudio.gd")

var map_node: Node2D
var audio_node: Node
var ui_layer: CanvasLayer
var ui_root: Control

var state: Dictionary = {}
var on_title_screen: bool = true
var selected_scenario_id: String = "1861_sumter"
var active_tab: String = "campaign" # campaign | quartermaster | generals | log
var action_mode: String = "none" # none | invade | transfer | raid | scout | naval
var active_dispatch: Dictionary = {}
var active_tactical: Dictionary = {}
var active_naval: Dictionary = {}
var gunboat_targeting: bool = false
var ram_mode: bool = false
var chronicle_active: bool = false
var chronicle_index: int = 0
var chronicle_playing: bool = false
var chronicle_next_ms: int = 0
var pending_end_turn_after_battle: bool = false
var toast_text: String = ""
var toast_until_ms: int = 0

var _battle_map_view: Control = null
var _naval_map_view: Control = null
var _vignette_rect: ColorRect = null

func _ready() -> void:
	state = Sim.create_new_game("USA")

	audio_node = AudioScript.new()
	add_child(audio_node)

	map_node = EngravedMapScript.new()
	map_node.set_state(state)
	map_node.district_clicked.connect(_on_district_clicked)
	add_child(map_node)

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	_vignette_rect = ColorRect.new()
	_vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float vignette_strength : hint_range(0.0, 0.8) = 0.28;
void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv * vec2(1.18, 1.05));
	float vig = smoothstep(0.38, 0.86, dist) * vignette_strength;
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) * 0.018;
	COLOR = vec4(0.11, 0.07, 0.03, clamp(vig + grain, 0.0, 0.65));
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = sh
	_vignette_rect.material = smat
	ui_layer.add_child(_vignette_rect)

	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = ThemeLib.build_base_theme()
	ui_layer.add_child(ui_root)

	_rebuild_ui()

func _process(_delta: float) -> void:
	if _vignette_rect != null and _vignette_rect.material is ShaderMaterial:
		var target_v := 0.44 if (not active_dispatch.is_empty() or on_title_screen or chronicle_active) else 0.22
		(_vignette_rect.material as ShaderMaterial).set_shader_parameter("vignette_strength", target_v)
	if chronicle_active and chronicle_playing and Time.get_ticks_msec() >= chronicle_next_ms:
		var frames: Array = state.get("chronicle", [])
		if frames.size() > 1 and chronicle_index < frames.size() - 1:
			chronicle_index += 1
			chronicle_next_ms = Time.get_ticks_msec() + 1500
			_apply_chronicle_frame()
			_rebuild_ui()
		else:
			chronicle_playing = false
			_rebuild_ui()
	if toast_text != "" and Time.get_ticks_msec() > toast_until_ms:
		toast_text = ""
		_rebuild_ui()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if chronicle_active:
				_close_chronicle()
			elif action_mode != "none":
				action_mode = "none"
				map_node.action_mode = "none"
				_rebuild_ui()
			elif gunboat_targeting:
				gunboat_targeting = false
				if _battle_map_view != null:
					_battle_map_view.gunboat_targeting = false
				_rebuild_ui()
			elif ram_mode:
				ram_mode = false
				_rebuild_ui()
		elif (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and not active_dispatch.is_empty():
			_dismiss_dispatch()
		elif not active_tactical.is_empty() and not active_tactical["finished"] and active_tactical.get("active_cutin", null) == null and active_tactical.get("nightfall_banner", null) == null:
			var tb := active_tactical
			if tb["active_faction"] == tb["player_faction"]:
				var sel_id: String = tb.get("selected_unit_id", "")
				if event.keycode == KEY_1 and sel_id != "":
					Tac.set_unit_formation(tb, sel_id, "line")
					audio_node.play_sound("snare")
					_rebuild_ui()
				elif event.keycode == KEY_2 and sel_id != "":
					Tac.set_unit_formation(tb, sel_id, "column")
					audio_node.play_sound("snare")
					_rebuild_ui()
				elif event.keycode == KEY_3 and sel_id != "":
					Tac.set_unit_formation(tb, sel_id, "skirmish")
					audio_node.play_sound("snare")
					_rebuild_ui()
				elif event.keycode == KEY_4 and sel_id != "":
					Tac.set_unit_formation(tb, sel_id, "entrenched")
					audio_node.play_sound("snare")
					_rebuild_ui()
				elif event.keycode == KEY_O:
					var ro := Tac.activate_commander_order(tb, tb["player_faction"])
					if ro["ok"]:
						audio_node.play_sound("bugle")
						_rebuild_ui()
				elif event.keycode == KEY_TAB:
					var mine: Array = []
					for u in tb["units"]:
						if u["faction"] == tb["player_faction"] and not u["routed"]:
							mine.append(u["id"])
					if mine.size() > 0:
						var cur_i := mine.find(sel_id)
						tb["selected_unit_id"] = mine[(cur_i + 1) % mine.size()]
						audio_node.play_sound("telegraph")
						_rebuild_ui()
				elif event.keycode == KEY_SPACE:
					audio_node.play_sound("snare")
					gunboat_targeting = false
					Tac.end_phase(tb)
					_rebuild_ui()
		elif not active_naval.is_empty() and not active_naval["finished"] and active_naval.get("active_cutin", null) == null:
			var nb := active_naval
			if nb["active_faction"] == nb["player_faction"]:
				if event.keycode == KEY_R:
					ram_mode = not ram_mode
					_rebuild_ui()
				elif event.keycode == KEY_O:
					var rn := Naval.activate_naval_order(nb, nb["player_faction"])
					if rn["ok"]:
						audio_node.play_sound("steam_whistle")
						_rebuild_ui()
				elif event.keycode == KEY_TAB:
					var my_s: Array = []
					for s in nb["ships"]:
						if s["faction"] == nb["player_faction"] and not s["sunk"] and not s["is_fort"]:
							my_s.append(s["id"])
					if my_s.size() > 0:
						var ci := my_s.find(nb.get("selected_ship_id", ""))
						nb["selected_ship_id"] = my_s[(ci + 1) % my_s.size()]
						audio_node.play_sound("telegraph")
						_rebuild_ui()

func _show_toast(msg: String) -> void:
	toast_text = msg
	toast_until_ms = Time.get_ticks_msec() + 3400
	_rebuild_ui()

func _start_campaign(faction: String, scenario_id: String = "") -> void:
	audio_node.play_sound("fiddle")
	var sc_id := scenario_id if scenario_id != "" else selected_scenario_id
	selected_scenario_id = sc_id
	state = Sim.create_new_game(faction, sc_id)
	on_title_screen = false
	map_node.title_mode = false
	action_mode = "none"
	map_node.action_mode = "none"
	active_tab = "campaign"
	active_tactical = {}
	map_node.set_state(state)
	_pull_next_dispatch()
	_rebuild_ui()

func _resume_campaign(slot: String) -> void:
	var loaded: Variant = Sim.load_campaign(slot)
	if not (loaded is Dictionary):
		_show_toast("Unable to load saved campaign.")
		return
	audio_node.play_sound("telegraph")
	state = loaded
	on_title_screen = false
	map_node.title_mode = false
	action_mode = "none"
	map_node.action_mode = "none"
	active_tactical = {}
	active_dispatch = {}
	map_node.stop_ken_burns()
	map_node.set_state(state)
	map_node.focus_district(state["selected_district_id"], 1.25)
	_show_toast("Resumed %s campaign (%s)." % [GDData.get_faction_short(state["player_faction"]), Sim.format_date(int(state["year"]), int(state["month"]))])

func _pull_next_dispatch() -> void:
	if not active_dispatch.is_empty():
		return
	var q: Array = state.get("dispatch_queue", [])
	if q.size() > 0:
		active_dispatch = q.pop_front()
		var arrow: Dictionary = {}
		if String(active_dispatch.get("arrow_from", "")) != "":
			arrow = {
				"from_id": active_dispatch["arrow_from"],
				"to_id": active_dispatch["arrow_to"],
				"faction": active_dispatch["arrow_faction"],
			}
		map_node.start_ken_burns(active_dispatch["camera"], active_dispatch.get("highlight_district_ids", []), arrow)
		if active_dispatch.get("kind", "") == "battle_prelude":
			audio_node.play_sound("bugle")
		else:
			audio_node.play_sound("fiddle")

func _dismiss_dispatch() -> void:
	audio_node.play_sound("telegraph")
	active_dispatch = {}
	map_node.stop_ken_burns()
	_pull_next_dispatch()
	_rebuild_ui()

func _start_ken_burns_tour() -> void:
	var pf: String = state["player_faction"]
	var start_d: Dictionary = state["districts"]["washington" if pf == "USA" else "richmond"]
	var end_d: Dictionary = state["districts"]["vicksburg"]
	for d in state["districts"].values():
		for l in Sim.get_adjacent_links(state, d["id"]):
			var nb: Dictionary = state["districts"][Sim.get_neighbor_id(l, d["id"])]
			if nb["owner"] != d["owner"]:
				end_d = d
				break
	var usa_c := Sim.count_faction_districts(state, "USA")
	var csa_c := Sim.count_faction_districts(state, "CSA")
	active_dispatch = {
		"date_label": "%s — WAR DEPARTMENT SURVEY" % Sim.format_date(int(state["year"]), int(state["month"])).to_upper(),
		"headline": "STATE OF THE SEAT OF WAR",
		"subtitle": "Union: %d Districts · Confederacy: %d Districts" % [usa_c, csa_c],
		"body": "From the tidewater trenches of Virginia to the river bluffs of the Mississippi, armies stand poised along railroads and waterways. Union blockade strength stands at %d%%, while Confederate diplomacy in Europe stands at %d%%." % [int(state["factions"]["USA"]["blockade_strength"]), int(state["factions"]["CSA"]["foreign_recognition"])],
		"quote": "Maps are the eyes of the army; he who commands the rails and rivers commands the continent.",
		"quote_author": "U.S. Corps of Topographical Engineers",
		"kind": "season",
		"camera": {
			"start_x": float(start_d["x"]), "start_y": float(start_d["y"]), "start_zoom": 1.65,
			"end_x": float(end_d["x"]), "end_y": float(end_d["y"]), "end_zoom": 1.22,
		},
		"highlight_district_ids": [start_d["id"], end_d["id"]],
	}
	map_node.start_ken_burns(active_dispatch["camera"], active_dispatch["highlight_district_ids"])
	audio_node.play_sound("fiddle")
	_rebuild_ui()

func _on_district_clicked(district_id: String) -> void:
	var sel_id: String = state["selected_district_id"]
	if action_mode == "none":
		audio_node.play_sound("telegraph")
		state["selected_district_id"] = district_id
		map_node.set_state(state)
		_rebuild_ui()
		return

	if district_id == sel_id:
		action_mode = "none"
		map_node.action_mode = "none"
		_rebuild_ui()
		return

	var res := {"ok": false, "message": ""}
	if action_mode == "invade":
		res = Sim.prepare_invasion(state, sel_id, district_id, 0.75)
		if res["ok"]:
			action_mode = "none"
			map_node.action_mode = "none"
			pending_end_turn_after_battle = false
			map_node.set_state(state)
			_pull_next_dispatch()
			_rebuild_ui()
			return
	elif action_mode == "transfer":
		var cmds := Sim.get_district_commanders(state, sel_id, state["player_faction"])
		var cid := String(cmds[0]["id"]) if (cmds.size() > 0 and not cmds[0]["acted"]) else ""
		res = Sim.transfer_forces(state, sel_id, district_id, 0.55, cid)
		if res["ok"]:
			audio_node.play_sound("snare")
	elif action_mode == "raid":
		res = Sim.partisan_raid(state, sel_id, district_id)
		if res["ok"]:
			audio_node.play_sound("volley")
	elif action_mode == "scout":
		res = Sim.scout_district(state, sel_id, district_id)
		if res["ok"]:
			audio_node.play_sound("telegraph")
	elif action_mode == "naval":
		res = Sim.validate_naval_raid(state, sel_id, district_id)
		if res["ok"]:
			action_mode = "none"
			map_node.action_mode = "none"
			ram_mode = false
			active_naval = Naval.create_naval_battle(state, sel_id, district_id)
			audio_node.play_sound("steam_whistle")
			_rebuild_ui()
			return

	action_mode = "none"
	map_node.action_mode = "none"
	map_node.set_state(state)
	_show_toast(res["message"])

func _open_chronicle(autoplay: bool = true) -> void:
	var frames: Array = state.get("chronicle", [])
	if frames.is_empty():
		Sim.record_chronicle_snapshot(state)
		frames = state["chronicle"]
	chronicle_active = true
	chronicle_index = 0
	chronicle_playing = autoplay and frames.size() > 1
	chronicle_next_ms = Time.get_ticks_msec() + 1500
	map_node.set_sidebar_width(0.0)
	map_node.reset_view()
	_apply_chronicle_frame()
	audio_node.play_sound("parlor_banjo")
	_rebuild_ui()

func _apply_chronicle_frame() -> void:
	var frames: Array = state.get("chronicle", [])
	if chronicle_index >= 0 and chronicle_index < frames.size():
		map_node.chronicle_owners_override = frames[chronicle_index]["owners"]
		map_node.queue_redraw()

func _close_chronicle() -> void:
	chronicle_active = false
	chronicle_playing = false
	map_node.chronicle_owners_override = {}
	map_node.set_sidebar_width(400.0)
	map_node.reset_view()
	audio_node.play_sound("telegraph")
	_rebuild_ui()

func _finish_naval_battle() -> void:
	if active_naval.is_empty():
		return
	Naval.apply_naval_outcome(state, active_naval)
	active_naval = {}
	_naval_map_view = null
	ram_mode = false
	map_node.set_state(state)
	_pull_next_dispatch()
	_rebuild_ui()

func _on_end_month() -> void:
	audio_node.play_sound("fife_march")
	action_mode = "none"
	map_node.action_mode = "none"
	var prev_m: int = int(state["month"])
	Sim.end_month_turn(state)
	if state["phase"] == "battle" and int(state["month"]) == prev_m:
		pending_end_turn_after_battle = true
	map_node.set_state(state)
	_pull_next_dispatch()
	_rebuild_ui()

func _finish_battle(summary: Dictionary) -> void:
	Sim.apply_battle_result(state, summary, true)
	active_tactical = {}
	_battle_map_view = null
	gunboat_targeting = false
	if pending_end_turn_after_battle and state["phase"] == "strategic":
		pending_end_turn_after_battle = false
		Sim.advance_calendar_and_economy(state)
	map_node.set_state(state)
	_pull_next_dispatch()
	_rebuild_ui()

# =========================================================================
# UI CONSTRUCTION (CLEAN ZERO-OVERLAP GODOT CONTROL HIERARCHY)
# =========================================================================

func _clear_ui() -> void:
	for child in ui_root.get_children():
		child.queue_free()
	_battle_map_view = null
	_naval_map_view = null

func _make_label(txt: String, size_px: int = 13, col: Color = ThemeLib.COL_INK, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _rebuild_ui() -> void:
	_clear_ui()

	if on_title_screen:
		_build_title_screen()
		return

	if chronicle_active:
		_build_chronicle_overlay()
		return

	# When a Ken Burns documentary dispatch is playing, hide the War Room HUD
	# so the cinema letterbox frames the full copperplate map cleanly!
	if not active_dispatch.is_empty():
		_build_ken_burns_overlay()
		return

	if not active_naval.is_empty():
		_build_naval_screen()
		return

	if not active_tactical.is_empty():
		_build_tactical_screen()
		return

	_build_strategic_hud()

	if state["phase"] == "congress" and state["pending_congress"] is Dictionary:
		_build_congress_modal()
	elif state["phase"] == "battle" and state["pending_battle"] is Dictionary:
		_build_battle_choice_modal()
	elif state["phase"] == "gameover":
		_build_gameover_modal()

func _build_title_screen() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.08, 0.05, 0.03, 0.56)
	ui_root.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)

	var plaque := PanelContainer.new()
	plaque.custom_minimum_size = Vector2(730, 0)
	plaque.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.95, 0.90, 0.78, 0.97), Color(0.22, 0.14, 0.08), 3, 28, 3))
	center.add_child(plaque)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	plaque.add_child(vb)

	var eye := _make_label("A HISTORICAL GRAND STRATEGY & TACTICAL SIMULATION", 11, ThemeLib.COL_INK_MUTED)
	eye.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(eye)

	var title := _make_label("SEAT OF WAR", 44, ThemeLib.COL_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var years := _make_label("1861 — 1865", 16, ThemeLib.COL_CONFED)
	years.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(years)

	var desc := _make_label(
		"Command the armies, railroads, river flotillas, and War Department of a divided republic. Answer to Congress each quarter, maintain rail supply corridors, and lead multi-day battles across Library of Congress maps.",
		13, ThemeLib.COL_INK, true
	)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(desc)

	# Historical Campaign Start Date Selector (4 Eras)
	var sc_lbl := _make_label("SELECT CAMPAIGN START DATE", 10, ThemeLib.COL_INK_MUTED)
	sc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sc_lbl)

	var sc_row := HBoxContainer.new()
	sc_row.add_theme_constant_override("separation", 6)
	vb.add_child(sc_row)
	var active_sc := GDData.get_scenario_by_id(selected_scenario_id)
	for sc in GDData.get_scenarios():
		var sb := Button.new()
		sb.text = sc["title"]
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_cur: bool = sc["id"] == selected_scenario_id
		ThemeLib.style_button(sb, "brass" if is_cur else "parchment")
		var sid: String = sc["id"]
		sb.pressed.connect(func():
			audio_node.play_sound("telegraph")
			selected_scenario_id = sid
			state = Sim.create_new_game("USA", sid)
			map_node.set_state(state)
			_rebuild_ui()
		)
		sc_row.add_child(sb)

	var sc_box := PanelContainer.new()
	sc_box.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.87), Color(0.68, 0.56, 0.36), 1, 8, 2))
	var sc_txt := _make_label("%s — %s" % [active_sc["date_short"], active_sc["summary"]], 12, ThemeLib.COL_INK, true)
	sc_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc_box.add_child(sc_txt)
	vb.add_child(sc_box)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)

	var usa_btn := Button.new()
	usa_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	usa_btn.custom_minimum_size = Vector2(0, 92)
	usa_btn.text = "UNITED STATES (UNION)\nSuperior industry, rails & Anaconda blockade.\nSplit the Mississippi and carry Richmond."
	ThemeLib.style_button(usa_btn, "union")
	usa_btn.pressed.connect(func(): _start_campaign("USA", selected_scenario_id))
	hb.add_child(usa_btn)

	var csa_btn := Button.new()
	csa_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	csa_btn.custom_minimum_size = Vector2(0, 92)
	csa_btn.text = "CONFEDERATE STATES\nBrilliant field generals & interior lines.\nHold Virginia & Vicksburg to win recognition."
	ThemeLib.style_button(csa_btn, "crimson")
	csa_btn.pressed.connect(func(): _start_campaign("CSA", selected_scenario_id))
	hb.add_child(csa_btn)

	var saves := Sim.list_save_slots()
	if saves.size() > 0:
		var save_row := HBoxContainer.new()
		save_row.alignment = BoxContainer.ALIGNMENT_CENTER
		save_row.add_theme_constant_override("separation", 8)
		vb.add_child(save_row)
		for s in saves:
			var sb := Button.new()
			sb.text = "Resume: " + String(s["label"])
			ThemeLib.style_button(sb, "dark")
			var slot_name: String = s["slot"]
			sb.pressed.connect(func(): _resume_campaign(slot_name))
			save_row.add_child(sb)

	var foot := _make_label("Godot 4 Native Edition · Library of Congress 1861 Cartography · 50 Districts · 4 Scenarios · Multi-Day Battles", 11, ThemeLib.COL_INK_MUTED)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(foot)

func _build_ken_burns_overlay() -> void:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.mouse_filter = Control.MOUSE_FILTER_STOP
	vb.add_theme_constant_override("separation", 0)
	ui_root.add_child(vb)

	# Top Cinema Letterbox Bar
	var top_bar := PanelContainer.new()
	top_bar.custom_minimum_size = Vector2(0, 50)
	top_bar.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.06, 0.04, 0.025, 0.94), ThemeLib.COL_BRASS, 1, 14, 0))
	vb.add_child(top_bar)
	var thb := HBoxContainer.new()
	top_bar.add_child(thb)
	thb.add_child(_make_label("LIBRARY OF CONGRESS ARCHIVAL PLATE · SEAT OF WAR", 11, ThemeLib.COL_CREAM))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_make_label(String(active_dispatch.get("date_label", "")), 11, ThemeLib.COL_BRASS_BRIGHT))

	# Transparent Center Stage over the live gliding EngravedMap
	var mid := MarginContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("margin_left", 34)
	mid.add_theme_constant_override("margin_bottom", 26)
	mid.add_theme_constant_override("margin_top", 20)
	mid.add_theme_constant_override("margin_right", 34)
	vb.add_child(mid)

	var anchor := VBoxContainer.new()
	anchor.alignment = BoxContainer.ALIGNMENT_END
	mid.add_child(anchor)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(580, 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.95, 0.90, 0.78, 0.95), Color(0.28, 0.19, 0.11), 2, 22, 2))
	anchor.add_child(card)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 8)
	card.add_child(cvb)

	cvb.add_child(_make_label(String(active_dispatch.get("date_label", "")), 11, ThemeLib.COL_CONFED))
	cvb.add_child(_make_label(String(active_dispatch.get("headline", "")), 24, ThemeLib.COL_INK, true))
	cvb.add_child(_make_label(String(active_dispatch.get("subtitle", "")), 13, ThemeLib.COL_INK_MUTED, true))
	cvb.add_child(_make_label(String(active_dispatch.get("body", "")), 14, ThemeLib.COL_INK, true))

	var q_txt: String = active_dispatch.get("quote", "")
	if q_txt != "":
		var q_panel := PanelContainer.new()
		q_panel.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.86, 0.78, 0.62, 0.45), ThemeLib.COL_BRASS, 1, 10, 2))
		cvb.add_child(q_panel)
		var qvb := VBoxContainer.new()
		q_panel.add_child(qvb)
		qvb.add_child(_make_label("\"%s\"" % q_txt, 13, ThemeLib.COL_INK, true))
		var qa: String = active_dispatch.get("quote_author", "")
		if qa != "":
			qvb.add_child(_make_label("— " + qa, 11, ThemeLib.COL_INK_MUTED))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	cvb.add_child(btn_row)
	var cont := Button.new()
	cont.text = "Proceed to Field Council ▶" if active_dispatch.get("kind", "") == "battle_prelude" else "Continue Campaign ▶"
	ThemeLib.style_button(cont, "brass")
	cont.pressed.connect(_dismiss_dispatch)
	btn_row.add_child(cont)

	# Bottom Cinema Letterbox Bar
	var bot_bar := PanelContainer.new()
	bot_bar.custom_minimum_size = Vector2(0, 44)
	bot_bar.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.06, 0.04, 0.025, 0.94), ThemeLib.COL_BRASS, 1, 12, 0))
	vb.add_child(bot_bar)
	var bhb := HBoxContainer.new()
	bhb.alignment = BoxContainer.ALIGNMENT_END
	bot_bar.add_child(bhb)
	bhb.add_child(_make_label("PRESS ENTER OR CLICK CONTINUE", 11, Color(0.82, 0.75, 0.62)))

func _build_strategic_hud() -> void:
	var pf: String = state["player_faction"]
	var f_state: Dictionary = state["factions"][pf]
	var d: Dictionary = state["districts"][state["selected_district_id"]]
	var owned_c := Sim.count_faction_districts(state, pf)

	var main_vb := VBoxContainer.new()
	main_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vb.add_theme_constant_override("separation", 0)
	ui_root.add_child(main_vb)

	# 1. SINGLE-ROW TOP MAHOGANY & BRASS BAR
	var top_bar := PanelContainer.new()
	top_bar.custom_minimum_size = Vector2(0, 54)
	top_bar.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(ThemeLib.COL_MAHOGANY, ThemeLib.COL_BRASS, 2, 8, 0))
	main_vb.add_child(top_bar)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 10)
	top_bar.add_child(thb)

	thb.add_child(_make_label("SEAT OF WAR", 16, ThemeLib.COL_BRASS_BRIGHT))
	thb.add_child(_make_label("%s · %s" % [Sim.format_date(int(state["year"]), int(state["month"])), Sim.get_season(int(state["month"]))], 12, ThemeLib.COL_CREAM))
	thb.add_child(_make_label("[%s]" % GDData.get_faction_short(pf).to_upper(), 11, Color(0.62, 0.80, 0.96) if pf == "USA" else Color(0.95, 0.66, 0.58)))
	thb.add_child(_make_label("Treasury: $%sk" % Sim.format_num(int(f_state["treasury"])), 12, ThemeLib.COL_CREAM))
	var app_col := Color(0.94, 0.52, 0.45) if int(f_state["approval"]) < 35 else ThemeLib.COL_CREAM
	thb.add_child(_make_label("Congress: %d%%" % int(f_state["approval"]), 12, app_col))
	var dip_lbl := ("Blockade: %d%%" % int(state["factions"]["USA"]["blockade_strength"])) if pf == "USA" else ("Recognition: %d%%" % int(state["factions"]["CSA"]["foreign_recognition"]))
	thb.add_child(_make_label(dip_lbl, 12, ThemeLib.COL_CREAM))
	thb.add_child(_make_label("Districts: %d/%d" % [owned_c, state["districts"].size()], 12, ThemeLib.COL_CREAM))

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)

	var naval_opt := OptionButton.new()
	if pf == "USA":
		naval_opt.add_item("Anaconda Blockade", 0)
		naval_opt.add_item("Mississippi Flotilla", 1)
		naval_opt.add_item("Coastal Expeditions", 2)
		naval_opt.selected = 0 if state["naval_strategy"] == "blockade" else (1 if state["naval_strategy"] == "riverine" else 2)
		naval_opt.item_selected.connect(func(idx: int):
			state["naval_strategy"] = ["blockade", "riverine", "amphibious"][idx]
			audio_node.play_sound("telegraph")
			_show_toast("Naval orders updated.")
		)
	else:
		naval_opt.add_item("Commerce Raiders", 0)
		naval_opt.add_item("Blockade Runners", 1)
		naval_opt.add_item("Harbor Ironclads", 2)
		naval_opt.selected = 0 if state["naval_strategy"] == "raiders" else (1 if state["naval_strategy"] == "blockade" else 2)
		naval_opt.item_selected.connect(func(idx: int):
			state["naval_strategy"] = ["raiders", "blockade", "riverine"][idx]
			audio_node.play_sound("telegraph")
			_show_toast("Naval orders updated.")
		)
	thb.add_child(naval_opt)

	var plate_btn := Button.new()
	plate_btn.text = "Plate: LOC 1861" if map_node.use_archival_plate else "Plate: Vector"
	ThemeLib.style_button(plate_btn, "dark")
	plate_btn.pressed.connect(func():
		var is_loc: bool = map_node.toggle_map_style()
		audio_node.play_sound("telegraph")
		_show_toast("Switched map plate to %s." % ("J.H. Colton 1861 LOC Engraving" if is_loc else "Copperplate Vector Survey"))
	)
	thb.add_child(plate_btn)

	var tour_btn := Button.new()
	tour_btn.text = "Survey"
	ThemeLib.style_button(tour_btn, "dark")
	tour_btn.pressed.connect(_start_ken_burns_tour)
	thb.add_child(tour_btn)

	var chr_btn := Button.new()
	chr_btn.text = "Chronicle"
	ThemeLib.style_button(chr_btn, "dark")
	chr_btn.pressed.connect(func(): _open_chronicle(true))
	thb.add_child(chr_btn)

	var save_btn := Button.new()
	save_btn.text = "Save"
	ThemeLib.style_button(save_btn, "dark")
	save_btn.pressed.connect(func():
		var r := Sim.save_campaign(state, "campaign_slot_1")
		audio_node.play_sound("telegraph")
		_show_toast(r["message"])
	)
	thb.add_child(save_btn)

	var mute_btn := Button.new()
	mute_btn.text = "Sound: Off" if audio_node.muted else "Sound: On"
	ThemeLib.style_button(mute_btn, "dark")
	mute_btn.pressed.connect(func():
		audio_node.toggle_mute()
		_rebuild_ui()
	)
	thb.add_child(mute_btn)

	var end_btn := Button.new()
	end_btn.text = "End Month ▶"
	end_btn.disabled = state["phase"] != "strategic"
	ThemeLib.style_button(end_btn, "brass")
	end_btn.pressed.connect(_on_end_month)
	thb.add_child(end_btn)

	# 2. MAIN STAGE: TRANSPARENT MAP VIEWPORT OVERLAY + RIGHT WAR LEDGER
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_hb.add_theme_constant_override("separation", 0)
	main_vb.add_child(body_hb)

	# Left transparent overlay (so EngravedMap shines cleanly behind it!)
	var map_overlay := Control.new()
	map_overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_hb.add_child(map_overlay)

	# Top-left Legend
	var legend := PanelContainer.new()
	legend.position = Vector2(12, 12)
	legend.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.95, 0.90, 0.79, 0.92), Color(0.43, 0.33, 0.20), 1, 6, 2))
	map_overlay.add_child(legend)
	legend.add_child(_make_label("■ Union   ■ CSA   ★ Capital   ◆ Depot   ! Cut Off   ━╋━ Rail", 11, ThemeLib.COL_INK))

	# Bottom-left Zoom & Quick-Jump Theater Bookmarks
	var zoom_row := HBoxContainer.new()
	zoom_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	zoom_row.offset_left = 12
	zoom_row.offset_bottom = -12
	zoom_row.offset_top = -46
	zoom_row.offset_right = 560
	zoom_row.add_theme_constant_override("separation", 6)
	map_overlay.add_child(zoom_row)

	for pair in [["+", 1.2], ["-", 0.84]]:
		var zb := Button.new()
		zb.text = pair[0]
		zb.custom_minimum_size = Vector2(32, 30)
		ThemeLib.style_button(zb, "dark")
		var fac: float = pair[1]
		zb.pressed.connect(func(): map_node.zoom_by(fac))
		zoom_row.add_child(zb)
	var reset_b := Button.new()
	reset_b.text = "Full Plate"
	ThemeLib.style_button(reset_b, "dark")
	reset_b.pressed.connect(func(): map_node.reset_view())
	zoom_row.add_child(reset_b)

	for tjump in [["East", "northern_va", 1.18], ["West", "nashville", 1.15], ["Miss.", "vicksburg", 1.12], ["Coast", "charleston", 1.18]]:
		var jb := Button.new()
		jb.text = tjump[0]
		ThemeLib.style_button(jb, "dark")
		var j_did: String = tjump[1]
		var j_z: float = tjump[2]
		jb.pressed.connect(func():
			audio_node.play_sound("telegraph")
			map_node.focus_district(j_did, j_z)
		)
		zoom_row.add_child(jb)

	# Bottom-center Action Mode Banner (zero overlap with top-left legend!)
	if action_mode != "none":
		var ab := PanelContainer.new()
		ab.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		ab.offset_left = -280
		ab.offset_right = 280
		ab.offset_top = -62
		ab.offset_bottom = -18
		ab.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.56, 0.18, 0.14, 0.96), ThemeLib.COL_BRASS_BRIGHT, 2, 8, 2))
		map_overlay.add_child(ab)
		var ahb := HBoxContainer.new()
		ahb.alignment = BoxContainer.ALIGNMENT_CENTER
		ahb.add_theme_constant_override("separation", 12)
		ab.add_child(ahb)
		var prompt_txt := "INVADE: Click an adjacent enemy district" if action_mode == "invade" else ("TRANSFER: Click an adjacent friendly district" if action_mode == "transfer" else ("PARTISAN RAID: Click an adjacent enemy district" if action_mode == "raid" else ("IRONCLAD RAID: Click an adjacent enemy river or coastal port" if action_mode == "naval" else "SCOUT: Click an adjacent enemy district ($35k)")))
		ahb.add_child(_make_label(prompt_txt, 13, ThemeLib.COL_CREAM))
		var cancel_b := Button.new()
		cancel_b.text = "Cancel (Esc)"
		ThemeLib.style_button(cancel_b, "parchment")
		cancel_b.pressed.connect(func():
			action_mode = "none"
			map_node.action_mode = "none"
			_rebuild_ui()
		)
		ahb.add_child(cancel_b)
	elif toast_text != "":
		var tb_p := PanelContainer.new()
		tb_p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		tb_p.offset_left = -260
		tb_p.offset_right = 260
		tb_p.offset_top = -54
		tb_p.offset_bottom = -16
		tb_p.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.13, 0.09, 0.06, 0.94), ThemeLib.COL_BRASS, 1, 8, 2))
		map_overlay.add_child(tb_p)
		var tl := _make_label(toast_text, 12, ThemeLib.COL_CREAM)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tb_p.add_child(tl)

	# 3. RIGHT WAR LEDGER SIDEBAR (400px)
	_build_war_ledger(body_hb, d)

func _build_war_ledger(parent: Control, d: Dictionary) -> void:
	var pf: String = state["player_faction"]
	var is_friendly: bool = d["owner"] == pf
	var full_intel: bool = is_friendly or int(d["intel_level"]) >= 2

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(ThemeLib.COL_PARCHMENT, ThemeLib.COL_BRASS, 2, 12, 0))
	parent.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	# District Header
	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var d_title := _make_label(d["name"], 17, ThemeLib.COL_INK)
	d_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(d_title)
	var tag := _make_label(" " + String(d["owner"]) + " ", 11, ThemeLib.COL_CREAM)
	var tag_bg := PanelContainer.new()
	tag_bg.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(ThemeLib.COL_UNION if d["owner"] == "USA" else ThemeLib.COL_CONFED, Color.TRANSPARENT, 0, 4, 2))
	tag_bg.add_child(tag)
	hdr.add_child(tag_bg)

	var in_sup: bool = d.get("in_supply", true)
	var depot_tag := " · ◆ DEPOT" if d.get("is_depot", false) else ""
	var army_nm := GDData.get_army_name(d["owner"], d["theater"])
	var sub_txt := "%s · %s%s%s%s" % [d["key_city"], army_nm, (" · ★ CAPITAL" if d["is_capital"] else depot_tag), (" · X RAIL CUT" if d["rail_damaged"] else ""), ("" if in_sup else " · ! CUT OFF")]
	vb.add_child(_make_label(sub_txt, 12, ThemeLib.COL_CONFED if not in_sup else ThemeLib.COL_INK_MUTED))

	# Metrics Grid
	var m_grid := GridContainer.new()
	m_grid.columns = 4
	m_grid.add_theme_constant_override("h_separation", 6)
	vb.add_child(m_grid)
	for pair in [
		["FORT", "Lvl %d" % int(d["fort_level"])],
		["SUPPORT", ("%d%%" % int(d["support"])) if full_intel else "?"],
		["SUPPLIES", (str(int(d["supplies"])) + ("" if in_sup else "!")) if full_intel else "?"],
		["MARKET", "%d%%" % int(d["market_price"])],
	]:
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.87), Color(0.72, 0.62, 0.45), 1, 4, 2))
		var cv := VBoxContainer.new()
		var k_l := _make_label(pair[0], 9, ThemeLib.COL_INK_MUTED)
		k_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var v_l := _make_label(pair[1], 13, ThemeLib.COL_CONFED if (pair[0] == "SUPPLIES" and not in_sup) else ThemeLib.COL_INK)
		v_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(k_l)
		cv.add_child(v_l)
		cell.add_child(cv)
		m_grid.add_child(cell)

	# Tabs (Campaign | Supply | Generals | Log)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	vb.add_child(tab_row)
	for tpair in [["campaign", "Campaign"], ["quartermaster", "Supply"], ["generals", "Generals"], ["log", "Log (%d)" % state["log"].size()]]:
		var tb := Button.new()
		tb.text = tpair[1]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ThemeLib.style_button(tb, "brass" if active_tab == tpair[0] else "parchment")
		var tid: String = tpair[0]
		tb.pressed.connect(func():
			audio_node.play_sound("telegraph")
			active_tab = tid
			_rebuild_ui()
		)
		tab_row.add_child(tb)

	# Scrollable Ledger Body
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	if active_tab == "campaign":
		_fill_campaign_tab(body, d, is_friendly, full_intel)
	elif active_tab == "quartermaster":
		_fill_quartermaster_tab(body, d, is_friendly)
	elif active_tab == "generals":
		_fill_generals_tab(body, d)
	else:
		_fill_log_tab(body)

func _fill_campaign_tab(body: VBoxContainer, d: Dictionary, is_friendly: bool, full_intel: bool) -> void:
	var pf: String = state["player_faction"]
	body.add_child(_make_label("REGIMENTS & STRENGTH (%s)" % (Sim.format_num(Sim.get_total_men(d["forces"])) + " Regulars" if full_intel else "Unconfirmed"), 11, ThemeLib.COL_INK_MUTED))

	if full_intel:
		var fg := GridContainer.new()
		fg.columns = 2
		fg.add_theme_constant_override("h_separation", 6)
		fg.add_theme_constant_override("v_separation", 4)
		body.add_child(fg)
		for pair in [
			["Infantry", Sim.format_num(int(d["forces"]["infantry"]))],
			["Cavalry", Sim.format_num(int(d["forces"]["cavalry"]))],
			["Artillery", "%s (%d guns)" % [Sim.format_num(int(d["forces"]["artillery"])), int(d["forces"]["cannons"])]],
			["Sharpshooters", Sim.format_num(int(d["forces"]["sharpshooters"]))],
			["State Militia", Sim.format_num(int(d["militia"]))],
			["Gunboats", str(int(d["gunboats"]))],
		]:
			var fp := PanelContainer.new()
			fp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fp.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.88), Color(0.75, 0.66, 0.49), 1, 5, 2))
			var fh := HBoxContainer.new()
			var kl := _make_label(pair[0], 12, ThemeLib.COL_INK_MUTED)
			kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fh.add_child(kl)
			fh.add_child(_make_label(pair[1], 12, ThemeLib.COL_INK))
			fp.add_child(fh)
			fg.add_child(fp)
		body.add_child(_make_label("Drill Proficiency: %d/100   ·   Regimental Morale: %d/100" % [int(d["forces"]["training"]), int(d["forces"]["morale"])], 12, ThemeLib.COL_INK))
	else:
		var fog_msg := "Fog of War: Select an adjacent friendly district and dispatch Scout Telegraph ($35k) to lift fog of war."
		body.add_child(_make_label(fog_msg, 12, ThemeLib.COL_INK_MUTED, true))

	if is_friendly:
		var adj_links := Sim.get_adjacent_links(state, d["id"])
		var has_enemy := false
		var has_friend := false
		for l in adj_links:
			if state["districts"][Sim.get_neighbor_id(l, d["id"])]["owner"] == pf:
				has_friend = true
			else:
				has_enemy = true

		body.add_child(_make_label("WAR DEPARTMENT ORDERS", 11, ThemeLib.COL_INK_MUTED))
		var cg := GridContainer.new()
		cg.columns = 2
		cg.add_theme_constant_override("h_separation", 6)
		cg.add_theme_constant_override("v_separation", 6)
		body.add_child(cg)

		var inv_b := Button.new()
		inv_b.text = "March & Invade"
		inv_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inv_b.disabled = not has_enemy
		ThemeLib.style_button(inv_b, "crimson")
		inv_b.pressed.connect(func():
			audio_node.play_sound("telegraph")
			action_mode = "invade"
			map_node.action_mode = "invade"
			_rebuild_ui()
		)
		cg.add_child(inv_b)

		var xf_b := Button.new()
		xf_b.text = "Transfer Corps"
		xf_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		xf_b.disabled = not has_friend
		ThemeLib.style_button(xf_b, "union")
		xf_b.pressed.connect(func():
			audio_node.play_sound("telegraph")
			action_mode = "transfer"
			map_node.action_mode = "transfer"
			_rebuild_ui()
		)
		cg.add_child(xf_b)

		var rd_b := Button.new()
		rd_b.text = "Partisan Raid"
		rd_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rd_b.disabled = not has_enemy
		ThemeLib.style_button(rd_b, "parchment")
		rd_b.pressed.connect(func():
			audio_node.play_sound("telegraph")
			action_mode = "raid"
			map_node.action_mode = "raid"
			_rebuild_ui()
		)
		cg.add_child(rd_b)

		var sc_b := Button.new()
		sc_b.text = "Scout ($35k)"
		sc_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc_b.disabled = not has_enemy
		ThemeLib.style_button(sc_b, "parchment")
		sc_b.pressed.connect(func():
			audio_node.play_sound("telegraph")
			action_mode = "scout"
			map_node.action_mode = "scout"
			_rebuild_ui()
		)
		cg.add_child(sc_b)

		var dr_b := Button.new()
		dr_b.text = "Drill Troops ($45k)"
		dr_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ThemeLib.style_button(dr_b, "parchment")
		dr_b.pressed.connect(func():
			var r := Sim.drill_troops(state, d["id"])
			if r["ok"]:
				audio_node.play_sound("snare")
			_show_toast(r["message"])
		)
		cg.add_child(dr_b)

		var mil_b := Button.new()
		mil_b.text = "Muster Militia (%s)" % Sim.format_num(int(d["militia"]))
		mil_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mil_b.disabled = int(d["militia"]) < 300
		ThemeLib.style_button(mil_b, "parchment")
		mil_b.pressed.connect(func():
			var r := Sim.absorb_militia(state, d["id"])
			if r["ok"]:
				audio_node.play_sound("snare")
			_show_toast(r["message"])
		)
		cg.add_child(mil_b)

		var has_water_enemy := false
		for l in adj_links:
			if l["type"] in ["sea", "river"] and state["districts"][Sim.get_neighbor_id(l, d["id"])]["owner"] != pf:
				has_water_enemy = true
				break
		if int(d["gunboats"]) > 0 or has_water_enemy:
			var nav_b := Button.new()
			nav_b.text = "Ironclad Raid (%d)" % int(d["gunboats"])
			nav_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nav_b.disabled = int(d["gunboats"]) < 1 or not has_water_enemy
			ThemeLib.style_button(nav_b, "union")
			nav_b.pressed.connect(func():
				audio_node.play_sound("steam_whistle")
				action_mode = "naval"
				map_node.action_mode = "naval"
				_rebuild_ui()
			)
			cg.add_child(nav_b)

	# Commanders stationed here (with Procedural Daguerreotype Portraits!)
	var cmds := Sim.get_district_commanders(state, d["id"], d["owner"])
	body.add_child(_make_label("COMMANDERS STATIONED (%s)" % (str(cmds.size()) if full_intel else "?"), 11, ThemeLib.COL_INK_MUTED))
	if full_intel and cmds.size() > 0:
		for c in cmds:
			var cp := PanelContainer.new()
			cp.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.87), Color(0.66, 0.56, 0.38), 1, 7, 2))
			var ch := HBoxContainer.new()
			ch.add_theme_constant_override("separation", 10)
			cp.add_child(ch)

			var portrait: Control = PortraitScript.new(c, Vector2(74, 98))
			ch.add_child(portrait)

			var cv := VBoxContainer.new()
			cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cv.add_theme_constant_override("separation", 2)
			ch.add_child(cv)
			cv.add_child(_make_label("%s %s%s" % [c["rank"], c["name"], (" (ACTED)" if c["acted"] else "")], 13, ThemeLib.COL_INK))
			cv.add_child(_make_label("%s · Fatigue %d%%" % [c["specialty"], int(c["fatigue"])], 11, ThemeLib.COL_INK_MUTED))
			cv.add_child(_make_label("LDR %d  TAC %d  LOG %d  POL %d" % [int(c["leadership"]), int(c["tactics"]), int(c["logistics"]), int(c["politics"])], 11, ThemeLib.COL_INK))
			if String(c.get("trait_name", "")) != "":
				cv.add_child(_make_label("★ %s — %s" % [c["trait_name"], c.get("trait_desc", "")], 10, ThemeLib.COL_CONFED, true))
			var honors_c: Array = c.get("honors", [])
			if honors_c.size() > 0:
				cv.add_child(_make_label("Honors: " + ", ".join(honors_c), 10, ThemeLib.COL_UNION, true))

			if is_friendly:
				var ab := Button.new()
				ab.text = "AI Autonomous: ON (Take Direct)" if c["autonomous"] else "Direct Control (Delegate AI)"
				ThemeLib.style_button(ab, "parchment")
				var cid: String = c["id"]
				ab.pressed.connect(func():
					var r := Sim.toggle_commander_autonomy(state, cid)
					audio_node.play_sound("telegraph")
					_show_toast(r["message"])
				)
				cv.add_child(ab)
			body.add_child(cp)
	elif full_intel:
		body.add_child(_make_label("No senior general stationed here. Garrison led by local colonels.", 12, ThemeLib.COL_INK_MUTED, true))

	body.add_child(_make_label(d["historical_note"], 12, ThemeLib.COL_INK_MUTED, true))

func _fill_quartermaster_tab(body: VBoxContainer, d: Dictionary, is_friendly: bool) -> void:
	if not is_friendly:
		body.add_child(_make_label("Quartermaster procurement is only available in districts under your command.", 12, ThemeLib.COL_INK_MUTED, true))
		return

	var pm: float = float(d["market_price"]) / 100.0
	body.add_child(_make_label("RECRUIT VOLUNTEERS (MARKET INDEX %d%%)" % int(d["market_price"]), 11, ThemeLib.COL_INK_MUTED))
	var rg := GridContainer.new()
	rg.columns = 2
	rg.add_theme_constant_override("h_separation", 6)
	rg.add_theme_constant_override("v_separation", 6)
	body.add_child(rg)
	for pair in [
		["infantry", "Infantry +1k ($%dk)" % int(round(75.0 * pm))],
		["cavalry", "Cavalry +1k ($%dk)" % int(round(115.0 * pm))],
		["artillery", "Artillery +1k ($%dk)" % int(round(120.0 * pm))],
		["sharpshooters", "Sharpshooters +1k ($%dk)" % int(round(105.0 * pm))],
	]:
		var b := Button.new()
		b.text = pair[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ThemeLib.style_button(b, "parchment")
		var br: String = pair[0]
		b.pressed.connect(func():
			var r := Sim.recruit_regiments(state, d["id"], br, 1000)
			if r["ok"]:
				audio_node.play_sound("snare")
			_show_toast(r["message"])
		)
		rg.add_child(b)

	body.add_child(_make_label("ORDNANCE, SUPPLIES & ENGINEERING", 11, ThemeLib.COL_INK_MUTED))
	var og := GridContainer.new()
	og.columns = 2
	og.add_theme_constant_override("h_separation", 6)
	og.add_theme_constant_override("v_separation", 6)
	body.add_child(og)

	for pair in [
		["supplies", "Buy Supplies +220 ($%dk)" % int(round(85.0 * pm)), false],
		["cannons", "Cast Cannons +2 ($%dk)" % int(round(110.0 * pm)), false],
		["gunboats", "Ironclad Gunboat ($%dk)" % int(round(160.0 * pm)), (not d["coastal"] and not d["riverine"])],
	]:
		var b := Button.new()
		b.text = pair[1]
		b.disabled = pair[2]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ThemeLib.style_button(b, "parchment")
		var item_k: String = pair[0]
		b.pressed.connect(func():
			var r := Sim.purchase_materiel(state, d["id"], item_k)
			if r["ok"]:
				audio_node.play_sound("telegraph")
			_show_toast(r["message"])
		)
		og.add_child(b)

	var fort_b := Button.new()
	var fort_cost := 130 + int(d["fort_level"]) * 75
	fort_b.text = "Max Earthworks" if int(d["fort_level"]) >= 3 else "Build Fort Lvl %d ($%dk)" % [int(d["fort_level"]) + 1, fort_cost]
	fort_b.disabled = int(d["fort_level"]) >= 3
	fort_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeLib.style_button(fort_b, "parchment")
	fort_b.pressed.connect(func():
		var r := Sim.fortify_district(state, d["id"])
		if r["ok"]:
			audio_node.play_sound("telegraph")
		_show_toast(r["message"])
	)
	og.add_child(fort_b)

	var par_b := Button.new()
	par_b.text = "Martial Parade ($60k)"
	par_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeLib.style_button(par_b, "parchment")
	par_b.pressed.connect(func():
		var r := Sim.hold_parade(state, d["id"])
		if r["ok"]:
			audio_node.play_sound("bugle")
		_show_toast(r["message"])
	)
	og.add_child(par_b)

	var rep_b := Button.new()
	rep_b.text = "Repair Rails ($55k)" if d["rail_damaged"] else "Railroads Intact"
	rep_b.disabled = not d["rail_damaged"]
	rep_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeLib.style_button(rep_b, "parchment")
	rep_b.pressed.connect(func():
		var r := Sim.repair_railroads(state, d["id"])
		if r["ok"]:
			audio_node.play_sound("telegraph")
		_show_toast(r["message"])
	)
	og.add_child(rep_b)

func _fill_generals_tab(body: VBoxContainer, sel_d: Dictionary) -> void:
	var pf: String = state["player_faction"]
	var friendly_sel: bool = sel_d["owner"] == pf
	var roster: Array = []
	for c in state["commanders"].values():
		if c["faction"] == pf:
			roster.append(c)
	roster.sort_custom(func(a, b):
		if int(a["rank_level"]) != int(b["rank_level"]):
			return int(a["rank_level"]) > int(b["rank_level"])
		return int(a["leadership"]) > int(b["leadership"])
	)

	body.add_child(_make_label("WAR DEPARTMENT GENERAL STAFF (%d OFFICERS)" % roster.size(), 11, ThemeLib.COL_INK_MUTED))
	if friendly_sel:
		body.add_child(_make_label("Selected HQ: %s — dispatch any unacted officer here by rail ($25k) or promote ($120k)." % sel_d["key_city"], 11, ThemeLib.COL_INK_MUTED, true))

	for c in roster:
		var loc_d: Dictionary = state["districts"][c["district_id"]]
		var cp := PanelContainer.new()
		cp.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.87), Color(0.66, 0.56, 0.38), 1, 7, 2))
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 8)
		cp.add_child(ch)

		ch.add_child(PortraitScript.new(c, Vector2(56, 74)))

		var cv := VBoxContainer.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_theme_constant_override("separation", 2)
		ch.add_child(cv)

		var status_s := (" [WOUNDED %dm]" % int(c["wounded_turns"])) if int(c["wounded_turns"]) > 0 else (" (ACTED)" if c["acted"] else (" [AI]" if c["autonomous"] else ""))
		cv.add_child(_make_label("%s %s%s" % [c["rank"], c["name"], status_s], 12, ThemeLib.COL_INK))
		cv.add_child(_make_label("HQ: %s · %s" % [loc_d["key_city"], c["specialty"]], 11, ThemeLib.COL_INK_MUTED))
		cv.add_child(_make_label("LDR %d  TAC %d  LOG %d  POL %d" % [int(c["leadership"]), int(c["tactics"]), int(c["logistics"]), int(c["politics"])], 10, ThemeLib.COL_INK))
		if String(c.get("trait_name", "")) != "":
			cv.add_child(_make_label("★ %s" % c["trait_name"], 10, ThemeLib.COL_CONFED))
		var g_honors: Array = c.get("honors", [])
		if g_honors.size() > 0:
			cv.add_child(_make_label("Honors (%d): %s" % [int(c.get("battles_won", g_honors.size())), ", ".join(g_honors)], 10, ThemeLib.COL_UNION, true))

		var act_row := HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 4)
		cv.add_child(act_row)

		var loc_b := Button.new()
		loc_b.text = "Locate"
		ThemeLib.style_button(loc_b, "parchment")
		var c_did: String = c["district_id"]
		loc_b.pressed.connect(func():
			audio_node.play_sound("telegraph")
			state["selected_district_id"] = c_did
			map_node.focus_district(c_did, 1.32)
			_rebuild_ui()
		)
		act_row.add_child(loc_b)

		if friendly_sel and c["district_id"] != sel_d["id"]:
			var mv_b := Button.new()
			mv_b.text = "To HQ ($25k)"
			mv_b.disabled = c["acted"] or not sel_d.get("in_supply", true)
			ThemeLib.style_button(mv_b, "union")
			var cid_m: String = c["id"]
			var dst_id: String = sel_d["id"]
			mv_b.pressed.connect(func():
				var r := Sim.reassign_commander(state, cid_m, dst_id)
				if r["ok"]:
					audio_node.play_sound("telegraph")
					map_node.set_state(state)
				_show_toast(r["message"])
			)
			act_row.add_child(mv_b)

		if int(c["rank_level"]) < 4:
			var pr_b := Button.new()
			pr_b.text = "Promote ($120k)"
			ThemeLib.style_button(pr_b, "brass")
			var cid_p: String = c["id"]
			pr_b.pressed.connect(func():
				var r := Sim.promote_commander(state, cid_p)
				if r["ok"]:
					audio_node.play_sound("bugle")
				_show_toast(r["message"])
			)
			act_row.add_child(pr_b)

		body.add_child(cp)

func _fill_log_tab(body: VBoxContainer) -> void:
	body.add_child(_make_label("WAR DEPARTMENT TELEGRAPH LEDGER", 11, ThemeLib.COL_INK_MUTED))
	for entry in state["log"]:
		var b := Button.new()
		b.text = "[%s] %s" % [entry["date"], entry["text"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeLib.style_button(b, "parchment")
		var did: String = entry.get("district_id", "")
		if did != "":
			b.pressed.connect(func():
				state["selected_district_id"] = did
				map_node.focus_district(did, 1.4)
				_rebuild_ui()
			)
		body.add_child(b)

func _build_congress_modal() -> void:
	var c: Dictionary = state["pending_congress"]
	var treasury_after: int = int(state["factions"][state["player_faction"]]["treasury"]) + int(c["granted_budget"])

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.07, 0.04, 0.02, 0.78)
	ui_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(720, 0)
	modal.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(ThemeLib.COL_PARCHMENT, Color(0.22, 0.14, 0.08), 3, 24, 3))
	center.add_child(modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	modal.add_child(vb)

	var hdr := _make_label(c["quarter_label"], 22, ThemeLib.COL_INK)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	var pres_row := HBoxContainer.new()
	pres_row.add_theme_constant_override("separation", 16)
	vb.add_child(pres_row)

	var pres_id := "lincoln" if state["player_faction"] == "USA" else "davis"
	var pres_portrait: Control = PortraitScript.new({"id": pres_id}, Vector2(96, 128))
	pres_row.add_child(pres_portrait)

	var pres_vb := VBoxContainer.new()
	pres_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pres_vb.add_theme_constant_override("separation", 6)
	pres_row.add_child(pres_vb)

	pres_vb.add_child(_make_label("Addressing the Floor: " + String(c["speaker"]), 13, ThemeLib.COL_INK_MUTED))
	pres_vb.add_child(_make_label("Approval: %d%%  ·  Vote: %s  ·  Appropriation: +$%dk  ·  Treasury: $%dk" % [int(c["approval"]), ("CONFIDENCE" if c["confidence_passed"] else "CENSURE!"), int(c["granted_budget"]), treasury_after], 13, ThemeLib.COL_UNION if c["confidence_passed"] else ThemeLib.COL_CONFED, true))
	pres_vb.add_child(_make_label(c["commentary"], 14, ThemeLib.COL_INK, true))

	vb.add_child(_make_label("CHAMPION ONE CONGRESSIONAL WAR DIRECTIVE:", 11, ThemeLib.COL_INK_MUTED))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	for opt in c["options"]:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.87), Color(0.54, 0.43, 0.27), 1, 12, 2))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		cv.add_child(_make_label(opt["title"], 14, ThemeLib.COL_INK, true))
		cv.add_child(_make_label(opt["subtitle"], 11, ThemeLib.COL_INK_MUTED, true))
		var eff := _make_label(opt["effect_text"], 12, ThemeLib.COL_INK, true)
		eff.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(eff)
		var btn := Button.new()
		btn.text = ("Enact ($%dk)" % int(opt["cost"])) if int(opt["cost"]) > 0 else "Enact Directive"
		btn.disabled = treasury_after < int(opt["cost"])
		ThemeLib.style_button(btn, "brass")
		var oid: String = opt["id"]
		btn.pressed.connect(func():
			var r := Sim.resolve_congress_session(state, oid)
			audio_node.play_sound("telegraph")
			map_node.set_state(state)
			_pull_next_dispatch()
			_show_toast(r["message"])
		)
		cv.add_child(btn)
		row.add_child(card)

func _build_battle_choice_modal() -> void:
	var b: Dictionary = state["pending_battle"]
	var target: Dictionary = state["districts"][b["target_district_id"]]
	var from: Dictionary = state["districts"][b["from_district_id"]]
	var att_c: Variant = state["commanders"].get(b["attacker_commander_id"], null) if b["attacker_commander_id"] != "" else null
	var def_c: Variant = state["commanders"].get(b["defender_commander_id"], null) if b["defender_commander_id"] != "" else null

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.07, 0.04, 0.02, 0.78)
	ui_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(680, 0)
	modal.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(ThemeLib.COL_PARCHMENT, Color(0.22, 0.14, 0.08), 3, 24, 3))
	center.add_child(modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	modal.add_child(vb)

	var h := _make_label("BATTLE OF %s" % String(target["key_city"]).to_upper(), 24, ThemeLib.COL_CONFED)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(h)
	var sub := _make_label("%s · 3-Day Multi-Phase Engagement · Weather: %s · Earthworks Lvl %d" % [target["name"], b["weather"], int(b["fort_level"])], 13, ThemeLib.COL_INK_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	vb.add_child(cols)

	var att_p := PanelContainer.new()
	att_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	att_p.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.87), ThemeLib.COL_UNION if b["attacker_faction"] == "USA" else ThemeLib.COL_CONFED, 2, 12, 2))
	var ah := HBoxContainer.new()
	ah.add_theme_constant_override("separation", 10)
	att_p.add_child(ah)
	if att_c is Dictionary:
		ah.add_child(PortraitScript.new(att_c, Vector2(84, 112)))
	var av := VBoxContainer.new()
	av.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ah.add_child(av)
	av.add_child(_make_label("ATTACKING: " + GDData.get_faction_short(b["attacker_faction"]).to_upper(), 13, ThemeLib.COL_UNION if b["attacker_faction"] == "USA" else ThemeLib.COL_CONFED))
	av.add_child(_make_label("Commander: " + (("%s %s" % [att_c["rank"], att_c["name"]]) if att_c is Dictionary else "Field Officers"), 12, ThemeLib.COL_INK, true))
	if att_c is Dictionary and String(att_c.get("trait_name", "")) != "":
		av.add_child(_make_label("★ %s" % att_c["trait_name"], 11, ThemeLib.COL_CONFED))
	av.add_child(_make_label("From: " + String(from["name"]), 12, ThemeLib.COL_INK, true))
	av.add_child(_make_label("Troops: %s (%d batteries)" % [Sim.format_num(Sim.get_total_men(b["attacker_forces"])), int(b["attacker_forces"]["cannons"])], 12, ThemeLib.COL_INK))
	if int(b["reinforcement_men"]) > 0:
		av.add_child(_make_label("Day-2 Flank Corps: +%s men" % Sim.format_num(int(b["reinforcement_men"])), 12, ThemeLib.COL_INK_MUTED))
	if int(b["naval_support_attacker"]) > 0:
		av.add_child(_make_label("Gunboat Support: %d ironclads" % int(b["naval_support_attacker"]), 12, ThemeLib.COL_INK_MUTED))
	cols.add_child(att_p)

	var def_p := PanelContainer.new()
	def_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	def_p.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.87), ThemeLib.COL_UNION if b["defender_faction"] == "USA" else ThemeLib.COL_CONFED, 2, 12, 2))
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 10)
	def_p.add_child(dh)
	if def_c is Dictionary:
		dh.add_child(PortraitScript.new(def_c, Vector2(84, 112)))
	var dv := VBoxContainer.new()
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dv)
	dv.add_child(_make_label("DEFENDING: " + GDData.get_faction_short(b["defender_faction"]).to_upper(), 13, ThemeLib.COL_UNION if b["defender_faction"] == "USA" else ThemeLib.COL_CONFED))
	dv.add_child(_make_label("Commander: " + (("%s %s" % [def_c["rank"], def_c["name"]]) if def_c is Dictionary else "Garrison Officers"), 12, ThemeLib.COL_INK, true))
	if def_c is Dictionary and String(def_c.get("trait_name", "")) != "":
		dv.add_child(_make_label("★ %s" % def_c["trait_name"], 11, ThemeLib.COL_CONFED))
	dv.add_child(_make_label("Regulars: %s (%d batteries)" % [Sim.format_num(Sim.get_total_men(b["defender_forces"])), int(b["defender_forces"]["cannons"])], 12, ThemeLib.COL_INK))
	dv.add_child(_make_label("State Militia: %s" % Sim.format_num(int(b["defender_militia"])), 12, ThemeLib.COL_INK))
	cols.add_child(def_p)

	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 12)
	vb.add_child(brow)

	var tac_b := Button.new()
	tac_b.text = "Take Direct Tactical Command"
	ThemeLib.style_button(tac_b, "crimson")
	tac_b.pressed.connect(func():
		audio_node.play_sound("bugle")
		active_tactical = Tac.create_tactical_battle(state, b)
		gunboat_targeting = false
		_rebuild_ui()
	)
	brow.add_child(tac_b)

	var del_b := Button.new()
	del_b.text = "Delegate to Field Commander (Auto-Resolve)"
	ThemeLib.style_button(del_b, "parchment")
	del_b.pressed.connect(func():
		audio_node.play_sound("cannon")
		var summary := Sim.auto_resolve_battle(state, b)
		_finish_battle(summary)
	)
	brow.add_child(del_b)

func _build_tactical_screen() -> void:
	var tb := active_tactical
	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vb.mouse_filter = Control.MOUSE_FILTER_STOP
	root_vb.add_theme_constant_override("separation", 0)
	ui_root.add_child(root_vb)

	# Tactical Top Bar (Multi-Day + Phase of Day)
	var top := PanelContainer.new()
	top.custom_minimum_size = Vector2(0, 52)
	top.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(ThemeLib.COL_MAHOGANY, ThemeLib.COL_BRASS, 2, 8, 0))
	root_vb.add_child(top)
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 12)
	top.add_child(thb)
	thb.add_child(_make_label("BATTLE OF %s" % String(tb["target_city"]).to_upper(), 16, ThemeLib.COL_BRASS_BRIGHT))
	thb.add_child(_make_label("Day %d/%d · %s (%s)" % [mini(int(tb.get("day", 1)), int(tb.get("max_days", 3))), int(tb.get("max_days", 3)), String(tb.get("day_phase", "Morning")), tb["weather"]], 13, ThemeLib.COL_CREAM))
	thb.add_child(_make_label("%s Turn" % GDData.get_faction_short(tb["active_faction"]), 13, Color(0.65, 0.82, 0.96) if tb["active_faction"] == "USA" else Color(0.95, 0.68, 0.60)))

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)

	var p_naval: int = int(tb["battle"]["naval_support_attacker"]) if tb["player_faction"] == tb["battle"]["attacker_faction"] else int(tb["battle"]["naval_support_defender"])
	if p_naval > 0:
		var gb := Button.new()
		gb.text = "Cancel Gunboat" if gunboat_targeting else "Gunboat Barrage (%d)" % p_naval
		gb.disabled = tb["gunboat_used_this_turn"] or tb["finished"]
		ThemeLib.style_button(gb, "union")
		gb.pressed.connect(func():
			gunboat_targeting = not gunboat_targeting
			if _battle_map_view != null:
				_battle_map_view.gunboat_targeting = gunboat_targeting
			_rebuild_ui()
		)
		thb.add_child(gb)

	var end_p := Button.new()
	end_p.text = "End %s Phase ▶" % String(tb.get("day_phase", "Battle"))
	end_p.disabled = tb["finished"]
	ThemeLib.style_button(end_p, "brass")
	end_p.pressed.connect(func():
		audio_node.play_sound("snare")
		gunboat_targeting = false
		tb["active_cutin"] = null
		Tac.end_phase(tb)
		_rebuild_ui()
	)
	thb.add_child(end_p)

	var auto_b := Button.new()
	auto_b.text = "Return to Seat of War" if tb["finished"] else "Delegate Remaining"
	ThemeLib.style_button(auto_b, "dark")
	auto_b.pressed.connect(func():
		if not tb["finished"]:
			var safety := 0
			while not tb["finished"] and safety < 28:
				safety += 1
				if tb["active_faction"] == tb["player_faction"]:
					tb["player_faction"] = "CSA" if tb["player_faction"] == "USA" else "USA"
					Tac.end_phase(tb)
					tb["player_faction"] = state["player_faction"]
				else:
					Tac.end_phase(tb)
			if not tb["finished"]:
				tb["finished"] = true
				tb["winner"] = tb["battle"]["defender_faction"]
			audio_node.play_sound("cannon")
		_finish_battle(Tac.build_summary(tb))
	)
	thb.add_child(auto_b)

	# Tactical Body: Real LOC Battlefield Canvas + Right Field Ledger
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 0)
	root_vb.add_child(hb)

	var bview: Control = BattleMapScript.new()
	bview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bview.set_battle(tb)
	bview.gunboat_targeting = gunboat_targeting
	bview.hex_clicked.connect(_on_tactical_hex_clicked)
	hb.add_child(bview)
	_battle_map_view = bview

	var side := PanelContainer.new()
	side.custom_minimum_size = Vector2(360, 0)
	side.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(ThemeLib.COL_PARCHMENT, ThemeLib.COL_BRASS, 2, 12, 0))
	hb.add_child(side)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 7)
	side.add_child(svb)

	# Commanding Generals Duel Header
	var att_cmd_t: Variant = tb.get("attacker_commander", null)
	var def_cmd_t: Variant = tb.get("defender_commander", null)
	if att_cmd_t is Dictionary or def_cmd_t is Dictionary:
		svb.add_child(_make_label("FIELD COMMANDERS", 10, ThemeLib.COL_INK_MUTED))
		var cmd_row := HBoxContainer.new()
		cmd_row.add_theme_constant_override("separation", 6)
		svb.add_child(cmd_row)
		for pair in [[att_cmd_t, tb["battle"]["attacker_faction"]], [def_cmd_t, tb["battle"]["defender_faction"]]]:
			var c_obj: Variant = pair[0]
			if c_obj is Dictionary:
				var cp := PanelContainer.new()
				cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				cp.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.87), ThemeLib.COL_UNION if pair[1] == "USA" else ThemeLib.COL_CONFED, 1, 5, 2))
				var ch := HBoxContainer.new()
				ch.add_theme_constant_override("separation", 6)
				cp.add_child(ch)
				ch.add_child(PortraitScript.new(c_obj, Vector2(46, 62)))
				var cv := VBoxContainer.new()
				cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ch.add_child(cv)
				cv.add_child(_make_label(c_obj["short_name"], 12, ThemeLib.COL_INK))
				cv.add_child(_make_label("TAC %d · LDR %d" % [int(c_obj["tactics"]), int(c_obj["leadership"])], 10, ThemeLib.COL_INK_MUTED))
				if String(c_obj.get("trait_name", "")) != "":
					cv.add_child(_make_label("★ %s" % c_obj["trait_name"], 9, ThemeLib.COL_CONFED, true))
				cmd_row.add_child(cp)

	# Commander Cut-In Order Button (Once per Battle Day!)
	var pf_t: String = tb["player_faction"]
	var order_preview := Tac.get_commander_order_preview(tb, pf_t)
	var order_used: bool = tb.get("order_used_today", {}).get(pf_t, false)
	var order_btn := Button.new()
	order_btn.text = ("★ Order Used Today (Resets Nightfall)" if order_used else "★ Commander Order: %s" % order_preview["title"])
	order_btn.disabled = order_used or tb["finished"] or tb["active_faction"] != pf_t
	ThemeLib.style_button(order_btn, "brass" if not order_used else "parchment")
	order_btn.pressed.connect(func():
		var r := Tac.activate_commander_order(tb, pf_t)
		if r["ok"]:
			audio_node.play_sound("bugle")
		_rebuild_ui()
	)
	svb.add_child(order_btn)

	svb.add_child(_make_label("SELECTED REGIMENT & FORMATION", 10, ThemeLib.COL_INK_MUTED))
	var sel: Variant = Tac.find_unit(tb, tb.get("selected_unit_id", ""))
	if sel is Dictionary and not sel["routed"]:
		var form_name: String = Tac.FORMATION_LABEL.get(sel.get("formation", "line"), "Line")
		svb.add_child(_make_label("%s (%s · %s)" % [sel["name"], sel["faction"], form_name], 13, ThemeLib.COL_INK))
		svb.add_child(_make_label("Men: %s  ·  Morale: %d%%  ·  %s / %s" % [Sim.format_num(int(sel["men"])), int(sel["morale"]), ("Moved" if sel["moved"] else "Ready"), ("Fired" if sel["acted"] else "Loaded")], 11, ThemeLib.COL_INK_MUTED))

		if sel["faction"] == pf_t and not tb["finished"]:
			var f_row := HBoxContainer.new()
			f_row.add_theme_constant_override("separation", 4)
			svb.add_child(f_row)
			for fpair in [["line", "Line"], ["column", "Column"], ["skirmish", "Skirmish"], ["entrenched", "Entrench"]]:
				var fb := Button.new()
				fb.text = fpair[1]
				fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var is_cur: bool = sel.get("formation", "line") == fpair[0]
				fb.disabled = sel["acted"] or (sel["branch"] == "artillery" and fpair[0] == "skirmish")
				ThemeLib.style_button(fb, "brass" if is_cur else "parchment")
				var fkey: String = fpair[0]
				fb.pressed.connect(func():
					var r := Tac.set_unit_formation(tb, sel["id"], fkey)
					if r["ok"]:
						audio_node.play_sound("snare")
					_rebuild_ui()
				)
				f_row.add_child(fb)
	else:
		svb.add_child(_make_label("Click a friendly brigade to move (blue) or fire (red). Column marches faster; Skirmish shields in woods; Entrench fortifies.", 11, ThemeLib.COL_INK_MUTED, true))

	if tb["finished"]:
		var win_btn := Button.new()
		win_btn.text = "Conclude Battle (%s Victory) ▶" % GDData.get_faction_short(tb["winner"])
		ThemeLib.style_button(win_btn, "brass")
		win_btn.pressed.connect(func(): _finish_battle(Tac.build_summary(tb)))
		svb.add_child(win_btn)

	svb.add_child(_make_label("FIELD TELEGRAPH LOG", 10, ThemeLib.COL_INK_MUTED))
	var lscroll := ScrollContainer.new()
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svb.add_child(lscroll)
	var lvb := VBoxContainer.new()
	lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvb.add_theme_constant_override("separation", 4)
	lscroll.add_child(lvb)
	for i in range(mini(16, tb["log"].size())):
		var lp := PanelContainer.new()
		lp.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.87), Color(0.75, 0.66, 0.50), 1, 5, 2))
		lp.add_child(_make_label(tb["log"][i], 11, ThemeLib.COL_INK, true))
		lvb.add_child(lp)

	# Valkyria Chronicles-style Sepia Commander Cut-In Banner Overlay
	if tb.get("active_cutin", null) is Dictionary:
		_build_commander_cutin_overlay(tb)
	elif tb.get("nightfall_banner", null) is Dictionary:
		_build_nightfall_overlay(tb)

func _build_commander_cutin_overlay(tb: Dictionary) -> void:
	var cutin: Dictionary = tb["active_cutin"]
	var is_usa: bool = cutin["faction"] == "USA"
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.06, 0.04, 0.02, 0.52)
	ui_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)

	var banner := PanelContainer.new()
	banner.custom_minimum_size = Vector2(740, 0)
	var accent := ThemeLib.COL_UNION if is_usa else ThemeLib.COL_CONFED
	banner.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.96, 0.91, 0.79, 0.98), accent, 4, 22, 3))
	center.add_child(banner)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	banner.add_child(hb)

	var cmd_dict: Variant = cutin.get("commander", null)
	if cmd_dict is Dictionary:
		hb.add_child(PortraitScript.new(cmd_dict, Vector2(126, 168)))

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	hb.add_child(vb)

	vb.add_child(_make_label("FIELD COMMANDER CUT-IN ORDER · %s" % GDData.get_faction_short(cutin["faction"]).to_upper(), 11, accent))
	vb.add_child(_make_label(String(cutin["title"]).to_upper(), 28, ThemeLib.COL_INK))
	vb.add_child(_make_label("— %s" % cutin["commander_name"], 13, ThemeLib.COL_INK_MUTED))
	vb.add_child(_make_label("\"%s\"" % cutin["quote"], 14, ThemeLib.COL_INK, true))

	var eff_p := PanelContainer.new()
	eff_p.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.86, 0.77, 0.58, 0.55), ThemeLib.COL_BRASS, 1, 8, 2))
	eff_p.add_child(_make_label("Tactical Effect: " + String(cutin["effect"]), 13, ThemeLib.COL_INK, true))
	vb.add_child(eff_p)

	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(brow)
	var ok_b := Button.new()
	ok_b.text = "Execute Order on the Field ▶"
	ThemeLib.style_button(ok_b, "brass")
	ok_b.pressed.connect(func():
		tb["active_cutin"] = null
		_rebuild_ui()
	)
	brow.add_child(ok_b)

func _build_nightfall_overlay(tb: Dictionary) -> void:
	var nf: Dictionary = tb["nightfall_banner"]
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.02, 0.70)
	ui_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(600, 0)
	card.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.14, 0.10, 0.07, 0.97), ThemeLib.COL_BRASS, 3, 24, 3))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var t := _make_label(nf["title"], 22, ThemeLib.COL_BRASS_BRIGHT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var body_l := _make_label(nf["body"], 14, ThemeLib.COL_CREAM, true)
	body_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(body_l)

	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(brow)
	var cont := Button.new()
	cont.text = "Sound Reveille — Begin Day %d ▶" % int(nf["day"])
	ThemeLib.style_button(cont, "brass")
	cont.pressed.connect(func():
		audio_node.play_sound("bugle")
		tb["nightfall_banner"] = null
		_rebuild_ui()
	)
	brow.add_child(cont)

func _on_tactical_hex_clicked(col: int, row: int) -> void:
	var tb := active_tactical
	if tb.is_empty() or tb["finished"] or tb["active_faction"] != tb["player_faction"]:
		return
	var clicked: Variant = Tac.get_unit_at(tb, col, row)

	if gunboat_targeting:
		if clicked is Dictionary and clicked["faction"] != tb["player_faction"]:
			if Tac.fire_gunboat_barrage(tb, clicked["id"]):
				audio_node.play_sound("cannon")
				gunboat_targeting = false
				_rebuild_ui()
		return

	if clicked is Dictionary and clicked["faction"] == tb["player_faction"]:
		audio_node.play_sound("telegraph")
		tb["selected_unit_id"] = clicked["id"]
		_rebuild_ui()
		return

	var sel: Variant = Tac.find_unit(tb, tb.get("selected_unit_id", ""))
	if not (sel is Dictionary) or sel["routed"] or sel["faction"] != tb["player_faction"]:
		return

	if clicked is Dictionary and clicked["faction"] != tb["player_faction"]:
		if Tac.get_attackable_unit_ids(tb, sel).has(clicked["id"]):
			if Tac.attack_unit(tb, sel["id"], clicked["id"]):
				audio_node.play_sound("cannon" if sel["branch"] == "artillery" else "volley")
				_rebuild_ui()
		return

	if clicked == null and Tac.get_reachable_hexes(tb, sel).has("%d,%d" % [col, row]):
		if Tac.move_unit(tb, sel["id"], col, row):
			audio_node.play_sound("snare")
			_rebuild_ui()

func _build_gameover_modal() -> void:
	var player_won: bool = state["winner"] == state["player_faction"]
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.07, 0.04, 0.02, 0.80)
	ui_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(560, 0)
	modal.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(ThemeLib.COL_PARCHMENT, ThemeLib.COL_BRASS, 3, 28, 3))
	center.add_child(modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	modal.add_child(vb)

	var t := _make_label("VICTORY IN THE SEAT OF WAR" if player_won else "CAMPAIGN CONCLUDED", 24, ThemeLib.COL_UNION if player_won else ThemeLib.COL_CONFED)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)

	var r := _make_label(state["victory_reason"], 14, ThemeLib.COL_INK, true)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(r)

	var pf: String = state["player_faction"]
	var fs: Dictionary = state["factions"][pf]
	var stats := _make_label("Battles Won: %d  ·  Casualties: %s  ·  Months Fought: %d" % [int(fs["battles_won"]), Sim.format_num(int(fs["total_casualties"])), int(state["turn"])], 13, ThemeLib.COL_INK_MUTED)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(stats)

	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 10)
	vb.add_child(brow)

	var rep := Button.new()
	rep.text = "Watch War Chronicle Replay ▶"
	ThemeLib.style_button(rep, "union")
	rep.pressed.connect(func(): _open_chronicle(true))
	brow.add_child(rep)

	var ret := Button.new()
	ret.text = "Return to Title Plate"
	ThemeLib.style_button(ret, "brass")
	ret.pressed.connect(func():
		on_title_screen = true
		map_node.title_mode = true
		_rebuild_ui()
	)
	brow.add_child(ret)

func _build_naval_screen() -> void:
	var nb := active_naval
	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vb.mouse_filter = Control.MOUSE_FILTER_STOP
	root_vb.add_theme_constant_override("separation", 0)
	ui_root.add_child(root_vb)

	# Naval Engagement Top Bar
	var top := PanelContainer.new()
	top.custom_minimum_size = Vector2(0, 52)
	top.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(ThemeLib.COL_MAHOGANY, ThemeLib.COL_BRASS, 2, 8, 0))
	root_vb.add_child(top)
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 12)
	top.add_child(thb)
	thb.add_child(_make_label("IRONCLAD ACTION — %s" % String(nb["target_city"]).to_upper(), 16, ThemeLib.COL_BRASS_BRIGHT))
	thb.add_child(_make_label("Turn %d / %d" % [mini(int(nb["turn"]), int(nb["max_turns"])), int(nb["max_turns"])], 13, ThemeLib.COL_CREAM))
	thb.add_child(_make_label("%s Squadron Turn" % GDData.get_faction_short(nb["active_faction"]), 13, Color(0.65, 0.82, 0.96) if nb["active_faction"] == "USA" else Color(0.95, 0.68, 0.60)))

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)

	var end_n := Button.new()
	end_n.text = "End Naval Phase ▶"
	end_n.disabled = nb["finished"]
	ThemeLib.style_button(end_n, "brass")
	end_n.pressed.connect(func():
		audio_node.play_sound("steam_whistle")
		ram_mode = false
		nb["active_cutin"] = null
		Naval.end_naval_phase(nb)
		_rebuild_ui()
	)
	thb.add_child(end_n)

	var done_n := Button.new()
	done_n.text = "Return to Seat of War" if nb["finished"] else "Auto-Resolve Action"
	ThemeLib.style_button(done_n, "dark")
	done_n.pressed.connect(func():
		if not nb["finished"]:
			var safety := 0
			while not nb["finished"] and safety < 24:
				safety += 1
				if nb["active_faction"] == nb["player_faction"]:
					nb["player_faction"] = "CSA" if nb["player_faction"] == "USA" else "USA"
					Naval.end_naval_phase(nb)
					nb["player_faction"] = state["player_faction"]
				else:
					Naval.end_naval_phase(nb)
			if not nb["finished"]:
				nb["finished"] = true
				nb["winner"] = nb["defender_faction"]
			audio_node.play_sound("cannon")
		_finish_naval_battle()
	)
	thb.add_child(done_n)

	# Body: LOC Harbor/River Chart + Right Squadron Ledger
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 0)
	root_vb.add_child(hb)

	var nview: Control = NavalMapScript.new()
	nview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nview.set_naval_battle(nb)
	nview.water_hex_clicked.connect(_on_naval_hex_clicked)
	hb.add_child(nview)
	_naval_map_view = nview

	var side := PanelContainer.new()
	side.custom_minimum_size = Vector2(360, 0)
	side.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(ThemeLib.COL_PARCHMENT, ThemeLib.COL_BRASS, 2, 12, 0))
	hb.add_child(side)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 8)
	side.add_child(svb)

	var pf_n: String = nb["player_faction"]
	var ord_used: bool = nb["order_used"].get(pf_n, false)
	var ord_btn := Button.new()
	ord_btn.text = "★ Naval Order Issued" if ord_used else ("★ Damn the Torpedoes!" if pf_n == "USA" else "★ Hot Shot & Iron Rams!")
	ord_btn.disabled = ord_used or nb["finished"] or nb["active_faction"] != pf_n
	ThemeLib.style_button(ord_btn, "brass" if not ord_used else "parchment")
	ord_btn.pressed.connect(func():
		var r := Naval.activate_naval_order(nb, pf_n)
		if r["ok"]:
			audio_node.play_sound("steam_whistle")
		_rebuild_ui()
	)
	svb.add_child(ord_btn)

	svb.add_child(_make_label("SELECTED IRONCLAD / BATTERY", 10, ThemeLib.COL_INK_MUTED))
	var sel: Variant = Naval.find_ship(nb, nb.get("selected_ship_id", ""))
	if sel is Dictionary and not sel["sunk"]:
		svb.add_child(_make_label("%s (%s)" % [sel["name"], String(sel["ship_class"]).to_upper()], 14, ThemeLib.COL_INK))
		svb.add_child(_make_label("Hull: %d/%d  ·  Armor: %d  ·  Guns: %d (Rng %d)" % [int(sel["hp"]), int(sel["max_hp"]), int(sel["armor"]), int(sel["firepower"]), int(sel["range"])], 12, ThemeLib.COL_INK))
		svb.add_child(_make_label("Steam: %s  ·  Broadsides: %s" % [("Steamed" if sel["moved"] else "Full Steam"), ("Fired" if sel["acted"] else "Loaded")], 11, ThemeLib.COL_INK_MUTED))
		if sel["faction"] == pf_n and not sel["is_fort"] and not sel["acted"] and not nb["finished"]:
			var ram_b := Button.new()
			ram_b.text = "Cancel Iron Ram (Click Adjacent Ship)" if ram_mode else "Iron Prow Ram (Adjacent Enemy)"
			ThemeLib.style_button(ram_b, "crimson" if ram_mode else "parchment")
			ram_b.pressed.connect(func():
				ram_mode = not ram_mode
				_rebuild_ui()
			)
			svb.add_child(ram_b)
	else:
		svb.add_child(_make_label("Click a friendly ironclad to steam through blue hexes or shell red-ringed enemy vessels & water batteries.", 12, ThemeLib.COL_INK_MUTED, true))

	if nb["finished"]:
		var win_b := Button.new()
		win_b.text = "Conclude Action (%s Victory) ▶" % GDData.get_faction_short(nb["winner"])
		ThemeLib.style_button(win_b, "brass")
		win_b.pressed.connect(_finish_naval_battle)
		svb.add_child(win_b)

	svb.add_child(_make_label("SQUADRON SIGNAL LOG", 10, ThemeLib.COL_INK_MUTED))
	var lscroll := ScrollContainer.new()
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svb.add_child(lscroll)
	var lvb := VBoxContainer.new()
	lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvb.add_theme_constant_override("separation", 4)
	lscroll.add_child(lvb)
	for i in range(mini(14, nb["log"].size())):
		var lp := PanelContainer.new()
		lp.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.98, 0.95, 0.87), Color(0.75, 0.66, 0.50), 1, 5, 2))
		lp.add_child(_make_label(nb["log"][i], 11, ThemeLib.COL_INK, true))
		lvb.add_child(lp)

	if nb.get("active_cutin", null) is Dictionary:
		_build_commander_cutin_overlay(nb)

func _on_naval_hex_clicked(col: int, row: int) -> void:
	var nb := active_naval
	if nb.is_empty() or nb["finished"] or nb["active_faction"] != nb["player_faction"]:
		return
	var clicked: Variant = Naval.get_ship_at(nb, col, row)
	if clicked is Dictionary and clicked["faction"] == nb["player_faction"]:
		audio_node.play_sound("telegraph")
		nb["selected_ship_id"] = clicked["id"]
		ram_mode = false
		_rebuild_ui()
		return
	var sel: Variant = Naval.find_ship(nb, nb.get("selected_ship_id", ""))
	if not (sel is Dictionary) or sel["sunk"] or sel["faction"] != nb["player_faction"]:
		return
	if clicked is Dictionary and clicked["faction"] != nb["player_faction"]:
		if Naval.fire_broadside(nb, sel["id"], clicked["id"], ram_mode):
			audio_node.play_sound("iron_ram" if ram_mode else "cannon")
			ram_mode = false
			_rebuild_ui()
		return
	if clicked == null and Naval.move_ship(nb, sel["id"], col, row):
		audio_node.play_sound("steam_whistle")
		ram_mode = false
		_rebuild_ui()

func _build_chronicle_overlay() -> void:
	var frames: Array = state.get("chronicle", [])
	if frames.is_empty():
		_close_chronicle()
		return
	chronicle_index = clampi(chronicle_index, 0, frames.size() - 1)
	var fr: Dictionary = frames[chronicle_index]

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 0)
	ui_root.add_child(vb)

	# Top Cinema Letterbox Bar
	var top := PanelContainer.new()
	top.custom_minimum_size = Vector2(0, 52)
	top.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.06, 0.04, 0.025, 0.94), ThemeLib.COL_BRASS, 1, 12, 0))
	vb.add_child(top)
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 14)
	top.add_child(thb)
	thb.add_child(_make_label("KEN BURNS WAR CHRONICLE · ANIMATED CAMPAIGN TIMELINE", 12, ThemeLib.COL_BRASS_BRIGHT))
	thb.add_child(_make_label("Entry %d / %d" % [chronicle_index + 1, frames.size()], 12, ThemeLib.COL_CREAM))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_make_label(String(fr["date"]).to_upper(), 15, ThemeLib.COL_BRASS_BRIGHT))
	var close_b := Button.new()
	close_b.text = "Close Chronicle ✕"
	ThemeLib.style_button(close_b, "dark")
	close_b.pressed.connect(_close_chronicle)
	thb.add_child(close_b)

	# Transparent map stage
	var mid := Control.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(mid)

	# Bottom Documentary Timeline Control Deck
	var bot := PanelContainer.new()
	bot.custom_minimum_size = Vector2(0, 118)
	bot.add_theme_stylebox_override("panel", ThemeLib.make_panel_style(Color(0.08, 0.055, 0.035, 0.96), ThemeLib.COL_BRASS, 2, 14, 0))
	vb.add_child(bot)

	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 8)
	bot.add_child(bvb)

	var headline_l := _make_label("%s — %s" % [fr["date"], fr["headline"]], 15, ThemeLib.COL_CREAM, true)
	headline_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bvb.add_child(headline_l)

	var metrics := _make_label("Union: %d Districts (Cas. %s)   ·   Confederacy: %d Districts (Cas. %s)   ·   Blockade: %d%%   ·   Recognition: %d%%" % [
		int(fr["usa_count"]), Sim.format_num(int(fr["usa_cas"])),
		int(fr["csa_count"]), Sim.format_num(int(fr["csa_cas"])),
		int(fr["blockade"]), int(fr["recognition"])
	], 12, ThemeLib.COL_BRASS_BRIGHT)
	metrics.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bvb.add_child(metrics)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl_row.add_theme_constant_override("separation", 10)
	bvb.add_child(ctrl_row)

	var prev_b := Button.new()
	prev_b.text = "◀ Previous Month"
	prev_b.disabled = chronicle_index <= 0
	ThemeLib.style_button(prev_b, "dark")
	prev_b.pressed.connect(func():
		chronicle_playing = false
		chronicle_index = maxi(0, chronicle_index - 1)
		_apply_chronicle_frame()
		audio_node.play_sound("telegraph")
		_rebuild_ui()
	)
	ctrl_row.add_child(prev_b)

	var play_b := Button.new()
	play_b.text = "❚❚ Pause Timeline" if chronicle_playing else "▶ Play Chronicle"
	ThemeLib.style_button(play_b, "brass")
	play_b.pressed.connect(func():
		if not chronicle_playing and chronicle_index >= frames.size() - 1:
			chronicle_index = 0
			_apply_chronicle_frame()
		chronicle_playing = not chronicle_playing
		chronicle_next_ms = Time.get_ticks_msec() + 1400
		audio_node.play_sound("parlor_banjo")
		_rebuild_ui()
	)
	ctrl_row.add_child(play_b)

	var next_b := Button.new()
	next_b.text = "Next Month ▶"
	next_b.disabled = chronicle_index >= frames.size() - 1
	ThemeLib.style_button(next_b, "dark")
	next_b.pressed.connect(func():
		chronicle_playing = false
		chronicle_index = mini(frames.size() - 1, chronicle_index + 1)
		_apply_chronicle_frame()
		audio_node.play_sound("telegraph")
		_rebuild_ui()
	)
	ctrl_row.add_child(next_b)


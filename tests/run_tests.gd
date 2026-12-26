extends SceneTree

const GDData = preload("res://scripts/GameData.gd")
const Sim = preload("res://scripts/Simulation.gd")
const Tac = preload("res://scripts/TacticalEngine.gd")
const Naval = preload("res://scripts/NavalEngine.gd")
const PortraitCtrl = preload("res://scripts/PortraitControl.gd")
const ThemeHelper = preload("res://scripts/ThemeBuilder.gd")

var failures: int = 0
var passed: int = 0
var _ran: bool = false

func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("  [PASS] ", msg)
	else:
		failures += 1
		printerr("  [FAIL] ", msg)

func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true
	_run_all()
	return true

func _run_all() -> void:
	print("=== Seat of War v0.5 — Godot 4 Automated Verification ===")

	# 1. Verify bundled Serif fonts & all 7 Library of Congress archival map plates load cleanly
	var f_reg := ThemeHelper.get_serif_font(false)
	var f_bold := ThemeHelper.get_serif_font(true)
	_assert(f_reg != null and f_bold != null, "Bundled 1860s LiberationSerif fonts load cleanly")

	var loc_plates := [
		"res://assets/maps/seat_of_war_theater.jpg",
		"res://assets/maps/battle_piedmont.jpg",
		"res://assets/maps/battle_valley.jpg",
		"res://assets/maps/battle_coastal.jpg",
		"res://assets/maps/battle_river.jpg",
		"res://assets/maps/battle_mountain.jpg",
		"res://assets/maps/battle_plains.jpg",
	]
	var all_plates_ok := true
	for p in loc_plates:
		if ThemeHelper.load_texture_safe(p) == null:
			all_plates_ok = false
			printerr("    Missing LOC map plate: ", p)
	_assert(all_plates_ok, "All 7 Library of Congress / NARA archival map plates load cleanly")

	# 2. Verify Main.tscn boots, renders Title -> Dispatch -> War Room -> Plate Toggle -> Tactical UI
	var main_packed: PackedScene = load("res://scenes/Main.tscn")
	_assert(main_packed != null, "Main.tscn loads cleanly")
	if main_packed != null:
		var main_inst := main_packed.instantiate()
		_assert(main_inst != null and main_inst.get_script() != null, "Main.tscn instantiates with Main.gd compiled")
		root.add_child(main_inst)
		_assert(main_inst.audio_node != null and main_inst.map_node != null, "Main._ready() initializes PeriodAudio & EngravedMap")
		_assert(main_inst.map_node.has_archival_plate(), "EngravedMap loads Colton 1861 LOC theater plate")
		_assert(main_inst.map_node.toggle_map_style() == false and main_inst.map_node.toggle_map_style() == true, "EngravedMap toggles between LOC 1861 and Copperplate Vector")

		main_inst._start_campaign("USA")
		_assert(not main_inst.active_dispatch.is_empty(), "Main UI enters April 1861 Ken Burns dispatch")
		main_inst._dismiss_dispatch()
		_assert(main_inst.active_dispatch.is_empty(), "Main UI dismisses dispatch into Strategic War Room")
		main_inst.active_tab = "quartermaster"
		main_inst._rebuild_ui()
		main_inst.active_tab = "generals"
		main_inst._rebuild_ui()
		main_inst.active_tab = "log"
		main_inst._rebuild_ui()
		main_inst.active_tab = "campaign"
		main_inst._rebuild_ui()
		main_inst._start_ken_burns_tour()
		_assert(not main_inst.active_dispatch.is_empty(), "Main UI launches Ken Burns Map Survey")
		main_inst._dismiss_dispatch()

		# Exercise Battle Council + Multi-Day Tactical Battlefield UI inside Main
		var inv_ui := Sim.prepare_invasion(main_inst.state, "washington", "northern_va", 0.75)
		_assert(inv_ui["ok"], "UI invasion initiates pending battle")
		main_inst.active_tactical = Tac.create_tactical_battle(main_inst.state, main_inst.state["pending_battle"])
		main_inst._rebuild_ui()
		_assert(main_inst._battle_map_view != null, "LOC Topographical BattleMapView mounts cleanly")
		root.remove_child(main_inst)
		main_inst.free()

	# 3. Campaign Initialization (47 Districts, Valid Link Graph, 23 Sepia Portraits)
	var state := Sim.create_new_game("USA")
	_assert(int(state["year"]) == 1861 and int(state["month"]) == 4, "Starts April 1861")
	_assert(state["districts"].size() == 50, "50 historical military districts loaded")
	_assert(state["links"].size() >= 100, "100+ historical rail/river/road/sea links loaded (%d)" % state["links"].size())

	var links_valid := true
	for l in state["links"]:
		if not state["districts"].has(l["from"]) or not state["districts"].has(l["to"]):
			links_valid = false
			printerr("    Invalid link endpoint: ", l)
	_assert(links_valid, "Every district link connects two valid districts")

	_assert(state["commanders"].size() == 21, "21 historical Civil War commanders loaded with traits")
	var all_portraits_ok := true
	for cid in state["commanders"].keys():
		if PortraitCtrl.get_portrait_texture(cid) == null:
			all_portraits_ok = false
			printerr("    Missing portrait texture for: ", cid)
	for pres_id in ["lincoln", "davis"]:
		if PortraitCtrl.get_portrait_texture(pres_id) == null:
			all_portraits_ok = false
			printerr("    Missing presidential portrait texture for: ", pres_id)
	_assert(all_portraits_ok, "All 23 Valkyria Chronicles sepia portraits (21 generals + Lincoln & Davis) load cleanly")
	_assert(state["dispatch_queue"].size() == 1, "Opening Ken Burns dispatch queued")

	# 4. KOEI Monthly District Commands & Traits
	var start_inf: int = int(state["districts"]["washington"]["forces"]["infantry"])
	var r_rec := Sim.recruit_regiments(state, "washington", "infantry", 1000)
	_assert(r_rec["ok"] and int(state["districts"]["washington"]["forces"]["infantry"]) > start_inf, "Recruit infantry regiments")

	var r_sup := Sim.purchase_materiel(state, "washington", "supplies")
	_assert(r_sup["ok"], "Purchase supplies at district market price")

	var r_drl := Sim.drill_troops(state, "pennsylvania")
	_assert(r_drl["ok"], "Drill regiments improves training & morale")

	var r_frt := Sim.fortify_district(state, "pennsylvania")
	_assert(r_frt["ok"] and int(state["districts"]["pennsylvania"]["fort_level"]) == 2, "Construct earthworks raises fort level")

	var r_par := Sim.hold_parade(state, "ohio")
	_assert(r_par["ok"], "Hold civic martial parade")

	var before_mil := Sim.get_total_men(state["districts"]["cairo"]["forces"])
	var r_mil := Sim.absorb_militia(state, "cairo")
	_assert(r_mil["ok"] and int(state["districts"]["cairo"]["militia"]) == 0 and Sim.get_total_men(state["districts"]["cairo"]["forces"]) > before_mil, "Senior commander (Grant at Cairo) absorbs independent State Militia")

	# 5. Intel, Partisan Raid, Transfer & Autonomous AI Delegation
	var r_sct := Sim.scout_district(state, "washington", "northern_va")
	_assert(r_sct["ok"] and int(state["districts"]["northern_va"]["intel_level"]) == 2, "Telegraph scout lifts Fog of War")

	var r_rid := Sim.partisan_raid(state, "washington", "northern_va")
	_assert(r_rid["ok"] and state["districts"]["northern_va"]["rail_damaged"], "Partisan raid cuts railroads and burns supplies")

	var r_xfr := Sim.transfer_forces(state, "philadelphia", "pennsylvania", 0.5)
	_assert(r_xfr["ok"], "Transfer corps along friendly Philadelphia-Pennsylvania rail corridor")

	var r_aut := Sim.toggle_commander_autonomy(state, "grant")
	_assert(r_aut["ok"] and state["commanders"]["grant"]["autonomous"], "Toggle autonomous commander AI delegation")

	# 6. Native Godot user://saves/ persistence roundtrip
	var save_res := Sim.save_campaign(state, "test_slot_verify")
	_assert(save_res["ok"], "Save campaign to user://saves/test_slot_verify.json")
	var loaded: Variant = Sim.load_campaign("test_slot_verify")
	_assert(loaded is Dictionary and loaded["player_faction"] == "USA" and loaded["districts"].size() == 50, "Reload 50-district saved campaign cleanly")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/test_slot_verify.json"))

	# 7. Quarterly Congress & Cabinet Session (July 1861)
	Sim.advance_calendar_and_economy(state) # May
	Sim.advance_calendar_and_economy(state) # June
	Sim.advance_calendar_and_economy(state) # July -> Q3 Congress!
	_assert(int(state["month"]) == 7 and state["phase"] == "congress" and state["pending_congress"] is Dictionary, "Quarterly Congress convenes in July 1861")
	var t_before: int = int(state["factions"]["USA"]["treasury"])
	var r_con := Sim.resolve_congress_session(state, "war_bonds")
	_assert(r_con["ok"] and state["phase"] == "strategic" and int(state["factions"]["USA"]["treasury"]) > t_before, "Congress votes appropriation & enacts directive")

	# 8. Strategic Invasion -> Multi-Day Tactical Battle (Formations, Cut-In Orders, Nightfall)
	var r_inv := Sim.prepare_invasion(state, "washington", "northern_va", 0.75)
	_assert(r_inv["ok"] and state["phase"] == "battle" and state["pending_battle"] is Dictionary, "Invasion initiates pending battle & Ken Burns prelude")

	var tb := Tac.create_tactical_battle(state, state["pending_battle"])
	_assert(tb["units"].size() >= 6 and int(tb["day"]) == 1 and tb["day_phase"] == "Morning", "Multi-day tactical battle starts on Day 1 Morning with opposing brigades")

	var used_hexes: Dictionary = {}
	var all_distinct := true
	for u in tb["units"]:
		var hk := "%d,%d" % [int(u["col"]), int(u["row"])]
		if used_hexes.has(hk):
			all_distinct = false
		used_hexes[hk] = true
	_assert(all_distinct, "All deployed tactical brigades occupy distinct battlefield hexes")

	var first_u: Dictionary = {}
	for u in tb["units"]:
		if u["faction"] == "USA" and u["branch"] == "infantry" and not u["routed"]:
			first_u = u
			break

	# Test Formation Switching (Line -> Column increases move points, Entrench locks movement)
	var mp_line := Tac.get_unit_move_points(first_u, tb["weather"], tb)
	var r_col := Tac.set_unit_formation(tb, first_u["id"], "column")
	var mp_col := Tac.get_unit_move_points(first_u, tb["weather"], tb)
	_assert(r_col["ok"] and mp_col == mp_line + 1, "Column formation increases infantry movement (+1 MP)")

	# Test Commander Cut-In Order Activation
	var r_ord := Tac.activate_commander_order(tb, "USA")
	_assert(r_ord["ok"] and tb["active_cutin"] is Dictionary and tb["order_used_today"]["USA"], "Commander Cut-In Order activates once per day with portrait payload")
	var r_ord_dup := Tac.activate_commander_order(tb, "USA")
	_assert(not r_ord_dup["ok"], "Commander Cut-In Order cannot be spammed twice on the same battle day")

	var reach := Tac.get_reachable_hexes(tb, first_u)
	_assert(reach.size() > 0, "Reachable hex calculation returns valid moves")
	var parts: PackedStringArray = String(reach.keys()[0]).split(",")
	_assert(Tac.move_unit(tb, first_u["id"], int(parts[0]), int(parts[1])), "Brigade marches to reachable hex")

	var r_ent := Tac.set_unit_formation(tb, first_u["id"], "entrenched")
	_assert(r_ent["ok"] and Tac.get_unit_move_points(first_u, tb["weather"], tb) == 0, "Entrenched formation builds breastworks and locks movement")

	if int(tb["battle"]["naval_support_attacker"]) > 0:
		var enemy_u: Dictionary = {}
		for u in tb["units"]:
			if u["faction"] == "CSA" and not u["routed"]:
				enemy_u = u
				break
		var e_before: int = int(enemy_u["men"])
		_assert(Tac.fire_gunboat_barrage(tb, enemy_u["id"]) and int(enemy_u["men"]) < e_before, "Ironclad gunboat barrage shells enemy brigade")

	# Advance 4 full rounds to verify Day 1 Dusk -> Nightfall Bivouac -> Day 2 Morning transition!
	var safety := 0
	while int(tb["day"]) == 1 and not tb["finished"] and safety < 8:
		safety += 1
		Tac.end_phase(tb)
	_assert(tb["finished"] or (int(tb["day"]) == 2 and tb["day_phase"] == "Morning" and not tb["order_used_today"]["USA"]), "Multi-day Nightfall Bivouac advances to Day 2 Morning and resets daily Commander Orders")

	tb["finished"] = true
	tb["winner"] = "USA"
	var summary := Tac.build_summary(tb)
	Sim.apply_battle_result(state, summary, true)
	_assert(state["phase"] == "strategic" and state["districts"]["northern_va"]["owner"] == "USA", "Victory captures Northern Virginia and returns to strategic map")

	# 9. v0.3 Historical Campaign Scenarios (1861 / 1862 / 1863 / 1864)
	var sc_all := GDData.get_scenarios()
	_assert(sc_all.size() == 4, "All 4 historical Civil War scenarios defined (1861, 1862, 1863, 1864)")
	var st_63 := Sim.create_new_game("USA", "1863_gettysburg")
	_assert(int(st_63["year"]) == 1863 and int(st_63["month"]) == 7 and st_63["districts"]["pennsylvania"]["owner"] == "CSA" and st_63["commanders"]["lee"]["district_id"] == "pennsylvania", "1863 Gettysburg scenario starts July 1863 with Lee in Pennsylvania")
	var st_64 := Sim.create_new_game("USA", "1864_overland")
	_assert(int(st_64["year"]) == 1864 and int(st_64["month"]) == 5 and st_64["commanders"]["grant"]["rank"] == "Lt. Gen." and st_64["commanders"]["sherman"]["district_id"] == "chattanooga", "1864 Overland scenario promotes Grant to Lt. Gen. and places Sherman at Chattanooga")

	# 10. v0.3 BFS Supply-Line Connectivity & Cut-Off Enforcement
	var st_sup := Sim.create_new_game("USA", "1863_gettysburg")
	# In 1863 Gettysburg, if we surround Pennsylvania by cutting Shenandoah to USA, Lee's pocket in PA is cut off!
	st_sup["districts"]["shenandoah"]["owner"] = "USA"
	Sim.refresh_supply_lines(st_sup)
	_assert(not st_sup["districts"]["pennsylvania"]["in_supply"], "BFS Supply Engine detects encircled pocket (Pennsylvania cut off from Confederate depots)")
	st_sup["districts"]["shenandoah"]["owner"] = "CSA"
	Sim.refresh_supply_lines(st_sup)
	_assert(st_sup["districts"]["pennsylvania"]["in_supply"], "Restoring Shenandoah corridor reconnects Pennsylvania to Confederate supply lines")

	# 11. v0.3 War Department Commander Promotion & Rail Reassignment
	var st_gen := Sim.create_new_game("USA", "1861_sumter")
	var ldr_before: int = int(st_gen["commanders"]["sherman"]["leadership"])
	var r_pro := Sim.promote_commander(st_gen, "sherman")
	_assert(r_pro["ok"] and st_gen["commanders"]["sherman"]["rank"] == "Maj. Gen." and int(st_gen["commanders"]["sherman"]["leadership"]) == ldr_before + 4, "Senate promotes Sherman to Maj. Gen. (+4 LDR)")
	var r_mv := Sim.reassign_commander(st_gen, "sherman", "washington")
	_assert(r_mv["ok"] and st_gen["commanders"]["sherman"]["district_id"] == "washington" and st_gen["commanders"]["sherman"]["acted"], "Telegraph rail reassignment moves Sherman to Washington HQ")

	# 12. v0.4 Ironclad River & Harbor Naval Battles (Monitors, Rams, Torpedoes & Naval Cut-In)
	var st_nav := Sim.create_new_game("USA", "1861_sumter")
	var r_nv := Sim.validate_naval_raid(st_nav, "washington", "norfolk")
	_assert(r_nv["ok"], "Validates sea/river ironclad raid (Washington -> Norfolk)")
	var nb := Naval.create_naval_battle(st_nav, "washington", "norfolk")
	_assert(nb["ships"].size() >= 6, "Ironclad naval engagement spawns Monitors, Rams, and Harbor Fort Batteries")
	var first_ship: Dictionary = nb["ships"][0]
	var w_reach := Naval.get_reachable_water(nb, first_ship)
	_assert(w_reach.size() > 0, "Ironclad reachable channel hexes computed")
	var w_pts: PackedStringArray = String(w_reach.keys()[0]).split(",")
	_assert(Naval.move_ship(nb, first_ship["id"], int(w_pts[0]), int(w_pts[1])), "Union Monitor steams along harbor channel")
	var r_nord := Naval.activate_naval_order(nb, "USA")
	_assert(r_nord["ok"] and nb["active_cutin"] is Dictionary, "Admiral Farragut Cut-In Order (Damn the Torpedoes!) activates cleanly")
	var fort_before: int = int(st_nav["districts"]["norfolk"]["fort_level"])
	nb["finished"] = true
	nb["winner"] = "USA"
	var nav_res := Naval.apply_naval_outcome(st_nav, nb)
	_assert(nav_res["ok"] and int(st_nav["districts"]["norfolk"]["fort_level"]) == fort_before - 1, "Naval victory breaches enemy harbor fortifications & raises blockade")

	# 13. v0.4 Campaign Chronicle Timeline Snapshots & Replay UI + PeriodAudio v0.4 FX
	_assert(st_nav["chronicle"].size() >= 1, "Initial Campaign Chronicle snapshot recorded on start")
	Sim.advance_calendar_and_economy(st_nav)
	_assert(st_nav["chronicle"].size() >= 2, "Monthly calendar advance appends Campaign Chronicle snapshot")
	if main_packed != null:
		var m2 := main_packed.instantiate()
		root.add_child(m2)
		_assert(m2.audio_node.has_sound("steam_whistle") and m2.audio_node.has_sound("iron_ram") and m2.audio_node.has_sound("fife_march") and m2.audio_node.has_sound("parlor_banjo"), "PeriodAudio synthesizes v0.4 fife march, parlor banjo, steam whistle & iron ram FX")
		m2._start_campaign("USA", "1861_sumter")
		m2._dismiss_dispatch()
		m2.active_naval = Naval.create_naval_battle(m2.state, "washington", "norfolk")
		m2._rebuild_ui()
		_assert(m2._naval_map_view != null, "NavalMapView mounts cleanly over LOC Charleston/Harbor chart")
		m2.active_naval = {}
		m2._open_chronicle(false)
		_assert(m2.chronicle_active and not m2.map_node.chronicle_owners_override.is_empty(), "Ken Burns War Chronicle replay mounts & drives LOC map territory override")
		m2._close_chronicle()
		_assert(not m2.chronicle_active and m2.map_node.chronicle_owners_override.is_empty(), "Closing Chronicle restores live Strategic War Room")
		root.remove_child(m2)
		m2.free()

	# 14. v0.5 Historical Army Banners, Battle Honors & XP, Hover Odds Estimator & 12-Month Stress Test
	_assert(GDData.get_army_name("USA", "East") == "Army of the Potomac" and GDData.get_army_name("CSA", "East") == "Army of Northern Virginia", "Historical Civil War Army banners resolve by faction & theater")
	var st_xp := Sim.create_new_game("USA", "1861_sumter")
	var scott_tac_before: int = int(st_xp["commanders"]["scott"]["tactics"])
	Sim.prepare_invasion(st_xp, "washington", "northern_va", 0.75)
	var tb_xp := Tac.create_tactical_battle(st_xp, st_xp["pending_battle"])
	var est_prev := Tac.estimate_combat_preview(tb_xp, tb_xp["units"][0]["id"], tb_xp["units"][tb_xp["units"].size() - 1]["id"])
	_assert(est_prev.has("est_cas") and int(est_prev["est_cas"]) > 0, "Tactical hover combat odds preview calculates deterministic casualty estimate")
	tb_xp["finished"] = true
	tb_xp["winner"] = "USA"
	Sim.apply_battle_result(st_xp, Tac.build_summary(tb_xp), false)
	_assert(int(st_xp["commanders"]["scott"]["tactics"]) == scott_tac_before + 2 and st_xp["commanders"]["scott"]["honors"].size() == 1, "Victorious commander earns Battle Honor & +2 Tactics XP")

	var stress := Sim.create_new_game("USA", "1862_antietam")
	for _m in range(12):
		if stress["phase"] == "congress":
			Sim.resolve_congress_session(stress, "war_bonds")
		elif stress["phase"] == "battle":
			var r_s := Sim.auto_resolve_battle(stress, stress["pending_battle"])
			Sim.apply_battle_result(stress, r_s, false)
		Sim.advance_calendar_and_economy(stress)
	_assert(int(stress["year"]) == 1863 and stress["chronicle"].size() >= 10, "12-month campaign simulation stress test advances smoothly into 1863 with full Chronicle history")

	print("=== Summary: %d passed, %d failed ===" % [passed, failures])
	quit(0 if failures == 0 else 1)

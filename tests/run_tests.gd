extends SceneTree

const GDData = preload("res://scripts/GameData.gd")
const Sim = preload("res://scripts/Simulation.gd")
const Tac = preload("res://scripts/TacticalEngine.gd")
const PortraitCtrl = preload("res://scripts/PortraitControl.gd")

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
	print("=== Seat of War — Godot 4 Automated Verification ===")

	# 1. Verify Main.tscn boots, renders Title -> Dispatch -> War Room -> Congress -> Tactical UI
	var main_packed: PackedScene = load("res://scenes/Main.tscn")
	_assert(main_packed != null, "Main.tscn loads cleanly")
	if main_packed != null:
		var main_inst := main_packed.instantiate()
		_assert(main_inst != null and main_inst.get_script() != null, "Main.tscn instantiates with Main.gd compiled")
		root.add_child(main_inst)
		_assert(main_inst.audio_node != null and main_inst.map_node != null, "Main._ready() initializes PeriodAudio & EngravedMap")
		main_inst._start_campaign("USA")
		_assert(not main_inst.active_dispatch.is_empty(), "Main UI enters April 1861 Ken Burns dispatch")
		main_inst._dismiss_dispatch()
		_assert(main_inst.active_dispatch.is_empty(), "Main UI dismisses dispatch into Strategic War Room")
		main_inst.active_tab = "quartermaster"
		main_inst._rebuild_ui()
		main_inst.active_tab = "log"
		main_inst._rebuild_ui()
		main_inst.active_tab = "campaign"
		main_inst._rebuild_ui()
		main_inst._start_ken_burns_tour()
		_assert(not main_inst.active_dispatch.is_empty(), "Main UI launches Ken Burns Map Survey")
		main_inst._dismiss_dispatch()

		# Exercise Battle Council + Tactical Hex Battlefield UI inside Main
		var inv_ui := Sim.prepare_invasion(main_inst.state, "washington", "northern_va", 0.75)
		_assert(inv_ui["ok"], "UI invasion initiates pending battle")
		main_inst.active_tactical = Tac.create_tactical_battle(main_inst.state, main_inst.state["pending_battle"])
		main_inst._rebuild_ui()
		_assert(main_inst._battle_map_view != null, "Topographical Engineers BattleMapView mounts cleanly")
		root.remove_child(main_inst)
		main_inst.free()

	# 2. Campaign Initialization
	var state := Sim.create_new_game("USA")
	_assert(int(state["year"]) == 1861 and int(state["month"]) == 4, "Starts April 1861")
	_assert(state["districts"].size() == 22, "22 historical military districts loaded")
	_assert(state["commanders"].size() == 21, "21 historical Civil War commanders loaded")
	var all_portraits_ok := true
	for cid in state["commanders"].keys():
		if PortraitCtrl.get_portrait_texture(cid) == null:
			all_portraits_ok = false
			printerr("    Missing portrait texture for: ", cid)
	_assert(all_portraits_ok, "All 21 Valkyria Chronicles sepia portraits load cleanly")
	_assert(state["dispatch_queue"].size() == 1, "Opening Ken Burns dispatch queued")

	# 3. KOEI Monthly District Commands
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

	var before_mil := Sim.get_total_men(state["districts"]["illinois"]["forces"])
	var r_mil := Sim.absorb_militia(state, "illinois")
	_assert(r_mil["ok"] and int(state["districts"]["illinois"]["militia"]) == 0 and Sim.get_total_men(state["districts"]["illinois"]["forces"]) > before_mil, "Senior commander absorbs independent State Militia")

	# 4. Intel, Partisan Raid, Transfer & Autonomous AI Delegation
	var r_sct := Sim.scout_district(state, "washington", "northern_va")
	_assert(r_sct["ok"] and int(state["districts"]["northern_va"]["intel_level"]) == 2, "Telegraph scout lifts Fog of War")

	var r_rid := Sim.partisan_raid(state, "washington", "northern_va")
	_assert(r_rid["ok"] and state["districts"]["northern_va"]["rail_damaged"], "Partisan raid cuts railroads and burns supplies")

	var r_xfr := Sim.transfer_forces(state, "new_york", "pennsylvania", 0.5)
	_assert(r_xfr["ok"], "Transfer corps along friendly rail corridor")

	var r_aut := Sim.toggle_commander_autonomy(state, "grant")
	_assert(r_aut["ok"] and state["commanders"]["grant"]["autonomous"], "Toggle autonomous commander AI delegation")

	# 5. Native Godot user://saves/ persistence roundtrip
	var save_res := Sim.save_campaign(state, "test_slot_verify")
	_assert(save_res["ok"], "Save campaign to user://saves/test_slot_verify.json")
	var loaded: Variant = Sim.load_campaign("test_slot_verify")
	_assert(loaded is Dictionary and loaded["player_faction"] == "USA" and loaded["districts"].size() == 22, "Reload saved campaign cleanly")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/test_slot_verify.json"))

	# 6. Quarterly Congress & Cabinet Session (July 1861)
	Sim.advance_calendar_and_economy(state) # May
	Sim.advance_calendar_and_economy(state) # June
	Sim.advance_calendar_and_economy(state) # July -> Q3 Congress!
	_assert(int(state["month"]) == 7 and state["phase"] == "congress" and state["pending_congress"] is Dictionary, "Quarterly Congress convenes in July 1861")
	var t_before: int = int(state["factions"]["USA"]["treasury"])
	var r_con := Sim.resolve_congress_session(state, "war_bonds")
	_assert(r_con["ok"] and state["phase"] == "strategic" and int(state["factions"]["USA"]["treasury"]) > t_before, "Congress votes appropriation & enacts directive")

	# 7. Strategic Invasion -> Topographical Engineers Tactical Hex Battle
	var r_inv := Sim.prepare_invasion(state, "washington", "northern_va", 0.75)
	_assert(r_inv["ok"] and state["phase"] == "battle" and state["pending_battle"] is Dictionary, "Invasion initiates pending battle & Ken Burns prelude")

	var tb := Tac.create_tactical_battle(state, state["pending_battle"])
	_assert(tb["units"].size() >= 6, "Tactical hex battle generates opposing brigades & batteries")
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
		if u["faction"] == "USA" and not u["routed"]:
			first_u = u
			break
	var reach := Tac.get_reachable_hexes(tb, first_u)
	_assert(reach.size() > 0, "Reachable hex calculation returns valid moves")
	var parts: PackedStringArray = String(reach.keys()[0]).split(",")
	_assert(Tac.move_unit(tb, first_u["id"], int(parts[0]), int(parts[1])), "Brigade marches to reachable hex")

	if int(tb["battle"]["naval_support_attacker"]) > 0:
		var enemy_u: Dictionary = {}
		for u in tb["units"]:
			if u["faction"] == "CSA" and not u["routed"]:
				enemy_u = u
				break
		var e_before: int = int(enemy_u["men"])
		_assert(Tac.fire_gunboat_barrage(tb, enemy_u["id"]) and int(enemy_u["men"]) < e_before, "Ironclad gunboat barrage shells enemy brigade")

	tb["finished"] = true
	tb["winner"] = "USA"
	var summary := Tac.build_summary(tb)
	Sim.apply_battle_result(state, summary, true)
	_assert(state["phase"] == "strategic" and state["districts"]["northern_va"]["owner"] == "USA", "Victory captures Northern Virginia and returns to strategic map")

	print("=== Summary: %d passed, %d failed ===" % [passed, failures])
	quit(0 if failures == 0 else 1)

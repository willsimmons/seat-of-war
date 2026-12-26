class_name Simulation
extends RefCounted

const GDData = preload("res://scripts/GameData.gd")

static var _id_counter: int = 1

static func _next_id(prefix: String) -> String:
	_id_counter += 1
	return "%s_%d" % [prefix, _id_counter]

static func get_season(month: int) -> String:
	if month >= 3 and month <= 5:
		return "Spring"
	if month >= 6 and month <= 8:
		return "Summer"
	if month >= 9 and month <= 11:
		return "Autumn"
	return "Winter"

static func format_date(year: int, month: int) -> String:
	return "%s %d" % [GDData.MONTH_NAMES[(month - 1) % 12], year]

static func format_num(n: int) -> String:
	var s: String = str(abs(n))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-" + out) if n < 0 else out

static func get_total_men(forces: Dictionary) -> int:
	return int(forces["infantry"]) + int(forces["cavalry"]) + int(forces["artillery"]) + int(forces["sharpshooters"])

static func get_combat_power(forces: Dictionary, commander: Variant, fort_level: int = 0) -> int:
	var cannons: int = int(forces["cannons"])
	var art: int = int(forces["artillery"])
	var eff_art: float = minf(float(art), float(cannons * 260)) * 1.45 + maxf(0.0, float(art - cannons * 260)) * 0.6
	var raw: float = float(forces["infantry"]) + float(forces["cavalry"]) * 1.18 + eff_art + float(forces["sharpshooters"]) * 1.15
	var drill_mod: float = 0.65 + (float(forces["training"]) / 100.0) * 0.55
	var morale_mod: float = 0.60 + (float(forces["morale"]) / 100.0) * 0.55
	var cmd_mod: float = 0.88
	if commander is Dictionary:
		cmd_mod = 0.85 + float(commander["tactics"]) * 0.003 + float(commander["leadership"]) * 0.002
	var fort_mod: float = 1.0 + float(fort_level) * 0.16
	return int(round(raw * drill_mod * morale_mod * cmd_mod * fort_mod))

static func get_adjacent_links(state: Dictionary, district_id: String) -> Array:
	var out: Array = []
	for l in state["links"]:
		if l["from"] == district_id or l["to"] == district_id:
			out.append(l)
	return out

static func get_neighbor_id(link: Dictionary, district_id: String) -> String:
	return link["to"] if link["from"] == district_id else link["from"]

static func get_district_commanders(state: Dictionary, district_id: String, faction: String = "") -> Array:
	var list: Array = []
	for c in state["commanders"].values():
		if c["district_id"] == district_id and int(c["wounded_turns"]) == 0:
			if faction == "" or c["faction"] == faction:
				list.append(c)
	list.sort_custom(func(a, b):
		if int(a["rank_level"]) != int(b["rank_level"]):
			return int(a["rank_level"]) > int(b["rank_level"])
		return int(a["leadership"]) > int(b["leadership"])
	)
	return list

static func get_senior_commander(state: Dictionary, district_id: String, faction: String = "") -> Variant:
	var list := get_district_commanders(state, district_id, faction)
	return list[0] if list.size() > 0 else null

static func count_faction_districts(state: Dictionary, faction: String) -> int:
	var n: int = 0
	for d in state["districts"].values():
		if d["owner"] == faction:
			n += 1
	return n

static func add_log(state: Dictionary, category: String, text: String, district_id: String = "") -> void:
	var entry := {
		"id": _next_id("log"),
		"date": format_date(int(state["year"]), int(state["month"])),
		"category": category,
		"text": text,
		"district_id": district_id,
	}
	var log_arr: Array = state["log"]
	log_arr.push_front(entry)
	if log_arr.size() > 90:
		log_arr.resize(90)

static func refresh_intel(state: Dictionary) -> void:
	var pf: String = state["player_faction"]
	for d in state["districts"].values():
		if d["owner"] == pf:
			d["intel_level"] = 2
		else:
			var adj_friendly := false
			for link in get_adjacent_links(state, d["id"]):
				var nb_id := get_neighbor_id(link, d["id"])
				if state["districts"].has(nb_id) and state["districts"][nb_id]["owner"] == pf:
					adj_friendly = true
					break
			d["intel_level"] = 1 if adj_friendly else 0

static func refresh_supply_lines(state: Dictionary) -> void:
	var blockade: int = int(state["factions"]["USA"]["blockade_strength"])
	for fac in ["USA", "CSA"]:
		var visited: Dictionary = {}
		var queue: Array = []
		for depot_id in GDData.SUPPLY_DEPOTS[fac]:
			if state["districts"].has(depot_id) and state["districts"][depot_id]["owner"] == fac:
				visited[depot_id] = true
				queue.append(depot_id)
		# Fallback: if all historic depots fell, the faction's highest-industry held district acts as field depot
		if queue.is_empty():
			var best_id := ""
			var best_ind := -1
			for d in state["districts"].values():
				if d["owner"] == fac and int(d["industry"]) > best_ind:
					best_ind = int(d["industry"])
					best_id = d["id"]
			if best_id != "":
				visited[best_id] = true
				queue.append(best_id)

		while queue.size() > 0:
			var cur_id: String = queue.pop_front()
			var cur_d: Dictionary = state["districts"][cur_id]
			for link in get_adjacent_links(state, cur_id):
				var nb_id := get_neighbor_id(link, cur_id)
				if visited.has(nb_id) or not state["districts"].has(nb_id):
					continue
				var nb_d: Dictionary = state["districts"][nb_id]
				if nb_d["owner"] != fac:
					continue
				var ltype: String = link["type"]
				if ltype == "rail" and (cur_d["rail_damaged"] or nb_d["rail_damaged"]):
					continue
				if ltype == "sea":
					if fac == "CSA" and blockade >= 65:
						continue
					if fac == "USA" and int(cur_d["gunboats"]) <= 0 and int(nb_d["gunboats"]) <= 0 and blockade < 30:
						continue
				visited[nb_id] = true
				queue.append(nb_id)

		for d in state["districts"].values():
			if d["owner"] == fac:
				d["in_supply"] = visited.has(d["id"])

static func create_new_game(player_faction: String, scenario_id: String = "1861_sumter") -> Dictionary:
	var sc := GDData.get_scenario_by_id(scenario_id)
	var districts := GDData.create_initial_districts()
	var commanders := GDData.create_initial_commanders()
	var is_usa := player_faction == "USA"

	# Apply historical scenario front-line territory shifts
	for did in sc["usa_districts"]:
		if districts.has(did):
			districts[did]["owner"] = "USA"
			districts[did]["support"] = maxi(52, int(districts[did]["support"]) - 12)
			districts[did]["forces"]["training"] = clampi(int(districts[did]["forces"]["training"]) + 6, 40, 95)
	for did in sc["csa_districts"]:
		if districts.has(did):
			districts[did]["owner"] = "CSA"
			districts[did]["support"] = 45
			districts[did]["forces"]["infantry"] = maxi(9600, int(districts[did]["forces"]["infantry"]))
			districts[did]["forces"]["cavalry"] = maxi(2100, int(districts[did]["forces"]["cavalry"]))
			districts[did]["forces"]["artillery"] = maxi(1800, int(districts[did]["forces"]["artillery"]))
			districts[did]["forces"]["cannons"] = maxi(8, int(districts[did]["forces"]["cannons"]))
			districts[did]["forces"]["training"] = 82
			districts[did]["forces"]["morale"] = 88

	# Apply historical commander positions & 1864 promotions
	var cmd_moves: Dictionary = sc["commander_moves"]
	for cid in cmd_moves.keys():
		if commanders.has(cid) and districts.has(cmd_moves[cid]):
			commanders[cid]["district_id"] = cmd_moves[cid]
	if sc["id"] == "1864_overland":
		if commanders.has("grant"):
			commanders["grant"]["rank"] = "Lt. Gen."
			commanders["grant"]["rank_level"] = 4
		if commanders.has("sherman"):
			commanders["sherman"]["rank"] = "Maj. Gen."
			commanders["sherman"]["rank_level"] = 3
		if districts.has("washington"):
			districts["washington"]["forces"]["infantry"] = 18500
		if districts.has("chattanooga"):
			districts["chattanooga"]["forces"]["infantry"] = 16500
		if districts.has("atlanta"):
			districts["atlanta"]["forces"]["infantry"] = 14000
			districts["atlanta"]["fort_level"] = 3

	var state := {
		"version": 2,
		"scenario_id": sc["id"],
		"scenario_title": sc["title"],
		"player_faction": player_faction,
		"year": int(sc["year"]),
		"month": int(sc["month"]),
		"turn": 1,
		"phase": "strategic",
		"winner": "",
		"victory_reason": "",
		"selected_district_id": sc["usa_focus"] if is_usa else sc["csa_focus"],
		"districts": districts,
		"links": GDData.create_district_links(),
		"commanders": commanders,
		"factions": {
			"USA": {
				"treasury": int(sc["usa_treasury"]),
				"approval": int(sc["usa_approval"]),
				"war_weariness": int(sc["usa_war_weariness"]),
				"blockade_strength": int(sc["blockade"]),
				"foreign_recognition": 0,
				"censure_count": 0,
				"total_casualties": 0,
				"battles_won": 0,
				"battles_lost": 0,
				"active_directive": "Anaconda Plan — Establish Coastal Blockade",
			},
			"CSA": {
				"treasury": int(sc["csa_treasury"]),
				"approval": int(sc["csa_approval"]),
				"war_weariness": int(sc["csa_war_weariness"]),
				"blockade_strength": 28,
				"foreign_recognition": int(sc["recognition"]),
				"censure_count": 0,
				"total_casualties": 0,
				"battles_won": 0,
				"battles_lost": 0,
				"active_directive": "Cordon Defense — Defend the Approaches to Richmond",
			},
		},
		"pending_congress": null,
		"pending_battle": null,
		"dispatch_queue": [],
		"recent_arrows": [],
		"log": [],
		"chronicle": [],
		"fired_events": sc["fired_events"].duplicate(),
		"naval_strategy": "blockade" if is_usa else "raiders",
	}

	refresh_intel(state)
	refresh_supply_lines(state)
	var cam: Dictionary = sc["camera"] if is_usa else sc["csa_camera"]
	state["dispatch_queue"].append({
		"id": _next_id("disp"),
		"date_label": sc["dispatch_date"],
		"headline": sc["usa_headline"] if is_usa else sc["csa_headline"],
		"subtitle": "War Department — Executive Mansion, Washington, D.C." if is_usa else "War Department — Executive Mansion, Richmond, Virginia",
		"body": sc["usa_body"] if is_usa else sc["csa_body"],
		"quote": sc["usa_quote"] if is_usa else sc["csa_quote"],
		"quote_author": ("Abraham Lincoln" if sc["id"] != "1864_overland" else "Lt. Gen. Ulysses S. Grant") if is_usa else ("Jefferson Davis & War Council" if sc["id"] == "1861_sumter" else "Gen. Robert E. Lee"),
		"kind": "campaign_intro",
		"camera": cam.duplicate(),
		"highlight_district_ids": sc["highlight"].duplicate(),
		"arrow_from": "",
		"arrow_to": "",
		"arrow_faction": "",
	})

	add_log(
		state, "event",
		"%s (%s): You assume supreme command of the %s armies." % [format_date(int(state["year"]), int(state["month"])), sc["title"], GDData.get_faction_short(player_faction)],
		state["selected_district_id"]
	)
	record_chronicle_snapshot(state, "%s — %s" % [sc["title"], sc["usa_headline"] if is_usa else sc["csa_headline"]])
	return state

static func record_chronicle_snapshot(state: Dictionary, headline: String = "") -> void:
	if not state.has("chronicle"):
		state["chronicle"] = []
	var owners: Dictionary = {}
	for d in state["districts"].values():
		owners[d["id"]] = d["owner"]
	var cur_date := format_date(int(state["year"]), int(state["month"]))
	var hl := headline
	if hl == "":
		if state["log"].size() > 0 and state["log"][0]["date"] == cur_date:
			hl = state["log"][0]["text"]
		else:
			hl = "%s Front — Union holds %d districts, Confederacy %d (Blockade %d%%)." % [get_season(int(state["month"])), count_faction_districts(state, "USA"), count_faction_districts(state, "CSA"), int(state["factions"]["USA"]["blockade_strength"])]
	state["chronicle"].append({
		"date": cur_date,
		"turn": int(state["turn"]),
		"usa_count": count_faction_districts(state, "USA"),
		"csa_count": count_faction_districts(state, "CSA"),
		"blockade": int(state["factions"]["USA"]["blockade_strength"]),
		"recognition": int(state["factions"]["CSA"]["foreign_recognition"]),
		"usa_cas": int(state["factions"]["USA"]["total_casualties"]),
		"csa_cas": int(state["factions"]["CSA"]["total_casualties"]),
		"headline": hl,
		"owners": owners,
	})
	if state["chronicle"].size() > 64:
		state["chronicle"].pop_front()

static func validate_naval_raid(state: Dictionary, from_id: String, target_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	if not state["districts"].has(from_id) or not state["districts"].has(target_id):
		return {"ok": false, "message": "Invalid coastal or river district."}
	var from_d: Dictionary = state["districts"][from_id]
	var target_d: Dictionary = state["districts"][target_id]
	if from_d["owner"] != pf or target_d["owner"] == pf:
		return {"ok": false, "message": "Ironclad squadrons may only engage adjacent enemy waterways."}
	if int(from_d["gunboats"]) < 1:
		return {"ok": false, "message": "Requires at least 1 Ironclad Gunboat stationed in %s." % from_d["name"]}
	var water_link := false
	for l in get_adjacent_links(state, from_id):
		if get_neighbor_id(l, from_id) == target_id and l["type"] in ["sea", "river"]:
			water_link = true
			break
	if not water_link:
		return {"ok": false, "message": "Target must be connected by a river or coastal sea lane."}
	return {"ok": true, "message": "Ironclad squadron steamed out for %s!" % target_d["key_city"]}

static func get_weather_for_turn(month: int, biome: String) -> String:
	var season := get_season(month)
	var r: float = float((month * 37 + biome.length() * 13) % 100) / 100.0
	if season == "Winter":
		return "Winter Frost" if r < 0.6 else "Rain & Mud"
	if season == "Spring":
		if r < 0.35:
			return "Rain & Mud"
		return "Morning Fog" if r < 0.55 else "Clear"
	if season == "Autumn":
		if r < 0.25:
			return "Morning Fog"
		return "Overcast" if r < 0.45 else "Clear"
	return "Overcast" if r < 0.15 else "Clear"

# =========================================================================
# MONTHLY DISTRICT COMMANDS (KOEI LIBERTY OR DEATH)
# =========================================================================

static func recruit_regiments(state: Dictionary, district_id: String, branch: String, amount: int = 1000) -> Dictionary:
	var pf: String = state["player_faction"]
	if not state["districts"].has(district_id):
		return {"ok": false, "message": "Invalid district."}
	var d: Dictionary = state["districts"][district_id]
	var f_state: Dictionary = state["factions"][pf]
	if d["owner"] != pf:
		return {"ok": false, "message": "You do not control this district."}
	if not d.get("in_supply", true):
		return {"ok": false, "message": "Cut off from supply lines — restore rail or corridor before mustering regulars!"}

	var unit_costs := {"infantry": 75.0, "cavalry": 115.0, "artillery": 120.0, "sharpshooters": 105.0}
	var scale: float = float(amount) / 1000.0
	var cost: int = int(round(unit_costs[branch] * scale * (float(d["market_price"]) / 100.0)))
	var supply_cost: int = int(round(28.0 * scale))

	if int(f_state["treasury"]) < cost:
		return {"ok": false, "message": "Insufficient War Department treasury ($%dk required)." % cost}
	if int(d["supplies"]) < supply_cost:
		return {"ok": false, "message": "Insufficient district supplies (%d required)." % supply_cost}
	if int(d["support"]) < 25:
		return {"ok": false, "message": "Popular support is too hostile (< 25%) to muster volunteers here."}

	f_state["treasury"] = int(f_state["treasury"]) - cost
	d["supplies"] = int(d["supplies"]) - supply_cost
	var recruits: int = int(round(float(amount) * (0.75 + (float(d["support"]) / 100.0) * 0.35)))
	d["forces"][branch] = int(d["forces"][branch]) + recruits
	d["forces"]["training"] = clampi(int(d["forces"]["training"]) - 3, 35, 100)
	d["support"] = clampi(int(d["support"]) - 2, 10, 100)

	var msg := "Mustered %s %s in %s ($%dk)." % [format_num(recruits), branch, d["name"], cost]
	add_log(state, "military", msg, d["id"])
	return {"ok": true, "message": msg}

static func drill_troops(state: Dictionary, district_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	var d: Dictionary = state["districts"][district_id]
	var f_state: Dictionary = state["factions"][pf]
	if d["owner"] != pf:
		return {"ok": false, "message": "District not under your command."}
	if get_total_men(d["forces"]) < 500:
		return {"ok": false, "message": "Too few troops present to hold regimental drill."}

	var cmd: Variant = get_senior_commander(state, district_id, pf)
	if cmd is Dictionary and cmd["acted"]:
		return {"ok": false, "message": "%s has already executed orders this month." % cmd["name"]}

	var cost := 45
	if int(f_state["treasury"]) < cost:
		return {"ok": false, "message": "Need $%dk for powder and drill rations." % cost}
	if int(d["supplies"]) < 20:
		return {"ok": false, "message": "Need at least 20 supply units for live-fire drill."}

	f_state["treasury"] = int(f_state["treasury"]) - cost
	d["supplies"] = int(d["supplies"]) - 20
	var gain: int = int(round(6.0 + float(cmd["leadership"]) * 0.08)) if cmd is Dictionary else 6
	if cmd is Dictionary and cmd["id"] == "mcclellan":
		gain = int(round(float(gain) * 1.4))
	elif cmd is Dictionary and cmd["id"] == "bragg":
		gain = int(round(float(gain) * 1.2))
	d["forces"]["training"] = clampi(int(d["forces"]["training"]) + gain, 0, 100)
	d["forces"]["morale"] = clampi(int(d["forces"]["morale"]) + int(round(gain * 0.7)), 0, 100)
	if cmd is Dictionary:
		cmd["acted"] = true
		cmd["fatigue"] = clampi(int(cmd["fatigue"]) + 8, 0, 100)

	var who: String = cmd["short_name"] if cmd is Dictionary else "Garrison officers"
	var msg := "%s drilled regiments in %s (+%d Training, +%d Morale)." % [who, d["name"], gain, int(round(gain * 0.7))]
	add_log(state, "military", msg, d["id"])
	return {"ok": true, "message": msg}

static func purchase_materiel(state: Dictionary, district_id: String, item: String) -> Dictionary:
	var pf: String = state["player_faction"]
	var d: Dictionary = state["districts"][district_id]
	var f_state: Dictionary = state["factions"][pf]
	if d["owner"] != pf:
		return {"ok": false, "message": "District not under your command."}
	if item == "gunboats" and not d["coastal"] and not d["riverine"]:
		return {"ok": false, "message": "Gunboats can only be commissioned in coastal or riverine districts."}

	var base_cost := 85.0 if item == "supplies" else (110.0 if item == "cannons" else 160.0)
	var cost: int = int(round(base_cost * (float(d["market_price"]) / 100.0)))
	if int(f_state["treasury"]) < cost:
		return {"ok": false, "message": "Need $%dk (Market Index %d%%)." % [cost, int(d["market_price"])]}

	f_state["treasury"] = int(f_state["treasury"]) - cost
	if item == "supplies":
		d["supplies"] = int(d["supplies"]) + 220
		add_log(state, "logistics", "Purchased 220 supply wagons in %s for $%dk." % [d["name"], cost], d["id"])
		return {"ok": true, "message": "Stockpiled +220 supplies in %s." % d["name"]}
	if item == "cannons":
		d["forces"]["cannons"] = int(d["forces"]["cannons"]) + 2
		add_log(state, "logistics", "Cast 2 rifled cannon batteries in %s for $%dk." % [d["name"], cost], d["id"])
		return {"ok": true, "message": "Delivered +2 cannon batteries to %s." % d["name"]}
	d["gunboats"] = int(d["gunboats"]) + 1
	add_log(state, "logistics", "Commissioned 1 ironclad gunboat at %s for $%dk." % [d["key_city"], cost], d["id"])
	return {"ok": true, "message": "Launched +1 ironclad gunboat in %s." % d["name"]}

static func fortify_district(state: Dictionary, district_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	var d: Dictionary = state["districts"][district_id]
	var f_state: Dictionary = state["factions"][pf]
	if d["owner"] != pf:
		return {"ok": false, "message": "District not under your command."}
	if int(d["fort_level"]) >= 3:
		return {"ok": false, "message": "Earthworks are already at maximum strength (Level 3)."}

	var cmd: Variant = get_senior_commander(state, district_id, pf)
	var discount: float = 0.78 if (cmd is Dictionary and cmd["specialty"] == "Engineers") else 1.0
	if cmd is Dictionary and (cmd["id"] == "mcclellan" or cmd["id"] == "scott"):
		discount = 0.68
	var cost: int = int(round((130.0 + float(d["fort_level"]) * 75.0) * discount))
	if int(f_state["treasury"]) < cost:
		return {"ok": false, "message": "Need $%dk to construct fortifications." % cost}

	f_state["treasury"] = int(f_state["treasury"]) - cost
	d["fort_level"] = int(d["fort_level"]) + 1
	if cmd is Dictionary:
		cmd["acted"] = true
		cmd["fatigue"] = clampi(int(cmd["fatigue"]) + 10, 0, 100)
	var msg := "Constructed Level %d earthworks around %s ($%dk)." % [int(d["fort_level"]), d["key_city"], cost]
	add_log(state, "logistics", msg, d["id"])
	return {"ok": true, "message": msg}

static func hold_parade(state: Dictionary, district_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	var d: Dictionary = state["districts"][district_id]
	var f_state: Dictionary = state["factions"][pf]
	if d["owner"] != pf:
		return {"ok": false, "message": "District not under your command."}
	var cost := 60
	if int(f_state["treasury"]) < cost:
		return {"ok": false, "message": "Need $%dk for a civic martial parade." % cost}

	f_state["treasury"] = int(f_state["treasury"]) - cost
	var cmd: Variant = get_senior_commander(state, district_id, pf)
	var gain: int = int(round(9.0 + (float(cmd["politics"]) * 0.08 if cmd is Dictionary else 0.0)))
	d["support"] = clampi(int(d["support"]) + gain, 0, 100)
	d["forces"]["morale"] = clampi(int(d["forces"]["morale"]) + 5, 0, 100)
	f_state["approval"] = clampi(int(f_state["approval"]) + 2, 0, 100)
	if cmd is Dictionary:
		cmd["acted"] = true

	var msg := "Grand martial review held in %s: Support +%d%%, Congress Approval +2%%." % [d["key_city"], gain]
	add_log(state, "politics", msg, d["id"])
	return {"ok": true, "message": msg}

static func absorb_militia(state: Dictionary, district_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	var d: Dictionary = state["districts"][district_id]
	if d["owner"] != pf:
		return {"ok": false, "message": "District not under your command."}
	if int(d["militia"]) < 300:
		return {"ok": false, "message": "No significant independent State Militia available here."}

	var cmd: Variant = get_senior_commander(state, district_id, pf)
	if not (cmd is Dictionary) or int(cmd["rank_level"]) < 2:
		return {"ok": false, "message": "Requires a commander of Brig. Gen. rank or higher to muster State Militia."}
	if cmd["acted"]:
		return {"ok": false, "message": "%s has already acted this month." % cmd["name"]}

	var trait_mult: float = 1.30 if cmd["id"] == "price" else (1.20 if cmd["id"] == "lyon" else 1.0)
	var absorbed: int = int(round(float(d["militia"]) * trait_mult))
	var inf: int = int(round(absorbed * 0.72))
	d["forces"]["infantry"] = int(d["forces"]["infantry"]) + inf
	d["forces"]["sharpshooters"] = int(d["forces"]["sharpshooters"]) + (absorbed - inf)
	d["militia"] = 0
	cmd["acted"] = true

	var msg := "%s %s mustered %s independent State Militia into regular service at %s!" % [cmd["rank"], cmd["short_name"], format_num(absorbed), d["name"]]
	add_log(state, "military", msg, d["id"])
	return {"ok": true, "message": msg}

static func scout_district(state: Dictionary, from_id: String, target_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	var from: Dictionary = state["districts"][from_id]
	var target: Dictionary = state["districts"][target_id]
	var f_state: Dictionary = state["factions"][pf]
	if from["owner"] != pf:
		return {"ok": false, "message": "Invalid scouting origin."}
	var cost := 35
	if int(f_state["treasury"]) < cost:
		return {"ok": false, "message": "Need $%dk for cavalry scouts & telegraph agents." % cost}

	f_state["treasury"] = int(f_state["treasury"]) - cost
	target["intel_level"] = 2
	var enemy_cmds := get_district_commanders(state, target_id, target["owner"])
	var names: Array[String] = []
	for c in enemy_cmds:
		names.append(c["short_name"])
	var cmd_str := ", ".join(names) if names.size() > 0 else "Local Garrison"
	var msg := "Scouts report %s men in %s under %s (Fort Lvl %d)." % [format_num(get_total_men(target["forces"])), target["name"], cmd_str, int(target["fort_level"])]
	add_log(state, "intel", msg, target["id"])
	return {"ok": true, "message": msg}

static func partisan_raid(state: Dictionary, from_id: String, target_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	var from: Dictionary = state["districts"][from_id]
	var target: Dictionary = state["districts"][target_id]
	if from["owner"] != pf or target["owner"] == pf:
		return {"ok": false, "message": "Can only raid an adjacent enemy district."}
	var linked := false
	for l in get_adjacent_links(state, from_id):
		if get_neighbor_id(l, from_id) == target_id:
			linked = true
			break
	if not linked:
		return {"ok": false, "message": "Target district is not adjacent."}

	var cmd: Variant = get_senior_commander(state, from_id, pf)
	if cmd is Dictionary and cmd["acted"]:
		return {"ok": false, "message": "%s has already acted this month." % cmd["name"]}
	if int(from["forces"]["cavalry"]) + int(from["forces"]["sharpshooters"]) < 400:
		return {"ok": false, "message": "Requires at least 400 Cavalry or Sharpshooters to launch a raid."}

	var bonus: float = 1.45 if (cmd is Dictionary and (cmd["specialty"] == "Cavalry" or cmd["specialty"] == "Partisan")) else 1.0
	if cmd is Dictionary and (cmd["id"] == "sherman" or cmd["id"] == "stuart" or cmd["id"] == "forrest"):
		bonus = maxf(bonus, 1.55)
	var tac: float = float(cmd["tactics"]) if cmd is Dictionary else 60.0
	var burned: int = mini(int(target["supplies"]), int(round((85.0 + tac * 0.6) * bonus)))
	target["supplies"] = int(target["supplies"]) - burned
	target["rail_damaged"] = true
	target["forces"]["morale"] = clampi(int(target["forces"]["morale"]) - int(round(6.0 * bonus)), 20, 100)
	target["intel_level"] = 2
	refresh_supply_lines(state)

	var loss: int = mini(int(from["forces"]["cavalry"]), int(round(90.0 + randf() * 110.0)))
	from["forces"]["cavalry"] = maxi(0, int(from["forces"]["cavalry"]) - loss)
	if cmd is Dictionary:
		cmd["acted"] = true
		cmd["fatigue"] = clampi(int(cmd["fatigue"]) + 14, 0, 100)

	state["recent_arrows"].append({
		"id": _next_id("arr"), "from_id": from_id, "to_id": target_id,
		"faction": pf, "created_turn": int(state["turn"]), "label": "Raid",
	})
	var who: String = cmd["short_name"] if cmd is Dictionary else "Raiders"
	var msg := "%s struck %s, burning %d supplies and tearing up rails (%d cavalry lost)." % [who, target["name"], burned, loss]
	add_log(state, "military", msg, target["id"])
	return {"ok": true, "message": msg}

static func repair_railroads(state: Dictionary, district_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	var d: Dictionary = state["districts"][district_id]
	var f_state: Dictionary = state["factions"][pf]
	if d["owner"] != pf:
		return {"ok": false, "message": "District not under your command."}
	if not d["rail_damaged"]:
		return {"ok": false, "message": "Railroad lines are already intact."}
	var cost := 55
	if int(f_state["treasury"]) < cost:
		return {"ok": false, "message": "Need $%dk to repair railroads." % cost}
	f_state["treasury"] = int(f_state["treasury"]) - cost
	d["rail_damaged"] = false
	refresh_supply_lines(state)
	var msg := "Railroad Engineers restored track and rolling stock through %s." % d["name"]
	add_log(state, "logistics", msg, d["id"])
	return {"ok": true, "message": msg}

static func transfer_forces(state: Dictionary, from_id: String, to_id: String, ratio: float, commander_id: String = "") -> Dictionary:
	var pf: String = state["player_faction"]
	var from: Dictionary = state["districts"][from_id]
	var to: Dictionary = state["districts"][to_id]
	if from["owner"] != pf or to["owner"] != pf:
		return {"ok": false, "message": "Transfers require two friendly districts."}

	var link: Variant = null
	for l in get_adjacent_links(state, from_id):
		if get_neighbor_id(l, from_id) == to_id:
			link = l
			break
	if link == null:
		return {"ok": false, "message": "Districts must be connected."}
	if link["type"] == "sea" and int(from["gunboats"]) < 1:
		return {"ok": false, "message": "Sea transport requires at least 1 gunboat/transport vessel."}

	var r := clampf(ratio, 0.25, 0.9)
	var m_inf: int = int(floor(float(from["forces"]["infantry"]) * r / 100.0)) * 100
	var m_cav: int = int(floor(float(from["forces"]["cavalry"]) * r / 100.0)) * 100
	var m_art: int = int(floor(float(from["forces"]["artillery"]) * r / 100.0)) * 100
	var m_shp: int = int(floor(float(from["forces"]["sharpshooters"]) * r / 100.0)) * 100
	var m_can: int = int(floor(float(from["forces"]["cannons"]) * r))
	var m_sup: int = int(floor(float(from["supplies"]) * minf(0.6, r)))

	var moved_total := m_inf + m_cav + m_art + m_shp
	if moved_total <= 0 and commander_id == "":
		return {"ok": false, "message": "No troops or commander to transfer."}

	from["forces"]["infantry"] = int(from["forces"]["infantry"]) - m_inf
	from["forces"]["cavalry"] = int(from["forces"]["cavalry"]) - m_cav
	from["forces"]["artillery"] = int(from["forces"]["artillery"]) - m_art
	from["forces"]["sharpshooters"] = int(from["forces"]["sharpshooters"]) - m_shp
	from["forces"]["cannons"] = int(from["forces"]["cannons"]) - m_can
	from["supplies"] = int(from["supplies"]) - m_sup

	var prev_total := get_total_men(to["forces"])
	if moved_total > 0:
		var denom: float = maxf(1.0, float(prev_total + moved_total))
		to["forces"]["training"] = int(round((float(to["forces"]["training"]) * prev_total + float(from["forces"]["training"]) * moved_total) / denom))
		to["forces"]["morale"] = int(round((float(to["forces"]["morale"]) * prev_total + float(from["forces"]["morale"]) * moved_total) / denom))

	to["forces"]["infantry"] = int(to["forces"]["infantry"]) + m_inf
	to["forces"]["cavalry"] = int(to["forces"]["cavalry"]) + m_cav
	to["forces"]["artillery"] = int(to["forces"]["artillery"]) + m_art
	to["forces"]["sharpshooters"] = int(to["forces"]["sharpshooters"]) + m_shp
	to["forces"]["cannons"] = int(to["forces"]["cannons"]) + m_can
	to["supplies"] = int(to["supplies"]) + m_sup

	if link["type"] == "sea" and int(from["gunboats"]) > 1:
		from["gunboats"] = int(from["gunboats"]) - 1
		to["gunboats"] = int(to["gunboats"]) + 1

	var cmd_note := ""
	if commander_id != "" and state["commanders"].has(commander_id) and state["commanders"][commander_id]["district_id"] == from_id:
		var cmd: Dictionary = state["commanders"][commander_id]
		cmd["district_id"] = to_id
		cmd["acted"] = true
		cmd_note = " under %s %s" % [cmd["rank"], cmd["short_name"]]

	state["recent_arrows"].append({
		"id": _next_id("arr"), "from_id": from_id, "to_id": to_id,
		"faction": pf, "created_turn": int(state["turn"]), "label": "March",
	})
	var msg := "Transferred %s troops%s from %s to %s via %s." % [format_num(moved_total), cmd_note, from["name"], to["name"], link["type"]]
	add_log(state, "military", msg, to_id)
	return {"ok": true, "message": msg}

static func toggle_commander_autonomy(state: Dictionary, commander_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	if not state["commanders"].has(commander_id):
		return {"ok": false, "message": "Unknown commander."}
	var cmd: Dictionary = state["commanders"][commander_id]
	if cmd["faction"] != pf:
		return {"ok": false, "message": "Commander not under your authority."}
	cmd["autonomous"] = not bool(cmd["autonomous"])
	var msg := ("Delegated autonomous theater command to %s %s." % [cmd["rank"], cmd["name"]]) if cmd["autonomous"] else ("Resumed direct War Department control over %s %s." % [cmd["rank"], cmd["name"]])
	add_log(state, "military", msg, cmd["district_id"])
	return {"ok": true, "message": msg}

static func promote_commander(state: Dictionary, commander_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	if not state["commanders"].has(commander_id):
		return {"ok": false, "message": "Unknown commander."}
	var cmd: Dictionary = state["commanders"][commander_id]
	if cmd["faction"] != pf:
		return {"ok": false, "message": "Commander not under your authority."}
	if int(cmd["rank_level"]) >= 4:
		return {"ok": false, "message": "%s already holds supreme rank (%s)." % [cmd["name"], cmd["rank"]]}
	var cost := 120
	var f_state: Dictionary = state["factions"][pf]
	if int(f_state["treasury"]) < cost:
		return {"ok": false, "message": "Need $%dk for War Department commission & staff expansion." % cost}
	f_state["treasury"] = int(f_state["treasury"]) - cost
	cmd["rank_level"] = int(cmd["rank_level"]) + 1
	var lvl: int = int(cmd["rank_level"])
	cmd["rank"] = "Brig. Gen." if lvl == 2 else ("Maj. Gen." if lvl == 3 else "Lt. Gen.")
	cmd["leadership"] = clampi(int(cmd["leadership"]) + 4, 0, 100)
	cmd["tactics"] = clampi(int(cmd["tactics"]) + 2, 0, 100)
	cmd["politics"] = clampi(int(cmd["politics"]) + 3, 0, 100)
	var msg := "Senate confirmed promotion of %s to %s (+4 LDR, +2 TAC, +3 POL)!" % [cmd["name"], cmd["rank"]]
	add_log(state, "politics", msg, cmd["district_id"])
	return {"ok": true, "message": msg}

static func reassign_commander(state: Dictionary, commander_id: String, target_district_id: String) -> Dictionary:
	var pf: String = state["player_faction"]
	if not state["commanders"].has(commander_id) or not state["districts"].has(target_district_id):
		return {"ok": false, "message": "Invalid commander or destination."}
	var cmd: Dictionary = state["commanders"][commander_id]
	var target: Dictionary = state["districts"][target_district_id]
	if cmd["faction"] != pf or target["owner"] != pf:
		return {"ok": false, "message": "Can only reassign friendly generals to friendly districts."}
	if cmd["district_id"] == target_district_id:
		return {"ok": false, "message": "%s is already stationed in %s." % [cmd["short_name"], target["name"]]}
	if cmd["acted"]:
		return {"ok": false, "message": "%s has already executed orders this month." % cmd["name"]}
	if not target.get("in_supply", true):
		return {"ok": false, "message": "Cannot dispatch staff by rail into a cut-off district."}
	var cost := 25
	var f_state: Dictionary = state["factions"][pf]
	if int(f_state["treasury"]) < cost:
		return {"ok": false, "message": "Need $%dk for special rail & telegraph dispatch." % cost}
	f_state["treasury"] = int(f_state["treasury"]) - cost
	var prev_id: String = cmd["district_id"]
	cmd["district_id"] = target_district_id
	cmd["acted"] = true
	var msg := "%s %s reassigned by rail from %s to %s ($%dk)." % [cmd["rank"], cmd["name"], state["districts"][prev_id]["key_city"], target["key_city"], cost]
	add_log(state, "military", msg, target_district_id)
	return {"ok": true, "message": msg}

static func prepare_invasion(state: Dictionary, from_id: String, target_id: String, commit_ratio: float = 0.75) -> Dictionary:
	var pf: String = state["player_faction"]
	var from: Dictionary = state["districts"][from_id]
	var target: Dictionary = state["districts"][target_id]
	if from["owner"] != pf or target["owner"] == pf:
		return {"ok": false, "message": "You may only invade an adjacent enemy district."}

	var link: Variant = null
	for l in get_adjacent_links(state, from_id):
		if get_neighbor_id(l, from_id) == target_id:
			link = l
			break
	if link == null:
		return {"ok": false, "message": "Target district is not connected."}
	if link["type"] == "sea" and int(from["gunboats"]) < 1:
		return {"ok": false, "message": "An amphibious expedition requires at least 1 gunboat/transport."}

	var cmd: Variant = get_senior_commander(state, from_id, pf)
	if cmd is Dictionary and cmd["acted"]:
		return {"ok": false, "message": "%s has already executed orders this month." % cmd["name"]}
	if int(from["supplies"]) < 45:
		return {"ok": false, "message": "Insufficient supplies (minimum 45) to launch an offensive."}

	var r := clampf(commit_ratio, 0.4, 0.9)
	var att_forces := {
		"infantry": int(floor(float(from["forces"]["infantry"]) * r / 100.0)) * 100,
		"cavalry": int(floor(float(from["forces"]["cavalry"]) * r / 100.0)) * 100,
		"artillery": int(floor(float(from["forces"]["artillery"]) * r / 100.0)) * 100,
		"sharpshooters": int(floor(float(from["forces"]["sharpshooters"]) * r / 100.0)) * 100,
		"cannons": maxi(1 if int(from["forces"]["cannons"]) > 0 else 0, int(floor(float(from["forces"]["cannons"]) * r))),
		"training": int(from["forces"]["training"]),
		"morale": int(from["forces"]["morale"]),
	}
	if get_total_men(att_forces) < 1200:
		return {"ok": false, "message": "Need at least 1,200 committed troops to march into enemy territory."}

	from["forces"]["infantry"] = int(from["forces"]["infantry"]) - int(att_forces["infantry"])
	from["forces"]["cavalry"] = int(from["forces"]["cavalry"]) - int(att_forces["cavalry"])
	from["forces"]["artillery"] = int(from["forces"]["artillery"]) - int(att_forces["artillery"])
	from["forces"]["sharpshooters"] = int(from["forces"]["sharpshooters"]) - int(att_forces["sharpshooters"])
	from["forces"]["cannons"] = int(from["forces"]["cannons"]) - int(att_forces["cannons"])
	from["supplies"] = maxi(0, int(from["supplies"]) - 55)
	if cmd is Dictionary:
		cmd["acted"] = true
		cmd["fatigue"] = clampi(int(cmd["fatigue"]) + 18, 0, 100)

	# Adjoining friendly districts send flank relief reinforcements (KOEI Liberty or Death signature!)
	var reinf_ids: Array = []
	var reinf_men: int = 0
	for adj in get_adjacent_links(state, target_id):
		var nb_id := get_neighbor_id(adj, target_id)
		if nb_id == from_id:
			continue
		var nb: Dictionary = state["districts"][nb_id]
		if nb["owner"] == pf and get_total_men(nb["forces"]) >= 3000:
			reinf_ids.append(nb_id)
			reinf_men += mini(2200, int(round(float(nb["forces"]["infantry"]) * 0.25)))

	var def_cmd: Variant = get_senior_commander(state, target_id, target["owner"])
	var weather := get_weather_for_turn(int(state["month"]), target["biome"])
	var amphibious: bool = link["type"] == "sea" or (link["type"] == "river" and int(from["gunboats"]) > 0)
	var naval_att: int = int(from["gunboats"]) if (target["coastal"] or target["riverine"]) else 0
	var naval_def: int = int(target["gunboats"]) if (target["coastal"] or target["riverine"]) else 0

	var battle := {
		"id": _next_id("bat"),
		"attacker_faction": pf,
		"defender_faction": target["owner"],
		"from_district_id": from_id,
		"target_district_id": target_id,
		"attacker_commander_id": cmd["id"] if cmd is Dictionary else "",
		"defender_commander_id": def_cmd["id"] if def_cmd is Dictionary else "",
		"attacker_forces": att_forces,
		"defender_forces": target["forces"].duplicate(true),
		"defender_militia": int(target["militia"]),
		"reinforcement_district_ids": reinf_ids,
		"reinforcement_men": reinf_men,
		"naval_support_attacker": naval_att,
		"naval_support_defender": naval_def,
		"weather": weather,
		"amphibious": amphibious,
		"fort_level": int(target["fort_level"]),
		"biome": target["biome"],
	}

	target["intel_level"] = 2
	state["pending_battle"] = battle
	state["phase"] = "battle"
	state["recent_arrows"].append({
		"id": _next_id("arr"), "from_id": from_id, "to_id": target_id,
		"faction": pf, "created_turn": int(state["turn"]), "label": "Offensive",
	})

	var att_label: String = ("%s %s" % [cmd["rank"], cmd["name"]]) if cmd is Dictionary else GDData.get_faction_short(pf)
	var def_label: String = ("%s %s" % [def_cmd["rank"], def_cmd["name"]]) if def_cmd is Dictionary else "Enemy garrison officers"
	var def_verb := "holds" if def_cmd is Dictionary else "hold"
	state["dispatch_queue"].append({
		"id": _next_id("disp"),
		"date_label": "%s — FIELD TELEGRAPH" % format_date(int(state["year"]), int(state["month"])).to_upper(),
		"headline": "CAMPAIGN FOR %s" % String(target["key_city"]).to_upper(),
		"subtitle": "%s advances from %s" % [att_label, from["name"]],
		"body": "%s troops have crossed into %s under %s skies%s. %s %s the ground with %s regulars and %s local militia behind Level %d earthworks." % [
			format_num(get_total_men(att_forces)), target["name"], weather.to_lower(),
			(", supported by gunboats along the waterways" if amphibious else ""),
			def_label, def_verb, format_num(get_total_men(target["forces"])), format_num(int(target["militia"])), int(target["fort_level"])
		],
		"quote": "",
		"quote_author": "",
		"kind": "battle_prelude",
		"camera": {
			"start_x": float(from["x"]), "start_y": float(from["y"]), "start_zoom": 1.55,
			"end_x": float(target["x"]), "end_y": float(target["y"]), "end_zoom": 1.95,
		},
		"highlight_district_ids": [from_id, target_id],
		"arrow_from": from_id,
		"arrow_to": target_id,
		"arrow_faction": pf,
	})
	return {"ok": true, "message": "Invasion of %s launched!" % target["name"]}

static func _scale_force(f: Dictionary, loss_rate: float, morale_delta: int) -> Dictionary:
	return {
		"infantry": maxi(0, int(round(float(f["infantry"]) * (1.0 - loss_rate) / 50.0)) * 50),
		"cavalry": maxi(0, int(round(float(f["cavalry"]) * (1.0 - loss_rate * 0.9) / 50.0)) * 50),
		"artillery": maxi(0, int(round(float(f["artillery"]) * (1.0 - loss_rate * 0.75) / 50.0)) * 50),
		"sharpshooters": maxi(0, int(round(float(f["sharpshooters"]) * (1.0 - loss_rate * 0.85) / 50.0)) * 50),
		"cannons": maxi(0, int(round(float(f["cannons"]) * (1.0 - loss_rate * 0.4)))),
		"training": clampi(int(f["training"]) + 4, 0, 100),
		"morale": clampi(int(f["morale"]) + morale_delta, 15, 100),
	}

static func auto_resolve_battle(state: Dictionary, battle: Dictionary) -> Dictionary:
	var att_id: String = battle["attacker_commander_id"]
	var def_id: String = battle["defender_commander_id"]
	var att_cmd: Variant = state["commanders"].get(att_id, null) if att_id != "" else null
	var def_cmd: Variant = state["commanders"].get(def_id, null) if def_id != "" else null
	var target: Dictionary = state["districts"][battle["target_district_id"]]

	var def_comb: Dictionary = battle["defender_forces"].duplicate(true)
	def_comb["infantry"] = int(def_comb["infantry"]) + int(round(float(battle["defender_militia"]) * 0.7))

	var att_pow: float = float(get_combat_power(battle["attacker_forces"], att_cmd, 0)) + float(battle["reinforcement_men"]) * 0.85 + float(battle["naval_support_attacker"]) * 420.0
	var def_pow: float = float(get_combat_power(def_comb, def_cmd, int(battle["fort_level"]))) + float(battle["naval_support_defender"]) * 380.0
	var weather_pen: float = 0.92 if (battle["weather"] == "Rain & Mud" or battle["weather"] == "Winter Frost") else 1.0
	var eff_ratio: float = (att_pow * weather_pen) / maxf(500.0, def_pow) * (0.88 + randf() * 0.24)

	var att_wins: bool = eff_ratio >= 1.05
	var att_loss := clampf((0.16 + 0.14 / maxf(0.6, eff_ratio)) if att_wins else (0.28 + 0.15 / maxf(0.5, eff_ratio)), 0.10, 0.55)
	var def_loss := clampf((0.34 + 0.12 * minf(2.0, eff_ratio)) if att_wins else (0.16 + 0.12 * eff_ratio), 0.10, 0.62)

	var att_surv := _scale_force(battle["attacker_forces"], att_loss, 10 if att_wins else -14)
	var def_surv := _scale_force(battle["defender_forces"], def_loss, -18 if att_wins else 10)
	var att_cas := maxi(100, get_total_men(battle["attacker_forces"]) - get_total_men(att_surv))
	var def_cas := maxi(100, get_total_men(battle["defender_forces"]) - get_total_men(def_surv))

	var att_name: String = att_cmd["name"] if att_cmd is Dictionary else GDData.get_faction_short(battle["attacker_faction"])
	var def_name: String = def_cmd["name"] if def_cmd is Dictionary else GDData.get_faction_short(battle["defender_faction"])

	return {
		"battle_id": battle["id"],
		"target_district_id": battle["target_district_id"],
		"from_district_id": battle["from_district_id"],
		"winner": battle["attacker_faction"] if att_wins else battle["defender_faction"],
		"captured_district": att_wins,
		"attacker_faction": battle["attacker_faction"],
		"defender_faction": battle["defender_faction"],
		"attacker_survivors": att_surv,
		"defender_survivors": def_surv,
		"attacker_casualties": att_cas,
		"defender_casualties": def_cas,
		"turns_fought": clampi(int(round(6.0 + randf() * 5.0)), 4, 12),
		"headline": ("%s FALLS TO %s ARMS" % [String(target["key_city"]).to_upper(), GDData.get_faction_short(battle["attacker_faction"]).to_upper()]) if att_wins else ("%s HOLDS THE LINE AT %s" % [GDData.get_faction_short(battle["defender_faction"]).to_upper(), String(target["key_city"]).to_upper()]),
		"narrative": ("After fierce volleys across %s, %s carried the works and entered %s. Losses: %s attacking, %s defending." % [target["name"], att_name, target["key_city"], format_num(att_cas), format_num(def_cas)]) if att_wins else ("%s repulsed the assault on %s, forcing the invaders back. Losses: %s attacking, %s defending." % [def_name, target["key_city"], format_num(att_cas), format_num(def_cas)]),
	}

static func apply_battle_result(state: Dictionary, result: Dictionary, queue_dispatch: bool = true) -> void:
	var battle: Variant = state["pending_battle"]
	var from: Dictionary = state["districts"][result["from_district_id"]]
	var target: Dictionary = state["districts"][result["target_district_id"]]
	var att_fac: Dictionary = state["factions"][result["attacker_faction"]]
	var def_fac: Dictionary = state["factions"][result["defender_faction"]]

	att_fac["total_casualties"] = int(att_fac["total_casualties"]) + int(result["attacker_casualties"])
	def_fac["total_casualties"] = int(def_fac["total_casualties"]) + int(result["defender_casualties"])
	att_fac["war_weariness"] = clampi(int(att_fac["war_weariness"]) + int(round(float(result["attacker_casualties"]) / 1200.0)), 0, 100)
	def_fac["war_weariness"] = clampi(int(def_fac["war_weariness"]) + int(round(float(result["defender_casualties"]) / 1200.0)), 0, 100)

	if result["captured_district"]:
		att_fac["battles_won"] = int(att_fac["battles_won"]) + 1
		def_fac["battles_lost"] = int(def_fac["battles_lost"]) + 1
		att_fac["approval"] = clampi(int(att_fac["approval"]) + (18 if target["is_capital"] else 7), 0, 100)
		def_fac["approval"] = clampi(int(def_fac["approval"]) - (22 if target["is_capital"] else 8), 0, 100)

		var retreat_to: Variant = null
		for l in get_adjacent_links(state, target["id"]):
			var nb: Dictionary = state["districts"][get_neighbor_id(l, target["id"])]
			if nb["owner"] == result["defender_faction"]:
				retreat_to = nb
				break

		var def_cmds := get_district_commanders(state, target["id"], result["defender_faction"])
		if retreat_to is Dictionary:
			for k in ["infantry", "cavalry", "artillery", "sharpshooters", "cannons"]:
				retreat_to["forces"][k] = int(retreat_to["forces"][k]) + int(result["defender_survivors"][k])
			for c in def_cmds:
				c["district_id"] = retreat_to["id"]
				c["fatigue"] = clampi(int(c["fatigue"]) + 20, 0, 100)
		else:
			var fallback: Variant = null
			for d in state["districts"].values():
				if d["owner"] == result["defender_faction"] and d["id"] != target["id"]:
					fallback = d
					break
			for c in def_cmds:
				if fallback is Dictionary:
					c["district_id"] = fallback["id"]
				c["wounded_turns"] = 1

		target["owner"] = result["attacker_faction"]
		target["forces"] = result["attacker_survivors"].duplicate(true)
		target["militia"] = int(round(float(target["militia"]) * 0.35))
		target["fort_level"] = maxi(0, int(target["fort_level"]) - 1)
		target["support"] = 32
		target["supplies"] = maxi(90, int(round(float(target["supplies"]) * 0.55)))

		if battle is Dictionary and battle["attacker_commander_id"] != "" and state["commanders"].has(battle["attacker_commander_id"]):
			state["commanders"][battle["attacker_commander_id"]]["district_id"] = target["id"]

		if result["attacker_faction"] == "CSA":
			state["factions"]["CSA"]["foreign_recognition"] = clampi(int(state["factions"]["CSA"]["foreign_recognition"]) + 12, 0, 100)
		elif target["id"] in ["new_orleans", "vicksburg", "charleston", "richmond", "atlanta", "wilmington", "mobile"]:
			state["factions"]["CSA"]["foreign_recognition"] = clampi(int(state["factions"]["CSA"]["foreign_recognition"]) - 12, 0, 100)
	else:
		def_fac["battles_won"] = int(def_fac["battles_won"]) + 1
		att_fac["battles_lost"] = int(att_fac["battles_lost"]) + 1
		def_fac["approval"] = clampi(int(def_fac["approval"]) + 6, 0, 100)
		att_fac["approval"] = clampi(int(att_fac["approval"]) - 6, 0, 100)

		for k in ["infantry", "cavalry", "artillery", "sharpshooters", "cannons"]:
			from["forces"][k] = int(from["forces"][k]) + int(result["attacker_survivors"][k])
		target["forces"] = result["defender_survivors"].duplicate(true)
		target["militia"] = int(round(float(target["militia"]) * 0.7))

	# Award Battle Honors & Battlefield Experience (XP) to victorious commander
	var city_short: String = String(target["key_city"]).split("&")[0].strip_edges()
	var win_cid: String = ""
	var lose_cid: String = ""
	if battle is Dictionary:
		win_cid = String(battle["attacker_commander_id"]) if result["captured_district"] else String(battle["defender_commander_id"])
		lose_cid = String(battle["defender_commander_id"]) if result["captured_district"] else String(battle["attacker_commander_id"])
	if win_cid != "" and state["commanders"].has(win_cid):
		var wc: Dictionary = state["commanders"][win_cid]
		wc["battles_won"] = int(wc.get("battles_won", 0)) + 1
		wc["tactics"] = clampi(int(wc["tactics"]) + 2, 0, 99)
		wc["leadership"] = clampi(int(wc["leadership"]) + 1, 0, 99)
		var honor_tag := "Victor of %s" % city_short
		var hlist: Array = wc.get("honors", [])
		if not (honor_tag in hlist):
			hlist.append(honor_tag)
			wc["honors"] = hlist
	if lose_cid != "" and state["commanders"].has(lose_cid):
		var lc: Dictionary = state["commanders"][lose_cid]
		var lose_cas: int = int(result["defender_casualties"]) if result["captured_district"] else int(result["attacker_casualties"])
		if lose_cas >= 3500 and randf() < 0.35:
			lc["wounded_turns"] = maxi(int(lc["wounded_turns"]), 2)
			add_log(state, "military", "%s %s was wounded in action at %s and evacuated for 2 months of convalescence." % [lc["rank"], lc["name"], city_short], target["id"])

	state["pending_battle"] = null
	state["phase"] = "strategic"
	refresh_intel(state)
	refresh_supply_lines(state)
	add_log(state, "military", "%s — %s" % [result["headline"], result["narrative"]], target["id"])

	if queue_dispatch:
		state["dispatch_queue"].append({
			"id": _next_id("disp"),
			"date_label": "%s — AFTER-ACTION DISPATCH" % format_date(int(state["year"]), int(state["month"])).to_upper(),
			"headline": result["headline"],
			"subtitle": "%s (%d tactical phases)" % [target["name"], int(result["turns_fought"])],
			"body": result["narrative"],
			"quote": "", "quote_author": "",
			"kind": "battle_aftermath",
			"camera": {
				"start_x": float(target["x"]), "start_y": float(target["y"]), "start_zoom": 1.95,
				"end_x": float(target["x"]), "end_y": float(target["y"]), "end_zoom": 1.45,
			},
			"highlight_district_ids": [target["id"]],
			"arrow_from": "", "arrow_to": "", "arrow_faction": "",
		})

	check_victory_conditions(state)

# =========================================================================
# QUARTERLY CONGRESS & CABINET COUNCIL
# =========================================================================

static func build_congress_session(state: Dictionary) -> Dictionary:
	var pf: String = state["player_faction"]
	var f_state: Dictionary = state["factions"][pf]
	var ind_sum: int = 0
	for d in state["districts"].values():
		if d["owner"] == pf:
			ind_sum += int(d["industry"])

	var quarter: int = int(floor(float(int(state["month"]) - 1) / 3.0)) + 1
	var q_label := "Q%d %d — %s" % [quarter, int(state["year"]), ("United States Congress & Cabinet" if pf == "USA" else "Confederate Congress in Richmond")]
	var approval: int = int(f_state["approval"])
	var base_app: int = int(round(260.0 + float(ind_sum) * (0.58 if pf == "USA" else 0.48)))
	var granted: int = int(round(float(base_app) * clampf(0.45 + (float(approval) / 100.0) * 0.85, 0.4, 1.35)))
	var passed: bool = approval >= 28

	var speaker: String
	if pf == "USA":
		speaker = "President Abraham Lincoln & Sec. Edwin Stanton" if approval >= 65 else "Joint Committee on the Conduct of the War"
	else:
		speaker = "President Jefferson Davis & Sec. of War" if approval >= 65 else "Confederate Congressional Opposition"

	var commentary: String
	if passed:
		if approval >= 70:
			commentary = "Congress applauds the steady prosecution of the war. Appropriations of $%dk have been voted without dissent." % granted
		else:
			commentary = "Members express impatience over the bloody stalemate, yet vote $%dk in war credits to sustain the armies in the field." % granted
	else:
		commentary = "Alarm sweeps the chamber! With confidence fallen to %d%%, Congress issues a formal CENSURE and cuts appropriations to $%dk. A second censure strips you of supreme command!" % [approval, granted]

	var options: Array
	if pf == "USA":
		options = [
			{"id": "anaconda_surge", "title": "Expand Anaconda Blockade", "subtitle": "Navy Dept. — Sec. Gideon Welles", "cost": 220,
				"effect_text": "+10% Blockade Tightness (raises CSA prices), +2 Gunboats at Washington & Cairo."},
			{"id": "war_bonds", "title": "Jay Cooke War Bond Drive", "subtitle": "Treasury Dept. — Sec. Salmon P. Chase", "cost": 0,
				"effect_text": "+$260k immediate Treasury & +4% Congress Approval."},
			{"id": "volunteer_call", "title": "Presidential Call for Volunteers", "subtitle": "War Dept. — Adj. General", "cost": 180,
				"effect_text": "+1,500 Infantry & +120 Supplies across Washington, Pennsylvania, and Ohio."},
		]
	else:
		options = [
			{"id": "cotton_diplomacy", "title": "King Cotton Envoys to Europe", "subtitle": "State Dept. — Judah P. Benjamin", "cost": 180,
				"effect_text": "+14% Foreign Recognition & lowers CSA coastal market prices by 12%."},
			{"id": "blockade_runners", "title": "Commission Blockade Runners", "subtitle": "Navy Dept. — Sec. Stephen Mallory", "cost": 150,
				"effect_text": "Weakens Union blockade (-8%), delivers +180 Supplies & +2 Cannons to Richmond & Charleston."},
			{"id": "conscription_act", "title": "Conscription & Ordnance Act", "subtitle": "War Dept. — Ordnance Bureau", "cost": 120,
				"effect_text": "+1,400 Infantry in Richmond, Atlanta & Vicksburg; +5% War Weariness."},
		]

	return {
		"quarter_label": q_label,
		"approval": approval,
		"base_appropriation": base_app,
		"granted_budget": granted,
		"confidence_passed": passed,
		"censure_warning": not passed,
		"commentary": commentary,
		"speaker": speaker,
		"options": options,
	}

static func resolve_congress_session(state: Dictionary, option_id: String) -> Dictionary:
	var session: Variant = state["pending_congress"]
	if not (session is Dictionary):
		return {"ok": false, "message": "No active Congressional session."}

	var pf: String = state["player_faction"]
	var f_state: Dictionary = state["factions"][pf]
	f_state["treasury"] = int(f_state["treasury"]) + int(session["granted_budget"])

	if session["censure_warning"]:
		f_state["censure_count"] = int(f_state["censure_count"]) + 1
		if int(f_state["censure_count"]) >= 2:
			state["phase"] = "gameover"
			state["winner"] = GDData.get_enemy_faction(pf)
			state["victory_reason"] = "Relieved of Command by Congress after a second Vote of No Confidence (%s)." % format_date(int(state["year"]), int(state["month"]))
			state["pending_congress"] = null
			return {"ok": true, "message": state["victory_reason"]}

	var chosen: Variant = null
	for o in session["options"]:
		if o["id"] == option_id:
			chosen = o
			break

	if chosen is Dictionary and int(f_state["treasury"]) >= int(chosen["cost"]):
		f_state["treasury"] = int(f_state["treasury"]) - int(chosen["cost"])
		f_state["active_directive"] = chosen["title"]
		if option_id == "anaconda_surge":
			f_state["blockade_strength"] = clampi(int(f_state["blockade_strength"]) + 10, 0, 100)
			if state["districts"]["washington"]["owner"] == "USA":
				state["districts"]["washington"]["gunboats"] = int(state["districts"]["washington"]["gunboats"]) + 2
			if state["districts"]["cairo"]["owner"] == "USA":
				state["districts"]["cairo"]["gunboats"] = int(state["districts"]["cairo"]["gunboats"]) + 2
		elif option_id == "war_bonds":
			f_state["treasury"] = int(f_state["treasury"]) + 260
			f_state["approval"] = clampi(int(f_state["approval"]) + 4, 0, 100)
		elif option_id == "volunteer_call":
			for id in ["washington", "pennsylvania", "ohio"]:
				if state["districts"][id]["owner"] == "USA":
					state["districts"][id]["forces"]["infantry"] = int(state["districts"][id]["forces"]["infantry"]) + 1500
					state["districts"][id]["supplies"] = int(state["districts"][id]["supplies"]) + 120
		elif option_id == "cotton_diplomacy":
			f_state["foreign_recognition"] = clampi(int(f_state["foreign_recognition"]) + 14, 0, 100)
			for d in state["districts"].values():
				if d["owner"] == "CSA" and d["coastal"]:
					d["market_price"] = clampi(int(d["market_price"]) - 12, 75, 200)
		elif option_id == "blockade_runners":
			state["factions"]["USA"]["blockade_strength"] = clampi(int(state["factions"]["USA"]["blockade_strength"]) - 8, 10, 100)
			for id in ["richmond", "charleston"]:
				if state["districts"][id]["owner"] == "CSA":
					state["districts"][id]["supplies"] = int(state["districts"][id]["supplies"]) + 180
					state["districts"][id]["forces"]["cannons"] = int(state["districts"][id]["forces"]["cannons"]) + 2
		elif option_id == "conscription_act":
			f_state["war_weariness"] = clampi(int(f_state["war_weariness"]) + 5, 0, 100)
			for id in ["richmond", "atlanta", "vicksburg"]:
				if state["districts"][id]["owner"] == "CSA":
					state["districts"][id]["forces"]["infantry"] = int(state["districts"][id]["forces"]["infantry"]) + 1400
		add_log(state, "politics", "%s: Voted $%dk & enacted \"%s\"." % [session["quarter_label"], int(session["granted_budget"]), chosen["title"]])
	else:
		add_log(state, "politics", "%s: Voted $%dk in war appropriations." % [session["quarter_label"], int(session["granted_budget"])])

	state["pending_congress"] = null
	state["phase"] = "strategic"
	check_victory_conditions(state)
	return {"ok": true, "message": "Congressional appropriations enacted."}

# =========================================================================
# STRATEGIC AI & END OF MONTH
# =========================================================================

static func _run_strategic_ai(state: Dictionary, faction: String, only_autonomous: bool) -> void:
	var f_state: Dictionary = state["factions"][faction]
	var season := get_season(int(state["month"]))

	for d in state["districts"].values():
		if d["owner"] != faction:
			continue
		var cmd: Variant = get_senior_commander(state, d["id"], faction)
		if only_autonomous and (not (cmd is Dictionary) or not cmd["autonomous"]):
			continue

		var has_adj_enemy := false
		for l in get_adjacent_links(state, d["id"]):
			if state["districts"][get_neighbor_id(l, d["id"])]["owner"] != faction:
				has_adj_enemy = true
				break

		if int(d["supplies"]) < 180 and int(f_state["treasury"]) >= 110:
			f_state["treasury"] = int(f_state["treasury"]) - 95
			d["supplies"] = int(d["supplies"]) + 200
		if has_adj_enemy and get_total_men(d["forces"]) < 11000 and int(f_state["treasury"]) >= 120:
			f_state["treasury"] = int(f_state["treasury"]) - 90
			d["forces"]["infantry"] = int(d["forces"]["infantry"]) + 1100
		if has_adj_enemy and int(d["fort_level"]) < 2 and int(f_state["treasury"]) >= 180 and randf() < 0.35:
			f_state["treasury"] = int(f_state["treasury"]) - 150
			d["fort_level"] = int(d["fort_level"]) + 1
		if cmd is Dictionary and int(cmd["rank_level"]) >= 2 and int(d["militia"]) >= 600:
			d["forces"]["infantry"] = int(d["forces"]["infantry"]) + int(d["militia"])
			d["militia"] = 0

	var max_off := 1 if season == "Winter" else 2
	var launched := 0
	for d in state["districts"].values():
		if launched >= max_off:
			break
		if d["owner"] != faction:
			continue
		var cmd: Variant = get_senior_commander(state, d["id"], faction)
		if only_autonomous and (not (cmd is Dictionary) or not cmd["autonomous"]):
			continue
		if cmd is Dictionary and cmd["acted"]:
			continue
		if int(d["supplies"]) < 110 or get_total_men(d["forces"]) < 6500:
			continue

		var best_target: Variant = null
		var best_score: float = 0.0
		for l in get_adjacent_links(state, d["id"]):
			var target: Dictionary = state["districts"][get_neighbor_id(l, d["id"])]
			if target["owner"] == faction:
				continue
			if l["type"] == "sea" and int(d["gunboats"]) < 1:
				continue
			var my_pow: float = float(get_combat_power(d["forces"], cmd, 0)) * 0.72
			var def_cmd: Variant = get_senior_commander(state, target["id"], target["owner"])
			var their_pow: float = float(get_combat_power(target["forces"], def_cmd, int(target["fort_level"])))
			var score: float = my_pow / maxf(800.0, their_pow) + (0.35 if target["is_capital"] else 0.0)
			if score > 1.18 and score > best_score:
				best_score = score
				best_target = target

		if best_target is Dictionary:
			launched += 1
			var ratio := 0.70
			var att_forces := {
				"infantry": int(floor(float(d["forces"]["infantry"]) * ratio / 100.0)) * 100,
				"cavalry": int(floor(float(d["forces"]["cavalry"]) * ratio / 100.0)) * 100,
				"artillery": int(floor(float(d["forces"]["artillery"]) * ratio / 100.0)) * 100,
				"sharpshooters": int(floor(float(d["forces"]["sharpshooters"]) * ratio / 100.0)) * 100,
				"cannons": int(floor(float(d["forces"]["cannons"]) * ratio)),
				"training": int(d["forces"]["training"]),
				"morale": int(d["forces"]["morale"]),
			}
			for k in ["infantry", "cavalry", "artillery", "sharpshooters", "cannons"]:
				d["forces"][k] = int(d["forces"][k]) - int(att_forces[k])
			d["supplies"] = maxi(0, int(d["supplies"]) - 55)
			if cmd is Dictionary:
				cmd["acted"] = true

			var def_cmd: Variant = get_senior_commander(state, best_target["id"], best_target["owner"])
			var battle := {
				"id": _next_id("bat"),
				"attacker_faction": faction,
				"defender_faction": best_target["owner"],
				"from_district_id": d["id"],
				"target_district_id": best_target["id"],
				"attacker_commander_id": cmd["id"] if cmd is Dictionary else "",
				"defender_commander_id": def_cmd["id"] if def_cmd is Dictionary else "",
				"attacker_forces": att_forces,
				"defender_forces": best_target["forces"].duplicate(true),
				"defender_militia": int(best_target["militia"]),
				"reinforcement_district_ids": [],
				"reinforcement_men": 0,
				"naval_support_attacker": int(d["gunboats"]) if (best_target["coastal"] or best_target["riverine"]) else 0,
				"naval_support_defender": int(best_target["gunboats"]) if (best_target["coastal"] or best_target["riverine"]) else 0,
				"weather": get_weather_for_turn(int(state["month"]), best_target["biome"]),
				"amphibious": false,
				"fort_level": int(best_target["fort_level"]),
				"biome": best_target["biome"],
			}
			state["recent_arrows"].append({
				"id": _next_id("arr"), "from_id": d["id"], "to_id": best_target["id"],
				"faction": faction, "created_turn": int(state["turn"]), "label": "Attack",
			})

			if best_target["owner"] == state["player_faction"] and state["pending_battle"] == null:
				state["pending_battle"] = battle
				state["phase"] = "battle"
				var att_lbl: String = ("%s %s" % [cmd["rank"], cmd["name"]]) if cmd is Dictionary else GDData.get_faction_short(faction)
				state["dispatch_queue"].append({
					"id": _next_id("disp"),
					"date_label": "%s — URGENT TELEGRAM" % format_date(int(state["year"]), int(state["month"])).to_upper(),
					"headline": "ENEMY ADVANCE ON %s!" % String(best_target["key_city"]).to_upper(),
					"subtitle": "%s marches from %s" % [att_lbl, d["name"]],
					"body": "Picket lines report %s %s troops advancing on %s! Prepare to take tactical command of the defense or delegate to your field commander." % [format_num(get_total_men(att_forces)), GDData.get_faction_short(faction), best_target["name"]],
					"quote": "", "quote_author": "",
					"kind": "battle_prelude",
					"camera": {
						"start_x": float(d["x"]), "start_y": float(d["y"]), "start_zoom": 1.5,
						"end_x": float(best_target["x"]), "end_y": float(best_target["y"]), "end_zoom": 1.95,
					},
					"highlight_district_ids": [d["id"], best_target["id"]],
					"arrow_from": d["id"], "arrow_to": best_target["id"], "arrow_faction": faction,
				})
				return
			else:
				state["pending_battle"] = battle
				var res := auto_resolve_battle(state, battle)
				apply_battle_result(state, res, best_target["owner"] == state["player_faction"] or faction == state["player_faction"])

static func check_victory_conditions(state: Dictionary) -> void:
	if state["phase"] == "gameover":
		return
	var total_d: int = state["districts"].size()
	var usa_c := count_faction_districts(state, "USA")
	var csa_c := count_faction_districts(state, "CSA")
	if (state["districts"]["richmond"]["owner"] == "USA" and usa_c >= 32) or usa_c >= 36:
		state["phase"] = "gameover"
		state["winner"] = "USA"
		state["victory_reason"] = "Richmond has fallen and Union armies command %d of %d military districts. The Union is preserved!" % [usa_c, total_d]
	elif (state["districts"]["washington"]["owner"] == "CSA" and csa_c >= 28) or csa_c >= 34:
		state["phase"] = "gameover"
		state["winner"] = "CSA"
		state["victory_reason"] = "Washington, D.C. has fallen and Confederate forces hold %d of %d districts. Independence is won!" % [csa_c, total_d]
	elif int(state["factions"]["CSA"]["foreign_recognition"]) >= 100:
		state["phase"] = "gameover"
		state["winner"] = "CSA"
		state["victory_reason"] = "Great Britain and France formally recognize the Confederacy and break the blockade!"
	elif int(state["year"]) >= 1865 and int(state["month"]) >= 5:
		state["phase"] = "gameover"
		state["winner"] = "USA" if usa_c >= 26 else "CSA"
		state["victory_reason"] = ("By Spring 1865, Federal armies hold %d of %d districts and the rebellion collapses." % [usa_c, total_d]) if state["winner"] == "USA" else ("By Spring 1865, Northern war weariness forces an armistice (%d CSA districts held)." % csa_c)

static func _trigger_historical_events(state: Dictionary) -> void:
	var key := "%d_%d" % [int(state["year"]), int(state["month"])]
	if key in state["fired_events"]:
		return
	if int(state["year"]) == 1861 and int(state["month"]) == 12:
		state["fired_events"].append(key)
		state["dispatch_queue"].append({
			"id": _next_id("disp"), "date_label": "DECEMBER 1861 — WINTER QUARTERS",
			"headline": "THE FIRST HARD WINTER", "subtitle": "Campfires along the Potomac and the Cumberland",
			"body": "What both capitals believed would be a ninety-day promenade has hardened into a continental struggle. Armies dig into winter quarters while foundries cast rifled artillery.",
			"quote": "", "quote_author": "", "kind": "season",
			"camera": {"start_x": 1308.0, "start_y": 264.0, "start_zoom": 1.65, "end_x": 742.0, "end_y": 416.0, "end_zoom": 1.38},
			"highlight_district_ids": ["northern_va", "nashville"], "arrow_from": "", "arrow_to": "", "arrow_faction": "",
		})
	elif int(state["year"]) == 1862 and int(state["month"]) == 3:
		state["fired_events"].append(key)
		state["districts"]["washington"]["gunboats"] = int(state["districts"]["washington"]["gunboats"]) + 1
		state["districts"]["richmond"]["gunboats"] = int(state["districts"]["richmond"]["gunboats"]) + 1
		state["dispatch_queue"].append({
			"id": _next_id("disp"), "date_label": "MARCH 1862 — HAMPTON ROADS",
			"headline": "THE AGE OF IRONCLADS", "subtitle": "USS Monitor meets CSS Virginia",
			"body": "Wooden walls have yielded to plates of rolled iron. Both naval departments have launched armored gunboats onto the James and western rivers.",
			"quote": "", "quote_author": "", "kind": "historic_event",
			"camera": {"start_x": 1424.0, "start_y": 368.0, "start_zoom": 1.9, "end_x": 1338.0, "end_y": 326.0, "end_zoom": 1.5},
			"highlight_district_ids": ["norfolk", "richmond", "washington"], "arrow_from": "", "arrow_to": "", "arrow_faction": "",
		})
	elif int(state["year"]) == 1862 and int(state["month"]) == 4:
		state["fired_events"].append(key)
		state["dispatch_queue"].append({
			"id": _next_id("disp"), "date_label": "APRIL 1862 — SHILOH & THE TENNESSEE RIVER",
			"headline": "THE HORNET'S NEST", "subtitle": "Bloody Spring along the Western Rivers",
			"body": "Two days of ferocious woodland combat at Shiloh have shattered every illusion of a short war. Both sides rush reinforcements by steamboat and rail toward the Mississippi corridor.",
			"quote": "I saw an open field so covered with dead that it would have been possible to walk across the clearing stepping on dead bodies without a foot touching the ground.",
			"quote_author": "Ulysses S. Grant", "kind": "historic_event",
			"camera": {"start_x": 626.0, "start_y": 438.0, "start_zoom": 1.85, "end_x": 508.0, "end_y": 466.0, "end_zoom": 1.42},
			"highlight_district_ids": ["shiloh", "corinth", "memphis"], "arrow_from": "", "arrow_to": "", "arrow_faction": "",
		})
	elif int(state["year"]) == 1863 and int(state["month"]) == 1:
		state["fired_events"].append(key)
		state["factions"]["USA"]["approval"] = clampi(int(state["factions"]["USA"]["approval"]) + 6, 0, 100)
		state["factions"]["CSA"]["foreign_recognition"] = clampi(int(state["factions"]["CSA"]["foreign_recognition"]) - 18, 0, 100)
		state["dispatch_queue"].append({
			"id": _next_id("disp"), "date_label": "JANUARY 1, 1863 — A NEW BIRTH OF FREEDOM",
			"headline": "THE EMANCIPATION PROCLAMATION", "subtitle": "Executive Mansion, Washington, D.C.",
			"body": "President Lincoln has signed the Emancipation Proclamation, transforming the conflict into a war for both Union and liberty, dealing a heavy blow to Southern hopes of European intervention.",
			"quote": "I never, in my life, felt more certain that I was doing right, than I do in signing this paper.",
			"quote_author": "Abraham Lincoln, January 1, 1863", "kind": "historic_event",
			"camera": {"start_x": 1325.0, "start_y": 200.0, "start_zoom": 1.85, "end_x": 960.0, "end_y": 540.0, "end_zoom": 1.2},
			"highlight_district_ids": ["washington"], "arrow_from": "", "arrow_to": "", "arrow_faction": "",
		})
	elif int(state["year"]) == 1863 and int(state["month"]) == 11:
		state["fired_events"].append(key)
		state["factions"]["USA"]["approval"] = clampi(int(state["factions"]["USA"]["approval"]) + 8, 0, 100)
		state["dispatch_queue"].append({
			"id": _next_id("disp"), "date_label": "NOVEMBER 19, 1863 — SOLDIERS' NATIONAL CEMETERY",
			"headline": "THE GETTYSBURG ADDRESS", "subtitle": "Gettysburg, Pennsylvania",
			"body": "Standing beside the graves of the fallen in Pennsylvania, President Lincoln has rededicated the Republic to the proposition that government of the people, by the people, for the people shall not perish from the earth.",
			"quote": "That these dead shall not have died in vain — that this nation, under God, shall have a new birth of freedom.",
			"quote_author": "Abraham Lincoln, November 19, 1863", "kind": "historic_event",
			"camera": {"start_x": 1292.0, "start_y": 92.0, "start_zoom": 1.9, "end_x": 1325.0, "end_y": 200.0, "end_zoom": 1.38},
			"highlight_district_ids": ["pennsylvania", "washington"], "arrow_from": "", "arrow_to": "", "arrow_faction": "",
		})
	elif int(state["year"]) == 1864 and int(state["month"]) == 11:
		state["fired_events"].append(key)
		var usa_app: int = int(state["factions"]["USA"]["approval"])
		if usa_app >= 55:
			state["factions"]["USA"]["approval"] = clampi(usa_app + 12, 0, 100)
			state["factions"]["CSA"]["foreign_recognition"] = clampi(int(state["factions"]["CSA"]["foreign_recognition"]) - 20, 0, 100)
			state["dispatch_queue"].append({
				"id": _next_id("disp"), "date_label": "NOVEMBER 1864 — PRESIDENTIAL ELECTION",
				"headline": "LINCOLN RE-ELECTED IN A LANDSLIDE", "subtitle": "Soldiers' Ballots Carry the Union Ticket",
				"body": "Buoyed by battlefield progress and overwhelming ballots from regiments in the field, President Lincoln wins a resounding second term — ending Confederate hopes of a negotiated Northern armistice.",
				"quote": "With malice toward none; with charity for all; let us strive on to finish the work we are in.",
				"quote_author": "Abraham Lincoln", "kind": "historic_event",
				"camera": {"start_x": 1325.0, "start_y": 200.0, "start_zoom": 1.85, "end_x": 1338.0, "end_y": 326.0, "end_zoom": 1.42},
				"highlight_district_ids": ["washington", "richmond"], "arrow_from": "", "arrow_to": "", "arrow_faction": "",
			})
		else:
			state["factions"]["USA"]["approval"] = clampi(usa_app - 10, 10, 100)
			state["factions"]["CSA"]["foreign_recognition"] = clampi(int(state["factions"]["CSA"]["foreign_recognition"]) + 14, 0, 100)
			state["dispatch_queue"].append({
				"id": _next_id("disp"), "date_label": "NOVEMBER 1864 — PRESIDENTIAL ELECTION",
				"headline": "PEACE DEMOCRATS SURGE AT THE POLLS", "subtitle": "War Weariness Grips the Northern States",
				"body": "Bitter casualties and stalled fronts have shaken Northern resolve. Peace advocates gain major leverage in Congress while European chancelleries reconsider recognizing Richmond.",
				"quote": "The Union must be saved swiftly, lest exhaustion undo four years of sacrifice.",
				"quote_author": "New York Tribune, November 1864", "kind": "historic_event",
				"camera": {"start_x": 1445.0, "start_y": 92.0, "start_zoom": 1.75, "end_x": 1325.0, "end_y": 200.0, "end_zoom": 1.38},
				"highlight_district_ids": ["philadelphia", "washington"], "arrow_from": "", "arrow_to": "", "arrow_faction": "",
			})

static func end_month_turn(state: Dictionary) -> void:
	if state["phase"] != "strategic":
		return
	_run_strategic_ai(state, state["player_faction"], true)
	if state["phase"] != "strategic":
		return
	_run_strategic_ai(state, GDData.get_enemy_faction(state["player_faction"]), false)
	if state["pending_battle"] != null or state["phase"] != "strategic":
		return
	advance_calendar_and_economy(state)

static func advance_calendar_and_economy(state: Dictionary) -> void:
	state["turn"] = int(state["turn"]) + 1
	state["month"] = int(state["month"]) + 1
	if int(state["month"]) > 12:
		state["month"] = 1
		state["year"] = int(state["year"]) + 1

	var season := get_season(int(state["month"]))
	var blockade: float = float(state["factions"]["USA"]["blockade_strength"])
	refresh_supply_lines(state)

	for c in state["commanders"].values():
		c["acted"] = false
		c["fatigue"] = maxi(0, int(c["fatigue"]) - 12)
		if int(c["wounded_turns"]) > 0:
			c["wounded_turns"] = int(c["wounded_turns"]) - 1

	var kept_arrows: Array = []
	for a in state["recent_arrows"]:
		if int(state["turn"]) - int(a["created_turn"]) <= 2:
			kept_arrows.append(a)
	state["recent_arrows"] = kept_arrows

	for d in state["districts"].values():
		var f_state: Dictionary = state["factions"][d["owner"]]
		var supplied: bool = d.get("in_supply", true)
		var tax: int = int(round(float(d["industry"]) * (0.22 if d["rail_damaged"] else 0.38) * (0.5 + float(d["support"]) / 200.0)))
		if supplied:
			f_state["treasury"] = int(f_state["treasury"]) + tax

		var prod: int = int(round(float(d["industry"]) * (0.72 if supplied else 0.15) * (0.65 if season == "Winter" else 1.0)))
		var cons: int = int(round(float(get_total_men(d["forces"])) / 280.0)) + (0 if supplied else 40)
		d["supplies"] = clampi(int(d["supplies"]) + prod - cons, 0, 1200)

		if not supplied and int(d["supplies"]) < 80 and get_total_men(d["forces"]) > 0:
			d["forces"]["morale"] = clampi(int(d["forces"]["morale"]) - 6, 15, 100)
		if int(d["supplies"]) == 0 and get_total_men(d["forces"]) > 0:
			d["forces"]["morale"] = clampi(int(d["forces"]["morale"]) - 10, 15, 100)
			d["forces"]["infantry"] = maxi(0, int(d["forces"]["infantry"]) - 200)
		if season == "Winter" and get_total_men(d["forces"]) > 3000:
			d["forces"]["infantry"] = maxi(0, int(d["forces"]["infantry"]) - 100)
		if int(d["support"]) >= 65 and int(d["militia"]) < 2200:
			d["militia"] = mini(2200, int(d["militia"]) + 150)

		if d["owner"] == "CSA":
			var target_p: float = 92.0 + blockade * 0.85 + (12.0 if d["coastal"] else 0.0) + (18.0 if d["rail_damaged"] else 0.0) + (20.0 if not supplied else 0.0)
			d["market_price"] = clampi(int(round(float(d["market_price"]) * 0.65 + target_p * 0.35)), 80, 200)
		else:
			var target_p: float = 80.0 + float(state["factions"]["USA"]["war_weariness"]) * 0.45 + (15.0 if d["rail_damaged"] else 0.0) + (20.0 if not supplied else 0.0)
			d["market_price"] = clampi(int(round(float(d["market_price"]) * 0.65 + target_p * 0.35)), 70, 150)

	if state["player_faction"] == "USA":
		if state["naval_strategy"] == "blockade":
			state["factions"]["USA"]["blockade_strength"] = clampi(int(state["factions"]["USA"]["blockade_strength"]) + 2, 0, 100)
		elif state["naval_strategy"] == "riverine":
			for id in ["cairo", "memphis", "vicksburg"]:
				if state["districts"][id]["owner"] == "USA":
					state["districts"][id]["supplies"] = int(state["districts"][id]["supplies"]) + 35
	else:
		if state["naval_strategy"] == "raiders":
			state["factions"]["USA"]["blockade_strength"] = clampi(int(state["factions"]["USA"]["blockade_strength"]) - 1, 10, 100)
			state["factions"]["CSA"]["treasury"] = int(state["factions"]["CSA"]["treasury"]) + 45

	for fac in ["USA", "CSA"]:
		var owned := count_faction_districts(state, fac)
		var f_s: Dictionary = state["factions"][fac]
		var delta := 1 if owned >= 25 else (-2 if owned <= 18 else 0)
		if int(f_s["war_weariness"]) > 55:
			delta -= 1
		f_s["approval"] = clampi(int(f_s["approval"]) + delta, 10, 100)

	refresh_intel(state)
	refresh_supply_lines(state)
	_trigger_historical_events(state)
	record_chronicle_snapshot(state)
	check_victory_conditions(state)

	if state["phase"] == "strategic" and int(state["month"]) in [1, 4, 7, 10]:
		state["pending_congress"] = build_congress_session(state)
		state["phase"] = "congress"

# =========================================================================
# NATIVE GODOT user://saves/ PERSISTENCE
# =========================================================================

static func save_campaign(state: Dictionary, slot: String = "campaign_slot_1") -> Dictionary:
	DirAccess.make_dir_recursive_absolute("user://saves")
	var path := "user://saves/%s.json" % slot
	var label := "%s — %s (Turn %d)" % [GDData.get_faction_short(state["player_faction"]), format_date(int(state["year"]), int(state["month"])), int(state["turn"])]
	var payload := {"slot": slot, "label": label, "state": state}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "message": "Unable to write save archive."}
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return {"ok": true, "message": "Saved \"%s\" to Godot user://saves/." % label}

static func load_campaign(slot: String = "campaign_slot_1") -> Variant:
	var path := "user://saves/%s.json" % slot
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary and parsed.has("state"):
		return parsed["state"]
	return null

static func list_save_slots() -> Array:
	var out: Array = []
	var dir := DirAccess.open("user://saves")
	if dir == null:
		return out
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if fname.ends_with(".json"):
			var f := FileAccess.open("user://saves/" + fname, FileAccess.READ)
			if f != null:
				var parsed: Variant = JSON.parse_string(f.get_as_text())
				f.close()
				if parsed is Dictionary:
					out.append({
						"slot": fname.trim_suffix(".json"),
						"label": parsed.get("label", fname),
					})
		fname = dir.get_next()
	dir.list_dir_end()
	return out

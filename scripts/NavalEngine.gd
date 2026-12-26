class_name NavalEngine
extends RefCounted

## Tactical Civil War Ironclad River & Harbor Engagement Engine (10x6 hex waterway).
## Supports Union Monitors, Timberclads, Confederate Casemate Rams, Torpedo Minefields,
## Shoreline Fort Batteries, Iron Prow Ramming, and Naval Commander Cut-In Orders.

const GDData = preload("res://scripts/GameData.gd")
const Sim = preload("res://scripts/Simulation.gd")
const Tac = preload("res://scripts/TacticalEngine.gd")

const USA_SHIP_NAMES: Array[String] = [
	"USS Monitor", "USS Carondelet", "USS Cairo", "USS Weehawken", "USS Hartford", "USS Benton"
]
const CSA_SHIP_NAMES: Array[String] = [
	"CSS Virginia", "CSS Arkansas", "CSS Tennessee", "CSS Albemarle", "CSS Atlanta", "CSS Manassas"
]

static func _generate_channel(is_coastal: bool, fort_level: int, def_faction: String) -> Array:
	var cols := 10
	var rows := 6
	var grid: Array = []
	for r in range(rows):
		var row_arr: Array = []
		for c in range(cols):
			row_arr.append({"col": c, "row": r, "terrain": "water", "owner": ""})
		grid.append(row_arr)

	# Shorelines & fort bluffs on the right edge (and river banks for riverine engagements)
	for c in range(cols):
		if not is_coastal and (c >= 2 and c <= 7):
			if c % 3 == 0:
				grid[0][c]["terrain"] = "shoal"
				grid[rows - 1][c]["terrain"] = "shoal"
	grid[0][cols - 1]["terrain"] = "shore"
	grid[rows - 1][cols - 1]["terrain"] = "shore"

	# Shoals & Confederate torpedo (naval mine) line across the approach
	grid[2][4]["terrain"] = "shoal"
	grid[4][5]["terrain"] = "shoal"
	grid[1][6]["terrain"] = "torpedo"
	grid[3][6]["terrain"] = "torpedo"
	grid[4][6]["terrain"] = "torpedo"

	# Coastal/River Masonry Fort Batteries
	if fort_level >= 1:
		grid[1][8]["terrain"] = "fort_battery"
		grid[1][8]["owner"] = def_faction
	if fort_level >= 2:
		grid[4][8]["terrain"] = "fort_battery"
		grid[4][8]["owner"] = def_faction
	if fort_level >= 3:
		grid[2][9]["terrain"] = "fort_battery"
		grid[2][9]["owner"] = def_faction

	return grid

static func create_naval_battle(state: Dictionary, from_id: String, target_id: String) -> Dictionary:
	var from_d: Dictionary = state["districts"][from_id]
	var target_d: Dictionary = state["districts"][target_id]
	var att_fac: String = from_d["owner"]
	var def_fac: String = target_d["owner"]
	var is_coastal: bool = bool(target_d["coastal"])
	var fort_lvl: int = int(target_d["fort_level"])
	var grid := _generate_channel(is_coastal, fort_lvl, def_fac)

	var ships: Array = []
	var att_boats: int = clampi(int(from_d["gunboats"]), 1, 5)
	var def_boats: int = clampi(int(target_d["gunboats"]), 0, 4)

	var att_slots: Array = [Vector2i(1, 1), Vector2i(1, 3), Vector2i(1, 4), Vector2i(0, 2), Vector2i(0, 4)]
	for i in range(att_boats):
		var pos: Vector2i = att_slots[i]
		var is_usa := att_fac == "USA"
		var ship_class := ("monitor" if i % 2 == 0 else "gunboat") if is_usa else "ram"
		var sname := USA_SHIP_NAMES[i % USA_SHIP_NAMES.size()] if is_usa else CSA_SHIP_NAMES[i % CSA_SHIP_NAMES.size()]
		ships.append({
			"id": "att_ship_%d" % i,
			"name": sname,
			"faction": att_fac,
			"ship_class": ship_class,
			"hp": 120 if ship_class == "ram" else (110 if ship_class == "monitor" else 85),
			"max_hp": 120 if ship_class == "ram" else (110 if ship_class == "monitor" else 85),
			"armor": 5 if ship_class == "ram" else (4 if ship_class == "monitor" else 2),
			"firepower": 34 if ship_class == "monitor" else (30 if ship_class == "ram" else 24),
			"range": 3 if ship_class == "monitor" else 2,
			"mp": 4 if ship_class == "gunboat" else 3,
			"col": pos.x, "row": pos.y,
			"moved": false, "acted": false, "sunk": false, "is_fort": false,
		})

	var def_slots: Array = [Vector2i(7, 2), Vector2i(7, 3), Vector2i(7, 1), Vector2i(7, 4)]
	for i in range(def_boats):
		var pos: Vector2i = def_slots[i]
		var is_usa := def_fac == "USA"
		var ship_class := ("monitor" if i % 2 == 0 else "gunboat") if is_usa else "ram"
		var sname := USA_SHIP_NAMES[i % USA_SHIP_NAMES.size()] if is_usa else CSA_SHIP_NAMES[i % CSA_SHIP_NAMES.size()]
		ships.append({
			"id": "def_ship_%d" % i,
			"name": sname,
			"faction": def_fac,
			"ship_class": ship_class,
			"hp": 120 if ship_class == "ram" else (110 if ship_class == "monitor" else 85),
			"max_hp": 120 if ship_class == "ram" else (110 if ship_class == "monitor" else 85),
			"armor": 5 if ship_class == "ram" else (4 if ship_class == "monitor" else 2),
			"firepower": 34 if ship_class == "monitor" else (30 if ship_class == "ram" else 24),
			"range": 3 if ship_class == "monitor" else 2,
			"mp": 4 if ship_class == "gunboat" else 3,
			"col": pos.x, "row": pos.y,
			"moved": false, "acted": false, "sunk": false, "is_fort": false,
		})

	# Add masonry harbor/bluff Fort Batteries as defensive gun emplacements
	var fort_idx := 0
	for r in range(6):
		for c in range(10):
			if grid[r][c]["terrain"] == "fort_battery":
				fort_idx += 1
				ships.append({
					"id": "def_fort_%d" % fort_idx,
					"name": "%s Water Battery #%d" % [String(target_d["key_city"]).split("&")[0].strip_edges(), fort_idx],
					"faction": def_fac,
					"ship_class": "fort",
					"hp": 130, "max_hp": 130, "armor": 5, "firepower": 32, "range": 3, "mp": 0,
					"col": c, "row": r,
					"moved": true, "acted": false, "sunk": false, "is_fort": true,
				})

	var att_cmd: Variant = Sim.get_senior_commander(state, from_id, att_fac)
	var def_cmd: Variant = Sim.get_senior_commander(state, target_id, def_fac)
	var nb := {
		"from_district_id": from_id,
		"target_district_id": target_id,
		"target_name": target_d["name"],
		"target_city": target_d["key_city"],
		"is_coastal": is_coastal,
		"attacker_faction": att_fac,
		"defender_faction": def_fac,
		"player_faction": state["player_faction"],
		"active_faction": att_fac,
		"attacker_commander": att_cmd,
		"defender_commander": def_cmd,
		"cols": 10, "rows": 6,
		"grid": grid,
		"ships": ships,
		"turn": 1, "max_turns": 8,
		"selected_ship_id": ships[0]["id"] if ships.size() > 0 else "",
		"order_used": {"USA": false, "CSA": false},
		"order_buff": {"USA": "", "CSA": ""},
		"active_cutin": null,
		"fx": [],
		"log": ["Steam rises over %s! %s ironclads advance into the channel against %s batteries." % [target_d["key_city"], GDData.get_faction_short(att_fac), GDData.get_faction_short(def_fac)]],
		"finished": false,
		"winner": "",
	}
	return nb

static func find_ship(nb: Dictionary, ship_id: String) -> Variant:
	for s in nb["ships"]:
		if s["id"] == ship_id:
			return s
	return null

static func get_ship_at(nb: Dictionary, col: int, row: int) -> Variant:
	for s in nb["ships"]:
		if not s["sunk"] and int(s["hp"]) > 0 and int(s["col"]) == col and int(s["row"]) == row:
			return s
	return null

static func get_reachable_water(nb: Dictionary, ship: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if ship["sunk"] or ship["moved"] or ship["is_fort"]:
		return out
	var mp: int = int(ship["mp"]) + (1 if nb["order_buff"].get(ship["faction"], "") == "full_steam" else 0)
	var visited: Dictionary = {}
	var start_k := "%d,%d" % [int(ship["col"]), int(ship["row"])]
	visited[start_k] = 0
	var queue: Array = [{"col": int(ship["col"]), "row": int(ship["row"]), "cost": 0}]

	while queue.size() > 0:
		var cur: Dictionary = queue.pop_front()
		for pt in Tac.get_hex_neighbors(cur["col"], cur["row"], nb["cols"], nb["rows"]):
			var tile: Dictionary = nb["grid"][pt.y][pt.x]
			if tile["terrain"] in ["shore", "fort_battery"]:
				continue
			if get_ship_at(nb, pt.x, pt.y) != null:
				continue
			var step := 2 if tile["terrain"] == "shoal" else 1
			var nc: int = int(cur["cost"]) + step
			if nc > mp:
				continue
			var k := "%d,%d" % [pt.x, pt.y]
			if not visited.has(k) or int(visited[k]) > nc:
				visited[k] = nc
				out[k] = true
				queue.append({"col": pt.x, "row": pt.y, "cost": nc})
	return out

static func get_targetable_ships(nb: Dictionary, ship: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if ship["sunk"] or ship["acted"]:
		return out
	var rng: int = int(ship["range"])
	for e in nb["ships"]:
		if e["sunk"] or e["faction"] == ship["faction"] or int(e["hp"]) <= 0:
			continue
		if Tac.hex_distance(int(ship["col"]), int(ship["row"]), int(e["col"]), int(e["row"])) <= rng:
			out[e["id"]] = true
	return out

static func move_ship(nb: Dictionary, ship_id: String, col: int, row: int) -> bool:
	var s: Variant = find_ship(nb, ship_id)
	if not (s is Dictionary) or s["sunk"] or s["moved"] or s["faction"] != nb["active_faction"]:
		return false
	if not get_reachable_water(nb, s).has("%d,%d" % [col, row]):
		return false
	s["col"] = col
	s["row"] = row
	s["moved"] = true

	var tile: Dictionary = nb["grid"][row][col]
	if tile["terrain"] == "torpedo" and s["faction"] == nb["attacker_faction"]:
		tile["terrain"] = "water"
		var buff: String = nb["order_buff"].get(s["faction"], "")
		var dmg := 12 if buff == "full_steam" else 34
		s["hp"] = maxi(0, int(s["hp"]) - dmg)
		nb["fx"].append({
			"from_col": col, "from_row": row, "to_col": col, "to_row": row,
			"text": "TORPEDO -%d" % dmg, "color": Color(0.84, 0.42, 0.10),
			"created_ms": Time.get_ticks_msec(),
		})
		if int(s["hp"]) <= 0:
			s["sunk"] = true
			nb["log"].push_front("A submerged torpedo detonated beneath %s — SUNK!" % s["name"])
		else:
			nb["log"].push_front("%s struck a harbor torpedo mine (-%d hull%s)!" % [s["name"], dmg, ", Damn the Torpedoes!" if buff == "full_steam" else ""])
		check_naval_victory(nb)
	return true

static func fire_broadside(nb: Dictionary, att_id: String, def_id: String, is_ram: bool = false) -> bool:
	var att: Variant = find_ship(nb, att_id)
	var def: Variant = find_ship(nb, def_id)
	if not (att is Dictionary) or not (def is Dictionary) or att["sunk"] or def["sunk"] or att["acted"]:
		return false
	var dist := Tac.hex_distance(int(att["col"]), int(att["row"]), int(def["col"]), int(def["row"]))
	if is_ram and (dist != 1 or att["is_fort"] or def["is_fort"]):
		return false
	if not is_ram and dist > int(att["range"]):
		return false

	var buff: String = nb["order_buff"].get(att["faction"], "")
	var mult := 1.28 if (buff == "full_steam" or buff == "hot_shot") else 1.0
	if is_ram:
		mult *= (1.55 if att["ship_class"] == "ram" else 1.25)

	var base_dmg: float = float(att["firepower"]) * mult
	var armor_red: float = 1.0 - float(def["armor"]) * (0.04 if is_ram else 0.08)
	var dmg: int = maxi(10, int(round(base_dmg * armor_red * (0.88 + randf() * 0.24))))
	def["hp"] = maxi(0, int(def["hp"]) - dmg)
	att["acted"] = true

	var recoil := 0
	if is_ram:
		recoil = 8 if att["ship_class"] == "ram" else 16
		att["hp"] = maxi(1, int(att["hp"]) - recoil)

	nb["fx"].append({
		"from_col": int(att["col"]), "from_row": int(att["row"]),
		"to_col": int(def["col"]), "to_row": int(def["row"]),
		"text": ("%s -%d" % ["IRON RAM" if is_ram else "SALVO", dmg]),
		"color": Color(0.14, 0.36, 0.58) if att["faction"] == "USA" else Color(0.68, 0.18, 0.12),
		"created_ms": Time.get_ticks_msec(),
	})

	if int(def["hp"]) <= 0:
		def["sunk"] = true
		var verb := "SILENCED!" if def["is_fort"] else "SUNK!"
		nb["log"].push_front("%s %s %s (-%d) — %s" % [att["name"], ("rammed" if is_ram else "shelled"), def["name"], dmg, verb])
	else:
		nb["log"].push_front("%s %s %s (-%d hull)." % [att["name"], ("rammed" if is_ram else "fired upon"), def["name"], dmg])
	check_naval_victory(nb)
	return true

static func activate_naval_order(nb: Dictionary, faction: String) -> Dictionary:
	if nb["finished"] or nb["active_faction"] != faction or nb["order_used"].get(faction, false):
		return {"ok": false, "message": "Naval order already issued this engagement."}
	nb["order_used"][faction] = true
	var is_usa := faction == "USA"
	nb["order_buff"][faction] = "full_steam" if is_usa else "hot_shot"
	var cmd: Variant = nb["attacker_commander"] if faction == nb["attacker_faction"] else nb["defender_commander"]
	if not (cmd is Dictionary):
		cmd = {"id": "farragut" if is_usa else "beauregard", "name": "Rear Adm. David G. Farragut" if is_usa else "Sec. Stephen Mallory"}
	nb["active_cutin"] = {
		"commander": cmd,
		"faction": faction,
		"title": "DAMN THE TORPEDOES!" if is_usa else "HOT SHOT & IRON RAMS!",
		"commander_name": cmd.get("name", "Naval Commander"),
		"quote": "Damn the torpedoes! Four bells — Captain Drayton, go ahead!" if is_usa else "Heat the furnace shot and drive our iron prows straight through their line!",
		"effect": "+1 Steam Move, +28% Broadsides & resists Torpedo Mines!" if is_usa else "+28% Broadsides, Fort Batteries & Iron Ram impact!",
	}
	nb["log"].push_front("NAVAL ORDER — %s: \"%s\"" % [nb["active_cutin"]["commander_name"], nb["active_cutin"]["title"]])
	return {"ok": true, "message": nb["active_cutin"]["title"]}

static func check_naval_victory(nb: Dictionary) -> void:
	if nb["finished"]:
		return
	var att_alive := false
	var def_alive := false
	for s in nb["ships"]:
		if not s["sunk"] and int(s["hp"]) > 0:
			if s["faction"] == nb["attacker_faction"]:
				att_alive = true
			else:
				def_alive = true
	if not def_alive:
		nb["finished"] = true
		nb["winner"] = nb["attacker_faction"]
		nb["log"].push_front("%s ironclads command the waters of %s!" % [GDData.get_faction_short(nb["winner"]), nb["target_city"]])
	elif not att_alive or int(nb["turn"]) > int(nb["max_turns"]):
		nb["finished"] = true
		nb["winner"] = nb["defender_faction"]
		nb["log"].push_front("%s harbor defenses repulse the flotilla at %s!" % [GDData.get_faction_short(nb["winner"]), nb["target_city"]])

static func end_naval_phase(nb: Dictionary) -> void:
	if nb["finished"]:
		return
	var prev_f: String = nb["active_faction"]
	nb["order_buff"][prev_f] = ""
	var next_f := "CSA" if prev_f == "USA" else "USA"
	if next_f == nb["attacker_faction"]:
		nb["turn"] = int(nb["turn"]) + 1
		check_naval_victory(nb)
		if nb["finished"]:
			return
	nb["active_faction"] = next_f
	for s in nb["ships"]:
		if s["faction"] == next_f and not s["sunk"]:
			s["moved"] = s["is_fort"]
			s["acted"] = false

	if nb["active_faction"] != nb["player_faction"]:
		run_naval_ai(nb)
	else:
		for s in nb["ships"]:
			if s["faction"] == nb["player_faction"] and not s["sunk"]:
				nb["selected_ship_id"] = s["id"]
				break

static func run_naval_ai(nb: Dictionary) -> void:
	var ai_f: String = nb["active_faction"]
	for s in nb["ships"]:
		if nb["finished"]:
			return
		if s["faction"] != ai_f or s["sunk"]:
			continue
		if not s["is_fort"] and not s["moved"]:
			var reach := get_reachable_water(nb, s)
			var best_pt := Vector2i(-1, -1)
			var best_sc := -9999.0
			for k in reach.keys():
				var ps: PackedStringArray = String(k).split(",")
				var c := int(ps[0])
				var r := int(ps[1])
				var min_d := 99
				for e in nb["ships"]:
					if e["faction"] != ai_f and not e["sunk"]:
						min_d = mini(min_d, Tac.hex_distance(c, r, int(e["col"]), int(e["row"])))
				var sc := -float(absi(min_d - (1 if s["ship_class"] == "ram" else 2))) * 15.0
				if nb["grid"][r][c]["terrain"] == "shoal":
					sc -= 10.0
				if sc > best_sc:
					best_sc = sc
					best_pt = Vector2i(c, r)
			if best_pt.x >= 0:
				move_ship(nb, s["id"], best_pt.x, best_pt.y)
				if nb["finished"]:
					return
		var tgts := get_targetable_ships(nb, s)
		if not tgts.is_empty():
			var pick: Variant = null
			for tid in tgts.keys():
				var cand: Variant = find_ship(nb, tid)
				if cand is Dictionary and (pick == null or int(cand["hp"]) < int(pick["hp"])):
					pick = cand
			if pick is Dictionary:
				var dist := Tac.hex_distance(int(s["col"]), int(s["row"]), int(pick["col"]), int(pick["row"]))
				var use_ram: bool = s["ship_class"] == "ram" and dist == 1 and not pick["is_fort"]
				fire_broadside(nb, s["id"], pick["id"], use_ram)
				if nb["finished"]:
					return
	if not nb["finished"]:
		end_naval_phase(nb)

static func apply_naval_outcome(state: Dictionary, nb: Dictionary) -> Dictionary:
	var from_d: Dictionary = state["districts"][nb["from_district_id"]]
	var target_d: Dictionary = state["districts"][nb["target_district_id"]]
	var att_surv := 0
	var def_surv := 0
	for s in nb["ships"]:
		if not s["is_fort"] and not s["sunk"] and int(s["hp"]) > 0:
			if s["faction"] == nb["attacker_faction"]:
				att_surv += 1
			else:
				def_surv += 1
	from_d["gunboats"] = att_surv
	target_d["gunboats"] = def_surv

	var att_won: bool = nb["winner"] == nb["attacker_faction"]
	var headline := ""
	var body := ""
	if att_won:
		var att_c: Variant = nb.get("attacker_commander", null)
		if att_c is Dictionary and state["commanders"].has(att_c["id"]):
			var wc: Dictionary = state["commanders"][att_c["id"]]
			wc["battles_won"] = int(wc.get("battles_won", 0)) + 1
			wc["tactics"] = clampi(int(wc["tactics"]) + 1, 0, 99)
			var h_tag := "Victor off %s" % String(target_d["key_city"]).split("&")[0].strip_edges()
			var hlist: Array = wc.get("honors", [])
			if not (h_tag in hlist):
				hlist.append(h_tag)
				wc["honors"] = hlist
		target_d["fort_level"] = maxi(0, int(target_d["fort_level"]) - 1)
		target_d["supplies"] = maxi(0, int(target_d["supplies"]) - 140)
		target_d["intel_level"] = 2
		if nb["attacker_faction"] == "USA":
			state["factions"]["USA"]["blockade_strength"] = clampi(int(state["factions"]["USA"]["blockade_strength"]) + 8, 0, 100)
			state["factions"]["USA"]["approval"] = clampi(int(state["factions"]["USA"]["approval"]) + 4, 0, 100)
		else:
			state["factions"]["USA"]["blockade_strength"] = clampi(int(state["factions"]["USA"]["blockade_strength"]) - 8, 10, 100)
			state["factions"]["CSA"]["foreign_recognition"] = clampi(int(state["factions"]["CSA"]["foreign_recognition"]) + 10, 0, 100)
		headline = "IRONCLAD VICTORY OFF %s!" % String(target_d["key_city"]).to_upper()
		body = "%s gunboats silenced the harbor batteries of %s, reducing earthworks to Level %d and burning 140 supply tons!" % [GDData.get_faction_short(nb["attacker_faction"]), target_d["key_city"], int(target_d["fort_level"])]
	else:
		headline = "FLOTILLA REPULSED AT %s" % String(target_d["key_city"]).to_upper()
		body = "%s coastal batteries and ironclads drove back the attacking squadron off %s (%d attacking gunboats survived)." % [GDData.get_faction_short(nb["defender_faction"]), target_d["key_city"], att_surv]

	Sim.refresh_supply_lines(state)
	Sim.add_log(state, "military", "%s — %s" % [headline, body], target_d["id"])
	state["dispatch_queue"].append({
		"id": Sim._next_id("disp"),
		"date_label": "%s — NAVAL TELEGRAPH" % Sim.format_date(int(state["year"]), int(state["month"])).to_upper(),
		"headline": headline,
		"subtitle": "Ironclad Squadron Action at %s" % target_d["name"],
		"body": body,
		"quote": "Wooden walls have yielded forever to plates of rolled iron.",
		"quote_author": "Navy Department Dispatch",
		"kind": "battle_aftermath",
		"camera": {
			"start_x": float(from_d["x"]), "start_y": float(from_d["y"]), "start_zoom": 1.65,
			"end_x": float(target_d["x"]), "end_y": float(target_d["y"]), "end_zoom": 1.85,
		},
		"highlight_district_ids": [from_d["id"], target_d["id"]],
		"arrow_from": from_d["id"], "arrow_to": target_d["id"], "arrow_faction": nb["attacker_faction"],
	})
	return {"ok": true, "headline": headline, "body": body}

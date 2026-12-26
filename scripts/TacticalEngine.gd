class_name TacticalEngine
extends RefCounted

## Multi-Day Tactical Battlefield Engine (Days 1-3: Morning / Midday / Afternoon / Dusk,
## Nightfall Bivouac, Day-2 Reinforcements, Unit Formations, & Commander Cut-In Orders).

const GDData = preload("res://scripts/GameData.gd")
const Sim = preload("res://scripts/Simulation.gd")

const PHASE_NAMES: Array[String] = ["Morning", "Midday", "Afternoon", "Dusk"]

const TERRAIN_DEFENSE: Dictionary = {
	"field": 0.0,
	"woods": 0.30,
	"hill": 0.35,
	"river": 0.0,
	"bridge": 0.10,
	"fort": 0.55,
	"town": 0.40,
}

const TERRAIN_MOVE_COST: Dictionary = {
	"field": 1,
	"woods": 2,
	"hill": 2,
	"river": 99,
	"bridge": 1,
	"fort": 1,
	"town": 1,
}

const FORMATION_BADGE: Dictionary = {
	"line": "L",
	"column": "C",
	"skirmish": "S",
	"entrenched": "E",
}

const FORMATION_LABEL: Dictionary = {
	"line": "Line",
	"column": "Column",
	"skirmish": "Skirmish",
	"entrenched": "Entrenched",
}

static func get_day_and_phase(turn: int) -> Dictionary:
	var idx := maxi(0, turn - 1)
	var day := int(floor(float(idx) / 4.0)) + 1
	var p_idx := idx % 4
	var p_name := PHASE_NAMES[p_idx]
	return {
		"day": day,
		"phase_index": p_idx,
		"phase_name": p_name,
		"label": "Day %d · %s" % [day, p_name],
	}

static func hex_distance(c1: int, r1: int, c2: int, r2: int) -> int:
	var x1: int = c1 - int(floor(float(r1 - (r1 & 1)) / 2.0))
	var z1: int = r1
	var y1: int = -x1 - z1
	var x2: int = c2 - int(floor(float(r2 - (r2 & 1)) / 2.0))
	var z2: int = r2
	var y2: int = -x2 - z2
	return maxi(maxi(absi(x1 - x2), absi(y1 - y2)), absi(z1 - z2))

static func get_hex_neighbors(col: int, row: int, cols: int, rows: int) -> Array:
	var odd: int = row & 1
	var deltas: Array = (
		[[1, 0], [-1, 0], [0, -1], [1, -1], [0, 1], [1, 1]]
		if odd == 1 else
		[[1, 0], [-1, 0], [-1, -1], [0, -1], [-1, 1], [0, 1]]
	)
	var out: Array = []
	for d in deltas:
		var nc: int = col + int(d[0])
		var nr: int = row + int(d[1])
		if nc >= 0 and nc < cols and nr >= 0 and nr < rows:
			out.append(Vector2i(nc, nr))
	return out

static func _generate_map(biome: String, fort_level: int, defender_faction: String) -> Array:
	var cols := 12
	var rows := 8
	var grid: Array = []
	for r in range(rows):
		var row_arr: Array = []
		for c in range(cols):
			row_arr.append({"col": c, "row": r, "terrain": "field", "owner": "", "objective": false})
		grid.append(row_arr)

	var rng := RandomNumberGenerator.new()
	rng.seed = biome.unicode_at(0) * 97 + fort_level * 31 + 1861

	if biome in ["river", "valley", "coastal"]:
		var rc := 5
		for r in range(rows):
			grid[r][rc]["terrain"] = "river"
			if r == 2 or r == 5:
				grid[r][rc]["terrain"] = "bridge"
			if r == 3 and rng.randf() > 0.45:
				rc = clampi(rc + (1 if rng.randf() > 0.5 else -1), 4, 6)

	var wood_d: float = 0.24 if biome in ["mountain", "piedmont"] else 0.16
	var hill_d: float = 0.22 if biome in ["mountain", "valley"] else 0.12
	for r in range(rows):
		for c in range(1, cols - 1):
			if grid[r][c]["terrain"] != "field":
				continue
			var v := rng.randf()
			if v < wood_d:
				grid[r][c]["terrain"] = "woods"
			elif v < wood_d + hill_d:
				grid[r][c]["terrain"] = "hill"

	grid[3][9]["terrain"] = "town"
	grid[3][9]["objective"] = true
	grid[3][9]["owner"] = defender_faction

	if fort_level >= 1:
		grid[2][8]["terrain"] = "fort"
		grid[2][8]["objective"] = true
		grid[2][8]["owner"] = defender_faction
	if fort_level >= 2:
		grid[5][8]["terrain"] = "fort"
		grid[5][8]["objective"] = true
		grid[5][8]["owner"] = defender_faction
	if fort_level >= 3:
		grid[4][9]["terrain"] = "fort"
		grid[4][9]["objective"] = true
		grid[4][9]["owner"] = defender_faction

	for r in range(1, rows - 1):
		if grid[r][1]["terrain"] == "river":
			grid[r][1]["terrain"] = "field"
		if grid[r][2]["terrain"] == "river":
			grid[r][2]["terrain"] = "field"
	return grid

static func _build_units(faction: String, forces: Dictionary, militia: int, side: String, grid: Array) -> Array:
	var units: Array = []
	var prefix := "US" if faction == "USA" else "CS"
	var slots: Array = (
		[Vector2i(2, 2), Vector2i(2, 4), Vector2i(2, 5), Vector2i(1, 1), Vector2i(1, 6), Vector2i(1, 3), Vector2i(0, 3), Vector2i(0, 5)]
		if side == "attacker" else
		[Vector2i(8, 2), Vector2i(8, 4), Vector2i(8, 5), Vector2i(9, 3), Vector2i(9, 1), Vector2i(9, 6), Vector2i(10, 3), Vector2i(10, 5)]
	)
	var slot_state := [0]
	var take_slot := func() -> Vector2i:
		while slot_state[0] < slots.size():
			var p: Vector2i = slots[slot_state[0]]
			slot_state[0] += 1
			if grid[p.y][p.x]["terrain"] != "river":
				return p
		return Vector2i(1, 3) if side == "attacker" else Vector2i(9, 3)

	var inf: int = int(forces["infantry"])
	if inf > 0:
		var num_inf := 3 if inf >= 6000 else (2 if inf >= 2400 else 1)
		var per: int = int(round(float(inf) / float(num_inf)))
		for i in range(num_inf):
			var pos: Vector2i = take_slot.call()
			var men := (inf - per * (num_inf - 1)) if i == num_inf - 1 else per
			var ord_s := "1st" if i == 0 else ("2nd" if i == 1 else "3rd")
			var start_form := "entrenched" if (side == "defender" and grid[pos.y][pos.x]["terrain"] in ["fort", "town"]) else "line"
			units.append({
				"id": "%s_inf_%d" % [side, i], "name": "%s %s Infantry Brig." % [ord_s, prefix],
				"faction": faction, "branch": "infantry", "men": men, "max_men": men, "cannons": 0,
				"morale": int(forces["morale"]), "training": int(forces["training"]),
				"formation": start_form, "breastworks": start_form == "entrenched",
				"col": pos.x, "row": pos.y, "moved": false, "acted": false, "routed": false, "is_militia": false,
			})

	if int(forces["cavalry"]) >= 300:
		var pos: Vector2i = take_slot.call()
		var men := int(forces["cavalry"])
		units.append({
			"id": "%s_cav_0" % side, "name": "1st %s Cavalry Regt." % prefix,
			"faction": faction, "branch": "cavalry", "men": men, "max_men": men, "cannons": 0,
			"morale": int(forces["morale"]), "training": int(forces["training"]),
			"formation": "column" if side == "attacker" else "line", "breastworks": false,
			"col": pos.x, "row": pos.y, "moved": false, "acted": false, "routed": false, "is_militia": false,
		})

	if int(forces["sharpshooters"]) >= 300:
		var pos: Vector2i = take_slot.call()
		var men := int(forces["sharpshooters"])
		units.append({
			"id": "%s_sharp_0" % side, "name": "%s Sharpshooters" % prefix,
			"faction": faction, "branch": "sharpshooters", "men": men, "max_men": men, "cannons": 0,
			"morale": clampi(int(forces["morale"]) + 5, 0, 100), "training": clampi(int(forces["training"]) + 6, 0, 100),
			"formation": "skirmish", "breastworks": false,
			"col": pos.x, "row": pos.y, "moved": false, "acted": false, "routed": false, "is_militia": false,
		})

	if int(forces["artillery"]) >= 300 or int(forces["cannons"]) > 0:
		var pos: Vector2i = take_slot.call()
		var men := maxi(300, int(forces["artillery"]))
		units.append({
			"id": "%s_art_0" % side, "name": "%s Reserve Artillery" % prefix,
			"faction": faction, "branch": "artillery", "men": men, "max_men": men, "cannons": maxi(1, int(forces["cannons"])),
			"morale": int(forces["morale"]), "training": int(forces["training"]),
			"formation": "line", "breastworks": false,
			"col": pos.x, "row": pos.y, "moved": false, "acted": false, "routed": false, "is_militia": false,
		})

	if side == "defender" and militia >= 500:
		var pos: Vector2i = take_slot.call()
		units.append({
			"id": "def_mil_0", "name": "State Militia Regt.",
			"faction": faction, "branch": "infantry", "men": militia, "max_men": militia, "cannons": 0,
			"morale": 64, "training": 48, "formation": "line", "breastworks": false,
			"col": pos.x, "row": pos.y, "moved": false, "acted": false, "routed": false, "is_militia": true,
		})

	return units

static func create_tactical_battle(state: Dictionary, battle: Dictionary) -> Dictionary:
	var target: Dictionary = state["districts"][battle["target_district_id"]]
	var grid := _generate_map(battle["biome"], int(battle["fort_level"]), battle["defender_faction"])
	var att_u := _build_units(battle["attacker_faction"], battle["attacker_forces"], 0, "attacker", grid)
	var def_u := _build_units(battle["defender_faction"], battle["defender_forces"], int(battle["defender_militia"]), "defender", grid)
	var units: Array = []
	units.append_array(att_u)
	units.append_array(def_u)

	var att_cid: String = battle["attacker_commander_id"]
	var def_cid: String = battle["defender_commander_id"]
	var att_cmd: Variant = state["commanders"].get(att_cid, null) if att_cid != "" else null
	var def_cmd: Variant = state["commanders"].get(def_cid, null) if def_cid != "" else null

	# A.S. Johnston Day-1 surprise assault morale boost
	if att_cmd is Dictionary and att_cmd["id"] == "as_johnston":
		for u in units:
			if u["faction"] == battle["attacker_faction"]:
				u["morale"] = clampi(int(u["morale"]) + 10, 0, 100)

	var tb := {
		"battle": battle,
		"biome": battle["biome"],
		"target_name": target["name"],
		"target_city": target["key_city"],
		"cols": 12,
		"rows": 8,
		"grid": grid,
		"units": units,
		"turn": 1,
		"max_turns": 12,
		"day": 1,
		"max_days": 3,
		"day_phase": "Morning",
		"active_faction": battle["attacker_faction"],
		"player_faction": state["player_faction"],
		"selected_unit_id": "",
		"gunboat_used_this_turn": false,
		"order_used_today": {"USA": false, "CSA": false},
		"order_buffs": {"USA": "", "CSA": ""},
		"active_cutin": null,
		"nightfall_banner": null,
		"reinforcements_arrived": false,
		"weather": battle["weather"],
		"attacker_commander": att_cmd,
		"defender_commander": def_cmd,
		"log": ["Day 1 Morning breaks over %s (%s). %s deploys across the topographical lines." % [target["key_city"], battle["weather"], GDData.get_faction_short(battle["attacker_faction"])]],
		"fx": [],
		"finished": false,
		"winner": "",
		"initial_attacker_men": Sim.get_total_men(battle["attacker_forces"]),
		"initial_defender_men": Sim.get_total_men(battle["defender_forces"]),
	}

	if tb["active_faction"] != tb["player_faction"]:
		run_ai_turn(tb)
	else:
		for u in tb["units"]:
			if u["faction"] == tb["player_faction"] and not u["routed"]:
				tb["selected_unit_id"] = u["id"]
				break
	return tb

static func get_faction_commander(tb: Dictionary, faction: String) -> Variant:
	return tb["attacker_commander"] if faction == tb["battle"]["attacker_faction"] else tb["defender_commander"]

static func set_unit_formation(tb: Dictionary, unit_id: String, formation: String) -> Dictionary:
	if not FORMATION_LABEL.has(formation):
		return {"ok": false, "message": "Unknown formation."}
	var u: Variant = find_unit(tb, unit_id)
	if not (u is Dictionary) or u["faction"] != tb["active_faction"] or u["routed"]:
		return {"ok": false, "message": "Select an active friendly brigade."}
	if u["acted"]:
		return {"ok": false, "message": "Brigade has already fired this phase."}
	if u["branch"] == "artillery" and formation == "skirmish":
		return {"ok": false, "message": "Artillery batteries cannot deploy as skirmishers."}
	if u["formation"] == formation:
		return {"ok": false, "message": "Already in %s formation." % FORMATION_LABEL[formation]}

	u["formation"] = formation
	if formation == "entrenched":
		u["moved"] = true
		u["breastworks"] = true
	else:
		u["breastworks"] = false

	var msg := "%s reformed into %s order." % [u["name"], FORMATION_LABEL[formation]]
	tb["log"].push_front(msg)
	return {"ok": true, "message": msg}

static func get_commander_order_preview(tb: Dictionary, faction: String) -> Dictionary:
	var cmd: Variant = get_faction_commander(tb, faction)
	var cid: String = cmd["id"] if cmd is Dictionary else ""
	var cname: String = ("%s %s" % [cmd["rank"], cmd["name"]]) if cmd is Dictionary else (GDData.get_faction_short(faction) + " Staff")
	var trait_n: String = cmd.get("trait_name", "Rally the Colors") if cmd is Dictionary else "Rally the Colors"

	if cid == "lee":
		return {"title": "Audacity!", "commander_name": cname, "quote": "Strike their flank before they can form line!", "effect": "+22% Attack & +16 Morale to all brigades this phase", "buff": "audacity"}
	if cid == "jackson":
		return {"title": "Foot Cavalry!", "commander_name": cname, "quote": "Mystify, mislead, and surprise the enemy!", "effect": "+1 Movement, refresh unacted Infantry, & +15% Attack", "buff": "foot_cavalry"}
	if cid == "grant":
		return {"title": "Unconditional Surrender!", "commander_name": cname, "quote": "No terms except immediate surrender — I propose to move upon your works!", "effect": "+20% Assault Firepower & +18 Morale to all brigades", "buff": "unconditional"}
	if cid in ["thomas", "meade", "longstreet", "je_johnston", "pemberton"]:
		return {"title": trait_n + "!", "commander_name": cname, "quote": "Hold this ridge at all hazards — not one foot back!", "effect": "+28% Defense, +15 Morale, & instant hasty breastworks", "buff": "hold_line"}
	if cid in ["sheridan", "stuart", "forrest"]:
		return {"title": trait_n + "!", "commander_name": cname, "quote": "Sound the bugles — ride straight for the guns!", "effect": "+1 Move & +30% Cavalry/Flank shock this phase", "buff": "cavalry_charge"}
	if cid in ["farragut", "beauregard"]:
		return {"title": trait_n + "!", "commander_name": cname, "quote": "Full steam ahead — double-shot every battery!", "effect": "+30% Artillery/Gunboat firepower & ready ironclad salvo", "buff": "ironclad_salvo"}
	return {"title": trait_n + "!", "commander_name": cname, "quote": "Close up the ranks and press the colors forward!", "effect": "+15% Attack & +12 Morale to all friendly brigades", "buff": "rally"}

static func activate_commander_order(tb: Dictionary, faction: String) -> Dictionary:
	if tb["finished"] or tb["active_faction"] != faction:
		return {"ok": false, "message": "Commander Order may only be issued on your phase."}
	if tb["order_used_today"].get(faction, false):
		return {"ok": false, "message": "Today's Commander Order has already been issued (resets at Nightfall)."}

	var cmd: Variant = get_faction_commander(tb, faction)
	var info := get_commander_order_preview(tb, faction)
	var buff: String = info["buff"]
	tb["order_used_today"][faction] = true
	tb["order_buffs"][faction] = buff

	for u in tb["units"]:
		if u["faction"] != faction or u["routed"]:
			continue
		if buff in ["audacity", "unconditional", "rally"]:
			u["morale"] = clampi(int(u["morale"]) + (18 if buff == "unconditional" else 15), 0, 100)
		elif buff == "foot_cavalry":
			u["morale"] = clampi(int(u["morale"]) + 10, 0, 100)
			if u["branch"] == "infantry" and not u["acted"]:
				u["moved"] = false
		elif buff == "hold_line":
			u["morale"] = clampi(int(u["morale"]) + 15, 0, 100)
			if u["branch"] == "infantry":
				u["breastworks"] = true
		elif buff == "cavalry_charge":
			u["morale"] = clampi(int(u["morale"]) + 12, 0, 100)
			if u["branch"] == "cavalry" and not u["acted"]:
				u["moved"] = false
		elif buff == "ironclad_salvo":
			u["morale"] = clampi(int(u["morale"]) + 10, 0, 100)
			tb["gunboat_used_this_turn"] = false

	tb["active_cutin"] = {
		"commander": cmd,
		"faction": faction,
		"title": info["title"],
		"commander_name": info["commander_name"],
		"quote": info["quote"],
		"effect": info["effect"],
		"created_ms": Time.get_ticks_msec(),
	}
	var msg := "COMMANDER ORDER — %s issues \"%s\" (%s)" % [info["commander_name"], info["title"], info["effect"]]
	tb["log"].push_front(msg)
	return {"ok": true, "message": msg}

static func get_unit_move_points(unit: Dictionary, weather: String, tb: Dictionary = {}) -> int:
	var form: String = unit.get("formation", "line")
	if form == "entrenched":
		return 0
	var base := 4 if unit["branch"] == "cavalry" else (3 if unit["branch"] == "sharpshooters" else 2)
	if form == "column":
		base += 1
	if not tb.is_empty():
		var fac: String = unit["faction"]
		var cmd: Variant = get_faction_commander(tb, fac)
		var buff: String = tb.get("order_buffs", {}).get(fac, "")
		if cmd is Dictionary and cmd["id"] == "jackson" and unit["branch"] == "infantry" and form == "column":
			base += 1
		if cmd is Dictionary and cmd["id"] == "sheridan" and unit["branch"] == "cavalry":
			base += 1
		if buff == "foot_cavalry" or (buff == "cavalry_charge" and unit["branch"] == "cavalry"):
			base += 1
	if weather == "Rain & Mud" and unit["branch"] != "sharpshooters":
		return maxi(1, base - 1)
	return base

static func get_unit_range(unit: Dictionary, tile: Dictionary, weather: String, turn: int) -> int:
	var r := 4 if unit["branch"] == "artillery" else (2 if unit["branch"] == "sharpshooters" else 1)
	if unit["branch"] == "artillery" and tile["terrain"] == "hill":
		r += 1
	if weather == "Morning Fog" and ((turn - 1) % 4 == 0) and r > 2:
		r = 2
	return r

static func get_unit_at(tb: Dictionary, col: int, row: int) -> Variant:
	for u in tb["units"]:
		if not u["routed"] and int(u["men"]) > 0 and int(u["col"]) == col and int(u["row"]) == row:
			return u
	return null

static func find_unit(tb: Dictionary, unit_id: String) -> Variant:
	for u in tb["units"]:
		if u["id"] == unit_id:
			return u
	return null

static func get_reachable_hexes(tb: Dictionary, unit: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	if unit["moved"] or unit["routed"]:
		return result
	var mp := get_unit_move_points(unit, tb["weather"], tb)
	if mp <= 0:
		return result
	var form: String = unit.get("formation", "line")
	var visited: Dictionary = {}
	var start_key := "%d,%d" % [int(unit["col"]), int(unit["row"])]
	visited[start_key] = 0
	var queue: Array = [{"col": int(unit["col"]), "row": int(unit["row"]), "cost": 0}]

	while queue.size() > 0:
		var cur: Dictionary = queue.pop_front()
		for nb in get_hex_neighbors(cur["col"], cur["row"], tb["cols"], tb["rows"]):
			var tile: Dictionary = tb["grid"][nb.y][nb.x]
			var step_cost: int = int(TERRAIN_MOVE_COST[tile["terrain"]])
			if (unit["branch"] == "sharpshooters" or form == "skirmish") and tile["terrain"] in ["woods", "hill"]:
				step_cost = 1
			if unit["branch"] == "cavalry" and tile["terrain"] == "woods":
				step_cost = 3
			if step_cost >= 99:
				continue
			if get_unit_at(tb, nb.x, nb.y) != null:
				continue
			var next_cost: int = int(cur["cost"]) + step_cost
			if next_cost > mp:
				continue
			var key := "%d,%d" % [nb.x, nb.y]
			if not visited.has(key) or int(visited[key]) > next_cost:
				visited[key] = next_cost
				result[key] = true
				queue.append({"col": nb.x, "row": nb.y, "cost": next_cost})
	return result

static func get_attackable_unit_ids(tb: Dictionary, unit: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	if unit["acted"] or unit["routed"]:
		return result
	var tile: Dictionary = tb["grid"][int(unit["row"])][int(unit["col"])]
	var rng := get_unit_range(unit, tile, tb["weather"], int(tb["turn"]))
	for e in tb["units"]:
		if e["faction"] == unit["faction"] or e["routed"] or int(e["men"]) <= 0:
			continue
		if hex_distance(int(unit["col"]), int(unit["row"]), int(e["col"]), int(e["row"])) <= rng:
			result[e["id"]] = true
	return result

static func move_unit(tb: Dictionary, unit_id: String, col: int, row: int) -> bool:
	var unit: Variant = find_unit(tb, unit_id)
	if not (unit is Dictionary) or unit["faction"] != tb["active_faction"] or unit["moved"] or unit["routed"]:
		return false
	var reach := get_reachable_hexes(tb, unit)
	if not reach.has("%d,%d" % [col, row]):
		return false
	unit["col"] = col
	unit["row"] = row
	unit["moved"] = true
	unit["breastworks"] = false
	var tile: Dictionary = tb["grid"][row][col]
	if tile["objective"] and tile["owner"] != unit["faction"]:
		tile["owner"] = unit["faction"]
		tb["log"].push_front("%s seized the %s!" % [unit["name"], tb["target_city"] if tile["terrain"] == "town" else "earthwork redoubt"])
		check_victory(tb)
	return true

static func estimate_combat_preview(tb: Dictionary, att_id: String, def_id: String) -> Dictionary:
	var att: Variant = find_unit(tb, att_id)
	var def: Variant = find_unit(tb, def_id)
	if not (att is Dictionary) or not (def is Dictionary) or att["routed"] or def["routed"]:
		return {}
	var dist := hex_distance(int(att["col"]), int(att["row"]), int(def["col"]), int(def["row"]))
	var att_tile: Dictionary = tb["grid"][int(att["row"])][int(att["col"])]
	var def_tile: Dictionary = tb["grid"][int(def["row"])][int(def["col"])]
	var flanked := false
	for ally in tb["units"]:
		if ally["id"] != att["id"] and ally["faction"] == att["faction"] and not ally["routed"]:
			if hex_distance(int(ally["col"]), int(ally["row"]), int(def["col"]), int(def["row"])) == 1:
				flanked = true
				break
	var def_pct := int(round((float(TERRAIN_DEFENSE[def_tile["terrain"]]) + (0.35 if def.get("formation", "line") == "entrenched" else (0.22 if def.get("formation", "line") == "skirmish" and def_tile["terrain"] in ["woods", "hill"] else 0.0))) * 100.0))
	var b_mod := 1.0
	if att["branch"] == "cavalry" and def_tile["terrain"] == "field":
		b_mod = 1.32
	elif att["branch"] == "artillery":
		b_mod = 0.95 + minf(1.0, float(att["cannons"]) * 0.14)
	if att_tile["terrain"] == "hill":
		b_mod *= 1.15
	var raw := maxf(350.0, float(att["men"])) * (0.18 + float(att["training"]) / 100.0 * 0.14) * (0.72 + float(att["morale"]) / 100.0 * 0.35) * b_mod * (1.25 if flanked else 1.0)
	var est_cas: int = maxi(80, int(round(raw / maxf(0.75, 1.0 + float(def_pct) / 100.0))))
	var est_ret: int = 0
	if dist == 1 and att["branch"] != "artillery":
		est_ret = maxi(40, int(round(float(def["men"]) * (0.11 + float(def["training"]) / 100.0 * 0.08) * (1.0 + float(TERRAIN_DEFENSE[def_tile["terrain"]]) * 0.5))))
	return {
		"est_cas": est_cas,
		"est_ret": est_ret,
		"flanked": flanked,
		"def_pct": def_pct,
	}

static func attack_unit(tb: Dictionary, att_id: String, def_id: String) -> bool:
	var att: Variant = find_unit(tb, att_id)
	var def: Variant = find_unit(tb, def_id)
	if not (att is Dictionary) or not (def is Dictionary) or att["acted"] or att["routed"] or def["routed"]:
		return false
	if not get_attackable_unit_ids(tb, att).has(def_id):
		return false

	var dist := hex_distance(int(att["col"]), int(att["row"]), int(def["col"]), int(def["row"]))
	var att_tile: Dictionary = tb["grid"][int(att["row"])][int(att["col"])]
	var def_tile: Dictionary = tb["grid"][int(def["row"])][int(def["col"])]
	var att_cmd: Variant = get_faction_commander(tb, att["faction"])
	var def_cmd: Variant = get_faction_commander(tb, def["faction"])

	var flanked := false
	for ally in tb["units"]:
		if ally["id"] != att["id"] and ally["faction"] == att["faction"] and not ally["routed"]:
			if hex_distance(int(ally["col"]), int(ally["row"]), int(def["col"]), int(def["row"])) == 1:
				flanked = true
				break

	var b_mod := 1.0
	if att["branch"] == "cavalry" and def_tile["terrain"] == "field":
		b_mod = 1.32
	elif att["branch"] == "cavalry" and def_tile["terrain"] in ["fort", "woods"]:
		b_mod = 0.72
	elif att["branch"] == "artillery":
		b_mod = 0.95 + minf(1.0, float(att["cannons"]) * 0.14)
	elif att["branch"] == "sharpshooters" and att_tile["terrain"] == "woods":
		b_mod = 1.28
	if att_tile["terrain"] == "hill":
		b_mod *= 1.15

	# Unit formation modifiers
	var att_form: String = att.get("formation", "line")
	var def_form: String = def.get("formation", "line")
	if att_form == "column":
		b_mod *= (1.15 if dist == 1 else 0.85)
	elif att_form == "skirmish":
		b_mod *= 0.92
	elif att_form == "entrenched":
		b_mod *= 0.95

	# Commander signature traits & active Cut-In order buffs
	var att_buff: String = tb.get("order_buffs", {}).get(att["faction"], "")
	var def_buff: String = tb.get("order_buffs", {}).get(def["faction"], "")
	var trait_atk := 1.0
	if att_cmd is Dictionary:
		if att_cmd["id"] == "grant":
			trait_atk *= 1.15
		elif att_cmd["id"] == "lee" and flanked:
			trait_atk *= 1.20
		elif att_cmd["id"] == "forrest" and att["branch"] == "cavalry":
			trait_atk *= 1.30
		elif att_cmd["id"] == "beauregard" and att["branch"] == "artillery":
			trait_atk *= 1.25
	if att_buff == "audacity":
		trait_atk *= 1.22
	elif att_buff == "unconditional":
		trait_atk *= 1.20
	elif att_buff in ["foot_cavalry", "rally"]:
		trait_atk *= 1.15
	elif att_buff == "cavalry_charge" and (att["branch"] == "cavalry" or flanked):
		trait_atk *= 1.30
	elif att_buff == "ironclad_salvo" and att["branch"] == "artillery":
		trait_atk *= 1.30

	var form_def := 0.0
	if def_form == "column":
		form_def = -0.15
	elif def_form == "skirmish" and def_tile["terrain"] in ["woods", "hill"]:
		form_def = 0.22
	elif def_form == "entrenched":
		form_def = 0.35
	if def.get("breastworks", false) and def_form != "entrenched":
		form_def += 0.15
	if def_cmd is Dictionary:
		if def_cmd["id"] in ["meade", "thomas"] and def_tile["terrain"] in ["hill", "fort"]:
			form_def += 0.20
		elif def_cmd["id"] == "longstreet" and (def_form == "entrenched" or def.get("breastworks", false)):
			form_def += 0.22
		elif def_cmd["id"] == "pemberton" and def_tile["terrain"] in ["fort", "town"]:
			form_def += 0.20
	if def_buff == "hold_line":
		form_def += 0.28

	var cmd_b: float = (0.88 + float(att_cmd["tactics"]) * 0.003) if att_cmd is Dictionary else 0.94
	var def_b: float = maxf(0.75, 1.0 + float(TERRAIN_DEFENSE[def_tile["terrain"]]) + form_def + (float(def_cmd["tactics"]) * 0.002 if def_cmd is Dictionary else 0.0))
	var w_mod: float = 0.88 if tb["weather"] == "Rain & Mud" else (0.93 if tb.get("day_phase", "") == "Dusk" else 1.0)
	var f_mod: float = 1.25 if flanked else 1.0

	var raw := maxf(350.0, float(att["men"])) * (0.18 + float(att["training"]) / 100.0 * 0.14) * (0.72 + float(att["morale"]) / 100.0 * 0.35) * b_mod * cmd_b * trait_atk * f_mod * w_mod
	var cas: int = maxi(80, int(round((raw / def_b) * (0.9 + randf() * 0.2))))
	var m_hit: int = int(round(9.0 + float(cas) / maxf(400.0, float(def["max_men"])) * 34.0 + (5.0 if att["branch"] == "artillery" else 0.0) + (6.0 if flanked else 0.0)))
	if def_cmd is Dictionary and def_cmd["id"] == "thomas" and def_tile["terrain"] in ["hill", "fort"]:
		m_hit = int(round(float(m_hit) * 0.65))

	def["men"] = maxi(0, int(def["men"]) - cas)
	def["morale"] = clampi(int(def["morale"]) - m_hit, 0, 100)
	att["acted"] = true

	var ret_cas := 0
	if dist == 1 and int(def["men"]) > 150 and att["branch"] != "artillery":
		var counter := float(def["men"]) * (0.11 + float(def["training"]) / 100.0 * 0.08) * (1.0 + float(TERRAIN_DEFENSE[def_tile["terrain"]]) * 0.5 + maxf(0.0, form_def * 0.4))
		ret_cas = maxi(40, int(round(counter * (0.85 + randf() * 0.25))))
		att["men"] = maxi(0, int(att["men"]) - ret_cas)
		att["morale"] = clampi(int(att["morale"]) - int(round(5.0 + float(ret_cas) / maxf(400.0, float(att["max_men"])) * 20.0)), 0, 100)

	tb["fx"].append({
		"type": "cannon" if att["branch"] == "artillery" else "volley",
		"from_col": int(att["col"]), "from_row": int(att["row"]),
		"to_col": int(def["col"]), "to_row": int(def["row"]),
		"text": "-%d%s" % [cas, " FLANK!" if flanked else ""],
		"color": Color(0.14, 0.36, 0.57) if att["faction"] == "USA" else Color(0.61, 0.18, 0.14),
		"created_ms": Time.get_ticks_msec(),
	})

	if int(def["men"]) <= 120 or int(def["morale"]) <= 12:
		def["routed"] = true
		tb["log"].push_front("%s shattered %s (-%d men) — ROUTED!" % [att["name"], def["name"], cas])
	else:
		tb["log"].push_front("%s engaged %s (-%d men%s%s)." % [att["name"], def["name"], cas, (", took -%d" % ret_cas) if ret_cas > 0 else "", (", FLANK!" if flanked else "")])

	if int(att["men"]) <= 120 or int(att["morale"]) <= 12:
		att["routed"] = true
		tb["log"].push_front("%s broke under heavy return fire!" % att["name"])

	check_victory(tb)
	return true

static func fire_gunboat_barrage(tb: Dictionary, target_id: String) -> bool:
	var naval: int = int(tb["battle"]["naval_support_attacker"]) if tb["active_faction"] == tb["battle"]["attacker_faction"] else int(tb["battle"]["naval_support_defender"])
	if naval <= 0 or tb["gunboat_used_this_turn"]:
		return false
	var def: Variant = find_unit(tb, target_id)
	if not (def is Dictionary) or def["faction"] == tb["active_faction"] or def["routed"]:
		return false

	var cmd: Variant = get_faction_commander(tb, tb["active_faction"])
	var mult := 1.35 if (cmd is Dictionary and cmd["id"] == "farragut") else 1.0
	if tb.get("order_buffs", {}).get(tb["active_faction"], "") == "ironclad_salvo":
		mult *= 1.30
	var cas: int = int(round((180.0 + float(naval) * 95.0) * mult * (0.88 + randf() * 0.24)))
	def["men"] = maxi(0, int(def["men"]) - cas)
	def["morale"] = clampi(int(def["morale"]) - (10 + naval * 2), 0, 100)
	tb["gunboat_used_this_turn"] = true

	tb["fx"].append({
		"type": "gunboat",
		"from_col": 0 if tb["active_faction"] == tb["battle"]["attacker_faction"] else 11,
		"from_row": 0,
		"to_col": int(def["col"]), "to_row": int(def["row"]),
		"text": "SHELL -%d" % cas,
		"color": Color(0.72, 0.45, 0.14),
		"created_ms": Time.get_ticks_msec(),
	})

	if int(def["men"]) <= 120 or int(def["morale"]) <= 12:
		def["routed"] = true
		tb["log"].push_front("Ironclad gunboats shelled %s (-%d men) — ROUTED!" % [def["name"], cas])
	else:
		tb["log"].push_front("Ironclad gunboats shelled %s (-%d men, morale shaken)." % [def["name"], cas])
	check_victory(tb)
	return true

static func _resolve_nightfall(tb: Dictionary, new_day: int) -> void:
	# Multi-day Nightfall Bivouac: morale rally, hasty breastworks, fresh Commander Orders, & Day-2 reinforcements!
	tb["order_used_today"] = {"USA": false, "CSA": false}
	tb["order_buffs"] = {"USA": "", "CSA": ""}
	var dug_count := 0
	for u in tb["units"]:
		if u["routed"] or int(u["men"]) <= 0:
			continue
		var cmd: Variant = get_faction_commander(tb, u["faction"])
		var m_rec := 18 if (cmd is Dictionary and cmd["id"] == "grant") else 12
		u["morale"] = clampi(int(u["morale"]) + m_rec, 0, 100)
		if u["branch"] == "infantry" and (u.get("formation", "line") == "entrenched" or (cmd is Dictionary and cmd["id"] == "je_johnston")):
			u["breastworks"] = true
			if cmd is Dictionary and cmd["id"] == "je_johnston":
				u["formation"] = "entrenched"
			dug_count += 1

	var reinf_note := ""
	if new_day == 2 and not tb["reinforcements_arrived"] and int(tb["battle"]["reinforcement_men"]) >= 500:
		tb["reinforcements_arrived"] = true
		var free_r := 3
		for r in [1, 2, 5, 6]:
			if get_unit_at(tb, 0, r) == null and tb["grid"][r][0]["terrain"] != "river":
				free_r = r
				break
		var rm: int = int(tb["battle"]["reinforcement_men"])
		tb["units"].append({
			"id": "att_reinf_0", "name": "Day-2 Flanking Corps",
			"faction": tb["battle"]["attacker_faction"], "branch": "infantry",
			"men": rm, "max_men": rm, "cannons": 0, "morale": 86, "training": 72,
			"formation": "column", "breastworks": false,
			"col": 0, "row": free_r, "moved": false, "acted": false, "routed": false, "is_militia": false,
		})
		reinf_note = " Fresh Day-2 Flanking Corps (%s men) have reached the field!" % Sim.format_num(rm)

	var summary := "Campfires dot the ridges around %s. Brigades rally (+12 Morale), %d regiments throw up hasty night breastworks, and Commander Orders are refreshed for Day %d.%s" % [tb["target_city"], dug_count, new_day, reinf_note]
	tb["nightfall_banner"] = {
		"day": new_day,
		"title": "NIGHTFALL BIVOUAC — DAWN OF DAY %d" % new_day,
		"body": summary,
	}
	tb["log"].push_front("NIGHTFALL -> DAY %d MORNING: %s" % [new_day, summary])

static func check_victory(tb: Dictionary) -> void:
	if tb["finished"]:
		return
	var att_alive := false
	var def_alive := false
	for u in tb["units"]:
		if not u["routed"] and int(u["men"]) > 0:
			if u["faction"] == tb["battle"]["attacker_faction"]:
				att_alive = true
			else:
				def_alive = true

	var obj_count := 0
	var att_obj := 0
	for row in tb["grid"]:
		for t in row:
			if t["objective"]:
				obj_count += 1
				if t["owner"] == tb["battle"]["attacker_faction"]:
					att_obj += 1

	if not def_alive or (obj_count > 0 and att_obj == obj_count):
		tb["finished"] = true
		tb["winner"] = tb["battle"]["attacker_faction"]
		tb["log"].push_front("%s carries the field at %s on Day %d!" % [GDData.get_faction_short(tb["winner"]), tb["target_city"], int(tb["day"])])
	elif not att_alive or int(tb["turn"]) > int(tb["max_turns"]):
		tb["finished"] = true
		tb["winner"] = tb["battle"]["defender_faction"]
		tb["log"].push_front("%s holds %s through three days of battle!" % [GDData.get_faction_short(tb["winner"]), tb["target_city"]])

static func end_phase(tb: Dictionary) -> void:
	if tb["finished"]:
		return
	var prev_fac: String = tb["active_faction"]
	tb["order_buffs"][prev_fac] = ""
	var next_fac := "CSA" if prev_fac == "USA" else "USA"
	var completing_round: bool = next_fac == tb["battle"]["attacker_faction"]

	if completing_round:
		var prev_day: int = int(tb["day"])
		tb["turn"] = int(tb["turn"]) + 1
		var dp := get_day_and_phase(int(tb["turn"]))
		tb["day"] = int(dp["day"])
		tb["day_phase"] = dp["phase_name"]

		check_victory(tb)
		if tb["finished"]:
			return

		if int(tb["day"]) > prev_day and int(tb["day"]) <= int(tb["max_days"]):
			_resolve_nightfall(tb, int(tb["day"]))

	tb["active_faction"] = next_fac
	tb["gunboat_used_this_turn"] = false
	for u in tb["units"]:
		if u["faction"] == next_fac and not u["routed"]:
			u["moved"] = false
			u["acted"] = false
			var near := false
			for e in tb["units"]:
				if e["faction"] != u["faction"] and not e["routed"] and hex_distance(int(u["col"]), int(u["row"]), int(e["col"]), int(e["row"])) <= 1:
					near = true
					break
			if not near:
				u["morale"] = clampi(int(u["morale"]) + 3, 0, 100)

	if tb["active_faction"] != tb["player_faction"]:
		run_ai_turn(tb)
	else:
		for u in tb["units"]:
			if u["faction"] == tb["player_faction"] and not u["routed"]:
				tb["selected_unit_id"] = u["id"]
				break

static func run_ai_turn(tb: Dictionary) -> void:
	var ai_fac: String = tb["active_faction"]
	var ai_units: Array = []
	var enemies: Array = []
	for u in tb["units"]:
		if not u["routed"] and int(u["men"]) > 0:
			if u["faction"] == ai_fac:
				ai_units.append(u)
			else:
				enemies.append(u)

	# AI triggers its Commander Cut-In Order mid-battle when brigades are engaged!
	if not tb["order_used_today"].get(ai_fac, false) and int(tb["turn"]) >= 2 and ai_units.size() > 0:
		for u in ai_units:
			if not get_attackable_unit_ids(tb, u).is_empty():
				activate_commander_order(tb, ai_fac)
				break

	var naval: int = int(tb["battle"]["naval_support_attacker"]) if ai_fac == tb["battle"]["attacker_faction"] else int(tb["battle"]["naval_support_defender"])
	if naval > 0 and enemies.size() > 0 and not tb["gunboat_used_this_turn"]:
		enemies.sort_custom(func(a, b): return int(a["men"]) > int(b["men"]))
		fire_gunboat_barrage(tb, enemies[0]["id"])
		if tb["finished"]:
			return

	var objectives: Array = []
	for row in tb["grid"]:
		for t in row:
			if t["objective"]:
				objectives.append(t)

	for unit in ai_units:
		if tb["finished"]:
			return
		var live_enemies: Array = []
		for u in tb["units"]:
			if u["faction"] != ai_fac and not u["routed"] and int(u["men"]) > 0:
				live_enemies.append(u)
		if live_enemies.is_empty():
			break

		var targets := get_attackable_unit_ids(tb, unit)
		var tile: Dictionary = tb["grid"][int(unit["row"])][int(unit["col"])]
		var should_hold: bool = (ai_fac == tb["battle"]["defender_faction"] and (tile["objective"] or tile["terrain"] == "hill")) or (unit["branch"] == "artillery" and not targets.is_empty())

		if should_hold and unit["branch"] == "infantry" and unit.get("formation", "line") != "entrenched":
			set_unit_formation(tb, unit["id"], "entrenched")

		if not should_hold and not unit["moved"]:
			if unit.get("formation", "line") == "entrenched":
				set_unit_formation(tb, unit["id"], "line")
			var reach := get_reachable_hexes(tb, unit)
			var best_pos := Vector2i(-1, -1)
			var best_score := -9999.0
			var goal: Variant = null
			for o in objectives:
				if (ai_fac == tb["battle"]["attacker_faction"] and o["owner"] != ai_fac) or (ai_fac == tb["battle"]["defender_faction"] and o["owner"] == ai_fac):
					goal = o
					break

			for key in reach.keys():
				var parts: PackedStringArray = String(key).split(",")
				var mc := int(parts[0])
				var mr := int(parts[1])
				var t: Dictionary = tb["grid"][mr][mc]
				var min_d := 99
				for e in live_enemies:
					min_d = mini(min_d, hex_distance(mc, mr, int(e["col"]), int(e["row"])))
				var score: float = float(TERRAIN_DEFENSE[t["terrain"]]) * 25.0
				if unit["branch"] == "artillery":
					score -= float(absi(min_d - 3)) * 14.0
					if t["terrain"] == "hill":
						score += 22.0
				elif ai_fac == tb["battle"]["attacker_faction"]:
					score -= float(min_d) * 14.0
					if goal is Dictionary:
						score -= float(hex_distance(mc, mr, int(goal["col"]), int(goal["row"]))) * 18.0
					if t["objective"] and t["owner"] != ai_fac:
						score += 90.0
				else:
					if goal is Dictionary:
						score -= float(hex_distance(mc, mr, int(goal["col"]), int(goal["row"]))) * 10.0
					score -= float(absi(min_d - 1)) * 10.0
				if score > best_score:
					best_score = score
					best_pos = Vector2i(mc, mr)

			if best_pos.x >= 0:
				move_unit(tb, unit["id"], best_pos.x, best_pos.y)
				if tb["finished"]:
					return

		targets = get_attackable_unit_ids(tb, unit)
		if not targets.is_empty():
			var best_e: Variant = null
			for tid in targets.keys():
				var cand: Variant = find_unit(tb, tid)
				if cand is Dictionary and (best_e == null or int(cand["men"]) < int(best_e["men"])):
					best_e = cand
			if best_e is Dictionary:
				attack_unit(tb, unit["id"], best_e["id"])
				if tb["finished"]:
					return

	if not tb["finished"]:
		end_phase(tb)

static func _aggregate_survivors(tb: Dictionary, faction: String, base: Dictionary) -> Dictionary:
	var inf := 0
	var cav := 0
	var art := 0
	var shp := 0
	var can := 0
	var m_sum := 0
	var cnt := 0
	for u in tb["units"]:
		if u["faction"] != faction or u["is_militia"]:
			continue
		var surv: int = int(round(float(u["men"]) * 0.45)) if u["routed"] else int(u["men"])
		if u["branch"] == "infantry":
			inf += surv
		elif u["branch"] == "cavalry":
			cav += surv
		elif u["branch"] == "artillery":
			art += surv
			can += int(floor(float(u["cannons"]) * 0.5)) if u["routed"] else int(u["cannons"])
		elif u["branch"] == "sharpshooters":
			shp += surv
		m_sum += int(u["morale"])
		cnt += 1

	return {
		"infantry": int(round(float(inf) / 50.0)) * 50,
		"cavalry": int(round(float(cav) / 50.0)) * 50,
		"artillery": int(round(float(art) / 50.0)) * 50,
		"sharpshooters": int(round(float(shp) / 50.0)) * 50,
		"cannons": can,
		"training": clampi(int(base["training"]) + 5, 0, 100),
		"morale": clampi(int(round(float(m_sum) / float(cnt))) if cnt > 0 else int(base["morale"]) - 15, 20, 100),
	}

static func build_summary(tb: Dictionary) -> Dictionary:
	var att_surv := _aggregate_survivors(tb, tb["battle"]["attacker_faction"], tb["battle"]["attacker_forces"])
	var def_surv := _aggregate_survivors(tb, tb["battle"]["defender_faction"], tb["battle"]["defender_forces"])
	var att_cas := maxi(0, int(tb["initial_attacker_men"]) - Sim.get_total_men(att_surv))
	var def_cas := maxi(0, int(tb["initial_defender_men"]) - Sim.get_total_men(def_surv))
	var winner: String = tb["winner"] if tb["winner"] != "" else tb["battle"]["defender_faction"]
	var captured: bool = winner == tb["battle"]["attacker_faction"]
	var turns: int = mini(int(tb["turn"]), int(tb["max_turns"]))
	var days: int = mini(int(tb["day"]), int(tb["max_days"]))

	return {
		"battle_id": tb["battle"]["id"],
		"target_district_id": tb["battle"]["target_district_id"],
		"from_district_id": tb["battle"]["from_district_id"],
		"winner": winner,
		"captured_district": captured,
		"attacker_faction": tb["battle"]["attacker_faction"],
		"defender_faction": tb["battle"]["defender_faction"],
		"attacker_survivors": att_surv,
		"defender_survivors": def_surv,
		"attacker_casualties": att_cas,
		"defender_casualties": def_cas,
		"turns_fought": turns,
		"days_fought": days,
		"headline": ("%s CARRIED BY ASSAULT" % String(tb["target_city"]).to_upper()) if captured else ("ATTACK ON %s REPULSED" % String(tb["target_city"]).to_upper()),
		"narrative": ("After %d day(s) (%d phases) of hard fighting in %s, %s brigades seized the earthworks. Losses: %s attacking, %s defending." % [days, turns, tb["target_name"], GDData.get_faction_short(winner), Sim.format_num(att_cas), Sim.format_num(def_cas)]) if captured else ("%s lines held firm at %s across %d day(s) (%d phases). Losses: %s attacking, %s defending." % [GDData.get_faction_short(winner), tb["target_city"], days, turns, Sim.format_num(att_cas), Sim.format_num(def_cas)]),
	}

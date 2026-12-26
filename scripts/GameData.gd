class_name GameData
extends RefCounted

## Calibrated 1:1 to J.H. Colton's 1861 Library of Congress "Map of the Southern States" (LOC 99447012)
const MAP_WIDTH: float = 1600.0
const MAP_HEIGHT: float = 1110.0

const MONTH_NAMES: Array[String] = [
	"January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December"
]

static func get_enemy_faction(f: String) -> String:
	return "CSA" if f == "USA" else "USA"

static func get_faction_name(f: String) -> String:
	return "United States (Union)" if f == "USA" else "Confederate States"

static func get_faction_short(f: String) -> String:
	return "Union" if f == "USA" else "Confederacy"

static func get_army_name(faction: String, theater: String) -> String:
	if faction == "USA":
		if theater == "East":
			return "Army of the Potomac"
		if theater == "West":
			return "Army of the Cumberland"
		if theater == "Mississippi":
			return "Army of the Tennessee"
		if theater == "Border":
			return "Army of the Ohio"
		return "Department of the South"
	else:
		if theater == "East":
			return "Army of Northern Virginia"
		if theater == "West":
			return "Army of Tennessee"
		if theater == "Mississippi":
			return "Army of the Mississippi"
		if theater == "Border":
			return "Army of Kentucky"
		return "Dept. of South Carolina & Georgia"

## Vector fallback landmass polygon matched to Colton's 1861 projection (1600x1110)
static func get_us_landmass() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(45, 45), Vector2(1540, 45),
		Vector2(1520, 120), Vector2(1475, 195), Vector2(1455, 255),
		Vector2(1445, 315), Vector2(1470, 385), Vector2(1495, 455),
		Vector2(1440, 520), Vector2(1340, 555), Vector2(1245, 620),
		Vector2(1170, 710), Vector2(1090, 790), Vector2(1075, 920),
		Vector2(1110, 1050), Vector2(960, 1050), Vector2(920, 930),
		Vector2(820, 885), Vector2(710, 880), Vector2(615, 910),
		Vector2(560, 965), Vector2(450, 965), Vector2(360, 925),
		Vector2(215, 905), Vector2(95, 960), Vector2(45, 995),
	])

static func get_rivers() -> Array:
	return [
		{
			"name": "MISSISSIPPI R.", "label_at": 3, "width": 3.4,
			"pts": PackedVector2Array([
				Vector2(415, 55), Vector2(435, 195), Vector2(536, 265),
				Vector2(512, 365), Vector2(502, 466), Vector2(465, 585),
				Vector2(462, 682), Vector2(442, 785), Vector2(515, 935),
			]),
		},
		{
			"name": "OHIO R.", "label_at": 2, "width": 2.6,
			"pts": PackedVector2Array([
				Vector2(1145, 96), Vector2(1065, 195), Vector2(975, 225),
				Vector2(860, 182), Vector2(815, 240), Vector2(675, 278), Vector2(536, 265),
			]),
		},
		{
			"name": "MISSOURI R.", "label_at": 1, "width": 2.1,
			"pts": PackedVector2Array([
				Vector2(140, 145), Vector2(174, 212), Vector2(305, 216), Vector2(422, 212),
			]),
		},
		{
			"name": "TENNESSEE R.", "label_at": 2, "width": 1.9,
			"pts": PackedVector2Array([
				Vector2(974, 412), Vector2(888, 488), Vector2(762, 526),
				Vector2(626, 438), Vector2(605, 345), Vector2(574, 315),
			]),
		},
		{
			"name": "POTOMAC R.", "label_at": 1, "width": 2.0,
			"pts": PackedVector2Array([
				Vector2(1210, 175), Vector2(1285, 185), Vector2(1325, 205), Vector2(1385, 265),
			]),
		},
		{
			"name": "JAMES R.", "label_at": 1, "width": 1.9,
			"pts": PackedVector2Array([
				Vector2(1185, 325), Vector2(1265, 336), Vector2(1338, 326), Vector2(1424, 368),
			]),
		},
		{
			"name": "RED R.", "label_at": 1, "width": 1.7,
			"pts": PackedVector2Array([
				Vector2(120, 565), Vector2(258, 684), Vector2(360, 775), Vector2(442, 795),
			]),
		},
	]

static func get_mountain_chains() -> Array:
	return [
		PackedVector2Array([
			Vector2(1240, 115), Vector2(1190, 200), Vector2(1130, 295),
			Vector2(1065, 385), Vector2(995, 475), Vector2(935, 555),
		]),
		PackedVector2Array([
			Vector2(1155, 155), Vector2(1095, 245), Vector2(1035, 335), Vector2(970, 425),
		]),
	]

static func get_region_labels() -> Array:
	return [
		{"text": "M I S S O U R I", "pos": Vector2(335, 250), "size": 12, "sea": false},
		{"text": "K E N T U C K Y", "pos": Vector2(820, 310), "size": 12, "sea": false},
		{"text": "V I R G I N I A", "pos": Vector2(1235, 295), "size": 13, "sea": false},
		{"text": "T E N N E S S E E", "pos": Vector2(730, 445), "size": 12, "sea": false},
		{"text": "N O R T H   C A R O L I N A", "pos": Vector2(1275, 465), "size": 11, "sea": false},
		{"text": "S O U T H   C A R O L I N A", "pos": Vector2(1165, 585), "size": 10, "sea": false},
		{"text": "G E O R G I A", "pos": Vector2(1025, 655), "size": 12, "sea": false},
		{"text": "A L A B A M A", "pos": Vector2(775, 645), "size": 12, "sea": false},
		{"text": "M I S S I S S I P P I", "pos": Vector2(545, 645), "size": 11, "sea": false},
		{"text": "A R K A N S A S", "pos": Vector2(335, 465), "size": 12, "sea": false},
		{"text": "L O U I S I A N A", "pos": Vector2(355, 765), "size": 11, "sea": false},
		{"text": "G U L F   O F   M E X I C O", "pos": Vector2(560, 1005), "size": 14, "sea": true},
	]

static func _f(inf: int, cav: int, art: int, shp: int, can: int, trn: int, mor: int) -> Dictionary:
	return {
		"infantry": inf, "cavalry": cav, "artillery": art, "sharpshooters": shp,
		"cannons": can, "training": trn, "morale": mor,
	}

const SUPPLY_DEPOTS: Dictionary = {
	"USA": ["washington", "philadelphia", "pittsburgh", "cincinnati", "st_louis", "cairo"],
	"CSA": ["richmond", "atlanta", "charleston", "new_orleans", "montgomery", "shreveport", "galveston"],
}

static func _d(
	id: String, name: String, st: String, city: String, theater: String, biome: String,
	owner: String, x: float, y: float, coastal: bool, river: bool, rail: bool,
	fort: int, ind: int, sup: int, supplies: int, mkt: int, boats: int,
	forces: Dictionary, mil: int, note: String, is_cap: bool = false
) -> Dictionary:
	return {
		"id": id, "name": name, "state": st, "key_city": city, "theater": theater,
		"biome": biome, "owner": owner, "is_capital": is_cap, "x": x, "y": y,
		"coastal": coastal, "riverine": river, "rail_hub": rail,
		"fort_level": fort, "industry": ind, "support": sup, "supplies": supplies,
		"market_price": mkt, "gunboats": boats, "rail_damaged": false,
		"in_supply": true, "is_depot": (id in SUPPLY_DEPOTS["USA"]) or (id in SUPPLY_DEPOTS["CSA"]),
		"forces": forces, "militia": mil, "intel_level": 2 if owner == "USA" else 1,
		"historical_note": note,
	}

static func create_initial_districts() -> Dictionary:
	# 50 Historical Military Districts calibrated directly onto Colton's 1861 LOC Plate (1600 x 1110)
	var list: Array = [
		# === NORTH & MID-ATLANTIC (USA) ===
		_d("philadelphia", "Philadelphia & New Jersey", "PA", "Philadelphia", "East", "coastal", "USA", 1445, 92, true, true, true, 2, 95, 84, 620, 80, 4, _f(6500, 1100, 1100, 500, 5, 64, 78), 2000, "Major Federal shipyards, Schuylkill arsenals, and northern rail terminus."),
		_d("pennsylvania", "Central Pennsylvania", "PA", "Harrisburg & Gettysburg", "East", "piedmont", "USA", 1292, 92, false, true, true, 1, 86, 84, 520, 84, 0, _f(7800, 1600, 1400, 700, 6, 66, 80), 2200, "Rich Cumberland Valley farmlands and the critical Pennsylvania Railroad."),
		_d("pittsburgh", "Western Pennsylvania", "PA", "Pittsburgh", "East", "mountain", "USA", 1145, 96, false, true, true, 1, 90, 85, 500, 82, 2, _f(5200, 900, 1100, 500, 5, 64, 79), 1800, "Fort Pitt Foundry casts the heaviest Rodman and Columbiad siege guns of the Union."),
		_d("baltimore", "Baltimore & Chesapeake", "MD", "Baltimore & Annapolis", "East", "coastal", "USA", 1380, 152, true, true, true, 2, 74, 62, 480, 88, 3, _f(6400, 1200, 1100, 600, 5, 65, 76), 1400, "Vital B&O rail link to Washington, secured under Federal garrison."),
		_d("washington", "Washington & Potomac", "DC", "Washington, D.C.", "East", "piedmont", "USA", 1325, 200, true, true, true, 3, 72, 78, 760, 88, 4, _f(13500, 2600, 2400, 1200, 12, 68, 80), 2000, "The Federal Capital ringed by earthwork forts along the Potomac River.", true),
		_d("ohio", "Central Ohio", "OH", "Columbus", "West", "plains", "USA", 975, 112, false, true, true, 1, 82, 86, 480, 82, 0, _f(6200, 1200, 1000, 600, 4, 64, 80), 2100, "Midwestern recruiting depot feeding regiments south toward the Ohio River."),
		_d("cincinnati", "Cincinnati & River Bend", "OH", "Cincinnati", "West", "river", "USA", 860, 178, false, true, true, 2, 84, 84, 540, 84, 3, _f(8200, 1700, 1400, 700, 6, 65, 81), 1900, "Queen City of the West guarding the Ohio River approaches into Kentucky."),
		_d("illinois", "Central Illinois", "IL", "Springfield", "Mississippi", "plains", "USA", 472, 115, false, true, true, 1, 78, 86, 490, 82, 0, _f(6400, 1400, 1000, 600, 4, 65, 82), 2000, "Lincoln's home state and great agricultural granary of the Union armies."),
		_d("cairo", "Cairo & Confluence", "IL", "Cairo", "Mississippi", "river", "USA", 536, 260, false, true, true, 2, 68, 84, 580, 86, 5, _f(9800, 2000, 1800, 900, 8, 67, 83), 1600, "Iron wedge at the junction of the Ohio and Mississippi aimed straight at Dixie."),

		# === BORDER STATES (USA / CONTESTED) ===
		_d("west_va", "Kanawha & Wheeling", "WV", "Wheeling & Grafton", "Border", "mountain", "USA", 1088, 208, false, true, true, 1, 46, 72, 320, 102, 0, _f(5200, 1100, 800, 900, 3, 63, 76), 1500, "Mountain counties securing the Baltimore & Ohio Railroad against Confederate raids."),
		_d("gauley", "Allegheny Passes", "WV", "Charleston & Gauley", "Border", "mountain", "USA", 1080, 294, false, true, false, 1, 34, 60, 260, 106, 0, _f(3800, 900, 600, 800, 2, 62, 74), 1200, "Rugged Kanawha gorges dividing the Ohio basin from the Shenandoah Valley."),
		_d("louisville", "Louisville & Ohio Line", "KY", "Louisville", "Border", "river", "USA", 815, 240, false, true, true, 2, 62, 64, 420, 96, 2, _f(7400, 1600, 1200, 700, 5, 64, 75), 1600, "Keystone L&N railroad bridgehead into central Kentucky and Tennessee."),
		_d("lexington", "Bluegrass Kentucky", "KY", "Lexington & Perryville", "Border", "piedmont", "USA", 900, 272, false, true, true, 1, 48, 56, 330, 100, 0, _f(4800, 1300, 800, 700, 3, 62, 74), 1500, "Prosperous Bluegrass horse country fiercely contested by cavalry columns."),
		_d("paducah", "Paducah & River Gate", "KY", "Paducah", "Border", "river", "USA", 574, 330, false, true, false, 1, 42, 58, 310, 98, 2, _f(4600, 900, 900, 600, 4, 64, 76), 1100, "Controls the mouths of both the Tennessee and Cumberland Rivers."),
		_d("bowling_green", "Southern Kentucky", "KY", "Bowling Green", "Border", "piedmont", "CSA", 695, 330, false, true, true, 2, 44, 62, 350, 98, 0, _f(6200, 1600, 1000, 700, 4, 69, 82), 1400, "Confederate forward bastion astride the Louisville & Nashville Railroad."),
		_d("st_louis", "St. Louis & Missouri R.", "MO", "St. Louis", "Mississippi", "river", "USA", 418, 214, false, true, true, 2, 72, 66, 460, 92, 3, _f(6800, 1800, 1100, 900, 5, 65, 78), 1800, "Great western arsenal and steamboat shipyard anchoring Federal control of Missouri."),
		_d("kansas_city", "Kansas Border & Westport", "MO", "Kansas City", "Mississippi", "plains", "USA", 174, 212, false, true, false, 1, 38, 62, 280, 104, 0, _f(3400, 1500, 500, 900, 2, 62, 75), 1400, "Turbulent frontier staging area plagued by cross-border partisan warfare."),
		_d("springfield_mo", "Southwest Missouri", "MO", "Springfield & Wilson's Cr.", "Mississippi", "plains", "USA", 276, 332, false, false, false, 1, 34, 52, 260, 104, 0, _f(4200, 1400, 700, 900, 3, 63, 75), 1500, "Ozark plateau gateway guarding the road south into Arkansas."),
		_d("new_madrid", "New Madrid & Island No. 10", "MO", "New Madrid", "Mississippi", "river", "CSA", 496, 368, false, true, false, 2, 32, 64, 300, 102, 2, _f(4800, 900, 1100, 600, 5, 68, 82), 1100, "Fortified double-bend batteries barring Union gunboats from Memphis."),

		# === EASTERN THEATER — VIRGINIA & CAROLINAS (CSA) ===
		_d("shenandoah", "Lower Shenandoah", "VA", "Winchester & Harpers Ferry", "East", "valley", "CSA", 1235, 205, false, true, true, 1, 46, 84, 410, 94, 0, _f(6400, 2100, 1100, 1100, 5, 76, 88), 1500, "Northern throat of the Shenandoah Valley — a dagger aimed straight at Maryland."),
		_d("staunton", "Upper Shenandoah", "VA", "Staunton & Lexington", "East", "valley", "CSA", 1176, 278, false, true, true, 1, 44, 88, 390, 92, 0, _f(4600, 1400, 800, 900, 3, 74, 86), 1400, "Granary of Lee's armies and home of the Virginia Military Institute."),
		_d("northern_va", "Northern Virginia", "VA", "Manassas & Fredericksburg", "East", "piedmont", "CSA", 1308, 264, false, true, true, 2, 50, 86, 490, 96, 0, _f(12400, 2600, 2100, 1300, 10, 76, 88), 1900, "Crucial rail junction at Manassas and Rappahannock crossings shielding Richmond."),
		_d("richmond", "Richmond & Peninsula", "VA", "Richmond", "East", "piedmont", "CSA", 1338, 326, false, true, true, 3, 80, 90, 660, 98, 2, _f(11800, 2000, 2200, 1000, 11, 75, 90), 2200, "Confederate Capital and Tredegar Iron Works — the symbolic heart of the South.", true),
		_d("norfolk", "Norfolk & Hampton Roads", "VA", "Norfolk", "East", "coastal", "CSA", 1424, 368, true, true, true, 2, 58, 82, 410, 104, 3, _f(5200, 800, 1300, 600, 6, 70, 83), 1400, "Gosport Navy Yard where CSS Virginia is forged behind coastal batteries."),
		_d("petersburg", "Southside Virginia", "VA", "Petersburg & Lynchburg", "East", "piedmont", "CSA", 1255, 368, false, true, true, 2, 54, 86, 440, 96, 0, _f(5400, 1200, 1100, 700, 5, 72, 85), 1500, "Four-railroad jugular feeding Richmond from the Carolinas and Shenandoah."),
		_d("roanoke_sound", "Albemarle & New Bern", "NC", "New Bern & Roanoke I.", "East", "coastal", "CSA", 1405, 444, true, true, true, 2, 42, 74, 320, 108, 2, _f(4200, 700, 900, 500, 4, 66, 79), 1300, "Outer Banks sounds vulnerable to Union amphibious gunboat expeditions."),
		_d("raleigh", "Central North Carolina", "NC", "Raleigh & Goldsboro", "East", "piedmont", "CSA", 1268, 438, false, false, true, 1, 52, 80, 380, 100, 0, _f(5200, 1100, 900, 600, 4, 68, 81), 1600, "Key Wilmington & Weldon rail corridor sustaining the Virginia front."),
		_d("wilmington", "Cape Fear & Wilmington", "NC", "Wilmington", "East", "coastal", "CSA", 1325, 514, true, true, true, 3, 56, 82, 440, 104, 2, _f(5400, 800, 1400, 500, 7, 70, 84), 1400, "Guarded by Fort Fisher — the premier blockade-running lifeline of the Confederacy."),
		_d("charlotte", "Western Carolinas", "NC", "Charlotte & Salisbury", "East", "piedmont", "CSA", 1156, 476, false, false, true, 1, 48, 76, 350, 98, 0, _f(4100, 1000, 700, 600, 3, 67, 80), 1400, "Inland ordnance depot and rail link connecting Virginia with South Carolina."),

		# === DEEP SOUTH COAST & GEORGIA (CSA) ===
		_d("columbia", "South Carolina Midlands", "SC", "Columbia", "Deep South", "piedmont", "CSA", 1135, 558, false, true, true, 1, 50, 90, 380, 102, 0, _f(4400, 900, 800, 500, 4, 69, 85), 1500, "State capital and railroad crossroads linking Charleston to the interior."),
		_d("charleston", "Charleston Harbor", "SC", "Charleston", "Deep South", "coastal", "CSA", 1198, 616, true, true, true, 3, 58, 94, 440, 110, 2, _f(6200, 1000, 1600, 600, 8, 72, 89), 1800, "Cradle of Secession defended by Forts Sumter, Moultrie, and Wagner."),
		_d("savannah", "Coastal Georgia", "GA", "Savannah", "Deep South", "coastal", "CSA", 1118, 682, true, true, true, 2, 52, 84, 360, 112, 1, _f(4800, 900, 1200, 500, 5, 67, 82), 1400, "Historic cotton port shielded by Fort Pulaski along the Savannah River."),
		_d("augusta", "Eastern Georgia Arsenal", "GA", "Augusta", "Deep South", "river", "CSA", 1055, 616, false, true, true, 1, 66, 86, 430, 98, 0, _f(4200, 800, 900, 500, 4, 67, 82), 1400, "Confederate Powder Works — largest gunpowder factory in the South."),
		_d("atlanta", "Northern Georgia", "GA", "Atlanta", "Deep South", "piedmont", "CSA", 954, 588, false, false, true, 2, 78, 84, 540, 96, 0, _f(7400, 1600, 1400, 800, 6, 70, 84), 1900, "Grand four-way rail hub and industrial hearth of the Confederate interior."),
		_d("macon", "Central Georgia", "GA", "Macon & Milledgeville", "Deep South", "plains", "CSA", 986, 688, false, true, true, 1, 56, 84, 410, 98, 0, _f(4200, 1000, 800, 500, 3, 66, 81), 1500, "Agricultural heartland and armory depots feeding the Army of Tennessee."),
		_d("tallahassee", "Florida & Pensacola", "FL", "Tallahassee & Pensacola", "Deep South", "coastal", "CSA", 925, 845, true, true, true, 2, 34, 80, 300, 112, 1, _f(3400, 800, 900, 500, 4, 65, 80), 1300, "Gulf saltworks, cattle herds, and Fort Pickens guarding Pensacola Bay."),

		# === WESTERN THEATER — TENNESSEE & ALABAMA (CSA) ===
		_d("knoxville", "East Tennessee", "TN", "Knoxville & Cumberland Gap", "West", "mountain", "CSA", 974, 412, false, true, true, 2, 44, 50, 340, 102, 0, _f(5200, 1300, 900, 900, 4, 69, 80), 1200, "Mountain Unionist stronghold astride the East Tennessee & Virginia Railroad."),
		_d("chattanooga", "Chattanooga & Chickamauga", "TN", "Chattanooga", "West", "mountain", "CSA", 888, 488, false, true, true, 2, 52, 68, 390, 100, 0, _f(6600, 1500, 1200, 900, 5, 70, 83), 1500, "Lookout Mountain gateway — the rail door into Atlanta and Georgia."),
		_d("nashville", "Middle Tennessee", "TN", "Nashville & Murfreesboro", "West", "river", "CSA", 742, 416, false, true, true, 2, 64, 76, 460, 98, 1, _f(8800, 2200, 1500, 800, 7, 70, 83), 1800, "First Confederate state capital in the West and major Cumberland supply hub."),
		_d("shiloh", "Tennessee River & Shiloh", "TN", "Ft. Donelson & Shiloh", "West", "plains", "CSA", 626, 438, false, true, false, 2, 38, 76, 340, 100, 1, _f(6200, 1500, 1100, 800, 5, 70, 84), 1400, "River forts blocking the Federal highway deep into northern Mississippi."),
		_d("memphis", "West Tennessee", "TN", "Memphis", "Mississippi", "river", "CSA", 508, 466, false, true, true, 2, 60, 80, 430, 100, 2, _f(7200, 1800, 1300, 800, 6, 71, 84), 1600, "River bluff metropolis and terminus of the Memphis & Charleston Railroad."),
		_d("huntsville", "North Alabama", "AL", "Huntsville & Decatur", "West", "river", "CSA", 762, 526, false, true, true, 1, 46, 78, 340, 100, 0, _f(4400, 1200, 800, 600, 3, 68, 82), 1400, "Tennessee River bend guarding the rail artery between Corinth and Chattanooga."),
		_d("montgomery", "Central Alabama", "AL", "Montgomery & Selma", "Deep South", "river", "CSA", 776, 690, false, true, true, 1, 66, 86, 450, 100, 0, _f(5200, 1200, 1100, 600, 5, 68, 83), 1600, "Selma Naval Ordnance Works casting Brooke rifles and ironclad armor."),
		_d("mobile", "Mobile Bay", "AL", "Mobile", "Deep South", "coastal", "CSA", 686, 822, true, true, true, 3, 60, 86, 430, 106, 2, _f(5400, 1000, 1400, 600, 7, 69, 84), 1500, "Fortified Gulf port behind Forts Morgan & Gaines and torpedo minefields."),

		# === MISSISSIPPI RIVER & TRANS-MISSISSIPPI (CSA) ===
		_d("corinth", "Northern Mississippi", "MS", "Corinth & Tupelo", "Mississippi", "plains", "CSA", 614, 528, false, false, true, 2, 46, 84, 410, 100, 0, _f(6400, 1800, 1100, 800, 5, 70, 84), 1500, "The Crossroads of the Confederacy where north-south and east-west trunk rails meet."),
		_d("vicksburg", "Vicksburg & Jackson", "MS", "Vicksburg", "Mississippi", "river", "CSA", 472, 682, false, true, true, 3, 54, 88, 520, 106, 2, _f(8400, 1500, 1800, 900, 9, 72, 87), 1800, "Gibraltar of the Confederacy atop sheer loess bluffs commanding the Mississippi."),
		_d("new_orleans", "New Orleans & Delta", "LA", "New Orleans", "Mississippi", "coastal", "CSA", 476, 868, true, true, true, 3, 76, 78, 500, 108, 3, _f(6600, 1000, 1600, 700, 8, 68, 82), 1700, "Queen port of the Mississippi Delta guarded by Forts Jackson and St. Philip."),
		_d("shreveport", "Red River & Western LA", "LA", "Shreveport", "Mississippi", "river", "CSA", 258, 684, false, true, false, 1, 40, 84, 350, 102, 1, _f(4400, 1600, 700, 900, 3, 67, 83), 1600, "Trans-Mississippi capital and Red River supply conduit from Texas."),
		_d("little_rock", "Arkansas & Ozarks", "AR", "Little Rock & Pea Ridge", "Mississippi", "plains", "CSA", 338, 488, false, true, false, 1, 38, 80, 350, 102, 1, _f(5200, 2100, 800, 1200, 4, 67, 82), 1800, "Arkansas River crossings and Ozark passes guarding the Trans-Mississippi flank."),
		_d("galveston", "East Texas & Galveston", "TX", "Galveston & Sabine", "Mississippi", "coastal", "CSA", 136, 848, true, false, true, 2, 46, 88, 420, 104, 1, _f(4200, 1900, 800, 1000, 4, 68, 85), 1900, "Vast cattle, cotton, and Mexican border supply sanctuary of the Confederacy."),
	]
	var out: Dictionary = {}
	for d in list:
		out[d["id"]] = d
	return out

static func create_district_links() -> Array:
	return [
		# Northeast & Mid-Atlantic
		{"from": "philadelphia", "to": "pennsylvania", "type": "rail"},
		{"from": "philadelphia", "to": "baltimore", "type": "rail"},
		{"from": "philadelphia", "to": "norfolk", "type": "sea"},
		{"from": "pennsylvania", "to": "pittsburgh", "type": "rail"},
		{"from": "pennsylvania", "to": "baltimore", "type": "rail"},
		{"from": "pennsylvania", "to": "washington", "type": "rail"},
		{"from": "pennsylvania", "to": "shenandoah", "type": "road"},
		{"from": "pittsburgh", "to": "ohio", "type": "rail"},
		{"from": "pittsburgh", "to": "west_va", "type": "river"},
		{"from": "baltimore", "to": "washington", "type": "rail"},
		{"from": "baltimore", "to": "norfolk", "type": "sea"},
		{"from": "washington", "to": "shenandoah", "type": "rail"},
		{"from": "washington", "to": "northern_va", "type": "rail"},
		{"from": "washington", "to": "norfolk", "type": "sea"},
		# Midwest & Border
		{"from": "ohio", "to": "cincinnati", "type": "rail"},
		{"from": "ohio", "to": "west_va", "type": "river"},
		{"from": "cincinnati", "to": "louisville", "type": "river"},
		{"from": "cincinnati", "to": "lexington", "type": "rail"},
		{"from": "cincinnati", "to": "illinois", "type": "rail"},
		{"from": "illinois", "to": "st_louis", "type": "rail"},
		{"from": "illinois", "to": "cairo", "type": "rail"},
		{"from": "cairo", "to": "st_louis", "type": "river"},
		{"from": "cairo", "to": "paducah", "type": "river"},
		{"from": "cairo", "to": "new_madrid", "type": "river"},
		{"from": "cairo", "to": "louisville", "type": "river"},
		{"from": "st_louis", "to": "kansas_city", "type": "river"},
		{"from": "st_louis", "to": "springfield_mo", "type": "road"},
		{"from": "st_louis", "to": "new_madrid", "type": "river"},
		{"from": "kansas_city", "to": "springfield_mo", "type": "road"},
		{"from": "springfield_mo", "to": "little_rock", "type": "road"},
		{"from": "west_va", "to": "shenandoah", "type": "rail"},
		{"from": "west_va", "to": "gauley", "type": "road"},
		{"from": "west_va", "to": "lexington", "type": "road"},
		{"from": "gauley", "to": "staunton", "type": "road"},
		{"from": "gauley", "to": "lexington", "type": "road"},
		{"from": "gauley", "to": "knoxville", "type": "road"},
		{"from": "louisville", "to": "lexington", "type": "rail"},
		{"from": "louisville", "to": "bowling_green", "type": "rail"},
		{"from": "louisville", "to": "paducah", "type": "river"},
		{"from": "lexington", "to": "bowling_green", "type": "road"},
		{"from": "lexington", "to": "knoxville", "type": "road"},
		{"from": "paducah", "to": "bowling_green", "type": "road"},
		{"from": "paducah", "to": "shiloh", "type": "river"},
		{"from": "paducah", "to": "new_madrid", "type": "river"},
		{"from": "bowling_green", "to": "nashville", "type": "rail"},
		{"from": "bowling_green", "to": "shiloh", "type": "road"},
		# Virginia & Carolinas
		{"from": "shenandoah", "to": "staunton", "type": "road"},
		{"from": "shenandoah", "to": "northern_va", "type": "rail"},
		{"from": "staunton", "to": "northern_va", "type": "rail"},
		{"from": "staunton", "to": "richmond", "type": "rail"},
		{"from": "staunton", "to": "petersburg", "type": "rail"},
		{"from": "staunton", "to": "knoxville", "type": "rail"},
		{"from": "northern_va", "to": "richmond", "type": "rail"},
		{"from": "richmond", "to": "norfolk", "type": "river"},
		{"from": "richmond", "to": "petersburg", "type": "rail"},
		{"from": "norfolk", "to": "petersburg", "type": "rail"},
		{"from": "norfolk", "to": "roanoke_sound", "type": "sea"},
		{"from": "petersburg", "to": "raleigh", "type": "rail"},
		{"from": "petersburg", "to": "charlotte", "type": "rail"},
		{"from": "roanoke_sound", "to": "raleigh", "type": "rail"},
		{"from": "roanoke_sound", "to": "wilmington", "type": "sea"},
		{"from": "raleigh", "to": "wilmington", "type": "rail"},
		{"from": "raleigh", "to": "charlotte", "type": "rail"},
		{"from": "wilmington", "to": "charleston", "type": "sea"},
		{"from": "wilmington", "to": "columbia", "type": "rail"},
		{"from": "charlotte", "to": "columbia", "type": "rail"},
		{"from": "charlotte", "to": "knoxville", "type": "road"},
		# Deep South & Georgia
		{"from": "columbia", "to": "charleston", "type": "rail"},
		{"from": "columbia", "to": "augusta", "type": "rail"},
		{"from": "charleston", "to": "savannah", "type": "rail"},
		{"from": "charleston", "to": "savannah", "type": "sea"},
		{"from": "savannah", "to": "augusta", "type": "river"},
		{"from": "savannah", "to": "macon", "type": "rail"},
		{"from": "savannah", "to": "tallahassee", "type": "sea"},
		{"from": "augusta", "to": "atlanta", "type": "rail"},
		{"from": "augusta", "to": "macon", "type": "rail"},
		{"from": "atlanta", "to": "macon", "type": "rail"},
		{"from": "atlanta", "to": "chattanooga", "type": "rail"},
		{"from": "atlanta", "to": "montgomery", "type": "rail"},
		{"from": "macon", "to": "tallahassee", "type": "road"},
		{"from": "macon", "to": "montgomery", "type": "rail"},
		{"from": "tallahassee", "to": "mobile", "type": "sea"},
		{"from": "tallahassee", "to": "montgomery", "type": "road"},
		# Tennessee, Alabama & Mississippi
		{"from": "knoxville", "to": "chattanooga", "type": "rail"},
		{"from": "chattanooga", "to": "nashville", "type": "rail"},
		{"from": "chattanooga", "to": "huntsville", "type": "rail"},
		{"from": "nashville", "to": "shiloh", "type": "road"},
		{"from": "nashville", "to": "huntsville", "type": "rail"},
		{"from": "shiloh", "to": "memphis", "type": "road"},
		{"from": "shiloh", "to": "corinth", "type": "road"},
		{"from": "shiloh", "to": "huntsville", "type": "river"},
		{"from": "new_madrid", "to": "memphis", "type": "river"},
		{"from": "memphis", "to": "corinth", "type": "rail"},
		{"from": "memphis", "to": "little_rock", "type": "road"},
		{"from": "memphis", "to": "vicksburg", "type": "river"},
		{"from": "huntsville", "to": "corinth", "type": "rail"},
		{"from": "huntsville", "to": "montgomery", "type": "road"},
		{"from": "corinth", "to": "vicksburg", "type": "rail"},
		{"from": "corinth", "to": "mobile", "type": "rail"},
		{"from": "montgomery", "to": "mobile", "type": "river"},
		{"from": "montgomery", "to": "vicksburg", "type": "rail"},
		{"from": "mobile", "to": "new_orleans", "type": "sea"},
		# Mississippi & Trans-Mississippi
		{"from": "vicksburg", "to": "new_orleans", "type": "river"},
		{"from": "vicksburg", "to": "shreveport", "type": "road"},
		{"from": "vicksburg", "to": "little_rock", "type": "river"},
		{"from": "little_rock", "to": "shreveport", "type": "road"},
		{"from": "shreveport", "to": "new_orleans", "type": "river"},
		{"from": "shreveport", "to": "galveston", "type": "road"},
		{"from": "new_orleans", "to": "galveston", "type": "sea"},
	]

static func _cmd(
	id: String, name: String, short_name: String, faction: String, rank: String, rank_level: int,
	ldr: int, tac: int, log_s: int, pol: int, spec: String, district_id: String,
	trait_name: String, trait_desc: String, bio: String, seed: int
) -> Dictionary:
	return {
		"id": id, "name": name, "short_name": short_name, "faction": faction,
		"rank": rank, "rank_level": rank_level,
		"leadership": ldr, "tactics": tac, "logistics": log_s, "politics": pol,
		"specialty": spec, "district_id": district_id,
		"trait_name": trait_name, "trait_desc": trait_desc,
		"honors": [], "battles_won": 0,
		"autonomous": false, "acted": false, "fatigue": 0, "wounded_turns": 0,
		"bio": bio, "portrait_seed": seed,
	}

static func create_initial_commanders() -> Dictionary:
	var list: Array = [
		# Union (10 Generals)
		_cmd("scott", "Winfield Scott", "Scott", "USA", "Lt. Gen.", 4, 85, 80, 91, 90, "Engineers", "washington",
			"Anaconda Architect", "+15% Blockade & Fortification efficiency",
			"Old Fuss and Feathers — architect of the Anaconda Plan to strangle Confederate ports and split the Mississippi.", 109),
		_cmd("mcclellan", "George B. McClellan", "McClellan", "USA", "Maj. Gen.", 3, 82, 74, 93, 68, "Engineers", "washington",
			"The Young Napoleon", "+40% Drill & Fortify speed",
			"Master organizer and drillmaster of the Army of the Potomac, beloved by his soldiers though cautious in assault.", 101),
		_cmd("grant", "Ulysses S. Grant", "Grant", "USA", "Brig. Gen.", 3, 92, 91, 89, 78, "Infantry", "cairo",
			"Unconditional Surrender", "+15% Assault firepower & Day-2 morale recovery",
			"Relentless strategist at Cairo who grasps that destroying enemy armies wins the war.", 102),
		_cmd("sherman", "William T. Sherman", "Sherman", "USA", "Brig. Gen.", 2, 86, 87, 92, 65, "Artillery", "louisville",
			"Hard War", "+45% Raid damage & deep supply endurance",
			"Prophetic realist who foresaw a long, hard war of railroads, supply lines, and breaking the South's will.", 103),
		_cmd("meade", "George G. Meade", "Meade", "USA", "Brig. Gen.", 2, 80, 85, 82, 72, "Engineers", "pennsylvania",
			"High Ground Eye", "+20% Defense on hills & entrenched ridges",
			"Cool, steady topographical engineer with an eagle eye for defensive ridges and interior lines.", 104),
		_cmd("thomas", "George H. Thomas", "Thomas", "USA", "Brig. Gen.", 2, 89, 88, 84, 74, "Infantry", "cincinnati",
			"Rock of Chickamauga", "Brigades resist rout on hills & earthworks",
			"Loyal Virginian steadfast as granite on defense — never lost a battle or yielded a ridge.", 105),
		_cmd("sheridan", "Philip H. Sheridan", "Sheridan", "USA", "Brig. Gen.", 2, 90, 86, 80, 76, "Cavalry", "west_va",
			"Ride to the Guns", "+1 Cavalry movement & devastating flank shock",
			"Aggressive cavalryman who turns hard-fought engagements into decisive pursuits.", 106),
		_cmd("farragut", "David G. Farragut", "Farragut", "USA", "Rear Adm.", 3, 91, 88, 85, 82, "Artillery", "philadelphia",
			"Damn the Torpedoes", "+35% Ironclad Gunboat bombardment power",
			"Audacious flag officer spearheading the Anaconda coastal blockade and river-fort assaults.", 107),
		_cmd("lyon", "Nathaniel Lyon", "Lyon", "USA", "Brig. Gen.", 2, 81, 78, 72, 66, "Partisan", "st_louis",
			"Arsenal Defender", "+20% Border skirmish & militia recruitment",
			"Fierce defender of the St. Louis Arsenal fighting to hold Missouri for the Union.", 108),
		_cmd("buford", "John Buford", "Buford", "USA", "Brig. Gen.", 1, 82, 84, 77, 64, "Cavalry", "baltimore",
			"Dismounted Screen", "Cavalry holds hills & spots ambushes",
			"Keen reconnaissance officer adept at dismounted skirmish defense and seizing ridges first.", 110),

		# Confederacy (11 Generals)
		_cmd("lee", "Robert E. Lee", "Lee", "CSA", "Lt. Gen.", 4, 96, 95, 86, 92, "Engineers", "richmond",
			"Audacity", "+20% Flanking power & rallies all brigades on Cut-In",
			"Audacious master of maneuver and fortification whose presence steadies the Army of Northern Virginia.", 201),
		_cmd("jackson", "Thomas \"Stonewall\" Jackson", "Jackson", "CSA", "Maj. Gen.", 3, 93, 94, 88, 74, "Infantry", "shenandoah",
			"Foot Cavalry", "+1 Infantry movement in Column & Valley ambush bonus",
			"Strikes swiftly through Blue Ridge gaps to mystify and flank superior armies.", 202),
		_cmd("longstreet", "James Longstreet", "Longstreet", "CSA", "Maj. Gen.", 3, 86, 89, 87, 72, "Infantry", "northern_va",
			"Old War Horse", "+25% Entrenched breastworks defense & counterattack",
			"Lee's Old War Horse — formidable on tactical defense and crushing in concentrated counterattacks.", 203),
		_cmd("stuart", "J.E.B. Stuart", "Stuart", "CSA", "Brig. Gen.", 2, 88, 84, 81, 80, "Cavalry", "northern_va",
			"Ride Around McClellan", "+50% Scout & Partisan Rail Raid effectiveness",
			"Flamboyant eyes and ears of the Virginia front, prized for lightning rides around enemy lines.", 204),
		_cmd("beauregard", "P.G.T. Beauregard", "Beauregard", "CSA", "Maj. Gen.", 3, 81, 82, 78, 66, "Artillery", "charleston",
			"Hero of Fort Sumter", "+25% Coastal fortress & artillery barrage firepower",
			"Creole military engineer skilled in coastal fortresses and grand battle plans.", 205),
		_cmd("as_johnston", "Albert Sidney Johnston", "A.S. Johnston", "CSA", "Lt. Gen.", 4, 87, 83, 80, 88, "Infantry", "nashville",
			"Western Commander", "+15% Day-1 surprise assault morale",
			"Jefferson Davis's highest-ranking Western commander charged with holding the vast Tennessee line.", 206),
		_cmd("je_johnston", "Joseph E. Johnston", "J.E. Johnston", "CSA", "Maj. Gen.", 3, 84, 85, 88, 58, "Engineers", "atlanta",
			"Master of Entrenchment", "Free Nightfall breastworks & lower casualties",
			"Methodical defensive strategist who preserves armies and trades space for devastating earthworks.", 207),
		_cmd("forrest", "Nathan Bedford Forrest", "Forrest", "CSA", "Brig. Gen.", 2, 88, 91, 82, 54, "Partisan", "memphis",
			"First with the Most", "+35% Cavalry shock & devastating rail raids",
			"Untrained cavalry tactician notorious for relentless supply-line raids across Tennessee.", 208),
		_cmd("pemberton", "John C. Pemberton", "Pemberton", "CSA", "Maj. Gen.", 3, 72, 73, 78, 76, "Artillery", "vicksburg",
			"River Bluffs", "+20% Siege defense on river & fort hexes",
			"Artillery veteran assigned to defend the Gibraltar of the Confederacy atop Vicksburg's bluffs.", 209),
		_cmd("price", "Sterling Price", "Price", "CSA", "Brig. Gen.", 2, 80, 74, 73, 79, "Partisan", "little_rock",
			"Old Pap", "+30% State Militia rallying in Border & Trans-Mississippi",
			"Former Missouri governor leading border state volunteers and Trans-Mississippi raids.", 210),
		_cmd("bragg", "Braxton Bragg", "Bragg", "CSA", "Maj. Gen.", 3, 66, 78, 86, 74, "Artillery", "chattanooga",
			"Rail Disciplinarian", "+20% Corps rail transfer & artillery drill",
			"Strict disciplinarian and capable organizer of strategic rail movements.", 211),
	]
	var out: Dictionary = {}
	for c in list:
		out[c["id"]] = c
	return out

static func get_scenarios() -> Array:
	return [
		{
			"id": "1861_sumter",
			"title": "1861 · Fort Sumter",
			"date_short": "April 1861",
			"year": 1861,
			"month": 4,
			"summary": "The full continental war begins. Build armies from scratch, secure the Border States, and forge the Anaconda Plan.",
			"usa_districts": [], # Base initial ownership
			"csa_districts": [],
			"blockade": 42,
			"recognition": 18,
			"usa_treasury": 1450,
			"csa_treasury": 980,
			"usa_approval": 74,
			"csa_approval": 82,
			"usa_war_weariness": 6,
			"csa_war_weariness": 4,
			"fired_events": ["intro_1861"],
			"commander_moves": {},
			"usa_focus": "washington",
			"csa_focus": "richmond",
			"camera": {"start_x": 1198.0, "start_y": 616.0, "start_zoom": 1.85, "end_x": 1325.0, "end_y": 200.0, "end_zoom": 1.38},
			"csa_camera": {"start_x": 1198.0, "start_y": 616.0, "start_zoom": 1.85, "end_x": 1338.0, "end_y": 326.0, "end_zoom": 1.38},
			"highlight": ["charleston", "washington", "northern_va"],
			"dispatch_date": "APRIL 1861 — FORT SUMTER & THE CALL TO ARMS",
			"usa_headline": "THE UNION IN PERIL",
			"csa_headline": "A NEW NATION UNDER ARMS",
			"usa_body": "At half past four on the morning of April 12, Confederate mortars opened upon Fort Sumter in Charleston Harbor. President Lincoln has called for seventy-five thousand volunteers and appointed you Commander-in-Chief. Secure the border states, tighten the naval blockade, split the Mississippi, and carry Richmond — while keeping the confidence of Congress.",
			"csa_body": "Cannon smoke still drifts across Charleston Harbor as Virginia, North Carolina, and Tennessee cast their lot with the Confederacy. President Davis has placed the armies of the South under your supreme command. Guard Richmond, hold Vicksburg, raid northern supply lines, and win decisive victories to secure European recognition.",
			"usa_quote": "We must think anew, and act anew. We must disenthrall ourselves, and then we shall save our country.",
			"csa_quote": "All we ask is to be let alone — yet if war must come, let us strike where the enemy least expects us.",
		},
		{
			"id": "1862_antietam",
			"title": "1862 · Antietam",
			"date_short": "September 1862",
			"year": 1862,
			"month": 9,
			"summary": "Federal gunboats have taken New Orleans, Memphis, and Nashville — yet Lee crosses the Potomac while Bragg drives into Kentucky!",
			"usa_districts": ["bowling_green", "nashville", "shiloh", "new_madrid", "memphis", "corinth", "huntsville", "new_orleans", "norfolk", "roanoke_sound"],
			"csa_districts": ["lexington"],
			"blockade": 62,
			"recognition": 48,
			"usa_treasury": 1650,
			"csa_treasury": 920,
			"usa_approval": 58,
			"csa_approval": 80,
			"usa_war_weariness": 22,
			"csa_war_weariness": 18,
			"fired_events": ["intro_1861", "1861_12", "1862_3", "1862_4"],
			"commander_moves": {
				"grant": "corinth", "sherman": "memphis", "thomas": "nashville",
				"farragut": "new_orleans", "mcclellan": "washington", "meade": "washington",
				"lee": "northern_va", "jackson": "shenandoah", "longstreet": "northern_va",
				"bragg": "lexington", "forrest": "chattanooga", "pemberton": "vicksburg",
			},
			"usa_focus": "washington",
			"csa_focus": "northern_va",
			"camera": {"start_x": 1308.0, "start_y": 264.0, "start_zoom": 1.80, "end_x": 900.0, "end_y": 272.0, "end_zoom": 1.32},
			"csa_camera": {"start_x": 1308.0, "start_y": 264.0, "start_zoom": 1.85, "end_x": 1325.0, "end_y": 200.0, "end_zoom": 1.45},
			"highlight": ["northern_va", "washington", "lexington", "vicksburg"],
			"dispatch_date": "SEPTEMBER 1862 — THE MARYLAND & KENTUCKY INVASIONS",
			"usa_headline": "CRISIS ON THE POTOMAC",
			"csa_headline": "THE TIDE TURNS NORTHWARD",
			"usa_body": "Though Farragut has captured New Orleans and Grant holds Memphis and Corinth, Robert E. Lee has swept north from Richmond toward Maryland while Braxton Bragg marches into the Bluegrass. One Confederate victory on Northern soil could bring Britain and France into the war.",
			"csa_body": "With Washington reeling from Second Manassas, General Lee leads the Army of Northern Virginia toward Maryland while General Bragg drives deep into Kentucky. Seize this autumn hour — one crushing victory north of the Potomac will force European recognition!",
			"usa_quote": "Destroy the rebel army, if possible.",
			"csa_quote": "The present seems to be the most propitious time since the commencement of the war for the Confederate Army to enter Maryland.",
		},
		{
			"id": "1863_gettysburg",
			"title": "1863 · Gettysburg",
			"date_short": "July 1863",
			"year": 1863,
			"month": 7,
			"summary": "The high-water mark of the Confederacy: Lee's divisions occupy Pennsylvania while Grant tightens the ring around Vicksburg.",
			"usa_districts": ["bowling_green", "nashville", "shiloh", "new_madrid", "memphis", "corinth", "huntsville", "new_orleans", "norfolk", "roanoke_sound", "little_rock"],
			"csa_districts": ["pennsylvania"],
			"blockade": 76,
			"recognition": 34,
			"usa_treasury": 1900,
			"csa_treasury": 840,
			"usa_approval": 64,
			"csa_approval": 74,
			"usa_war_weariness": 34,
			"csa_war_weariness": 32,
			"fired_events": ["intro_1861", "1861_12", "1862_3", "1862_4", "1863_1"],
			"commander_moves": {
				"meade": "baltimore", "buford": "baltimore", "grant": "memphis",
				"sherman": "corinth", "thomas": "nashville", "farragut": "new_orleans",
				"lee": "pennsylvania", "longstreet": "pennsylvania", "stuart": "shenandoah",
				"pemberton": "vicksburg", "je_johnston": "montgomery", "bragg": "chattanooga",
			},
			"usa_focus": "baltimore",
			"csa_focus": "pennsylvania",
			"camera": {"start_x": 1292.0, "start_y": 92.0, "start_zoom": 1.85, "end_x": 472.0, "end_y": 682.0, "end_zoom": 1.35},
			"csa_camera": {"start_x": 1292.0, "start_y": 92.0, "start_zoom": 1.85, "end_x": 1325.0, "end_y": 200.0, "end_zoom": 1.48},
			"highlight": ["pennsylvania", "baltimore", "vicksburg", "chattanooga"],
			"dispatch_date": "JULY 1863 — GETTYSBURG & THE SIEGE OF VICKSBURG",
			"usa_headline": "THE FATE OF THE REPUBLIC IN JULY",
			"csa_headline": "HIGH-WATER MARK IN PENNSYLVANIA",
			"usa_body": "On two distant rivers the war reaches its hinge. General Meade marches north from Baltimore to expel Lee from Pennsylvania, while Ulysses S. Grant prepares the final stroke against Vicksburg's starving bluffs to split the Confederacy in two.",
			"csa_body": "Lee's veterans stand on Pennsylvania soil, threatening Harrisburg, Baltimore, and Washington itself — yet Vicksburg is cut off on the Mississippi and Bragg faces heavy pressure at Chattanooga. Strike a knockout blow in the East before the West collapses!",
			"usa_quote": "Now we are engaged in a great civil war, testing whether that nation, or any nation so conceived and so dedicated, can long endure.",
			"csa_quote": "If we are successful this year, next year will bring peace and independence.",
		},
		{
			"id": "1864_overland",
			"title": "1864 · Overland",
			"date_short": "May 1864",
			"year": 1864,
			"month": 5,
			"summary": "Total War! Lt. Gen. Grant faces Lee in Virginia while Sherman strikes from Chattanooga toward Atlanta ahead of the 1864 Election.",
			"usa_districts": [
				"bowling_green", "nashville", "shiloh", "new_madrid", "memphis", "corinth",
				"huntsville", "knoxville", "chattanooga", "vicksburg", "new_orleans",
				"little_rock", "norfolk", "roanoke_sound", "tallahassee"
			],
			"csa_districts": [],
			"blockade": 88,
			"recognition": 14,
			"usa_treasury": 2200,
			"csa_treasury": 720,
			"usa_approval": 56,
			"csa_approval": 66,
			"usa_war_weariness": 46,
			"csa_war_weariness": 52,
			"fired_events": ["intro_1861", "1861_12", "1862_3", "1862_4", "1863_1", "1863_11", "1864_3"],
			"commander_moves": {
				"grant": "washington", "meade": "washington", "sheridan": "washington",
				"sherman": "chattanooga", "thomas": "chattanooga", "farragut": "new_orleans",
				"lee": "northern_va", "longstreet": "northern_va", "stuart": "northern_va",
				"je_johnston": "atlanta", "forrest": "montgomery", "beauregard": "petersburg",
			},
			"usa_focus": "washington",
			"csa_focus": "northern_va",
			"camera": {"start_x": 1308.0, "start_y": 264.0, "start_zoom": 1.80, "end_x": 954.0, "end_y": 588.0, "end_zoom": 1.38},
			"csa_camera": {"start_x": 1338.0, "start_y": 326.0, "start_zoom": 1.85, "end_x": 954.0, "end_y": 588.0, "end_zoom": 1.40},
			"highlight": ["washington", "northern_va", "chattanooga", "atlanta", "mobile"],
			"dispatch_date": "MAY 1864 — THE OVERLAND & ATLANTA OFFENSIVES",
			"usa_headline": "ALL ARMIES ADVANCE TOGETHER",
			"csa_headline": "HOLD UNTIL NOVEMBER",
			"usa_body": "The Mississippi flows unvexed to the sea. Now General-in-Chief Ulysses S. Grant moves simultaneously against Lee in Virginia while Sherman strikes from Chattanooga toward Atlanta. Deliver decisive victories before the November Presidential Election!",
			"csa_body": "The Confederacy is cut in half and besieged on every coast, yet Northern war weariness runs deep. If Lee holds Virginia and Johnston holds Atlanta through November, the Union electorate may demand an armistice.",
			"usa_quote": "I propose to fight it out on this line if it takes all summer.",
			"csa_quote": "We must make the enemy pay for every mile of Georgia and Virginia earth.",
		},
	]

static func get_scenario_by_id(scenario_id: String) -> Dictionary:
	for sc in get_scenarios():
		if sc["id"] == scenario_id:
			return sc
	return get_scenarios()[0]


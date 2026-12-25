class_name GameData
extends RefCounted

const MAP_WIDTH: float = 1200.0
const MAP_HEIGHT: float = 780.0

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

static func get_us_landmass() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(40, 40),
		Vector2(540, 40),
		Vector2(580, 92),
		Vector2(655, 86),
		Vector2(700, 128),
		Vector2(795, 114),
		Vector2(855, 76),
		Vector2(975, 52),
		Vector2(1140, 40),
		Vector2(1130, 92),
		Vector2(1078, 126),
		Vector2(1045, 146),
		Vector2(1036, 195),
		Vector2(1006, 232),
		Vector2(1014, 272),
		Vector2(992, 318),
		Vector2(972, 290),
		Vector2(962, 344),
		Vector2(986, 384),
		Vector2(1010, 434),
		Vector2(990, 488),
		Vector2(948, 522),
		Vector2(892, 558),
		Vector2(840, 608),
		Vector2(818, 658),
		Vector2(848, 742),
		Vector2(808, 756),
		Vector2(774, 712),
		Vector2(746, 654),
		Vector2(688, 646),
		Vector2(622, 654),
		Vector2(568, 668),
		Vector2(526, 704),
		Vector2(474, 700),
		Vector2(416, 686),
		Vector2(330, 704),
		Vector2(248, 744),
		Vector2(40, 744),
	])

static func get_rivers() -> Array:
	return [
		{
			"name": "MISSISSIPPI R.",
			"label_at": 3,
			"width": 3.4,
			"pts": PackedVector2Array([
				Vector2(430, 52), Vector2(448, 152), Vector2(464, 240),
				Vector2(496, 276), Vector2(482, 355), Vector2(486, 430),
				Vector2(466, 510), Vector2(476, 568), Vector2(462, 636),
				Vector2(505, 696),
			]),
		},
		{
			"name": "OHIO R.",
			"label_at": 2,
			"width": 2.5,
			"pts": PackedVector2Array([
				Vector2(832, 194), Vector2(774, 244), Vector2(705, 232),
				Vector2(636, 286), Vector2(564, 286), Vector2(496, 276),
			]),
		},
		{
			"name": "MISSOURI R.",
			"label_at": 1,
			"width": 2.1,
			"pts": PackedVector2Array([
				Vector2(148, 185), Vector2(256, 242), Vector2(352, 278), Vector2(462, 268),
			]),
		},
		{
			"name": "TENNESSEE R.",
			"label_at": 2,
			"width": 1.9,
			"pts": PackedVector2Array([
				Vector2(742, 412), Vector2(706, 456), Vector2(632, 476),
				Vector2(554, 444), Vector2(540, 352), Vector2(524, 284),
			]),
		},
		{
			"name": "CUMBERLAND R.",
			"label_at": 1,
			"width": 1.6,
			"pts": PackedVector2Array([
				Vector2(704, 370), Vector2(626, 405), Vector2(562, 368), Vector2(534, 284),
			]),
		},
		{
			"name": "POTOMAC R.",
			"label_at": 1,
			"width": 1.9,
			"pts": PackedVector2Array([
				Vector2(838, 250), Vector2(896, 252), Vector2(940, 274), Vector2(974, 324),
			]),
		},
		{
			"name": "SHENANDOAH R.",
			"label_at": 1,
			"width": 1.4,
			"pts": PackedVector2Array([
				Vector2(818, 376), Vector2(848, 326), Vector2(884, 266),
			]),
		},
		{
			"name": "JAMES R.",
			"label_at": 1,
			"width": 1.8,
			"pts": PackedVector2Array([
				Vector2(824, 402), Vector2(892, 406), Vector2(942, 406), Vector2(982, 392),
			]),
		},
		{
			"name": "SAVANNAH R.",
			"label_at": 1,
			"width": 1.6,
			"pts": PackedVector2Array([
				Vector2(764, 512), Vector2(796, 566), Vector2(835, 612),
			]),
		},
		{
			"name": "ALABAMA R.",
			"label_at": 1,
			"width": 1.6,
			"pts": PackedVector2Array([
				Vector2(668, 520), Vector2(632, 578), Vector2(620, 646),
			]),
		},
		{
			"name": "ARKANSAS R.",
			"label_at": 1,
			"width": 1.6,
			"pts": PackedVector2Array([
				Vector2(182, 398), Vector2(288, 434), Vector2(378, 468), Vector2(468, 502),
			]),
		},
	]

static func get_mountain_chains() -> Array:
	return [
		PackedVector2Array([
			Vector2(872, 165), Vector2(832, 224), Vector2(806, 286),
			Vector2(778, 356), Vector2(748, 424), Vector2(716, 480),
		]),
		PackedVector2Array([
			Vector2(892, 206), Vector2(864, 270), Vector2(834, 336),
			Vector2(796, 404), Vector2(762, 466),
		]),
		PackedVector2Array([
			Vector2(784, 246), Vector2(744, 314), Vector2(712, 382), Vector2(682, 444),
		]),
	]

static func get_region_labels() -> Array:
	return [
		{"text": "P E N N S Y L V A N I A", "pos": Vector2(890, 170), "size": 11, "sea": false},
		{"text": "O H I O", "pos": Vector2(694, 188), "size": 11, "sea": false},
		{"text": "I L L I N O I S", "pos": Vector2(500, 204), "size": 11, "sea": false},
		{"text": "M I S S O U R I", "pos": Vector2(356, 274), "size": 11, "sea": false},
		{"text": "K E N T U C K Y", "pos": Vector2(632, 312), "size": 11, "sea": false},
		{"text": "V I R G I N I A", "pos": Vector2(882, 374), "size": 12, "sea": false},
		{"text": "T E N N E S S E E", "pos": Vector2(604, 444), "size": 11, "sea": false},
		{"text": "N O R T H   C A R O L I N A", "pos": Vector2(874, 462), "size": 10, "sea": false},
		{"text": "S O U T H   C A R O L I N A", "pos": Vector2(834, 528), "size": 10, "sea": false},
		{"text": "G E O R G I A", "pos": Vector2(752, 576), "size": 11, "sea": false},
		{"text": "A L A B A M A", "pos": Vector2(616, 546), "size": 11, "sea": false},
		{"text": "M I S S I S S I P P I", "pos": Vector2(514, 522), "size": 10, "sea": false},
		{"text": "A R K A N S A S", "pos": Vector2(364, 432), "size": 11, "sea": false},
		{"text": "L O U I S I A N A", "pos": Vector2(436, 634), "size": 10, "sea": false},
		{"text": "A T L A N T I C   O C E A N", "pos": Vector2(1070, 505), "size": 13, "sea": true},
		{"text": "G U L F   O F   M E X I C O", "pos": Vector2(602, 724), "size": 13, "sea": true},
	]

static func _make_forces(inf: int, cav: int, art: int, sharp: int, cannons: int, train: int, morale: int) -> Dictionary:
	return {
		"infantry": inf,
		"cavalry": cav,
		"artillery": art,
		"sharpshooters": sharp,
		"cannons": cannons,
		"training": train,
		"morale": morale,
	}

static func create_initial_districts() -> Dictionary:
	var list: Array = [
		{
			"id": "new_york", "name": "New York & New England", "state": "NY", "key_city": "New York City",
			"theater": "East", "biome": "coastal", "owner": "USA", "is_capital": false,
			"x": 1020.0, "y": 120.0, "coastal": true, "riverine": true, "rail_hub": true,
			"fort_level": 2, "industry": 96, "support": 82, "supplies": 650, "market_price": 80,
			"gunboats": 5, "rail_damaged": false,
			"forces": _make_forces(7500, 1200, 1200, 600, 6, 64, 78),
			"militia": 2200, "intel_level": 2,
			"historical_note": "Financial heart of the Union and principal depot of arms, volunteers, and naval shipyards.",
		},
		{
			"id": "pennsylvania", "name": "Pennsylvania", "state": "PA", "key_city": "Harrisburg & Gettysburg",
			"theater": "East", "biome": "piedmont", "owner": "USA", "is_capital": false,
			"x": 905.0, "y": 195.0, "coastal": false, "riverine": true, "rail_hub": true,
			"fort_level": 1, "industry": 88, "support": 84, "supplies": 520, "market_price": 85,
			"gunboats": 0, "rail_damaged": false,
			"forces": _make_forces(8500, 1800, 1500, 700, 7, 66, 80),
			"militia": 2400, "intel_level": 2,
			"historical_note": "Iron foundries, vital east-west railroads, and the rich farmlands north of the Mason-Dixon line.",
		},
		{
			"id": "washington", "name": "Washington & Maryland", "state": "DC", "key_city": "Washington, D.C.",
			"theater": "East", "biome": "piedmont", "owner": "USA", "is_capital": true,
			"x": 938.0, "y": 268.0, "coastal": true, "riverine": true, "rail_hub": true,
			"fort_level": 3, "industry": 72, "support": 76, "supplies": 720, "market_price": 90,
			"gunboats": 4, "rail_damaged": false,
			"forces": _make_forces(14000, 2600, 2400, 1200, 12, 68, 80),
			"militia": 2000, "intel_level": 2,
			"historical_note": "The Federal Capital along the Potomac, ringed by earthen forts and separated from Virginia by a single river.",
		},
		{
			"id": "ohio", "name": "Ohio & The Old Northwest", "state": "OH", "key_city": "Cincinnati",
			"theater": "West", "biome": "river", "owner": "USA", "is_capital": false,
			"x": 695.0, "y": 215.0, "coastal": false, "riverine": true, "rail_hub": true,
			"fort_level": 1, "industry": 84, "support": 85, "supplies": 560, "market_price": 82,
			"gunboats": 3, "rail_damaged": false,
			"forces": _make_forces(9500, 2000, 1500, 800, 6, 65, 81),
			"militia": 2500, "intel_level": 2,
			"historical_note": "Staging ground for the Western armies along the Ohio River, linked to Chicago and Pittsburgh by trunk rail.",
		},
		{
			"id": "illinois", "name": "Illinois & Cairo Depot", "state": "IL", "key_city": "Cairo",
			"theater": "Mississippi", "biome": "river", "owner": "USA", "is_capital": false,
			"x": 498.0, "y": 262.0, "coastal": false, "riverine": true, "rail_hub": true,
			"fort_level": 2, "industry": 76, "support": 86, "supplies": 540, "market_price": 84,
			"gunboats": 4, "rail_damaged": false,
			"forces": _make_forces(10500, 2200, 1800, 900, 8, 67, 83),
			"militia": 1800, "intel_level": 2,
			"historical_note": "At the confluence of the Ohio and Mississippi Rivers, Cairo is the iron wedge aimed straight at the Confederacy.",
		},
		{
			"id": "west_va", "name": "Western Virginia", "state": "WV", "key_city": "Wheeling & Kanawha",
			"theater": "Border", "biome": "mountain", "owner": "USA", "is_capital": false,
			"x": 790.0, "y": 288.0, "coastal": false, "riverine": true, "rail_hub": false,
			"fort_level": 1, "industry": 42, "support": 68, "supplies": 290, "market_price": 105,
			"gunboats": 0, "rail_damaged": false,
			"forces": _make_forces(5200, 1100, 750, 900, 3, 62, 75),
			"militia": 1400, "intel_level": 1,
			"historical_note": "Rugged Allegheny passes guarding the Baltimore & Ohio Railroad and fiercely Unionist mountain counties.",
		},
		{
			"id": "kentucky", "name": "Kentucky", "state": "KY", "key_city": "Louisville & Bowling Green",
			"theater": "Border", "biome": "piedmont", "owner": "USA", "is_capital": false,
			"x": 635.0, "y": 332.0, "coastal": false, "riverine": true, "rail_hub": true,
			"fort_level": 1, "industry": 54, "support": 58, "supplies": 360, "market_price": 100,
			"gunboats": 2, "rail_damaged": false,
			"forces": _make_forces(7800, 1800, 1200, 800, 5, 63, 74),
			"militia": 1800, "intel_level": 1,
			"historical_note": "\"To lose Kentucky is nearly the same as to lose the whole game.\" — Abraham Lincoln.",
		},
		{
			"id": "missouri", "name": "Missouri", "state": "MO", "key_city": "St. Louis & Springfield",
			"theater": "Mississippi", "biome": "plains", "owner": "USA", "is_capital": false,
			"x": 378.0, "y": 305.0, "coastal": false, "riverine": true, "rail_hub": true,
			"fort_level": 2, "industry": 60, "support": 60, "supplies": 400, "market_price": 98,
			"gunboats": 2, "rail_damaged": false,
			"forces": _make_forces(7200, 2200, 1000, 1200, 4, 64, 76),
			"militia": 2200, "intel_level": 1,
			"historical_note": "Bitterly divided border commonwealth anchoring St. Louis Arsenal and plagued by ruthless partisan warfare.",
		},
		{
			"id": "shenandoah", "name": "Shenandoah Valley", "state": "VA", "key_city": "Winchester & Staunton",
			"theater": "East", "biome": "valley", "owner": "CSA", "is_capital": false,
			"x": 846.0, "y": 325.0, "coastal": false, "riverine": true, "rail_hub": false,
			"fort_level": 1, "industry": 48, "support": 85, "supplies": 440, "market_price": 92,
			"gunboats": 0, "rail_damaged": false,
			"forces": _make_forces(6800, 2200, 1200, 1200, 5, 76, 88),
			"militia": 1600, "intel_level": 1,
			"historical_note": "The Granary of the Confederacy — a natural covered highway aimed northeast toward the Potomac.",
		},
		{
			"id": "northern_va", "name": "Northern Virginia", "state": "VA", "key_city": "Manassas & Fredericksburg",
			"theater": "East", "biome": "piedmont", "owner": "CSA", "is_capital": false,
			"x": 912.0, "y": 342.0, "coastal": false, "riverine": true, "rail_hub": true,
			"fort_level": 2, "industry": 52, "support": 86, "supplies": 510, "market_price": 96,
			"gunboats": 0, "rail_damaged": false,
			"forces": _make_forces(13200, 2800, 2200, 1400, 10, 76, 88),
			"militia": 2100, "intel_level": 1,
			"historical_note": "Crucial rail junction at Manassas and river crossings along the Rappahannock shielding Richmond.",
		},
		{
			"id": "richmond", "name": "Richmond & Peninsula", "state": "VA", "key_city": "Richmond",
			"theater": "East", "biome": "coastal", "owner": "CSA", "is_capital": true,
			"x": 936.0, "y": 404.0, "coastal": true, "riverine": true, "rail_hub": true,
			"fort_level": 3, "industry": 78, "support": 90, "supplies": 640, "market_price": 98,
			"gunboats": 2, "rail_damaged": false,
			"forces": _make_forces(12500, 2200, 2400, 1000, 11, 75, 90),
			"militia": 2400, "intel_level": 1,
			"historical_note": "Capital of the Confederacy and home to Tredegar Iron Works, protected by the James River and Yorktown lines.",
		},
		{
			"id": "carolinas_coast", "name": "North Carolina & Tidewater", "state": "NC", "key_city": "Raleigh & Wilmington",
			"theater": "East", "biome": "coastal", "owner": "CSA", "is_capital": false,
			"x": 916.0, "y": 478.0, "coastal": true, "riverine": true, "rail_hub": true,
			"fort_level": 2, "industry": 54, "support": 78, "supplies": 390, "market_price": 105,
			"gunboats": 2, "rail_damaged": false,
			"forces": _make_forces(6200, 1200, 1200, 700, 5, 68, 80),
			"militia": 1700, "intel_level": 1,
			"historical_note": "Wilmington and the Cape Fear lifeline keep European rifles and medicine flowing past Union cruisers.",
		},
		{
			"id": "charleston", "name": "South Carolina", "state": "SC", "key_city": "Charleston",
			"theater": "Deep South", "biome": "coastal", "owner": "CSA", "is_capital": false,
			"x": 858.0, "y": 552.0, "coastal": true, "riverine": true, "rail_hub": true,
			"fort_level": 3, "industry": 56, "support": 92, "supplies": 420, "market_price": 110,
			"gunboats": 2, "rail_damaged": false,
			"forces": _make_forces(6400, 1100, 1600, 600, 8, 72, 89),
			"militia": 1900, "intel_level": 1,
			"historical_note": "Cradle of Secession, where Fort Sumter drew the opening cannonade of the War Between the States.",
		},
		{
			"id": "savannah", "name": "Coastal Georgia", "state": "GA", "key_city": "Savannah",
			"theater": "Deep South", "biome": "coastal", "owner": "CSA", "is_capital": false,
			"x": 805.0, "y": 616.0, "coastal": true, "riverine": true, "rail_hub": true,
			"fort_level": 2, "industry": 50, "support": 82, "supplies": 340, "market_price": 112,
			"gunboats": 1, "rail_damaged": false,
			"forces": _make_forces(4800, 900, 1200, 600, 5, 66, 81),
			"militia": 1500, "intel_level": 1,
			"historical_note": "Fort Pulaski guards the Savannah River port and the rich Sea Islands cotton coast.",
		},
		{
			"id": "east_tn", "name": "East Tennessee & Chattanooga", "state": "TN", "key_city": "Chattanooga & Knoxville",
			"theater": "West", "biome": "mountain", "owner": "CSA", "is_capital": false,
			"x": 724.0, "y": 432.0, "coastal": false, "riverine": true, "rail_hub": true,
			"fort_level": 2, "industry": 46, "support": 54, "supplies": 360, "market_price": 102,
			"gunboats": 0, "rail_damaged": false,
			"forces": _make_forces(6400, 1500, 1100, 1000, 5, 70, 82),
			"militia": 1400, "intel_level": 1,
			"historical_note": "Gateway through the Cumberland Gap and Lookout Mountain connecting Virginia to Georgia by rail.",
		},
		{
			"id": "middle_tn", "name": "Middle Tennessee", "state": "TN", "key_city": "Nashville & Murfreesboro",
			"theater": "West", "biome": "river", "owner": "CSA", "is_capital": false,
			"x": 616.0, "y": 416.0, "coastal": false, "riverine": true, "rail_hub": true,
			"fort_level": 2, "industry": 62, "support": 76, "supplies": 440, "market_price": 98,
			"gunboats": 1, "rail_damaged": false,
			"forces": _make_forces(9600, 2400, 1600, 900, 7, 70, 83),
			"militia": 1800, "intel_level": 1,
			"historical_note": "Nashville is a premier Confederate logistics depot guarded by Forts Henry and Donelson to the northwest.",
		},
		{
			"id": "west_tn", "name": "West Tennessee", "state": "TN", "key_city": "Memphis & Shiloh",
			"theater": "Mississippi", "biome": "river", "owner": "CSA", "is_capital": false,
			"x": 506.0, "y": 424.0, "coastal": false, "riverine": true, "rail_hub": true,
			"fort_level": 2, "industry": 58, "support": 80, "supplies": 420, "market_price": 100,
			"gunboats": 2, "rail_damaged": false,
			"forces": _make_forces(8800, 2100, 1500, 900, 6, 71, 84),
			"militia": 1700, "intel_level": 1,
			"historical_note": "Commanding the Memphis & Charleston Railroad and river bluffs overlooking the Mississippi.",
		},
		{
			"id": "atlanta", "name": "Northern Georgia", "state": "GA", "key_city": "Atlanta",
			"theater": "Deep South", "biome": "piedmont", "owner": "CSA", "is_capital": false,
			"x": 726.0, "y": 534.0, "coastal": false, "riverine": false, "rail_hub": true,
			"fort_level": 2, "industry": 76, "support": 84, "supplies": 520, "market_price": 96,
			"gunboats": 0, "rail_damaged": false,
			"forces": _make_forces(7400, 1600, 1400, 800, 6, 69, 83),
			"militia": 1900, "intel_level": 1,
			"historical_note": "The grand railroad hub and manufacturing hearth of the Confederate interior.",
		},
		{
			"id": "alabama", "name": "Alabama & Mobile Bay", "state": "AL", "key_city": "Montgomery & Mobile",
			"theater": "Deep South", "biome": "coastal", "owner": "CSA", "is_capital": false,
			"x": 618.0, "y": 576.0, "coastal": true, "riverine": true, "rail_hub": true,
			"fort_level": 2, "industry": 64, "support": 86, "supplies": 430, "market_price": 104,
			"gunboats": 2, "rail_damaged": false,
			"forces": _make_forces(5600, 1400, 1200, 700, 6, 68, 83),
			"militia": 1600, "intel_level": 1,
			"historical_note": "Selma Naval Foundry and Mobile Bay fortify the central Gulf Coast.",
		},
		{
			"id": "vicksburg", "name": "Mississippi & Vicksburg", "state": "MS", "key_city": "Vicksburg",
			"theater": "Mississippi", "biome": "river", "owner": "CSA", "is_capital": false,
			"x": 492.0, "y": 554.0, "coastal": false, "riverine": true, "rail_hub": true,
			"fort_level": 3, "industry": 50, "support": 88, "supplies": 490, "market_price": 106,
			"gunboats": 2, "rail_damaged": false,
			"forces": _make_forces(8200, 1500, 1800, 900, 9, 71, 86),
			"militia": 1800, "intel_level": 1,
			"historical_note": "\"Vicksburg is the key! The war can never be brought to a close until that key is in our pocket.\"",
		},
		{
			"id": "new_orleans", "name": "Louisiana & New Orleans", "state": "LA", "key_city": "New Orleans",
			"theater": "Mississippi", "biome": "coastal", "owner": "CSA", "is_capital": false,
			"x": 472.0, "y": 668.0, "coastal": true, "riverine": true, "rail_hub": true,
			"fort_level": 3, "industry": 74, "support": 79, "supplies": 480, "market_price": 108,
			"gunboats": 3, "rail_damaged": false,
			"forces": _make_forces(6400, 1000, 1600, 700, 8, 67, 82),
			"militia": 1700, "intel_level": 1,
			"historical_note": "Largest city of the South, guarding the Mississippi Delta via Forts Jackson and St. Philip.",
		},
		{
			"id": "arkansas", "name": "Arkansas & Trans-Mississippi", "state": "AR", "key_city": "Little Rock & Pea Ridge",
			"theater": "Mississippi", "biome": "plains", "owner": "CSA", "is_capital": false,
			"x": 368.0, "y": 462.0, "coastal": false, "riverine": true, "rail_hub": false,
			"fort_level": 1, "industry": 38, "support": 80, "supplies": 350, "market_price": 102,
			"gunboats": 1, "rail_damaged": false,
			"forces": _make_forces(5400, 2200, 800, 1300, 4, 67, 82),
			"militia": 1900, "intel_level": 1,
			"historical_note": "Trans-Mississippi cattle and grain lifeline supplying Vicksburg across the river.",
		},
	]
	var out: Dictionary = {}
	for d in list:
		out[d["id"]] = d
	return out

static func create_district_links() -> Array:
	return [
		{"from": "new_york", "to": "pennsylvania", "type": "rail"},
		{"from": "new_york", "to": "washington", "type": "sea"},
		{"from": "pennsylvania", "to": "washington", "type": "rail"},
		{"from": "pennsylvania", "to": "ohio", "type": "rail"},
		{"from": "pennsylvania", "to": "west_va", "type": "rail"},
		{"from": "washington", "to": "northern_va", "type": "rail"},
		{"from": "washington", "to": "shenandoah", "type": "road"},
		{"from": "washington", "to": "richmond", "type": "sea"},
		{"from": "west_va", "to": "shenandoah", "type": "road"},
		{"from": "west_va", "to": "ohio", "type": "river"},
		{"from": "west_va", "to": "kentucky", "type": "road"},
		{"from": "shenandoah", "to": "northern_va", "type": "rail"},
		{"from": "shenandoah", "to": "richmond", "type": "rail"},
		{"from": "shenandoah", "to": "east_tn", "type": "rail"},
		{"from": "northern_va", "to": "richmond", "type": "rail"},
		{"from": "richmond", "to": "carolinas_coast", "type": "rail"},
		{"from": "carolinas_coast", "to": "charleston", "type": "rail"},
		{"from": "carolinas_coast", "to": "east_tn", "type": "road"},
		{"from": "charleston", "to": "savannah", "type": "rail"},
		{"from": "charleston", "to": "atlanta", "type": "rail"},
		{"from": "savannah", "to": "atlanta", "type": "rail"},
		{"from": "new_york", "to": "carolinas_coast", "type": "sea"},
		{"from": "washington", "to": "carolinas_coast", "type": "sea"},
		{"from": "carolinas_coast", "to": "charleston", "type": "sea"},
		{"from": "charleston", "to": "savannah", "type": "sea"},
		{"from": "savannah", "to": "alabama", "type": "sea"},
		{"from": "alabama", "to": "new_orleans", "type": "sea"},
		{"from": "ohio", "to": "kentucky", "type": "river"},
		{"from": "ohio", "to": "illinois", "type": "rail"},
		{"from": "kentucky", "to": "illinois", "type": "river"},
		{"from": "kentucky", "to": "middle_tn", "type": "rail"},
		{"from": "kentucky", "to": "east_tn", "type": "road"},
		{"from": "illinois", "to": "missouri", "type": "river"},
		{"from": "illinois", "to": "west_tn", "type": "river"},
		{"from": "illinois", "to": "middle_tn", "type": "river"},
		{"from": "missouri", "to": "arkansas", "type": "road"},
		{"from": "missouri", "to": "west_tn", "type": "river"},
		{"from": "west_tn", "to": "middle_tn", "type": "rail"},
		{"from": "west_tn", "to": "vicksburg", "type": "river"},
		{"from": "west_tn", "to": "arkansas", "type": "river"},
		{"from": "middle_tn", "to": "east_tn", "type": "rail"},
		{"from": "middle_tn", "to": "alabama", "type": "rail"},
		{"from": "middle_tn", "to": "atlanta", "type": "rail"},
		{"from": "east_tn", "to": "atlanta", "type": "rail"},
		{"from": "atlanta", "to": "alabama", "type": "rail"},
		{"from": "alabama", "to": "vicksburg", "type": "rail"},
		{"from": "vicksburg", "to": "arkansas", "type": "river"},
		{"from": "vicksburg", "to": "new_orleans", "type": "river"},
		{"from": "arkansas", "to": "new_orleans", "type": "river"},
	]

static func _cmd(
	id: String, name: String, short_name: String, faction: String, rank: String, rank_level: int,
	ldr: int, tac: int, log_s: int, pol: int, spec: String, district_id: String, bio: String, seed: int
) -> Dictionary:
	return {
		"id": id, "name": name, "short_name": short_name, "faction": faction,
		"rank": rank, "rank_level": rank_level,
		"leadership": ldr, "tactics": tac, "logistics": log_s, "politics": pol,
		"specialty": spec, "district_id": district_id,
		"autonomous": false, "acted": false, "fatigue": 0, "wounded_turns": 0,
		"bio": bio, "portrait_seed": seed,
	}

static func create_initial_commanders() -> Dictionary:
	var list: Array = [
		# Union
		_cmd("mcclellan", "George B. McClellan", "McClellan", "USA", "Maj. Gen.", 3, 82, 74, 93, 68, "Engineers", "washington",
			"Master organizer and drillmaster of the Army of the Potomac, though notoriously cautious in pressing an attack.", 101),
		_cmd("grant", "Ulysses S. Grant", "Grant", "USA", "Brig. Gen.", 3, 92, 91, 89, 78, "Infantry", "illinois",
			"Relentless operational strategist at Cairo who grasps that destroying enemy armies wins the war.", 102),
		_cmd("sherman", "William T. Sherman", "Sherman", "USA", "Brig. Gen.", 2, 86, 87, 92, 65, "Artillery", "kentucky",
			"Prophetic realist who foresaw a long, hard war of railroads, supply lines, and breaking the South's will.", 103),
		_cmd("meade", "George G. Meade", "Meade", "USA", "Brig. Gen.", 2, 80, 85, 82, 72, "Engineers", "pennsylvania",
			"Cool, steady topographical engineer with an eagle eye for defensive ridges and interior lines.", 104),
		_cmd("thomas", "George H. Thomas", "Thomas", "USA", "Brig. Gen.", 2, 89, 88, 84, 74, "Infantry", "ohio",
			"Loyal Virginian steadfast as granite on defense — never lost a battle or yielded a ridge.", 105),
		_cmd("sheridan", "Philip H. Sheridan", "Sheridan", "USA", "Brig. Gen.", 2, 90, 86, 80, 76, "Cavalry", "west_va",
			"Aggressive cavalryman and quartermaster who turns hard-fought engagements into decisive pursuits.", 106),
		_cmd("farragut", "David G. Farragut", "Farragut", "USA", "Rear Adm.", 3, 91, 88, 85, 82, "Artillery", "new_york",
			"Audacious flag officer spearheading the Anaconda coastal blockade and river-fort assaults.", 107),
		_cmd("lyon", "Nathaniel Lyon", "Lyon", "USA", "Brig. Gen.", 2, 81, 78, 72, 66, "Partisan", "missouri",
			"Fierce defender of the St. Louis Arsenal fighting to keep Missouri firmly in the Union fold.", 108),
		_cmd("scott", "Winfield Scott", "Scott", "USA", "Lt. Gen.", 4, 85, 80, 91, 90, "Engineers", "washington",
			"Architect of the Anaconda Plan to strangle Confederate ports and split the Mississippi.", 109),
		_cmd("buford", "John Buford", "Buford", "USA", "Brig. Gen.", 1, 82, 84, 77, 64, "Cavalry", "pennsylvania",
			"Keen reconnaissance officer adept at dismounted skirmish defense and seizing high ground first.", 110),
		# Confederacy
		_cmd("lee", "Robert E. Lee", "Lee", "CSA", "Lt. Gen.", 4, 96, 95, 86, 92, "Engineers", "richmond",
			"Audacious master of maneuver and fortification whose presence alone steadies the Army of Northern Virginia.", 201),
		_cmd("jackson", "Thomas \"Stonewall\" Jackson", "Jackson", "CSA", "Maj. Gen.", 3, 93, 94, 88, 74, "Infantry", "shenandoah",
			"Commander of the Foot Cavalry — strikes swiftly through mountain gaps to mystify superior forces.", 202),
		_cmd("longstreet", "James Longstreet", "Longstreet", "CSA", "Maj. Gen.", 3, 86, 89, 87, 72, "Infantry", "northern_va",
			"Lee's Old War Horse — formidable on tactical defense and crushing in concentrated counterattacks.", 203),
		_cmd("stuart", "J.E.B. Stuart", "Stuart", "CSA", "Brig. Gen.", 2, 88, 84, 81, 80, "Cavalry", "northern_va",
			"Flamboyant eyes and ears of the Virginia front, prized for lightning raids around enemy lines.", 204),
		_cmd("beauregard", "P.G.T. Beauregard", "Beauregard", "CSA", "Maj. Gen.", 3, 81, 82, 78, 66, "Artillery", "charleston",
			"Hero of Fort Sumter and gifted military engineer skilled in coastal fortresses and grand battle plans.", 205),
		_cmd("as_johnston", "Albert Sidney Johnston", "A.S. Johnston", "CSA", "Lt. Gen.", 4, 87, 83, 80, 88, "Infantry", "middle_tn",
			"Jefferson Davis's highest-ranking Western commander charged with holding the vast Tennessee line.", 206),
		_cmd("je_johnston", "Joseph E. Johnston", "J.E. Johnston", "CSA", "Maj. Gen.", 3, 84, 85, 88, 58, "Engineers", "atlanta",
			"Methodical defensive strategist who preserves armies and trades space for devastating entrenchments.", 207),
		_cmd("forrest", "Nathan Bedford Forrest", "Forrest", "CSA", "Brig. Gen.", 2, 88, 91, 82, 54, "Partisan", "west_tn",
			"Untrained cavalry tactician notorious for relentless supply-line raids across Tennessee and Mississippi.", 208),
		_cmd("pemberton", "John C. Pemberton", "Pemberton", "CSA", "Maj. Gen.", 3, 72, 73, 78, 76, "Artillery", "vicksburg",
			"Artillery veteran assigned to defend the Gibraltar of the Confederacy atop Vicksburg's bluffs.", 209),
		_cmd("price", "Sterling Price", "Price", "CSA", "Brig. Gen.", 2, 80, 74, 73, 79, "Partisan", "arkansas",
			"Former Missouri governor leading border state volunteers and Trans-Mississippi raids.", 210),
		_cmd("bragg", "Braxton Bragg", "Bragg", "CSA", "Maj. Gen.", 3, 66, 78, 86, 74, "Artillery", "east_tn",
			"Strict disciplinarian and capable organizer of rail movements, though quarrelsome with subordinates.", 211),
	]
	var out: Dictionary = {}
	for c in list:
		out[c["id"]] = c
	return out

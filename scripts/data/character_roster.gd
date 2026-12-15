class_name CharacterRoster
extends RefCounted

static func get_all() -> Array[Dictionary]:
	return [
		{
			"id": "kazuo",
			"name": "KAZUO",
			"subtitle": "IRON DEVIL",
			"style": "Mishima Fighting Karate",
			"inspired_by": "Electrics & 50/50 Vortex",
			"model_path": "res://assets/models/fighter_kazuo.glb",
			"accent": Color(0.72, 0.28, 1.0),
			"secondary": Color(0.95, 0.18, 0.28),
			"glove_color": Color(0.88, 0.12, 0.20),
			"height": 1.04,
			"bulk": 1.06,
			"speed": 4.6,
			"stats": {"power": 95, "speed": 84, "range": 82, "grappling": 74},
			"key_moves": [
				"d,df+2 / f+2 : Electric Wind God Fist (Launcher, +5 blk)",
				"d,df+4 / db+4 : Spinning Demon Hellsweep (Low Knockdown)",
				"1, 1, 2 : Flash Punch Combo (i10 Punish)",
				"f,f+3 : Left Splits Kick (Mid Launcher)",
				"f,f+2 : Demon Paw (Heat Engager)"
			]
		},
		{
			"id": "ren",
			"name": "REN",
			"subtitle": "CRIMSON FIST",
			"style": "Traditional Karate & Mishima",
			"inspired_by": "All-Rounder / Keepout & Scourge",
			"model_path": "res://assets/models/fighter_ren.glb",
			"accent": Color(1.0, 0.22, 0.34),
			"secondary": Color(1.0, 0.78, 0.22),
			"glove_color": Color(0.92, 0.16, 0.24),
			"height": 1.02,
			"bulk": 1.02,
			"speed": 4.85,
			"stats": {"power": 88, "speed": 91, "range": 89, "grappling": 76},
			"key_moves": [
				"d,df+2 / f+2 : Electric Wind Hook Fist (Launcher, +5 blk)",
				"f+4 : Long-Range Front Kick (CH Launcher)",
				"2, 1, 4 : Kazama Rush (Safe Mid String)",
				"d+2 : Scourge (High-Crush Low, CH Launch)",
				"f,f+2 : Demon Paw (Heat Engager)"
			]
		},
		{
			"id": "jaguar",
			"name": "JAGUAR",
			"subtitle": "APEX CHAMPION",
			"style": "Pro Wrestling & Lucha Libre",
			"inspired_by": "Grappler / Giant Swing & Armor",
			"model_path": "res://assets/models/fighter_jaguar.glb",
			"accent": Color(1.0, 0.78, 0.14),
			"secondary": Color(0.14, 0.56, 1.0),
			"glove_color": Color(0.95, 0.76, 0.14),
			"height": 1.09,
			"bulk": 1.15,
			"speed": 4.25,
			"stats": {"power": 98, "speed": 74, "range": 86, "grappling": 100},
			"key_moves": [
				"L1 / 1+3 : Giant Swing (48 DMG, Wall Splat, Break: 1)",
				"f+L1 / 2+4 : Shining Wizard (Running Throw, Break: 1+2)",
				"d+L1 : Tombstone Piledriver (46 DMG, Break: 2)",
				"f+4 : Big Boot (Homing Heat Engager)",
				"df+2, 1 : Atlas Hammer (Tornado Launcher)"
			]
		},
		{
			"id": "drake",
			"name": "KIRA",
			"subtitle": "BLAZING VIPER",
			"style": "Jeet Kune Do & Taido Rushdown",
			"inspired_by": "High-Speed Mixups & Flip Kicks",
			"model_path": "res://assets/models/fighter_drake.glb",
			"accent": Color(1.0, 0.52, 0.12),
			"secondary": Color(1.0, 0.88, 0.22),
			"glove_color": Color(1.0, 0.48, 0.12),
			"height": 0.98,
			"bulk": 0.98,
			"speed": 5.25,
			"stats": {"power": 84, "speed": 98, "range": 85, "grappling": 74},
			"key_moves": [
				"4, 3, 4 : Junkyard Kick (Mid-Low-Mid Tornado)",
				"db+4 : Dragon's Tail (Low Sweep Launcher)",
				"u+4 / d+2 : Somersault Flip Kick (Low-Crush Launch)",
				"f,f+3 : Flying Dragon Kick (Heat Engager)",
				"1, 2, 3 : Lightning Flurry"
			]
		}
	]

static func get_by_id(char_id: String) -> Dictionary:
	for entry in get_all():
		if entry["id"] == char_id:
			return entry
	return get_all()[0]

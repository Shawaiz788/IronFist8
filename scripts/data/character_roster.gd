class_name CharacterRoster
extends RefCounted

static func get_all() -> Array[Dictionary]:
	return [
		{
			"id": "kazuo",
			"name": "KAZUO",
			"subtitle": "IRON DEVIL",
			"style": "Mishima Fighting Karate",
			"inspired_by": "Mishima / 50-50 Vortex & Electrics",
			"accent": Color(0.68, 0.25, 1.0),
			"secondary": Color(0.95, 0.18, 0.28),
			"skin": Color(0.84, 0.67, 0.55),
			"hair": Color(0.08, 0.08, 0.11),
			"torso_color": Color(0.84, 0.67, 0.55), # Shirtless martial artist with scar
			"shirtless": true,
			"pants_color": Color(0.14, 0.10, 0.22),
			"trim_color": Color(0.78, 0.20, 0.95),
			"glove_color": Color(0.85, 0.12, 0.18),
			"belt_color": Color(0.10, 0.10, 0.12),
			"hair_style": "spiky_back",
			"mask_style": "none",
			"height": 1.02,
			"bulk": 1.05,
			"speed": 4.5,
			"stats": {"power": 95, "speed": 82, "range": 80, "grappling": 72},
			"key_moves": [
				"d,df+2 / f+2 : Electric Wind God Fist (Launcher, +5 block)",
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
			"accent": Color(1.0, 0.22, 0.32),
			"secondary": Color(1.0, 0.78, 0.22),
			"skin": Color(0.86, 0.70, 0.58),
			"hair": Color(0.09, 0.09, 0.12),
			"torso_color": Color(0.10, 0.11, 0.15), # Open martial arts jacket
			"shirtless": false,
			"pants_color": Color(0.11, 0.11, 0.14),
			"trim_color": Color(0.95, 0.18, 0.25),
			"glove_color": Color(0.90, 0.16, 0.22),
			"belt_color": Color(0.92, 0.15, 0.20),
			"hair_style": "spiky_forward",
			"mask_style": "none",
			"height": 1.0,
			"bulk": 1.0,
			"speed": 4.75,
			"stats": {"power": 88, "speed": 90, "range": 88, "grappling": 76},
			"key_moves": [
				"d,df+2 / f+2 : Electric Wind Hook Fist (Launcher, +5 block)",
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
			"inspired_by": "Grappler / Giant Swing & Armored Strikes",
			"accent": Color(1.0, 0.78, 0.14),
			"secondary": Color(0.14, 0.52, 0.96),
			"skin": Color(0.76, 0.56, 0.42),
			"hair": Color(0.95, 0.72, 0.18),
			"torso_color": Color(0.76, 0.56, 0.42),
			"shirtless": true,
			"pants_color": Color(0.12, 0.36, 0.85),
			"trim_color": Color(1.0, 0.82, 0.18),
			"glove_color": Color(0.12, 0.12, 0.15),
			"belt_color": Color(1.0, 0.84, 0.20),
			"hair_style": "none",
			"mask_style": "jaguar",
			"height": 1.09,
			"bulk": 1.22,
			"speed": 4.15,
			"stats": {"power": 98, "speed": 72, "range": 86, "grappling": 100},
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
			"name": "DRAKE",
			"subtitle": "FIERY DRAGON",
			"style": "Jeet Kune Do / Martial Arts",
			"inspired_by": "Rushdown / Flip Kicks & Junkyard",
			"accent": Color(1.0, 0.52, 0.12),
			"secondary": Color(1.0, 0.88, 0.20),
			"skin": Color(0.84, 0.66, 0.52),
			"hair": Color(0.07, 0.07, 0.09),
			"torso_color": Color(0.84, 0.66, 0.52),
			"shirtless": true,
			"pants_color": Color(0.95, 0.78, 0.12),
			"trim_color": Color(0.08, 0.08, 0.10),
			"glove_color": Color(0.14, 0.14, 0.16),
			"belt_color": Color(0.10, 0.10, 0.12),
			"hair_style": "sleek",
			"mask_style": "none",
			"height": 0.97,
			"bulk": 0.92,
			"speed": 5.15,
			"stats": {"power": 84, "speed": 98, "range": 84, "grappling": 74},
			"key_moves": [
				"4, 3, 4 : Junkyard Kick (Mid-Low-Mid Tornado)",
				"db+4 : Dragon's Tail (Low Sweep Launcher)",
				"u+4 / d+2 : Somersault Flip Kick (Low-Crush Launch)",
				"f,f+3 : Flying Dragon Kick (Heat Engager)",
				"1, 2, 3 : JKD Lightning Flurry"
			]
		}
	]

static func get_by_id(char_id: String) -> Dictionary:
	for entry in get_all():
		if entry["id"] == char_id:
			return entry
	return get_all()[0]

class_name MoveLibrary
extends RefCounted

enum HitLevel {
	HIGH,
	MID,
	LOW,
	THROW
}

enum AnimType {
	IDLE,
	WALK_FWD,
	WALK_BACK,
	CROUCH,
	SIDESTEP,
	JAB_LEFT,
	JAB_RIGHT,
	HOOK_RIGHT,
	UPPERCUT_ELECTRIC,
	PALM_THRUST,
	OVERHEAD_SLAM,
	LOW_SWEEP,
	LOW_POKE,
	MID_KICK,
	HIGH_KICK,
	AXE_KICK,
	HOP_KNEE,
	FLIP_KICK,
	FLYING_KICK,
	SPIN_KICK,
	LARIAT,
	THROW_GRAB,
	GIANT_SWING,
	SHINING_WIZARD,
	PILEDRIVER,
	HEAT_BURST,
	HEAT_SMASH,
	RAGE_ART,
	BLOCK_STAND,
	BLOCK_CROUCH,
	HITSTUN,
	LAUNCHED,
	TORNADO_SPIN,
	WALL_SPLAT,
	KNOCKDOWN,
	WAKEUP,
	VICTORY,
	KO
}

static func make_move(cfg: Dictionary) -> Dictionary:
	return {
		"id": cfg.get("id", "jab"),
		"name": cfg.get("name", "Jab"),
		"notation": cfg.get("notation", "1"),
		"hit_level": cfg.get("hit_level", HitLevel.HIGH),
		"anim": cfg.get("anim", AnimType.JAB_LEFT),
		"startup": cfg.get("startup", 10),
		"active": cfg.get("active", 3),
		"recovery": cfg.get("recovery", 14),
		"damage": cfg.get("damage", 10.0),
		"chip_damage": cfg.get("chip_damage", 2.0),
		"range": cfg.get("range", 1.75),
		"pushback": cfg.get("pushback", 0.55),
		"advance": cfg.get("advance", 0.25),
		"on_hit_stun": cfg.get("on_hit_stun", 18),
		"on_block_stun": cfg.get("on_block_stun", 12),
		"launch_vy": cfg.get("launch_vy", 0.0),
		"ch_launch_vy": cfg.get("ch_launch_vy", 0.0),
		"knockdown": cfg.get("knockdown", false),
		"tornado": cfg.get("tornado", false),
		"homing": cfg.get("homing", false),
		"power_crush": cfg.get("power_crush", false),
		"heat_engager": cfg.get("heat_engager", false),
		"heat_burst": cfg.get("heat_burst", false),
		"heat_smash": cfg.get("heat_smash", false),
		"rage_art": cfg.get("rage_art", false),
		"high_crush": cfg.get("high_crush", false),
		"low_crush": cfg.get("low_crush", false),
		"wall_splat": cfg.get("wall_splat", false),
		"electric": cfg.get("electric", false),
		"throw_break": cfg.get("throw_break", 0), # 1 = break with 1, 2 = break with 2, 3 = break with 1+2
		"chain_from": cfg.get("chain_from", ""),
		"chain_btn": cfg.get("chain_btn", 0), # 1,2,3,4
		"fx_color": cfg.get("fx_color", Color(1.0, 0.78, 0.25)),
		"multi_hits": cfg.get("multi_hits", 1)
	}

static func get_moveset(char_id: String) -> Dictionary:
	match char_id:
		"kazuo":
			return _kazuo_moves()
		"ren":
			return _ren_moves()
		"jaguar":
			return _jaguar_moves()
		"drake":
			return _drake_moves()
		_:
			return _kazuo_moves()

static func get_universal_heat_burst(accent: Color) -> Dictionary:
	return make_move({
		"id": "heat_burst",
		"name": "Heat Burst",
		"notation": "R1 / 2+3",
		"hit_level": HitLevel.MID,
		"anim": AnimType.HEAT_BURST,
		"startup": 16,
		"active": 5,
		"recovery": 22,
		"damage": 14.0,
		"chip_damage": 4.0,
		"range": 2.35,
		"pushback": 0.9,
		"advance": 0.55,
		"on_hit_stun": 26,
		"on_block_stun": 23,
		"power_crush": true,
		"heat_burst": true,
		"homing": true,
		"fx_color": accent
	})

static func _base_throws(accent: Color) -> Dictionary:
	return {
		"throw_13": make_move({
			"id": "throw_13",
			"name": "Shoulder Throw",
			"notation": "L1 / 1+3",
			"hit_level": HitLevel.THROW,
			"anim": AnimType.THROW_GRAB,
			"startup": 12,
			"active": 4,
			"recovery": 24,
			"damage": 32.0,
			"range": 1.65,
			"pushback": 2.0,
			"advance": 0.35,
			"knockdown": true,
			"wall_splat": true,
			"throw_break": 1,
			"fx_color": accent
		}),
		"throw_24": make_move({
			"id": "throw_24",
			"name": "Arm-Lock Slam",
			"notation": "2+4",
			"hit_level": HitLevel.THROW,
			"anim": AnimType.THROW_GRAB,
			"startup": 12,
			"active": 4,
			"recovery": 24,
			"damage": 34.0,
			"range": 1.65,
			"pushback": 2.1,
			"advance": 0.35,
			"knockdown": true,
			"wall_splat": true,
			"throw_break": 2,
			"fx_color": accent
		})
	}

# ==============================================================================
# 1. KAZUO — Mishima-Style Fighting Karate (Kazuya archetype)
# ==============================================================================
static func _kazuo_moves() -> Dictionary:
	var c := Color(0.68, 0.25, 1.0)
	var m := _base_throws(c)
	m["heat_burst"] = get_universal_heat_burst(c)

	m["1"] = make_move({
		"id": "1", "name": "Left Jab", "notation": "1",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_LEFT,
		"startup": 10, "active": 3, "recovery": 12,
		"damage": 8.0, "range": 1.75, "pushback": 0.35, "advance": 0.2,
		"on_hit_stun": 19, "on_block_stun": 13, "fx_color": c
	})
	m["1_1"] = make_move({
		"id": "1_1", "name": "Flash Punch Double", "notation": "1, 1",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_LEFT,
		"startup": 9, "active": 3, "recovery": 14,
		"damage": 9.0, "range": 1.8, "pushback": 0.4, "advance": 0.25,
		"on_hit_stun": 21, "on_block_stun": 13,
		"chain_from": "1", "chain_btn": 1, "fx_color": c
	})
	m["1_1_2"] = make_move({
		"id": "1_1_2", "name": "Flash Punch Combo", "notation": "1, 1, 2",
		"hit_level": HitLevel.MID, "anim": AnimType.PALM_THRUST,
		"startup": 11, "active": 4, "recovery": 26,
		"damage": 16.0, "chip_damage": 3.5, "range": 2.0, "pushback": 1.65, "advance": 0.55,
		"on_hit_stun": 26, "on_block_stun": 11, "knockdown": true, "wall_splat": true,
		"chain_from": "1_1", "chain_btn": 2, "fx_color": c
	})
	m["2"] = make_move({
		"id": "2", "name": "Right Cross", "notation": "2",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_RIGHT,
		"startup": 10, "active": 3, "recovery": 14,
		"damage": 10.0, "range": 1.85, "pushback": 0.45, "advance": 0.25,
		"on_hit_stun": 20, "on_block_stun": 13, "fx_color": c
	})
	m["3"] = make_move({
		"id": "3", "name": "Standing Left Kick", "notation": "3",
		"hit_level": HitLevel.MID, "anim": AnimType.MID_KICK,
		"startup": 14, "active": 4, "recovery": 18,
		"damage": 15.0, "range": 2.1, "pushback": 0.65, "advance": 0.3,
		"on_hit_stun": 22, "on_block_stun": 13, "fx_color": c
	})
	m["4"] = make_move({
		"id": "4", "name": "Mishima Roundhouse", "notation": "4",
		"hit_level": HitLevel.HIGH, "anim": AnimType.HIGH_KICK,
		"startup": 12, "active": 4, "recovery": 19,
		"damage": 17.0, "range": 2.05, "pushback": 0.85, "advance": 0.3,
		"on_hit_stun": 24, "on_block_stun": 12, "ch_launch_vy": 6.4,
		"tornado": true, "fx_color": c
	})
	m["ewgf"] = make_move({
		"id": "ewgf", "name": "Electric Wind God Fist", "notation": "d,df+2 / f+2",
		"hit_level": HitLevel.HIGH, "anim": AnimType.UPPERCUT_ELECTRIC,
		"startup": 12, "active": 4, "recovery": 18,
		"damage": 23.0, "chip_damage": 6.0, "range": 2.25, "pushback": 1.1, "advance": 0.75,
		"on_hit_stun": 36, "on_block_stun": 23, # +5 on block!
		"launch_vy": 8.4, "electric": true, "fx_color": Color(0.75, 0.35, 1.0)
	})
	m["hellsweep"] = make_move({
		"id": "hellsweep", "name": "Spinning Demon (Hellsweep)", "notation": "d,df+4 / db+4",
		"hit_level": HitLevel.LOW, "anim": AnimType.LOW_SWEEP,
		"startup": 16, "active": 5, "recovery": 34,
		"damage": 24.0, "chip_damage": 3.0, "range": 2.15, "pushback": 1.35, "advance": 0.85,
		"on_hit_stun": 30, "on_block_stun": 10, # Launch punishable (-24) on block!
		"knockdown": true, "high_crush": true, "fx_color": c
	})
	m["df_2"] = make_move({
		"id": "df_2", "name": "Demon Gut Punch", "notation": "df+2",
		"hit_level": HitLevel.MID, "anim": AnimType.HOOK_RIGHT,
		"startup": 14, "active": 4, "recovery": 22,
		"damage": 19.0, "range": 1.95, "pushback": 0.65, "advance": 0.45,
		"on_hit_stun": 26, "on_block_stun": 12,
		"ch_launch_vy": 7.6, "homing": true, "fx_color": Color(0.25, 0.72, 1.0)
	})
	m["df_1"] = make_move({
		"id": "df_1", "name": "Entrails Smash", "notation": "df+1",
		"hit_level": HitLevel.MID, "anim": AnimType.JAB_LEFT,
		"startup": 15, "active": 3, "recovery": 18,
		"damage": 12.0, "range": 1.9, "pushback": 0.45, "advance": 0.35,
		"on_hit_stun": 22, "on_block_stun": 12, "fx_color": c
	})
	m["df_1_2"] = make_move({
		"id": "df_1_2", "name": "Entrails Tornado", "notation": "df+1, 2",
		"hit_level": HitLevel.HIGH, "anim": AnimType.HOOK_RIGHT,
		"startup": 12, "active": 4, "recovery": 20,
		"damage": 18.0, "chip_damage": 4.0, "range": 2.05, "pushback": 1.15, "advance": 0.45,
		"on_hit_stun": 28, "on_block_stun": 15,
		"tornado": true, "wall_splat": true,
		"chain_from": "df_1", "chain_btn": 2, "fx_color": c
	})
	m["f_4"] = make_move({
		"id": "f_4", "name": "Tsunami Axe Kick", "notation": "f+4",
		"hit_level": HitLevel.MID, "anim": AnimType.AXE_KICK,
		"startup": 19, "active": 4, "recovery": 16,
		"damage": 20.0, "chip_damage": 5.0, "range": 2.2, "pushback": 0.75, "advance": 0.55,
		"on_hit_stun": 26, "on_block_stun": 20, # +4 on block pressure!
		"fx_color": c
	})
	m["ff_3"] = make_move({
		"id": "ff_3", "name": "Left Splits Kick", "notation": "f,f+3 / f+3",
		"hit_level": HitLevel.MID, "anim": AnimType.AXE_KICK,
		"startup": 18, "active": 4, "recovery": 20,
		"damage": 21.0, "chip_damage": 4.0, "range": 2.35, "pushback": 0.7, "advance": 0.85,
		"on_hit_stun": 34, "on_block_stun": 17,
		"launch_vy": 8.0, "fx_color": c
	})
	m["ff_2"] = make_move({
		"id": "ff_2", "name": "Demon Paw", "notation": "f,f+2",
		"hit_level": HitLevel.MID, "anim": AnimType.PALM_THRUST,
		"startup": 15, "active": 4, "recovery": 21,
		"damage": 22.0, "chip_damage": 5.5, "range": 2.55, "pushback": 1.5, "advance": 1.1,
		"on_hit_stun": 30, "on_block_stun": 14,
		"knockdown": true, "wall_splat": true, "heat_engager": true, "fx_color": c
	})
	m["power_crush"] = make_move({
		"id": "power_crush", "name": "Glorious Demon Fist", "notation": "L2 / 1+2",
		"hit_level": HitLevel.MID, "anim": AnimType.PALM_THRUST,
		"startup": 18, "active": 5, "recovery": 26,
		"damage": 24.0, "chip_damage": 5.0, "range": 2.15, "pushback": 1.4, "advance": 0.65,
		"on_hit_stun": 30, "on_block_stun": 13,
		"knockdown": true, "wall_splat": true, "power_crush": true, "heat_engager": true, "fx_color": Color(1.0, 0.9, 0.35)
	})
	m["d_3"] = make_move({
		"id": "d_3", "name": "Low Shin Check", "notation": "d+3 / d+4",
		"hit_level": HitLevel.LOW, "anim": AnimType.LOW_POKE,
		"startup": 14, "active": 3, "recovery": 19,
		"damage": 12.0, "range": 1.9, "pushback": 0.45, "advance": 0.25,
		"on_hit_stun": 19, "on_block_stun": 9, "high_crush": true, "fx_color": c
	})
	m["uf_4"] = make_move({
		"id": "uf_4", "name": "Rising Demon Knee", "notation": "u+4 / b+4",
		"hit_level": HitLevel.MID, "anim": AnimType.HOP_KNEE,
		"startup": 16, "active": 4, "recovery": 22,
		"damage": 18.0, "range": 2.0, "pushback": 0.7, "advance": 0.45,
		"on_hit_stun": 30, "on_block_stun": 12,
		"launch_vy": 7.4, "low_crush": true, "tornado": true, "fx_color": c
	})
	m["heat_smash"] = make_move({
		"id": "heat_smash", "name": "Devil's Decree", "notation": "R1 (In Heat)",
		"hit_level": HitLevel.LOW, "anim": AnimType.HEAT_SMASH,
		"startup": 18, "active": 7, "recovery": 26,
		"damage": 44.0, "chip_damage": 12.0, "range": 2.6, "pushback": 2.2, "advance": 1.15,
		"on_hit_stun": 42, "on_block_stun": 14,
		"knockdown": true, "wall_splat": true, "heat_smash": true, "homing": true,
		"multi_hits": 2, "fx_color": Color(0.85, 0.2, 1.0)
	})
	m["rage_art"] = make_move({
		"id": "rage_art", "name": "Devil Ascension", "notation": "R2 (In Rage)",
		"hit_level": HitLevel.MID, "anim": AnimType.RAGE_ART,
		"startup": 20, "active": 8, "recovery": 36,
		"damage": 58.0, "chip_damage": 0.0, "range": 2.75, "pushback": 2.6, "advance": 1.25,
		"on_hit_stun": 50, "on_block_stun": 12,
		"knockdown": true, "power_crush": true, "rage_art": true, "homing": true,
		"multi_hits": 3, "fx_color": Color(1.0, 0.15, 0.25)
	})
	return m

# ==============================================================================
# 2. REN — Traditional Karate & Mishima Hybrid (Jin Kazama archetype)
# ==============================================================================
static func _ren_moves() -> Dictionary:
	var c := Color(1.0, 0.22, 0.32)
	var m := _base_throws(c)
	m["heat_burst"] = get_universal_heat_burst(c)

	m["1"] = make_move({
		"id": "1", "name": "Karate Jab", "notation": "1",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_LEFT,
		"startup": 10, "active": 3, "recovery": 12,
		"damage": 8.0, "range": 1.8, "pushback": 0.35, "advance": 0.22,
		"on_hit_stun": 19, "on_block_stun": 13, "fx_color": c
	})
	m["1_2"] = make_move({
		"id": "1_2", "name": "One-Two Straight", "notation": "1, 2",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_RIGHT,
		"startup": 9, "active": 3, "recovery": 14,
		"damage": 10.0, "range": 1.85, "pushback": 0.45, "advance": 0.25,
		"on_hit_stun": 21, "on_block_stun": 13,
		"chain_from": "1", "chain_btn": 2, "fx_color": c
	})
	m["1_2_4"] = make_move({
		"id": "1_2_4", "name": "Lightning Snap Kick", "notation": "1, 2, 4",
		"hit_level": HitLevel.HIGH, "anim": AnimType.HIGH_KICK,
		"startup": 12, "active": 4, "recovery": 18,
		"damage": 18.0, "chip_damage": 4.0, "range": 2.15, "pushback": 1.4, "advance": 0.45,
		"on_hit_stun": 28, "on_block_stun": 14, "tornado": true, "wall_splat": true,
		"chain_from": "1_2", "chain_btn": 4, "fx_color": c
	})
	m["2"] = make_move({
		"id": "2", "name": "Kazama Cross", "notation": "2",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_RIGHT,
		"startup": 10, "active": 3, "recovery": 13,
		"damage": 9.0, "range": 1.85, "pushback": 0.4, "advance": 0.25,
		"on_hit_stun": 20, "on_block_stun": 13, "fx_color": c
	})
	m["2_1"] = make_move({
		"id": "2_1", "name": "Kazama Rush", "notation": "2, 1",
		"hit_level": HitLevel.MID, "anim": AnimType.JAB_LEFT,
		"startup": 10, "active": 3, "recovery": 15,
		"damage": 11.0, "range": 1.9, "pushback": 0.45, "advance": 0.3,
		"on_hit_stun": 21, "on_block_stun": 13,
		"chain_from": "2", "chain_btn": 1, "fx_color": c
	})
	m["2_1_4"] = make_move({
		"id": "2_1_4", "name": "Kazama Rush Ender", "notation": "2, 1, 4",
		"hit_level": HitLevel.MID, "anim": AnimType.MID_KICK,
		"startup": 13, "active": 4, "recovery": 19,
		"damage": 17.0, "chip_damage": 4.0, "range": 2.15, "pushback": 1.25, "advance": 0.45,
		"on_hit_stun": 26, "on_block_stun": 12, "knockdown": true, "wall_splat": true,
		"chain_from": "2_1", "chain_btn": 4, "fx_color": c
	})
	m["3"] = make_move({
		"id": "3", "name": "Thrust Kick", "notation": "3",
		"hit_level": HitLevel.MID, "anim": AnimType.MID_KICK,
		"startup": 13, "active": 4, "recovery": 17,
		"damage": 14.0, "range": 2.1, "pushback": 0.65, "advance": 0.35,
		"on_hit_stun": 22, "on_block_stun": 13, "fx_color": c
	})
	m["4"] = make_move({
		"id": "4", "name": "Magic 4 Roundhouse", "notation": "4",
		"hit_level": HitLevel.HIGH, "anim": AnimType.HIGH_KICK,
		"startup": 13, "active": 4, "recovery": 18,
		"damage": 17.0, "range": 2.1, "pushback": 0.9, "advance": 0.35,
		"on_hit_stun": 24, "on_block_stun": 12, "homing": true, "tornado": true,
		"fx_color": Color(0.25, 0.72, 1.0)
	})
	m["ewgf"] = make_move({
		"id": "ewgf", "name": "Electric Wind Hook Fist", "notation": "d,df+2 / f+2",
		"hit_level": HitLevel.HIGH, "anim": AnimType.UPPERCUT_ELECTRIC,
		"startup": 12, "active": 4, "recovery": 18,
		"damage": 22.0, "chip_damage": 6.0, "range": 2.3, "pushback": 1.15, "advance": 0.75,
		"on_hit_stun": 36, "on_block_stun": 23, # +5 on block!
		"launch_vy": 8.3, "electric": true, "fx_color": Color(1.0, 0.25, 0.35)
	})
	m["f_4"] = make_move({
		"id": "f_4", "name": "Long-Range Front Kick", "notation": "f+4",
		"hit_level": HitLevel.MID, "anim": AnimType.MID_KICK,
		"startup": 16, "active": 4, "recovery": 19,
		"damage": 21.0, "chip_damage": 4.5, "range": 2.55, "pushback": 1.15, "advance": 0.65,
		"on_hit_stun": 26, "on_block_stun": 14,
		"ch_launch_vy": 8.0, "fx_color": c
	})
	m["d_2"] = make_move({
		"id": "d_2", "name": "Scourge", "notation": "d+2 / db+4",
		"hit_level": HitLevel.LOW, "anim": AnimType.LOW_SWEEP,
		"startup": 20, "active": 4, "recovery": 24,
		"damage": 20.0, "chip_damage": 3.0, "range": 2.15, "pushback": 0.8, "advance": 0.6,
		"on_hit_stun": 24, "on_block_stun": 10,
		"high_crush": true, "ch_launch_vy": 7.5, "fx_color": c
	})
	m["hellsweep"] = make_move({
		"id": "hellsweep", "name": "Spinning Demon Sweep", "notation": "d,df+4",
		"hit_level": HitLevel.LOW, "anim": AnimType.LOW_SWEEP,
		"startup": 18, "active": 5, "recovery": 32,
		"damage": 21.0, "range": 2.15, "pushback": 1.2, "advance": 0.8,
		"on_hit_stun": 30, "on_block_stun": 10,
		"launch_vy": 6.8, "high_crush": true, "fx_color": c
	})
	m["ff_2"] = make_move({
		"id": "ff_2", "name": "Demon Paw", "notation": "f,f+2",
		"hit_level": HitLevel.MID, "anim": AnimType.PALM_THRUST,
		"startup": 14, "active": 4, "recovery": 20,
		"damage": 22.0, "chip_damage": 5.5, "range": 2.6, "pushback": 1.55, "advance": 1.15,
		"on_hit_stun": 30, "on_block_stun": 14,
		"knockdown": true, "wall_splat": true, "heat_engager": true, "fx_color": c
	})
	m["ff_3"] = make_move({
		"id": "ff_3", "name": "Zen Axe Launcher", "notation": "f,f+3 / f+3",
		"hit_level": HitLevel.MID, "anim": AnimType.AXE_KICK,
		"startup": 19, "active": 4, "recovery": 18,
		"damage": 20.0, "chip_damage": 4.5, "range": 2.25, "pushback": 0.7, "advance": 0.75,
		"on_hit_stun": 34, "on_block_stun": 19, # +1 on block!
		"launch_vy": 8.0, "fx_color": c
	})
	m["df_2"] = make_move({
		"id": "df_2", "name": "Rising Uppercut", "notation": "df+2",
		"hit_level": HitLevel.MID, "anim": AnimType.HOOK_RIGHT,
		"startup": 15, "active": 4, "recovery": 21,
		"damage": 18.0, "range": 1.95, "pushback": 0.65, "advance": 0.45,
		"on_hit_stun": 28, "on_block_stun": 13, "ch_launch_vy": 7.6, "fx_color": c
	})
	m["power_crush"] = make_move({
		"id": "power_crush", "name": "Savage Sword", "notation": "L2 / 1+2",
		"hit_level": HitLevel.MID, "anim": AnimType.PALM_THRUST,
		"startup": 17, "active": 5, "recovery": 25,
		"damage": 23.0, "chip_damage": 5.0, "range": 2.15, "pushback": 1.4, "advance": 0.65,
		"on_hit_stun": 28, "on_block_stun": 13,
		"knockdown": true, "wall_splat": true, "power_crush": true, "heat_engager": true, "fx_color": Color(1.0, 0.9, 0.35)
	})
	m["d_3"] = make_move({
		"id": "d_3", "name": "Low Karate Kick", "notation": "d+3 / d+4",
		"hit_level": HitLevel.LOW, "anim": AnimType.LOW_POKE,
		"startup": 15, "active": 3, "recovery": 18,
		"damage": 12.0, "range": 1.95, "pushback": 0.45, "advance": 0.25,
		"on_hit_stun": 19, "on_block_stun": 9, "high_crush": true, "fx_color": c
	})
	m["uf_4"] = make_move({
		"id": "uf_4", "name": "Hop Kick", "notation": "u+4 / b+4",
		"hit_level": HitLevel.MID, "anim": AnimType.HOP_KNEE,
		"startup": 15, "active": 4, "recovery": 23,
		"damage": 18.0, "range": 2.05, "pushback": 0.7, "advance": 0.5,
		"on_hit_stun": 32, "on_block_stun": 12,
		"launch_vy": 7.8, "low_crush": true, "fx_color": c
	})
	m["heat_smash"] = make_move({
		"id": "heat_smash", "name": "Omen Chain", "notation": "R1 (In Heat)",
		"hit_level": HitLevel.MID, "anim": AnimType.HEAT_SMASH,
		"startup": 16, "active": 7, "recovery": 24,
		"damage": 45.0, "chip_damage": 14.0, "range": 2.65, "pushback": 2.3, "advance": 1.2,
		"on_hit_stun": 42, "on_block_stun": 22,
		"knockdown": true, "wall_splat": true, "heat_smash": true, "homing": true,
		"multi_hits": 3, "fx_color": Color(1.0, 0.25, 0.35)
	})
	m["rage_art"] = make_move({
		"id": "rage_art", "name": "Polaris Judgment", "notation": "R2 (In Rage)",
		"hit_level": HitLevel.MID, "anim": AnimType.RAGE_ART,
		"startup": 20, "active": 8, "recovery": 36,
		"damage": 58.0, "range": 2.8, "pushback": 2.6, "advance": 1.3,
		"on_hit_stun": 50, "on_block_stun": 12,
		"knockdown": true, "power_crush": true, "rage_art": true, "homing": true,
		"multi_hits": 4, "fx_color": Color(1.0, 0.12, 0.25)
	})
	return m

# ==============================================================================
# 3. JAGUAR — Pro Wrestling & Lucha Libre (King archetype)
# ==============================================================================
static func _jaguar_moves() -> Dictionary:
	var c := Color(1.0, 0.78, 0.14)
	var m := {}
	m["heat_burst"] = get_universal_heat_burst(c)

	# Signature King Command Throws!
	m["throw_13"] = make_move({
		"id": "throw_13", "name": "Giant Swing", "notation": "L1 / 1+3",
		"hit_level": HitLevel.THROW, "anim": AnimType.GIANT_SWING,
		"startup": 10, "active": 5, "recovery": 24,
		"damage": 48.0, "range": 1.85, "pushback": 3.4, "advance": 0.45,
		"knockdown": true, "wall_splat": true, "throw_break": 1, "fx_color": c
	})
	m["throw_24"] = make_move({
		"id": "throw_24", "name": "Shining Wizard", "notation": "f+L1 / 2+4",
		"hit_level": HitLevel.THROW, "anim": AnimType.SHINING_WIZARD,
		"startup": 11, "active": 6, "recovery": 24,
		"damage": 45.0, "range": 2.45, "pushback": 2.6, "advance": 1.25,
		"knockdown": true, "wall_splat": true, "throw_break": 3, "fx_color": c
	})
	m["throw_low"] = make_move({
		"id": "throw_low", "name": "Tombstone Piledriver", "notation": "d+L1 / d+1+3",
		"hit_level": HitLevel.THROW, "anim": AnimType.PILEDRIVER,
		"startup": 11, "active": 5, "recovery": 25,
		"damage": 46.0, "range": 1.8, "pushback": 1.8, "advance": 0.4,
		"knockdown": true, "throw_break": 2, "fx_color": c
	})

	m["1"] = make_move({
		"id": "1", "name": "Heavy Jab", "notation": "1",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_LEFT,
		"startup": 10, "active": 3, "recovery": 12,
		"damage": 9.0, "range": 1.85, "pushback": 0.35, "advance": 0.22,
		"on_hit_stun": 19, "on_block_stun": 13, "fx_color": c
	})
	m["1_2"] = make_move({
		"id": "1_2", "name": "One-Two Chop", "notation": "1, 2",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_RIGHT,
		"startup": 10, "active": 3, "recovery": 14,
		"damage": 11.0, "range": 1.9, "pushback": 0.45, "advance": 0.25,
		"on_hit_stun": 21, "on_block_stun": 13,
		"chain_from": "1", "chain_btn": 2, "fx_color": c
	})
	m["1_2_1"] = make_move({
		"id": "1_2_1", "name": "Backhand Elbow", "notation": "1, 2, 1",
		"hit_level": HitLevel.MID, "anim": AnimType.HOOK_RIGHT,
		"startup": 12, "active": 4, "recovery": 20,
		"damage": 17.0, "chip_damage": 4.0, "range": 2.05, "pushback": 1.2, "advance": 0.45,
		"on_hit_stun": 26, "on_block_stun": 13, "knockdown": true,
		"chain_from": "1_2", "chain_btn": 1, "fx_color": c
	})
	m["2"] = make_move({
		"id": "2", "name": "Right Chop", "notation": "2",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_RIGHT,
		"startup": 10, "active": 3, "recovery": 13,
		"damage": 11.0, "range": 1.9, "pushback": 0.45, "advance": 0.25,
		"on_hit_stun": 20, "on_block_stun": 13, "fx_color": c
	})
	m["3"] = make_move({
		"id": "3", "name": "Body Knee", "notation": "3",
		"hit_level": HitLevel.MID, "anim": AnimType.MID_KICK,
		"startup": 14, "active": 4, "recovery": 18,
		"damage": 16.0, "range": 2.05, "pushback": 0.65, "advance": 0.35,
		"on_hit_stun": 22, "on_block_stun": 13, "fx_color": c
	})
	m["4"] = make_move({
		"id": "4", "name": "Big Ring Kick", "notation": "4",
		"hit_level": HitLevel.HIGH, "anim": AnimType.HIGH_KICK,
		"startup": 13, "active": 4, "recovery": 19,
		"damage": 18.0, "range": 2.15, "pushback": 0.9, "advance": 0.35,
		"on_hit_stun": 24, "on_block_stun": 12, "ch_launch_vy": 7.0, "fx_color": c
	})
	m["df_2"] = make_move({
		"id": "df_2", "name": "Atlas Gut Punch", "notation": "df+2",
		"hit_level": HitLevel.MID, "anim": AnimType.JAB_RIGHT,
		"startup": 13, "active": 3, "recovery": 18,
		"damage": 14.0, "range": 1.95, "pushback": 0.45, "advance": 0.4,
		"on_hit_stun": 22, "on_block_stun": 12, "fx_color": c
	})
	m["df_2_1"] = make_move({
		"id": "df_2_1", "name": "Atlas Hammer Tornado", "notation": "df+2, 1",
		"hit_level": HitLevel.HIGH, "anim": AnimType.HOOK_RIGHT,
		"startup": 11, "active": 4, "recovery": 20,
		"damage": 20.0, "chip_damage": 5.0, "range": 2.15, "pushback": 1.2, "advance": 0.5,
		"on_hit_stun": 30, "on_block_stun": 14,
		"tornado": true, "launch_vy": 7.4, "wall_splat": true,
		"chain_from": "df_2", "chain_btn": 1, "fx_color": c
	})
	m["f_4"] = make_move({
		"id": "f_4", "name": "Big Boot", "notation": "f+4 / b+3",
		"hit_level": HitLevel.MID, "anim": AnimType.MID_KICK,
		"startup": 17, "active": 5, "recovery": 20,
		"damage": 24.0, "chip_damage": 5.5, "range": 2.5, "pushback": 1.5, "advance": 0.75,
		"on_hit_stun": 30, "on_block_stun": 14,
		"knockdown": true, "wall_splat": true, "heat_engager": true, "homing": true,
		"fx_color": Color(0.25, 0.72, 1.0)
	})
	m["ff_2"] = make_move({
		"id": "ff_2", "name": "Stiff Lariat", "notation": "f,f+2 / f+2",
		"hit_level": HitLevel.MID, "anim": AnimType.LARIAT,
		"startup": 16, "active": 5, "recovery": 21,
		"damage": 24.0, "chip_damage": 6.0, "range": 2.45, "pushback": 1.5, "advance": 0.95,
		"on_hit_stun": 30, "on_block_stun": 16,
		"ch_launch_vy": 7.8, "homing": true, "wall_splat": true, "fx_color": c
	})
	m["ff_3"] = make_move({
		"id": "ff_3", "name": "Hop Knee Launcher", "notation": "f,f+3 / u+4",
		"hit_level": HitLevel.MID, "anim": AnimType.HOP_KNEE,
		"startup": 15, "active": 4, "recovery": 22,
		"damage": 20.0, "range": 2.15, "pushback": 0.75, "advance": 0.6,
		"on_hit_stun": 34, "on_block_stun": 12,
		"launch_vy": 8.2, "low_crush": true, "fx_color": c
	})
	m["power_crush"] = make_move({
		"id": "power_crush", "name": "Jaguar Shoulder Tackle", "notation": "L2 / 1+2",
		"hit_level": HitLevel.MID, "anim": AnimType.LARIAT,
		"startup": 18, "active": 6, "recovery": 26,
		"damage": 27.0, "chip_damage": 6.0, "range": 2.4, "pushback": 1.7, "advance": 1.0,
		"on_hit_stun": 32, "on_block_stun": 14,
		"knockdown": true, "wall_splat": true, "power_crush": true, "heat_engager": true,
		"fx_color": Color(1.0, 0.9, 0.35)
	})
	m["d_3"] = make_move({
		"id": "d_3", "name": "Low Shin Kick", "notation": "d+3 / d+4",
		"hit_level": HitLevel.LOW, "anim": AnimType.LOW_POKE,
		"startup": 16, "active": 3, "recovery": 19,
		"damage": 14.0, "range": 2.0, "pushback": 0.5, "advance": 0.3,
		"on_hit_stun": 20, "on_block_stun": 9, "high_crush": true, "fx_color": c
	})
	m["hellsweep"] = make_move({
		"id": "hellsweep", "name": "Ali Kick Sweep", "notation": "db+4 / d,df+4",
		"hit_level": HitLevel.LOW, "anim": AnimType.LOW_SWEEP,
		"startup": 18, "active": 4, "recovery": 27,
		"damage": 19.0, "range": 2.1, "pushback": 0.9, "advance": 0.55,
		"on_hit_stun": 26, "on_block_stun": 9,
		"knockdown": true, "high_crush": true, "fx_color": c
	})
	m["uf_4"] = m["ff_3"]
	m["ewgf"] = m["ff_2"]
	m["heat_smash"] = make_move({
		"id": "heat_smash", "name": "Jaguar Bomb", "notation": "R1 (In Heat)",
		"hit_level": HitLevel.MID, "anim": AnimType.HEAT_SMASH,
		"startup": 17, "active": 7, "recovery": 26,
		"damage": 52.0, "chip_damage": 14.0, "range": 2.65, "pushback": 2.5, "advance": 1.25,
		"on_hit_stun": 44, "on_block_stun": 22,
		"knockdown": true, "wall_splat": true, "heat_smash": true, "homing": true,
		"multi_hits": 2, "fx_color": Color(1.0, 0.85, 0.15)
	})
	m["rage_art"] = make_move({
		"id": "rage_art", "name": "Apex Championship Slam", "notation": "R2 (In Rage)",
		"hit_level": HitLevel.MID, "anim": AnimType.RAGE_ART,
		"startup": 20, "active": 8, "recovery": 36,
		"damage": 62.0, "range": 2.8, "pushback": 2.7, "advance": 1.35,
		"on_hit_stun": 52, "on_block_stun": 12,
		"knockdown": true, "power_crush": true, "rage_art": true, "homing": true,
		"multi_hits": 3, "fx_color": Color(1.0, 0.18, 0.2)
	})
	return m

# ==============================================================================
# 4. DRAKE — Jeet Kune Do / Martial Arts (Marshall Law archetype)
# ==============================================================================
static func _drake_moves() -> Dictionary:
	var c := Color(1.0, 0.52, 0.12)
	var m := _base_throws(c)
	m["heat_burst"] = get_universal_heat_burst(c)

	m["1"] = make_move({
		"id": "1", "name": "JKD Lightning Jab", "notation": "1",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_LEFT,
		"startup": 10, "active": 3, "recovery": 11,
		"damage": 8.0, "range": 1.75, "pushback": 0.3, "advance": 0.24,
		"on_hit_stun": 19, "on_block_stun": 13, "fx_color": c
	})
	m["1_2"] = make_move({
		"id": "1_2", "name": "Dragon Flurry", "notation": "1, 2",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_RIGHT,
		"startup": 9, "active": 3, "recovery": 13,
		"damage": 9.0, "range": 1.8, "pushback": 0.35, "advance": 0.26,
		"on_hit_stun": 21, "on_block_stun": 13,
		"chain_from": "1", "chain_btn": 2, "fx_color": c
	})
	m["1_2_3"] = make_move({
		"id": "1_2_3", "name": "Dragon Flurry Kick", "notation": "1, 2, 3",
		"hit_level": HitLevel.MID, "anim": AnimType.MID_KICK,
		"startup": 11, "active": 4, "recovery": 19,
		"damage": 16.0, "chip_damage": 3.5, "range": 2.05, "pushback": 1.2, "advance": 0.45,
		"on_hit_stun": 26, "on_block_stun": 12, "knockdown": true, "wall_splat": true,
		"chain_from": "1_2", "chain_btn": 3, "fx_color": c
	})
	m["2"] = make_move({
		"id": "2", "name": "Snap Straight", "notation": "2",
		"hit_level": HitLevel.HIGH, "anim": AnimType.JAB_RIGHT,
		"startup": 10, "active": 3, "recovery": 13,
		"damage": 9.0, "range": 1.8, "pushback": 0.4, "advance": 0.25,
		"on_hit_stun": 20, "on_block_stun": 13, "fx_color": c
	})
	m["3"] = make_move({
		"id": "3", "name": "Side Kick", "notation": "3",
		"hit_level": HitLevel.MID, "anim": AnimType.MID_KICK,
		"startup": 13, "active": 4, "recovery": 17,
		"damage": 15.0, "range": 2.15, "pushback": 0.75, "advance": 0.35,
		"on_hit_stun": 22, "on_block_stun": 13, "fx_color": c
	})
	m["4"] = make_move({
		"id": "4", "name": "Junkyard Starter", "notation": "4 / b+4",
		"hit_level": HitLevel.MID, "anim": AnimType.MID_KICK,
		"startup": 13, "active": 3, "recovery": 16,
		"damage": 13.0, "range": 2.05, "pushback": 0.45, "advance": 0.35,
		"on_hit_stun": 22, "on_block_stun": 13, "homing": true,
		"fx_color": Color(0.25, 0.72, 1.0)
	})
	m["4_3"] = make_move({
		"id": "4_3", "name": "Junkyard Low", "notation": "4, 3",
		"hit_level": HitLevel.LOW, "anim": AnimType.LOW_POKE,
		"startup": 12, "active": 3, "recovery": 18,
		"damage": 11.0, "range": 2.05, "pushback": 0.4, "advance": 0.35,
		"on_hit_stun": 22, "on_block_stun": 11,
		"chain_from": "4", "chain_btn": 3, "fx_color": c
	})
	m["4_3_4"] = make_move({
		"id": "4_3_4", "name": "Junkyard Tornado Kick", "notation": "4, 3, 4",
		"hit_level": HitLevel.MID, "anim": AnimType.SPIN_KICK,
		"startup": 13, "active": 4, "recovery": 20,
		"damage": 19.0, "chip_damage": 4.5, "range": 2.2, "pushback": 1.3, "advance": 0.5,
		"on_hit_stun": 32, "on_block_stun": 14,
		"tornado": true, "launch_vy": 7.4, "wall_splat": true,
		"chain_from": "4_3", "chain_btn": 4, "fx_color": c
	})
	m["hellsweep"] = make_move({
		"id": "hellsweep", "name": "Dragon's Tail", "notation": "db+4 / d,df+4",
		"hit_level": HitLevel.LOW, "anim": AnimType.LOW_SWEEP,
		"startup": 22, "active": 5, "recovery": 34,
		"damage": 23.0, "range": 2.25, "pushback": 0.85, "advance": 0.75,
		"on_hit_stun": 34, "on_block_stun": 9,
		"launch_vy": 7.6, "high_crush": true, "fx_color": c
	})
	m["uf_4"] = make_move({
		"id": "uf_4", "name": "Somersault Flip Kick", "notation": "u+4 / d+2",
		"hit_level": HitLevel.MID, "anim": AnimType.FLIP_KICK,
		"startup": 15, "active": 5, "recovery": 26,
		"damage": 22.0, "chip_damage": 4.0, "range": 2.15, "pushback": 0.85, "advance": 0.55,
		"on_hit_stun": 34, "on_block_stun": 11,
		"launch_vy": 8.4, "low_crush": true, "fx_color": c
	})
	m["d_2"] = m["uf_4"]
	m["ff_3"] = make_move({
		"id": "ff_3", "name": "Flying Dragon Kick", "notation": "f,f+3 / f+3",
		"hit_level": HitLevel.HIGH, "anim": AnimType.FLYING_KICK,
		"startup": 14, "active": 6, "recovery": 20,
		"damage": 24.0, "chip_damage": 6.0, "range": 2.75, "pushback": 1.85, "advance": 1.35,
		"on_hit_stun": 32, "on_block_stun": 18, # +2 on block!
		"knockdown": true, "wall_splat": true, "heat_engager": true, "low_crush": true,
		"fx_color": Color(1.0, 0.45, 0.1)
	})
	m["ff_2"] = make_move({
		"id": "ff_2", "name": "Dragon Hammer", "notation": "f,f+2 / f+2",
		"hit_level": HitLevel.MID, "anim": AnimType.OVERHEAD_SLAM,
		"startup": 17, "active": 4, "recovery": 16,
		"damage": 22.0, "chip_damage": 5.5, "range": 2.2, "pushback": 0.9, "advance": 0.65,
		"on_hit_stun": 28, "on_block_stun": 19, # +3 on block!
		"heat_engager": true, "fx_color": c
	})
	m["ewgf"] = m["ff_2"]
	m["df_2"] = make_move({
		"id": "df_2", "name": "Dragon Uppercut", "notation": "df+2",
		"hit_level": HitLevel.MID, "anim": AnimType.HOOK_RIGHT,
		"startup": 15, "active": 4, "recovery": 20,
		"damage": 17.0, "range": 1.95, "pushback": 0.6, "advance": 0.45,
		"on_hit_stun": 32, "on_block_stun": 13,
		"launch_vy": 7.9, "fx_color": c
	})
	m["f_4"] = make_move({
		"id": "f_4", "name": "Spinning Back Kick", "notation": "f+4",
		"hit_level": HitLevel.HIGH, "anim": AnimType.SPIN_KICK,
		"startup": 14, "active": 4, "recovery": 18,
		"damage": 19.0, "chip_damage": 4.0, "range": 2.25, "pushback": 1.1, "advance": 0.55,
		"on_hit_stun": 26, "on_block_stun": 14,
		"homing": true, "tornado": true, "fx_color": Color(0.25, 0.72, 1.0)
	})
	m["power_crush"] = make_move({
		"id": "power_crush", "name": "Dragon Guard Palm", "notation": "L2 / 1+2",
		"hit_level": HitLevel.MID, "anim": AnimType.PALM_THRUST,
		"startup": 17, "active": 5, "recovery": 25,
		"damage": 23.0, "chip_damage": 5.0, "range": 2.2, "pushback": 1.45, "advance": 0.7,
		"on_hit_stun": 30, "on_block_stun": 13,
		"knockdown": true, "wall_splat": true, "power_crush": true, "heat_engager": true,
		"fx_color": Color(1.0, 0.9, 0.35)
	})
	m["d_3"] = make_move({
		"id": "d_3", "name": "Low JKD Kick", "notation": "d+3 / d+4",
		"hit_level": HitLevel.LOW, "anim": AnimType.LOW_POKE,
		"startup": 14, "active": 3, "recovery": 18,
		"damage": 12.0, "range": 1.95, "pushback": 0.4, "advance": 0.28,
		"on_hit_stun": 19, "on_block_stun": 9, "high_crush": true, "fx_color": c
	})
	m["heat_smash"] = make_move({
		"id": "heat_smash", "name": "Fury of the Dragon", "notation": "R1 (In Heat)",
		"hit_level": HitLevel.MID, "anim": AnimType.HEAT_SMASH,
		"startup": 15, "active": 7, "recovery": 24,
		"damage": 44.0, "chip_damage": 13.0, "range": 2.65, "pushback": 2.3, "advance": 1.25,
		"on_hit_stun": 42, "on_block_stun": 21,
		"knockdown": true, "wall_splat": true, "heat_smash": true, "homing": true,
		"multi_hits": 4, "fx_color": Color(1.0, 0.5, 0.08)
	})
	m["rage_art"] = make_move({
		"id": "rage_art", "name": "One-Inch Inferno", "notation": "R2 (In Rage)",
		"hit_level": HitLevel.MID, "anim": AnimType.RAGE_ART,
		"startup": 20, "active": 8, "recovery": 36,
		"damage": 57.0, "range": 2.8, "pushback": 2.8, "advance": 1.3,
		"on_hit_stun": 52, "on_block_stun": 12,
		"knockdown": true, "power_crush": true, "rage_art": true, "homing": true,
		"multi_hits": 5, "fx_color": Color(1.0, 0.18, 0.12)
	})
	return m

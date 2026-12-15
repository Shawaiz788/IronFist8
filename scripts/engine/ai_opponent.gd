class_name AIOpponent
extends RefCounted

enum Difficulty {
	BEGINNER,
	WARRIOR,
	TEKKEN_GOD
}

var difficulty: int = Difficulty.WARRIOR
var decision_cooldown: int = 0
var current_move_dir: Vector2 = Vector2.ZERO
var chain_queue: Array = []
var block_frames: int = 0

func reset() -> void:
	decision_cooldown = 15
	current_move_dir = Vector2.ZERO
	chain_queue.clear()
	block_frames = 0

func generate_input(engine: CombatEngine, ai_idx: int) -> Dictionary:
	var out := {
		"move": Vector2.ZERO,
		"btn1": false, "btn2": false, "btn3": false, "btn4": false,
		"throw": false, "power_crush": false, "heat": false, "rage": false,
		"sidestep_up": false, "sidestep_down": false
	}

	var me: Dictionary = engine.fighters[ai_idx]
	var opp: Dictionary = engine.fighters[1 - ai_idx]
	var delta: Vector3 = opp["pos"] - me["pos"]
	var dist := Vector2(delta.x, delta.z).length()
	var sign_x := 1.0 if delta.x >= 0.0 else -1.0

	# Difficulty tuning
	var react_chance := 0.32 if difficulty == Difficulty.BEGINNER else (0.58 if difficulty == Difficulty.WARRIOR else 0.82)
	var aggro_delay := 28 if difficulty == Difficulty.BEGINNER else (15 if difficulty == Difficulty.WARRIOR else 7)

	# 1. Throw break attempt
	if me["state"] == CombatEngine.FighterState.THROWN and me["throw_break_window"] > 0:
		if randf() < react_chance * 0.45:
			var req: int = me["throw_break_req"]
			if req == 1:
				out["btn1"] = true
			elif req == 2:
				out["btn2"] = true
			else:
				out["power_crush"] = true
		return out

	# 2. Execute queued combo chain buttons while attacking
	if me["state"] == CombatEngine.FighterState.ATTACK and not chain_queue.is_empty():
		var sf: int = me["state_frame"]
		var mv: Dictionary = me["current_move"]
		if sf == int(mv.get("startup", 10)) + 1:
			var nxt: int = chain_queue.pop_front()
			out["btn%d" % nxt] = true
		return out

	# 3. Defensive reaction if opponent is attacking nearby!
	if opp["state"] == CombatEngine.FighterState.ATTACK and dist < 2.8:
		if block_frames <= 0 and randf() < react_chance:
			block_frames = 14
			var opp_mv: Dictionary = opp["current_move"]
			if int(opp_mv.get("hit_level", 0)) == MoveLibrary.HitLevel.LOW and randf() < react_chance * 0.75:
				current_move_dir = Vector2(-sign_x, 1.0) # crouch block low!
			else:
				current_move_dir = Vector2(-sign_x, 0.0) # standing block!
	if block_frames > 0:
		block_frames -= 1
		out["move"] = current_move_dir
		return out

	# 4. Follow-up juggle when opponent is airborne!
	if opp["state"] in [CombatEngine.FighterState.LAUNCHED, CombatEngine.FighterState.TORNADO] and dist < 2.6:
		out["move"] = Vector2(sign_x, 0.0)
		if decision_cooldown <= 0:
			decision_cooldown = 10
			if not me["tornado_used"]:
				out["btn4"] = true
			else:
				out["btn2"] = true
		else:
			decision_cooldown -= 1
		return out

	# 5. Neutral footsies & character-flavored offense
	decision_cooldown -= 1
	if decision_cooldown > 0:
		out["move"] = current_move_dir
		return out

	decision_cooldown = randi_range(aggro_delay, aggro_delay + 16)

	if dist > 2.35:
		# Close gap or use long-range Demon Paw / Flying Kick / Sidestep
		current_move_dir = Vector2(sign_x, 0.0)
		out["move"] = current_move_dir
		if dist < 2.9 and randf() < 0.35:
			out["btn3"] = true # f+3 / Flying Kick / Splits Kick
		elif randf() < 0.14:
			out["sidestep_up" if randf() < 0.5 else "sidestep_down"] = true
		return out

	# Close/Mid range!
	# Rage Art comeback!
	if me["rage_active"] and not me["rage_art_used"] and randf() < 0.24:
		out["rage"] = true
		return out

	# Heat Burst / Heat Smash!
	if me["heat_active"] and me["heat_timer"] < 3.5 and randf() < 0.38:
		out["heat"] = true
		return out
	if me["heat_available"] and me["hp"] < 120.0 and randf() < 0.16:
		out["heat"] = true
		return out

	var roll := randf()
	var cid: String = me["char_id"]

	# Character-specific signature behavior
	if cid == "jaguar" and dist < 1.85 and roll < 0.34:
		# King loves Giant Swing / Shining Wizard!
		out["move"] = Vector2(sign_x if randf() < 0.45 else 0.0, 1.0 if randf() < 0.25 else 0.0)
		out["throw"] = true
		return out

	if roll < 0.22:
		# Iconic jab string!
		out["btn1"] = true
		if cid == "kazuo":
			chain_queue = [1, 2]
		elif cid == "drake":
			chain_queue = [2, 3]
		elif cid == "jaguar":
			chain_queue = [2, 1]
		else:
			chain_queue = [2, 4]
	elif roll < 0.38:
		# Signature Electric / Launcher (f+2 or df+2)
		out["move"] = Vector2(sign_x, 0.0)
		out["btn2"] = true
	elif roll < 0.54:
		# Iconic Low Sweep / Hellsweep / Dragon's Tail / Scourge!
		out["move"] = Vector2(-sign_x, 1.0)
		out["btn4"] = true
	elif roll < 0.68:
		# Mid pressure / Front Kick / Big Boot / Junkyard!
		if cid == "drake":
			out["btn4"] = true
			chain_queue = [3, 4]
		else:
			out["move"] = Vector2(sign_x, 0.0)
			out["btn4"] = true
	elif roll < 0.80:
		# Power Crush armor blow
		out["power_crush"] = true
	elif roll < 0.90:
		# Sidestep!
		out["sidestep_up" if randf() < 0.5 else "sidestep_down"] = true
	else:
		# Space back briefly
		current_move_dir = Vector2(-sign_x, 0.0)
		out["move"] = current_move_dir

	return out

class_name CombatEngine
extends RefCounted

enum MatchMode {
	VERSUS_2P,
	VS_CPU,
	PRACTICE
}

enum RoundPhase {
	INTRO,
	FIGHT,
	ROUND_END,
	MATCH_END
}

enum FighterState {
	IDLE,
	WALK_FWD,
	WALK_BACK,
	CROUCH,
	SIDESTEP,
	ATTACK,
	BLOCK_STAND,
	BLOCK_CROUCH,
	HITSTUN,
	LAUNCHED,
	TORNADO,
	WALL_SPLAT,
	KNOCKDOWN,
	WAKEUP,
	THROW_START,
	THROWN,
	KO,
	VICTORY
}

const MAX_HP := 180.0
const RAGE_THRESHOLD := 45.0 # 25% HP
const HEAT_MAX := 10.0
const ARENA_RADIUS := 6.8
const GRAVITY := 22.0
const FIXED_DT := 1.0 / 60.0
const ROUNDS_TO_WIN := 3
const ROUND_TIME_MAX := 60.0

var mode: int = MatchMode.VERSUS_2P
var phase: int = RoundPhase.FIGHT
var round_number: int = 1
var round_timer: float = ROUND_TIME_MAX
var phase_timer: float = 0.0
var winner_idx: int = -1

# Global cinematic / hitstop state
var hitstop_frames: int = 0
var slowmo_timer: float = 0.0
var slowmo_scale: float = 1.0
var camera_focus_player: int = -1 # -1 = normal, 0 or 1 = cinematic zoom
var camera_cinematic_timer: float = 0.0
var camera_zoom_punch: float = 0.0
var screen_shake: float = 0.0
var _final_slowmo_cd: float = 0.0

# Events emitted each frame for VFX / Audio / HUD (cleared each tick by caller)
var frame_events: Array[Dictionary] = []

# Two fighter runtime states (index 0 = P1, index 1 = P2)
var fighters: Array[Dictionary] = []

func setup_match(p1_id: String, p2_id: String, match_mode: int) -> void:
	mode = match_mode
	round_number = 1
	winner_idx = -1
	fighters.assign([
		_create_fighter_state(0, p1_id),
		_create_fighter_state(1, p2_id)
	])
	start_round(true)

func _create_fighter_state(idx: int, char_id: String) -> Dictionary:
	var profile := CharacterRoster.get_by_id(char_id)
	return {
		"idx": idx,
		"char_id": char_id,
		"profile": profile,
		"moves": MoveLibrary.get_moveset(char_id),
		"rounds_won": 0,
		"hp": MAX_HP,
		"recoverable_hp": MAX_HP,
		"heat_available": true,
		"heat_active": false,
		"heat_timer": 0.0,
		"rage_active": false,
		"rage_art_used": false,
		"pos": Vector3(-1.85 if idx == 0 else 1.85, 0.0, 0.0),
		"vel": Vector3.ZERO,
		"facing_angle": 0.0 if idx == 0 else PI,
		"state": FighterState.IDLE,
		"state_frame": 0,
		"stun_frames": 0,
		"current_move": {},
		"move_hit_connected": false,
		"buffered_chain_btn": 0,
		"sidestep_dir": 0,
		"sidestep_frames": 0,
		"throw_target_idx": -1,
		"throw_break_window": 0,
		"throw_break_req": 0,
		"combo_count": 0,
		"combo_damage": 0.0,
		"tornado_used": false,
		"last_frame_adv": 0,
		"last_move_name": "",
		"callout_text": "",
		"callout_color": Color.WHITE,
		"callout_timer": 0.0,
		"practice_regen_delay": 0.0,
		"dir_history": [], # Array of { "dir": Vector2i, "frame": int }
		"tick_counter": 0,
		"input_buffer": {},
		"input_buffer_frames": 0
	}

func start_round(_is_first: bool = false) -> void:
	round_timer = ROUND_TIME_MAX
	hitstop_frames = 0
	slowmo_timer = 0.0
	slowmo_scale = 1.0
	camera_focus_player = -1
	camera_cinematic_timer = 0.0
	screen_shake = 0.0

	for i in range(2):
		var f := fighters[i]
		f["hp"] = MAX_HP
		f["recoverable_hp"] = MAX_HP
		f["heat_available"] = true
		f["heat_active"] = false
		f["heat_timer"] = 0.0
		f["rage_active"] = false
		f["rage_art_used"] = false
		f["pos"] = Vector3(-1.85 if i == 0 else 1.85, 0.0, 0.0)
		f["vel"] = Vector3.ZERO
		f["state"] = FighterState.IDLE
		f["state_frame"] = 0
		f["stun_frames"] = 0
		f["current_move"] = {}
		f["move_hit_connected"] = false
		f["buffered_chain_btn"] = 0
		f["sidestep_dir"] = 0
		f["sidestep_frames"] = 0
		f["throw_break_window"] = 0
		f["combo_count"] = 0
		f["combo_damage"] = 0.0
		f["tornado_used"] = false
		f["callout_text"] = ""
		f["callout_timer"] = 0.0
		f["dir_history"] = []
		f["input_buffer"] = {}
		f["input_buffer_frames"] = 0

	_update_facing()

	if mode == MatchMode.PRACTICE:
		phase = RoundPhase.FIGHT
		phase_timer = 0.0
		_push_event({"type": "banner", "text": "PRACTICE MODE", "sub": "UNLIMITED HP & FRAME DATA", "color": Color(0.25, 0.85, 1.0)})
	else:
		phase = RoundPhase.INTRO
		phase_timer = 1.65
		var label := "FINAL ROUND" if (fighters[0]["rounds_won"] == ROUNDS_TO_WIN - 1 and fighters[1]["rounds_won"] == ROUNDS_TO_WIN - 1) else "ROUND %d" % round_number
		_push_event({"type": "banner", "text": label, "sub": "GET READY FOR THE NEXT BATTLE", "color": Color(1.0, 0.82, 0.2)})
		_push_event({"type": "sfx", "name": "round_start"})

func _push_event(ev: Dictionary) -> void:
	frame_events.append(ev)

func pop_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(frame_events)
	frame_events.clear()
	return out

# Input frame dictionary format per player:
# {
#   "move": Vector2 (x: -1..1 raw horizontal left/right, y: -1..1 up/down where +1 = down/crouch, -1 = up),
#   "btn1": bool, "btn2": bool, "btn3": bool, "btn4": bool, # just_pressed
#   "throw": bool, "power_crush": bool, "heat": bool, "rage": bool,
#   "sidestep_up": bool, "sidestep_down": bool
# }
func step(p1_in: Dictionary, p2_in: Dictionary) -> void:
	# Decay global timers
	if screen_shake > 0.0:
		screen_shake = maxf(0.0, screen_shake - FIXED_DT * 2.8)
	if camera_zoom_punch > 0.0:
		camera_zoom_punch = maxf(0.0, camera_zoom_punch - FIXED_DT * 3.2)
	if _final_slowmo_cd > 0.0:
		_final_slowmo_cd = maxf(0.0, _final_slowmo_cd - FIXED_DT)
	if camera_cinematic_timer > 0.0:
		camera_cinematic_timer = maxf(0.0, camera_cinematic_timer - FIXED_DT)
		if camera_cinematic_timer <= 0.0:
			camera_focus_player = -1
	if slowmo_timer > 0.0:
		slowmo_timer = maxf(0.0, slowmo_timer - FIXED_DT)
		if slowmo_timer <= 0.0:
			slowmo_scale = 1.0

	for f in fighters:
		if f["callout_timer"] > 0.0:
			f["callout_timer"] = maxf(0.0, f["callout_timer"] - FIXED_DT)

	# Hitstop freeze frames (for punchy Tekken impact feel!)
	if hitstop_frames > 0:
		hitstop_frames -= 1
		return

	# Phase transitions
	if phase == RoundPhase.INTRO:
		phase_timer -= FIXED_DT
		if phase_timer <= 0.0:
			phase = RoundPhase.FIGHT
			_push_event({"type": "banner", "text": "FIGHT!", "sub": "", "color": Color(1.0, 0.25, 0.35)})
			_push_event({"type": "sfx", "name": "fight"})
		return
	elif phase == RoundPhase.ROUND_END:
		_update_physics_only()
		phase_timer -= FIXED_DT
		if phase_timer <= 0.0:
			if fighters[0]["rounds_won"] >= ROUNDS_TO_WIN:
				winner_idx = 0
				phase = RoundPhase.MATCH_END
				fighters[0]["state"] = FighterState.VICTORY
				_push_event({"type": "banner", "text": "%s WINS!" % fighters[0]["profile"]["name"], "sub": "MATCH COMPLETE", "color": fighters[0]["profile"]["accent"]})
			elif fighters[1]["rounds_won"] >= ROUNDS_TO_WIN:
				winner_idx = 1
				phase = RoundPhase.MATCH_END
				fighters[1]["state"] = FighterState.VICTORY
				_push_event({"type": "banner", "text": "%s WINS!" % fighters[1]["profile"]["name"], "sub": "MATCH COMPLETE", "color": fighters[1]["profile"]["accent"]})
			else:
				round_number += 1
				start_round(false)
		return
	elif phase == RoundPhase.MATCH_END:
		_update_physics_only()
		return

	# Active FIGHT tick
	if mode != MatchMode.PRACTICE:
		round_timer = maxf(0.0, round_timer - FIXED_DT)
		if round_timer <= 0.0:
			_handle_time_over()
			return

	var inputs := [p1_in, p2_in]

	# 1. Update Heat timers, Rage thresholds & directional buffers
	for i in range(2):
		var f := fighters[i]
		var opp := fighters[1 - i]
		f["tick_counter"] += 1

		# Rage activation below 25% HP
		if not f["rage_active"] and f["hp"] <= RAGE_THRESHOLD and f["hp"] > 0.0:
			f["rage_active"] = true
			_set_callout(f, "RAGE!", Color(1.0, 0.2, 0.22))
			_push_event({"type": "sfx", "name": "rage_on"})

		# Heat timer (pauses while attacking, opponent launched/stunned, or cinematic!)
		if f["heat_active"]:
			var pause_heat: bool = (
				f["state"] == FighterState.ATTACK
				or opp["state"] in [FighterState.HITSTUN, FighterState.LAUNCHED, FighterState.TORNADO, FighterState.WALL_SPLAT, FighterState.THROWN]
				or camera_cinematic_timer > 0.0
			)
			if not pause_heat:
				f["heat_timer"] = maxf(0.0, f["heat_timer"] - FIXED_DT)
				if f["heat_timer"] <= 0.0:
					f["heat_active"] = false

		# Practice Mode auto-refill
		if mode == MatchMode.PRACTICE:
			if f["state"] in [FighterState.IDLE, FighterState.WALK_FWD, FighterState.WALK_BACK, FighterState.CROUCH]:
				f["practice_regen_delay"] += FIXED_DT
				if f["practice_regen_delay"] >= 1.8:
					f["hp"] = move_toward(f["hp"], MAX_HP, 240.0 * FIXED_DT)
					f["recoverable_hp"] = MAX_HP
					if f["hp"] >= MAX_HP - 0.5:
						f["heat_available"] = true
						f["rage_art_used"] = false
						f["rage_active"] = false
			else:
				f["practice_regen_delay"] = 0.0

	# 2. Process throw-break windows first
	for i in range(2):
		var f := fighters[i]
		if f["state"] == FighterState.THROWN and f["throw_break_window"] > 0:
			f["throw_break_window"] -= 1
			var inp: Dictionary = inputs[i]
			var req: int = f["throw_break_req"]
			var broke := false
			if req == 1 and inp.get("btn1", false):
				broke = true
			elif req == 2 and inp.get("btn2", false):
				broke = true
			elif req == 3 and (inp.get("btn1", false) or inp.get("btn2", false) or inp.get("power_crush", false)):
				broke = true
			if broke:
				var attacker := fighters[1 - i]
				_execute_throw_break(attacker, f)

	# 3. Process player inputs & fighter state machines
	for i in range(2):
		_update_fighter(i, inputs[i])

	# 4. Resolve active attack hitboxes
	for i in range(2):
		_resolve_attack_hits(i, inputs[1 - i])

	# 5. Physics, body separation, arena wall constraints & facing
	_update_physics_and_bounds()
	_update_facing()

	# 6. Check K.O.
	_check_ko()

func _relative_dir(idx: int, raw_move: Vector2) -> Vector2i:
	# Convert screen-space stick/dpad into forward (+x) / back (-x) relative to opponent
	# Accounts for 3D camera rotation as fighters sidestep around the arena!
	var f := fighters[idx]
	var opp := fighters[1 - idx]
	var p1: Vector3 = fighters[0]["pos"]
	var p2: Vector3 = fighters[1]["pos"]
	var horiz := Vector2(p2.x - p1.x, p2.z - p1.z)
	var fight_dir := horiz.normalized() if horiz.length() > 0.01 else Vector2(1.0, 0.0)
	var cam_side := Vector2(-fight_dir.y, fight_dir.x)
	if cam_side.y < 0.0:
		cam_side = -cam_side
	var screen_right := Vector2(cam_side.y, -cam_side.x)
	var to_opp := Vector2(opp["pos"].x - f["pos"].x, opp["pos"].z - f["pos"].z)
	var sign_x := 1.0 if to_opp.dot(screen_right) >= 0.0 else -1.0
	var rel_x := 0
	if raw_move.x * sign_x > 0.35:
		rel_x = 1
	elif raw_move.x * sign_x < -0.35:
		rel_x = -1
	var rel_y := 0
	if raw_move.y > 0.4:
		rel_y = 1 # down / crouch
	elif raw_move.y < -0.4:
		rel_y = -1 # up
	return Vector2i(rel_x, rel_y)

func _record_dir(f: Dictionary, dir: Vector2i) -> void:
	var hist: Array = f["dir_history"]
	var tick: int = f["tick_counter"]
	if hist.is_empty() or hist[-1]["dir"] != dir:
		hist.append({"dir": dir, "frame": tick})
		if hist.size() > 14:
			hist.pop_front()

func _has_recent_pattern(f: Dictionary, pattern: Array, max_age_frames: int = 18) -> bool:
	var hist: Array = f["dir_history"]
	var now: int = f["tick_counter"]
	if hist.size() < pattern.size():
		return false
	var p_idx := pattern.size() - 1
	for k in range(hist.size() - 1, -1, -1):
		var entry: Dictionary = hist[k]
		if now - int(entry["frame"]) > max_age_frames:
			break
		if entry["dir"] == pattern[p_idx]:
			p_idx -= 1
			if p_idx < 0:
				return true
	return false

func _update_fighter(idx: int, inp: Dictionary) -> void:
	var f := fighters[idx]
	var opp := fighters[1 - idx]
	var raw_move: Vector2 = inp.get("move", Vector2.ZERO)
	var rdir := _relative_dir(idx, raw_move)
	_record_dir(f, rdir)

	# Record 8-frame universal input buffer so buttons pressed right before recovery/stun ends fire cleanly!
	var has_attack_btn: bool = (
		inp.get("btn1", false) or inp.get("btn2", false) or inp.get("btn3", false) or inp.get("btn4", false)
		or inp.get("throw", false) or inp.get("power_crush", false) or inp.get("heat", false) or inp.get("rage", false)
	)
	if has_attack_btn:
		f["input_buffer"] = inp.duplicate()
		f["input_buffer_frames"] = 8
	elif int(f["input_buffer_frames"]) > 0:
		f["input_buffer_frames"] = int(f["input_buffer_frames"]) - 1
		if int(f["input_buffer_frames"]) <= 0:
			f["input_buffer"] = {}

	f["state_frame"] += 1

	# Locked / recovery states
	match f["state"]:
		FighterState.HITSTUN, FighterState.BLOCK_STAND, FighterState.BLOCK_CROUCH:
			f["stun_frames"] -= 1
			if f["stun_frames"] <= 0:
				f["state"] = FighterState.IDLE
				f["state_frame"] = 0
				if opp["combo_count"] > 0 and f["state"] != FighterState.HITSTUN:
					opp["combo_count"] = 0
					opp["combo_damage"] = 0.0
					opp["tornado_used"] = false
			return

		FighterState.LAUNCHED, FighterState.TORNADO:
			# Handled by gravity in physics; returns to KNOCKDOWN when hitting floor
			return

		FighterState.WALL_SPLAT:
			f["stun_frames"] -= 1
			if f["stun_frames"] <= 0:
				f["state"] = FighterState.KNOCKDOWN
				f["state_frame"] = 0
				f["stun_frames"] = 24
			return

		FighterState.KNOCKDOWN:
			f["stun_frames"] -= 1
			if f["stun_frames"] <= 0:
				f["state"] = FighterState.WAKEUP
				f["state_frame"] = 0
				f["stun_frames"] = 14
				opp["combo_count"] = 0
				opp["combo_damage"] = 0.0
				opp["tornado_used"] = false
			return

		FighterState.WAKEUP:
			f["stun_frames"] -= 1
			if f["stun_frames"] <= 0:
				f["state"] = FighterState.IDLE
				f["state_frame"] = 0
			return

		FighterState.THROWN:
			f["stun_frames"] -= 1
			if f["stun_frames"] <= 0:
				# Throw completes! Apply damage & huge launch/pushback
				var attacker := fighters[1 - idx]
				var mv: Dictionary = attacker["current_move"]
				_finish_throw_damage(attacker, f, mv)
			return

		FighterState.THROW_START:
			f["stun_frames"] -= 1
			if f["stun_frames"] <= 0:
				f["state"] = FighterState.IDLE
				f["state_frame"] = 0
			return

		FighterState.SIDESTEP:
			f["sidestep_frames"] -= 1
			# Can attack out of sidestep after frame 6!
			if f["state_frame"] >= 6 and _try_start_attack(f, inp, rdir):
				return
			if f["sidestep_frames"] <= 0:
				f["state"] = FighterState.IDLE
				f["state_frame"] = 0
			return

		FighterState.ATTACK:
			var mv: Dictionary = f["current_move"]
			var startup: int = mv.get("startup", 10)
			var active: int = mv.get("active", 3)
			var recovery: int = mv.get("recovery", 14)
			var total := startup + active + recovery

			# Buffer dial-a-combo chain inputs during startup/active/early recovery
			if inp.get("btn1", false):
				f["buffered_chain_btn"] = 1
			elif inp.get("btn2", false):
				f["buffered_chain_btn"] = 2
			elif inp.get("btn3", false):
				f["buffered_chain_btn"] = 3
			elif inp.get("btn4", false):
				f["buffered_chain_btn"] = 4

			# Forward advance during startup/active
			if f["state_frame"] <= startup + active:
				var forward := _forward_vec(idx)
				var adv_speed: float = float(mv.get("advance", 0.25)) / maxf(0.08, float(startup) * FIXED_DT)
				f["vel"].x = forward.x * adv_speed * 0.65
				f["vel"].z = forward.z * adv_speed * 0.65
			else:
				f["vel"].x *= 0.72
				f["vel"].z *= 0.72

			# Check combo chain cancel right after active frames finish!
			if f["state_frame"] >= startup + active and f["buffered_chain_btn"] > 0:
				var next_mv := _find_chain_move(f, f["buffered_chain_btn"])
				if not next_mv.is_empty():
					_begin_move(f, next_mv)
					return

			if f["state_frame"] >= total:
				f["state"] = FighterState.IDLE
				f["state_frame"] = 0
				f["current_move"] = {}
			return

		FighterState.KO, FighterState.VICTORY:
			return

	# Neutral / Moveable states: IDLE, WALK_FWD, WALK_BACK, CROUCH
	# Reset opponent combo counter once defender is back in neutral
	if opp["combo_count"] > 0:
		opp["combo_count"] = 0
		opp["combo_damage"] = 0.0
		opp["tornado_used"] = false

	# 1. Check attacks first (live input OR 8-frame buffered input)!
	var atk_inp: Dictionary = inp
	if not has_attack_btn and int(f["input_buffer_frames"]) > 0:
		atk_inp = f["input_buffer"]
	if _try_start_attack(f, atk_inp, rdir):
		f["input_buffer"] = {}
		f["input_buffer_frames"] = 0
		return

	# 2. Check 3D Sidestep!
	if inp.get("sidestep_up", false) or inp.get("sidestep_down", false):
		var ss_dir := -1 if inp.get("sidestep_up", false) else 1
		f["state"] = FighterState.SIDESTEP
		f["state_frame"] = 0
		f["sidestep_dir"] = ss_dir
		f["sidestep_frames"] = 16
		var side := _side_vec(idx) * float(ss_dir)
		f["vel"].x = side.x * 6.2
		f["vel"].z = side.z * 6.2
		_push_event({"type": "sfx", "name": "whoosh"})
		_push_event({"type": "dust", "pos": f["pos"], "count": 4})
		return

	# 3. Walking & Crouching
	var spd: float = float(f["profile"]["speed"])
	if rdir.y > 0:
		f["state"] = FighterState.CROUCH
		f["vel"].x *= 0.6
		f["vel"].z *= 0.6
	elif rdir.x > 0:
		f["state"] = FighterState.WALK_FWD
		var fwd := _forward_vec(idx)
		var dash_mult := 1.45 if _has_recent_pattern(f, [Vector2i(1, 0), Vector2i(0, 0), Vector2i(1, 0)], 16) else 1.0
		f["vel"].x = fwd.x * spd * dash_mult
		f["vel"].z = fwd.z * spd * dash_mult
	elif rdir.x < 0:
		f["state"] = FighterState.WALK_BACK
		var fwd := _forward_vec(idx)
		var back_mult := 1.25 if _has_recent_pattern(f, [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(-1, 0)], 16) else 0.78
		f["vel"].x = -fwd.x * spd * back_mult
		f["vel"].z = -fwd.z * spd * back_mult
	else:
		f["state"] = FighterState.IDLE
		f["vel"].x *= 0.65
		f["vel"].z *= 0.65

func _try_start_attack(f: Dictionary, inp: Dictionary, rdir: Vector2i) -> bool:
	var moves: Dictionary = f["moves"]

	# Rage Art (R2 or df+1+2 when in Rage)
	if inp.get("rage", false) and f["rage_active"] and not f["rage_art_used"]:
		f["rage_art_used"] = true
		_begin_move(f, moves["rage_art"])
		camera_focus_player = f["idx"]
		camera_cinematic_timer = 0.65
		slowmo_timer = 0.35
		slowmo_scale = 0.35
		_set_callout(f, "RAGE ART!", Color(1.0, 0.15, 0.25))
		_push_event({"type": "sfx", "name": "rage_art"})
		_push_event({"type": "flash", "color": Color(1.0, 0.12, 0.22, 0.42)})
		return true

	# Heat Burst / Heat Smash (R1)
	if inp.get("heat", false):
		if f["heat_active"]:
			f["heat_active"] = false
			f["heat_timer"] = 0.0
			_begin_move(f, moves["heat_smash"])
			camera_focus_player = f["idx"]
			camera_cinematic_timer = 0.55
			slowmo_timer = 0.22
			slowmo_scale = 0.45
			_set_callout(f, "HEAT SMASH!", f["profile"]["accent"])
			_push_event({"type": "sfx", "name": "heat_burst"})
			_push_event({"type": "flash", "color": Color(0.2, 0.65, 1.0, 0.35)})
			return true
		elif f["heat_available"]:
			f["heat_available"] = false
			f["heat_active"] = true
			f["heat_timer"] = HEAT_MAX
			_begin_move(f, moves["heat_burst"])
			camera_focus_player = f["idx"]
			camera_cinematic_timer = 0.42
			slowmo_timer = 0.16
			slowmo_scale = 0.5
			_set_callout(f, "HEAT BURST!", Color(0.22, 0.78, 1.0))
			_push_event({"type": "sfx", "name": "heat_burst"})
			_push_event({"type": "flash", "color": Color(0.15, 0.72, 1.0, 0.32)})
			return true

	# Power Crush (L2 or 1+2)
	if inp.get("power_crush", false) or (inp.get("btn1", false) and inp.get("btn2", false)):
		_begin_move(f, moves["power_crush"])
		return true

	# Throws (L1, 1+3, 2+4)
	if inp.get("throw", false) or (inp.get("btn1", false) and inp.get("btn3", false)):
		if rdir.y > 0 and moves.has("throw_low"):
			_begin_move(f, moves["throw_low"])
		elif rdir.x > 0:
			_begin_move(f, moves["throw_24"])
		else:
			_begin_move(f, moves["throw_13"])
		return true
	if inp.get("btn2", false) and inp.get("btn4", false):
		_begin_move(f, moves["throw_24"])
		return true

	var b1: bool = inp.get("btn1", false)
	var b2: bool = inp.get("btn2", false)
	var b3: bool = inp.get("btn3", false)
	var b4: bool = inp.get("btn4", false)
	if not (b1 or b2 or b3 or b4):
		return false

	var is_ff := _has_recent_pattern(f, [Vector2i(1, 0), Vector2i(0, 0), Vector2i(1, 0)], 18)
	var is_cd := _has_recent_pattern(f, [Vector2i(0, 1), Vector2i(1, 1)], 16) or _has_recent_pattern(f, [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], 20)

	# Button 2 (Right Punch — Electrics, Demon Paw, Launchers!)
	if b2:
		if is_cd and moves.has("ewgf"):
			var mv: Dictionary = moves["ewgf"].duplicate()
			mv["damage"] = float(mv["damage"]) + 3.0 # Perfect Crouch-Dash Electric bonus!
			_begin_move(f, mv)
			if mv.get("electric", false):
				_set_callout(f, "PERFECT ELECTRIC!", mv["fx_color"])
			return true
		if is_ff and moves.has("ff_2"):
			_begin_move(f, moves["ff_2"])
			return true
		if rdir.x > 0 and rdir.y > 0 and moves.has("df_2"):
			_begin_move(f, moves["df_2"])
			return true
		if rdir.y > 0 and moves.has("d_2"):
			_begin_move(f, moves["d_2"])
			return true
		if rdir.x > 0 and moves.has("ewgf"):
			_begin_move(f, moves["ewgf"])
			return true
		_begin_move(f, moves["2"])
		return true

	# Button 4 (Right Kick — Hellsweep, Dragon's Tail, Hop Kick, Front Kick, Junkyard!)
	if b4:
		if (is_cd or (rdir.x < 0 and rdir.y > 0)) and moves.has("hellsweep"):
			_begin_move(f, moves["hellsweep"])
			return true
		if (rdir.y < 0 or rdir.x < 0) and moves.has("uf_4"):
			_begin_move(f, moves["uf_4"])
			return true
		if rdir.x > 0 and moves.has("f_4"):
			_begin_move(f, moves["f_4"])
			return true
		if rdir.y > 0 and moves.has("d_3"):
			_begin_move(f, moves["d_3"])
			return true
		_begin_move(f, moves["4"])
		return true

	# Button 3 (Left Kick — Splits Kick, Flying Dragon Kick, Hop Knee, Low Poke)
	if b3:
		if (is_ff or rdir.x > 0) and moves.has("ff_3"):
			_begin_move(f, moves["ff_3"])
			return true
		if rdir.y > 0 and moves.has("d_3"):
			_begin_move(f, moves["d_3"])
			return true
		_begin_move(f, moves["3"])
		return true

	# Button 1 (Left Punch — i10 Jabs, df+1 mid checks)
	if b1:
		if rdir.x > 0 and rdir.y > 0 and moves.has("df_1"):
			_begin_move(f, moves["df_1"])
			return true
		_begin_move(f, moves["1"])
		return true

	return false

func _find_chain_move(f: Dictionary, btn: int) -> Dictionary:
	var cur_id: String = f["current_move"].get("id", "")
	if cur_id == "":
		return {}
	for key in f["moves"].keys():
		var mv: Dictionary = f["moves"][key]
		if mv.get("chain_from", "") == cur_id and int(mv.get("chain_btn", 0)) == btn:
			return mv
	return {}

func _begin_move(f: Dictionary, mv: Dictionary) -> void:
	f["state"] = FighterState.ATTACK
	f["state_frame"] = 0
	f["current_move"] = mv
	f["move_hit_connected"] = false
	f["buffered_chain_btn"] = 0
	f["last_move_name"] = mv.get("name", "")
	if mv.get("electric", false):
		_push_event({"type": "sfx", "name": "electric"})
		_push_event({"type": "spark", "pos": f["pos"] + Vector3(0, 1.3, 0), "color": mv["fx_color"], "electric": true, "scale": 1.4})
	else:
		_push_event({"type": "sfx", "name": "whoosh"})

	# Tekken 8 dramatic Final-Hit Slow-Mo when both fighters swing near K.O.!
	var opp := fighters[1 - int(f["idx"])]
	var dist := Vector2(opp["pos"].x - f["pos"].x, opp["pos"].z - f["pos"].z).length()
	if _final_slowmo_cd <= 0.0 and dist < 2.8 and (f["hp"] <= 38.0 or opp["hp"] <= 38.0) and opp["state"] == FighterState.ATTACK:
		_final_slowmo_cd = 4.5
		slowmo_timer = 0.42
		slowmo_scale = 0.28
		camera_zoom_punch = 0.85

func _resolve_attack_hits(attacker_idx: int, def_input: Dictionary) -> void:
	var att := fighters[attacker_idx]
	var def := fighters[1 - attacker_idx]

	if att["state"] != FighterState.ATTACK or att["move_hit_connected"]:
		return

	var mv: Dictionary = att["current_move"]
	var startup: int = mv.get("startup", 10)
	var active: int = mv.get("active", 3)
	var sf: int = att["state_frame"]
	if sf < startup or sf > startup + active:
		return

	# Check horizontal distance & height reach
	var delta: Vector3 = def["pos"] - att["pos"]
	var horiz_dist := Vector2(delta.x, delta.z).length()
	var reach: float = float(mv.get("range", 1.85))
	if horiz_dist > reach:
		return
	# Don't whiff completely under a sky-high juggled target, but prevent hitting grounded KO
	if def["state"] == FighterState.KO or def["state"] == FighterState.WAKEUP:
		return
	if def["pos"].y > 2.4:
		return

	# 3D Sidestep evasion! Non-homing moves whiff against active sidestep!
	if def["state"] == FighterState.SIDESTEP and def["state_frame"] <= 13 and not mv.get("homing", false):
		_set_callout(def, "EVADE!", Color(0.35, 0.9, 1.0))
		return

	var hit_level: int = mv.get("hit_level", MoveLibrary.HitLevel.HIGH)

	# High-crush & Low-crush interactions (authentic Tekken!)
	var def_mv: Dictionary = def["current_move"] if def["state"] == FighterState.ATTACK else {}
	if hit_level == MoveLibrary.HitLevel.HIGH:
		if def["state"] in [FighterState.CROUCH, FighterState.BLOCK_CROUCH] or def_mv.get("high_crush", false):
			return # High whiffs right over crouching/high-crushing opponent!
	if hit_level == MoveLibrary.HitLevel.LOW:
		if def["pos"].y > 0.35 or def_mv.get("low_crush", false):
			return # Low whiffs under jumping/low-crushing hopkick/flipkick!

	# THROW resolution
	if hit_level == MoveLibrary.HitLevel.THROW:
		if def["state"] in [FighterState.CROUCH, FighterState.BLOCK_CROUCH, FighterState.LAUNCHED, FighterState.TORNADO, FighterState.KNOCKDOWN, FighterState.WALL_SPLAT]:
			return # Throws whiff on crouching or airborne targets!
		att["move_hit_connected"] = true
		att["state"] = FighterState.THROW_START
		att["state_frame"] = 0
		att["stun_frames"] = 24
		def["state"] = FighterState.THROWN
		def["state_frame"] = 0
		def["stun_frames"] = 24
		def["throw_break_window"] = 18
		def["throw_break_req"] = int(mv.get("throw_break", 1))
		_push_event({"type": "sfx", "name": "grab"})
		var break_hint := "1" if def["throw_break_req"] == 1 else ("2" if def["throw_break_req"] == 2 else "1+2")
		_set_callout(att, "%s! (BREAK: %s)" % [mv["name"].to_upper(), break_hint], mv["fx_color"])
		return

	# Check Blocking (holding back or neutral guard vs high/mid, down-back vs low)
	var def_rdir := _relative_dir(1 - attacker_idx, def_input.get("move", Vector2.ZERO))
	var def_can_block: bool = def["state"] in [FighterState.IDLE, FighterState.WALK_BACK, FighterState.CROUCH, FighterState.BLOCK_STAND, FighterState.BLOCK_CROUCH]
	var blocked := false
	if def_can_block:
		if hit_level == MoveLibrary.HitLevel.LOW:
			blocked = (def_rdir.y > 0 and def_rdir.x <= 0) or def["state"] == FighterState.BLOCK_CROUCH
		else:
			# Standing back-block or neutral guard against High & Mid
			var crouching_block := (def_rdir.y > 0)
			if hit_level == MoveLibrary.HitLevel.MID:
				blocked = (not crouching_block) and (def_rdir.x < 0 or def["state"] in [FighterState.IDLE, FighterState.BLOCK_STAND])
			else:
				blocked = (not crouching_block) and (def_rdir.x < 0 or def["state"] in [FighterState.IDLE, FighterState.BLOCK_STAND])

	att["move_hit_connected"] = true
	var hit_pos: Vector3 = (att["pos"] + def["pos"]) * 0.5 + Vector3(0.0, 1.25 if hit_level != MoveLibrary.HitLevel.LOW else 0.35, 0.0)
	var push_dir := _forward_vec(attacker_idx)

	if blocked:
		var block_stun: int = int(mv.get("on_block_stun", 12))
		var remaining_att_frames: int = (startup + active + int(mv.get("recovery", 14))) - sf
		att["last_frame_adv"] = block_stun - remaining_att_frames

		def["state"] = FighterState.BLOCK_CROUCH if hit_level == MoveLibrary.HitLevel.LOW else FighterState.BLOCK_STAND
		def["state_frame"] = 0
		def["stun_frames"] = block_stun
		def["vel"].x = push_dir.x * float(mv.get("pushback", 0.55)) * 2.2
		def["vel"].z = push_dir.z * float(mv.get("pushback", 0.55)) * 2.2

		# Tekken 8 Chip Damage while attacker is in Heat (or on heavy moves)!
		var chip: float = float(mv.get("chip_damage", 2.0)) * (1.6 if att["heat_active"] else 0.45)
		if chip > 0.0 and def["hp"] > 1.0:
			def["hp"] = maxf(1.0, def["hp"] - chip) # Chip damage cannot K.O.
		# Attacker recovers white health even on block (Tekken 8!)
		_recover_white_health(att, 4.0)

		hitstop_frames = 5 if mv.get("electric", false) else 3
		_push_event({"type": "sfx", "name": "block"})
		_push_event({"type": "spark", "pos": hit_pos, "color": Color(0.45, 0.78, 1.0), "block": true, "scale": 0.9})
		return

	# HIT CONNECTED!
	var is_counter: bool = (def["state"] == FighterState.ATTACK and def["state_frame"] < int(def_mv.get("startup", 10)))
	var is_airborne: bool = def["state"] in [FighterState.LAUNCHED, FighterState.TORNADO] or def["pos"].y > 0.2

	# Power Crush armor check on defender!
	if def["state"] == FighterState.ATTACK and def_mv.get("power_crush", false) and hit_level != MoveLibrary.HitLevel.LOW and not mv.get("rage_art", false):
		var pc_dmg := _compute_damage(att, def, mv, false, false) * 0.7
		def["hp"] = maxf(0.0, def["hp"] - pc_dmg)
		hitstop_frames = 5
		_set_callout(def, "POWER CRUSH!", Color(1.0, 0.88, 0.25))
		_push_event({"type": "sfx", "name": "power_crush"})
		_push_event({"type": "spark", "pos": hit_pos, "color": Color(1.0, 0.9, 0.3), "scale": 1.2})
		return

	var dmg := _compute_damage(att, def, mv, is_counter, is_airborne)
	def["hp"] = maxf(0.0, def["hp"] - dmg)
	# 50% of hit damage remains recoverable white gauge!
	def["recoverable_hp"] = maxf(def["hp"], def["recoverable_hp"] - dmg * 0.52)
	_recover_white_health(att, 8.5)

	att["combo_count"] += int(mv.get("multi_hits", 1))
	att["combo_damage"] += dmg

	var hit_stun: int = int(mv.get("on_hit_stun", 18))
	var remaining_att: int = (startup + active + int(mv.get("recovery", 14))) - sf
	att["last_frame_adv"] = hit_stun - remaining_att

	var launch_vy: float = float(mv.get("launch_vy", 0.0))
	if is_counter and float(mv.get("ch_launch_vy", 0.0)) > launch_vy:
		launch_vy = float(mv.get("ch_launch_vy", 0.0))

	# Determine defender hit reaction state
	if is_airborne:
		if mv.get("tornado", false) and not att["tornado_used"]:
			att["tornado_used"] = true
			def["state"] = FighterState.TORNADO
			def["state_frame"] = 0
			def["vel"].y = 6.9
			def["vel"].x = push_dir.x * 2.8
			def["vel"].z = push_dir.z * 2.8
			hitstop_frames = 8
			screen_shake = 0.45
			_set_callout(att, "TORNADO!", Color(0.28, 0.86, 1.0))
			_push_event({"type": "sfx", "name": "heavy_hit"})
		else:
			def["state"] = FighterState.LAUNCHED
			def["state_frame"] = 0
			def["vel"].y = maxf(4.6, launch_vy * 0.65)
			def["vel"].x = push_dir.x * float(mv.get("pushback", 0.7)) * 2.7
			def["vel"].z = push_dir.z * float(mv.get("pushback", 0.7)) * 2.7
			hitstop_frames = 5
	elif launch_vy > 0.0:
		def["state"] = FighterState.LAUNCHED
		def["state_frame"] = 0
		def["vel"].y = launch_vy
		def["vel"].x = push_dir.x * float(mv.get("pushback", 0.7)) * 2.3
		def["vel"].z = push_dir.z * float(mv.get("pushback", 0.7)) * 2.3
		hitstop_frames = 7 if mv.get("electric", false) else 6
		screen_shake = 0.42
	elif mv.get("knockdown", false):
		def["state"] = FighterState.KNOCKDOWN
		def["state_frame"] = 0
		def["stun_frames"] = 34
		def["vel"].y = 2.6
		def["vel"].x = push_dir.x * float(mv.get("pushback", 1.3)) * 3.4
		def["vel"].z = push_dir.z * float(mv.get("pushback", 1.3)) * 3.4
		hitstop_frames = 8 if (mv.get("heat_smash", false) or mv.get("rage_art", false)) else 6
		screen_shake = 0.65 if (mv.get("heat_smash", false) or mv.get("rage_art", false)) else 0.35
	else:
		def["state"] = FighterState.HITSTUN
		def["state_frame"] = 0
		def["stun_frames"] = hit_stun + (6 if is_counter else 0)
		def["vel"].x = push_dir.x * float(mv.get("pushback", 0.55)) * 2.4
		def["vel"].z = push_dir.z * float(mv.get("pushback", 0.55)) * 2.4
		hitstop_frames = 5 if is_counter else 4

	# Heat Engager auto-activation & dash-in rush!
	if mv.get("heat_engager", false) and att["heat_available"] and not att["heat_active"]:
		att["heat_available"] = false
		att["heat_active"] = true
		att["heat_timer"] = HEAT_MAX
		att["vel"].x = push_dir.x * 6.0
		att["vel"].z = push_dir.z * 6.0
		camera_focus_player = attacker_idx
		camera_cinematic_timer = 0.45
		slowmo_timer = 0.2
		slowmo_scale = 0.48
		_set_callout(att, "HEAT ENGAGER!", Color(0.2, 0.82, 1.0))
		_push_event({"type": "sfx", "name": "heat_burst"})
		_push_event({"type": "flash", "color": Color(0.18, 0.78, 1.0, 0.28)})
	elif is_counter:
		_set_callout(att, "COUNTER!", Color(1.0, 0.62, 0.14))
		screen_shake = maxf(screen_shake, 0.38)
	elif mv.get("homing", false):
		_set_callout(att, "HOMING!", Color(0.28, 0.74, 1.0))

	# Hit VFX + SFX + Impact Camera Punch + Defender Micro-Shake!
	var heavy: bool = dmg >= 20.0 or is_counter or launch_vy > 0.0 or mv.get("rage_art", false) or mv.get("heat_smash", false)
	if heavy or mv.get("electric", false):
		camera_zoom_punch = maxf(camera_zoom_punch, 0.72 if mv.get("electric", false) else 0.55)
	_push_event({"type": "hit_shake", "player": 1 - attacker_idx, "duration": 0.18 if heavy else 0.10})
	_push_event({"type": "sfx", "name": "electric_hit" if mv.get("electric", false) else ("heavy_hit" if heavy else "light_hit")})
	_push_event({
		"type": "spark",
		"pos": hit_pos,
		"color": mv["fx_color"],
		"electric": mv.get("electric", false),
		"heavy": heavy,
		"scale": 1.65 if heavy else 1.05
	})

func _execute_throw_break(attacker: Dictionary, defender: Dictionary) -> void:
	attacker["state"] = FighterState.HITSTUN
	attacker["state_frame"] = 0
	attacker["stun_frames"] = 14
	defender["state"] = FighterState.IDLE
	defender["state_frame"] = 0
	defender["throw_break_window"] = 0
	var push := _forward_vec(attacker["idx"])
	attacker["vel"] = -push * 3.2
	defender["vel"] = push * 3.2
	hitstop_frames = 5
	_set_callout(defender, "THROW BREAK!", Color(0.32, 0.95, 0.55))
	_push_event({"type": "sfx", "name": "block"})
	_push_event({"type": "spark", "pos": (attacker["pos"] + defender["pos"]) * 0.5 + Vector3(0, 1.2, 0), "color": Color(0.35, 1.0, 0.6), "scale": 1.2})

func _finish_throw_damage(attacker: Dictionary, defender: Dictionary, mv: Dictionary) -> void:
	var dmg: float = float(mv.get("damage", 35.0)) * (1.15 if attacker["rage_active"] else 1.0)
	defender["hp"] = maxf(0.0, defender["hp"] - dmg)
	defender["recoverable_hp"] = maxf(defender["hp"], defender["recoverable_hp"] - dmg * 0.45)
	_recover_white_health(attacker, 10.0)
	attacker["combo_count"] = 1
	attacker["combo_damage"] = dmg
	defender["state"] = FighterState.KNOCKDOWN
	defender["state_frame"] = 0
	defender["stun_frames"] = 38
	var push := _forward_vec(attacker["idx"])
	defender["vel"] = Vector3(push.x * float(mv.get("pushback", 2.4)) * 3.4, 3.8, push.z * float(mv.get("pushback", 2.4)) * 3.4)
	hitstop_frames = 8
	screen_shake = 0.65
	_push_event({"type": "sfx", "name": "heavy_hit"})
	_push_event({"type": "spark", "pos": defender["pos"] + Vector3(0, 0.8, 0), "color": mv.get("fx_color", Color.YELLOW), "heavy": true, "scale": 1.7})

func _compute_damage(att: Dictionary, _def: Dictionary, mv: Dictionary, is_counter: bool, is_airborne: bool) -> float:
	var base: float = float(mv.get("damage", 10.0))
	if is_counter:
		base *= 1.2
	if att["rage_active"]:
		base *= 1.15
	if att["heat_active"]:
		base *= 1.08
	# Tekken juggle combo scaling
	if is_airborne and att["combo_count"] >= 1:
		var scale := maxf(0.35, 1.0 - float(att["combo_count"]) * 0.13)
		base *= scale
	return base

func _recover_white_health(f: Dictionary, amount: float) -> void:
	if f["hp"] < f["recoverable_hp"]:
		f["hp"] = minf(f["recoverable_hp"], f["hp"] + amount)

func _set_callout(f: Dictionary, text: String, col: Color) -> void:
	f["callout_text"] = text
	f["callout_color"] = col
	f["callout_timer"] = 1.35

func _update_physics_only() -> void:
	for f in fighters:
		f["pos"] += f["vel"] * FIXED_DT
		if f["pos"].y > 0.0 or f["vel"].y > 0.0:
			f["vel"].y -= GRAVITY * FIXED_DT
			if f["pos"].y <= 0.0:
				f["pos"].y = 0.0
				f["vel"].y = 0.0
		f["vel"].x *= 0.85
		f["vel"].z *= 0.85

func _update_physics_and_bounds() -> void:
	for i in range(2):
		var f := fighters[i]
		var opp := fighters[1 - i]

		# Integrate velocity
		f["pos"] += f["vel"] * FIXED_DT

		# Gravity & landing
		if f["pos"].y > 0.0 or f["vel"].y > 0.0:
			f["vel"].y -= GRAVITY * FIXED_DT
			if f["pos"].y <= 0.0:
				f["pos"].y = 0.0
				f["vel"].y = 0.0
				if f["state"] in [FighterState.LAUNCHED, FighterState.TORNADO]:
					f["state"] = FighterState.KNOCKDOWN
					f["state_frame"] = 0
					f["stun_frames"] = 26
					_push_event({"type": "sfx", "name": "land"})
					_push_event({"type": "dust", "pos": f["pos"], "count": 6})
					screen_shake = maxf(screen_shake, 0.25)

		# Friction when grounded
		if f["pos"].y <= 0.01 and not (f["state"] in [FighterState.WALK_FWD, FighterState.WALK_BACK, FighterState.SIDESTEP]):
			f["vel"].x *= 0.80
			f["vel"].z *= 0.80

		# Tunnel Corridor Wall Bounds & WALL SPLAT! (X = ±6.6m concrete barriers, Z = ±3.8m tunnel walls)
		var wall_hit := false
		var wall_n := Vector2.ZERO
		if f["pos"].x > ARENA_RADIUS - 0.2:
			f["pos"].x = ARENA_RADIUS - 0.2
			wall_hit = true
			wall_n = Vector2(1.0, 0.0)
		elif f["pos"].x < -(ARENA_RADIUS - 0.2):
			f["pos"].x = -(ARENA_RADIUS - 0.2)
			wall_hit = true
			wall_n = Vector2(-1.0, 0.0)
		if f["pos"].z > 3.6:
			f["pos"].z = 3.6
			wall_hit = true
			wall_n = Vector2(0.0, 1.0)
		elif f["pos"].z < -3.8:
			f["pos"].z = -3.8
			wall_hit = true
			wall_n = Vector2(0.0, -1.0)

		if wall_hit:
			var speed_out := Vector2(f["vel"].x, f["vel"].z).dot(wall_n)
			if speed_out > 2.2 and f["state"] in [FighterState.LAUNCHED, FighterState.TORNADO, FighterState.KNOCKDOWN, FighterState.HITSTUN]:
				f["state"] = FighterState.WALL_SPLAT
				f["state_frame"] = 0
				f["stun_frames"] = 34
				f["vel"] = Vector3(-wall_n.x * 1.1, 1.2, -wall_n.y * 1.1)
				f["hp"] = maxf(0.0, f["hp"] - 10.0)
				opp["combo_damage"] += 10.0
				hitstop_frames = 7
				screen_shake = 0.6
				_set_callout(opp, "WALL SPLAT!", Color(1.0, 0.45, 0.15))
				_push_event({"type": "sfx", "name": "wall_splat"})
				_push_event({"type": "spark", "pos": f["pos"] + Vector3(0, 1.1, 0), "color": Color(1.0, 0.5, 0.15), "heavy": true, "scale": 1.8})
			else:
				f["vel"].x = 0.0
				f["vel"].z = 0.0

	# Fighter body separation (no overlapping through each other)
	var d := Vector2(fighters[1]["pos"].x - fighters[0]["pos"].x, fighters[1]["pos"].z - fighters[0]["pos"].z)
	var dist := d.length()
	var min_sep := 0.92
	if dist < min_sep:
		var push_n := d.normalized() if dist > 0.001 else Vector2(1.0, 0.0)
		var overlap := (min_sep - dist) * 0.5
		fighters[0]["pos"].x -= push_n.x * overlap
		fighters[0]["pos"].z -= push_n.y * overlap
		fighters[1]["pos"].x += push_n.x * overlap
		fighters[1]["pos"].z += push_n.y * overlap

func _update_facing() -> void:
	for i in range(2):
		var f := fighters[i]
		var opp := fighters[1 - i]
		var dx: float = opp["pos"].x - f["pos"].x
		var dz: float = opp["pos"].z - f["pos"].z
		if dx * dx + dz * dz > 0.0001:
			# Angle in XZ plane so local +X points at opponent
			f["facing_angle"] = atan2(-dz, dx)

func _forward_vec(idx: int) -> Vector3:
	var a: float = fighters[idx]["facing_angle"]
	return Vector3(cos(a), 0.0, -sin(a))

func _side_vec(idx: int) -> Vector3:
	var a: float = fighters[idx]["facing_angle"]
	return Vector3(sin(a), 0.0, cos(a))

func _check_ko() -> void:
	if mode == MatchMode.PRACTICE:
		for f in fighters:
			if f["hp"] < 1.0:
				f["hp"] = 1.0
		return

	var p1_dead: bool = fighters[0]["hp"] <= 0.0
	var p2_dead: bool = fighters[1]["hp"] <= 0.0
	if not p1_dead and not p2_dead:
		return

	phase = RoundPhase.ROUND_END
	phase_timer = 2.6
	slowmo_timer = 0.75
	slowmo_scale = 0.25
	screen_shake = 0.75
	_push_event({"type": "sfx", "name": "ko"})
	_push_event({"type": "flash", "color": Color(1.0, 1.0, 1.0, 0.45)})

	if p1_dead and p2_dead:
		fighters[0]["state"] = FighterState.KO
		fighters[1]["state"] = FighterState.KO
		fighters[0]["rounds_won"] += 1
		fighters[1]["rounds_won"] += 1
		_push_event({"type": "banner", "text": "DOUBLE K.O.!", "sub": "", "color": Color(1.0, 0.8, 0.2)})
	elif p2_dead:
		fighters[1]["state"] = FighterState.KO
		fighters[0]["rounds_won"] += 1
		var sub := "PERFECT!" if fighters[0]["hp"] >= MAX_HP - 0.1 else ("GREAT!" if fighters[0]["hp"] <= 20.0 else "%s TAKES THE ROUND" % fighters[0]["profile"]["name"])
		_push_event({"type": "banner", "text": "K.O.!", "sub": sub, "color": fighters[0]["profile"]["accent"]})
	else:
		fighters[0]["state"] = FighterState.KO
		fighters[1]["rounds_won"] += 1
		var sub := "PERFECT!" if fighters[1]["hp"] >= MAX_HP - 0.1 else ("GREAT!" if fighters[1]["hp"] <= 20.0 else "%s TAKES THE ROUND" % fighters[1]["profile"]["name"])
		_push_event({"type": "banner", "text": "K.O.!", "sub": sub, "color": fighters[1]["profile"]["accent"]})

func _handle_time_over() -> void:
	phase = RoundPhase.ROUND_END
	phase_timer = 2.4
	_push_event({"type": "sfx", "name": "ko"})
	if fighters[0]["hp"] > fighters[1]["hp"]:
		fighters[0]["rounds_won"] += 1
		_push_event({"type": "banner", "text": "TIME OVER!", "sub": "%s WINS BY LIFE LEAD" % fighters[0]["profile"]["name"], "color": fighters[0]["profile"]["accent"]})
	elif fighters[1]["hp"] > fighters[0]["hp"]:
		fighters[1]["rounds_won"] += 1
		_push_event({"type": "banner", "text": "TIME OVER!", "sub": "%s WINS BY LIFE LEAD" % fighters[1]["profile"]["name"], "color": fighters[1]["profile"]["accent"]})
	else:
		_push_event({"type": "banner", "text": "DRAW!", "sub": "EQUAL HEALTH", "color": Color(0.9, 0.9, 0.9)})

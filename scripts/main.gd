extends Node3D

var arena: ArenaBuilder
var camera: Camera3D
var input_manager: InputManager
var sound_engine: SoundEngine
var combat_engine: CombatEngine
var ai_opponent: AIOpponent

var rigs: Array[FighterRig] = []
var menu_overlay: MenuOverlay
var battle_hud: BattleHUD
var touch_overlay: TouchPadOverlay

var in_match: bool = false
var is_paused: bool = false
var _pause_debounce: float = 0.0
var _fixed_accum: float = 0.0
var _menu_orbit_angle: float = 0.0
var _cur_p1_id: String = "kazuo"
var _cur_p2_id: String = "ren"
var _cur_mode: int = CombatEngine.MatchMode.VERSUS_2P

func _ready() -> void:
	# 1. Core Subsystems
	input_manager = InputManager.new()
	add_child(input_manager)

	sound_engine = SoundEngine.new()
	add_child(sound_engine)

	combat_engine = CombatEngine.new()
	ai_opponent = AIOpponent.new()

	# 2. 3D Arena & Dynamic Fighting Camera
	arena = ArenaBuilder.new()
	add_child(arena)

	camera = Camera3D.new()
	camera.fov = 40.0
	camera.current = true
	camera.position = Vector3(0.0, 1.48, 4.5)
	add_child(camera)

	# 3. 3D Fighter Rigs
	for _i in range(2):
		var rig := FighterRig.new()
		add_child(rig)
		rigs.append(rig)

	# Initialize background preview match (fighters pose in badass folded-arms stance!)
	combat_engine.setup_match(_cur_p1_id, _cur_p2_id, CombatEngine.MatchMode.VERSUS_2P)
	_rebuild_rigs(_cur_p1_id, _cur_p2_id)
	rigs[0].menu_preview_mode = true
	rigs[1].menu_preview_mode = true

	# 4. UI Layer (HUD + Touch Pads + Menu)
	var ui_layer := CanvasLayer.new()
	add_child(ui_layer)

	battle_hud = BattleHUD.new()
	battle_hud.visible = false
	battle_hud.pause_requested.connect(_toggle_pause)
	battle_hud.rematch_requested.connect(_restart_match)
	battle_hud.char_select_requested.connect(_return_to_menu)
	battle_hud.swap_controllers_requested.connect(_swap_inputs)
	ui_layer.add_child(battle_hud)

	touch_overlay = TouchPadOverlay.new()
	touch_overlay.visible = false
	ui_layer.add_child(touch_overlay)

	menu_overlay = MenuOverlay.new()
	ui_layer.add_child(menu_overlay)
	menu_overlay.bind_input_manager(input_manager)
	menu_overlay.preview_changed.connect(_on_preview_changed)
	menu_overlay.start_match_requested.connect(_on_start_match)

	input_manager.controllers_changed.connect(_on_controllers_changed)

func _on_preview_changed(p1_id: String, p2_id: String, changed_player: int) -> void:
	_cur_p1_id = p1_id
	_cur_p2_id = p2_id
	sound_engine.play("ui_click", 0.04)
	combat_engine.setup_match(p1_id, p2_id, CombatEngine.MatchMode.VERSUS_2P)
	_rebuild_rigs(p1_id, p2_id)
	rigs[0].menu_preview_mode = true
	rigs[1].menu_preview_mode = true
	if changed_player >= 0 and changed_player < rigs.size():
		rigs[changed_player].play_select_taunt()

func _on_start_match(p1_id: String, p2_id: String, mode: int, ai_diff: int) -> void:
	_cur_p1_id = p1_id
	_cur_p2_id = p2_id
	_cur_mode = mode
	ai_opponent.difficulty = ai_diff
	ai_opponent.reset()

	sound_engine.play("fight", 0.02)
	combat_engine.setup_match(p1_id, p2_id, mode)
	_rebuild_rigs(p1_id, p2_id)
	rigs[0].menu_preview_mode = false
	rigs[1].menu_preview_mode = false

	in_match = true
	is_paused = false
	menu_overlay.visible = false
	battle_hud.visible = true
	battle_hud.set_pause_visible(false, combat_engine, input_manager)
	battle_hud.set_match_end_visible(false, "")
	touch_overlay.configure(input_manager)

func _rebuild_rigs(p1_id: String, p2_id: String) -> void:
	rigs[0].build_character(CharacterRoster.get_by_id(p1_id))
	rigs[1].build_character(CharacterRoster.get_by_id(p2_id))

func _toggle_pause() -> void:
	if not in_match or combat_engine.phase == CombatEngine.RoundPhase.MATCH_END:
		return
	is_paused = not is_paused
	sound_engine.play("ui_click", 0.03)
	battle_hud.set_pause_visible(is_paused, combat_engine, input_manager)

func _restart_match() -> void:
	_on_start_match(_cur_p1_id, _cur_p2_id, _cur_mode, ai_opponent.difficulty)

func _return_to_menu() -> void:
	in_match = false
	is_paused = false
	sound_engine.play("ui_click", 0.03)
	battle_hud.visible = false
	touch_overlay.visible = false
	menu_overlay.visible = true
	menu_overlay.show_char_select()
	combat_engine.setup_match(_cur_p1_id, _cur_p2_id, CombatEngine.MatchMode.VERSUS_2P)
	rigs[0].menu_preview_mode = true
	rigs[1].menu_preview_mode = true

func _swap_inputs() -> void:
	input_manager.swap_p1_p2_sources()
	sound_engine.play("ui_click", 0.03)
	touch_overlay.configure(input_manager)
	battle_hud.set_pause_visible(is_paused, combat_engine, input_manager)

func _on_controllers_changed(_devices: Array[int]) -> void:
	if in_match:
		input_manager.auto_assign_for_mode(_cur_mode)
		touch_overlay.configure(input_manager)

func _process(delta: float) -> void:
	if _pause_debounce > 0.0:
		_pause_debounce -= delta

	if not in_match:
		# Cinematic slight angled tunnel framing showcasing fighters + emerald exit doors + wet floor reflections!
		_menu_orbit_angle += delta * 0.16
		var sway := sin(_menu_orbit_angle) * 0.75
		camera.position = Vector3(sway, 1.42, 4.35)
		camera.look_at(Vector3(0.0, 1.05, -0.35), Vector3.UP)
		for i in range(2):
			rigs[i].sync_from_state(combat_engine.fighters[i], delta)
		return

	# Pause toggle via Start / Escape
	if _pause_debounce <= 0.0 and input_manager.is_pause_just_pressed():
		_pause_debounce = 0.35
		_toggle_pause()

	if is_paused:
		return

	# Fixed 60Hz fighting-game simulation with cinematic slow-mo scaling!
	var scaled_dt := delta * combat_engine.slowmo_scale
	_fixed_accum = minf(_fixed_accum + scaled_dt, 0.08)

	while _fixed_accum >= CombatEngine.FIXED_DT:
		_fixed_accum -= CombatEngine.FIXED_DT
		var p1_in := input_manager.poll_player(0, CombatEngine.FIXED_DT)
		var p2_in: Dictionary
		if combat_engine.mode == CombatEngine.MatchMode.VS_CPU:
			p2_in = ai_opponent.generate_input(combat_engine, 1)
		elif combat_engine.mode == CombatEngine.MatchMode.PRACTICE:
			# Dummy blocks or stands cleanly in Practice Mode
			p2_in = {"move": Vector2.ZERO, "btn1": false, "btn2": false, "btn3": false, "btn4": false, "throw": false, "power_crush": false, "heat": false, "rage": false, "sidestep_up": false, "sidestep_down": false}
		else:
			p2_in = input_manager.poll_player(1, CombatEngine.FIXED_DT)

		combat_engine.step(p1_in, p2_in)
		_consume_engine_events()

	# Sync 3D fighters, camera, HUD, and touch indicators
	for i in range(2):
		rigs[i].sync_from_state(combat_engine.fighters[i], delta)
	_update_battle_camera(delta)
	battle_hud.sync_engine(combat_engine)
	touch_overlay.update_state_indicators(combat_engine)

	if combat_engine.phase == CombatEngine.RoundPhase.MATCH_END and combat_engine.winner_idx >= 0:
		var w_name: String = combat_engine.fighters[combat_engine.winner_idx]["profile"]["name"]
		battle_hud.set_match_end_visible(true, w_name)

func _consume_engine_events() -> void:
	for ev in combat_engine.pop_events():
		match ev.get("type", ""):
			"sfx":
				sound_engine.play(ev.get("name", "light_hit"))
			"banner":
				battle_hud.show_banner(ev.get("text", ""), ev.get("sub", ""), ev.get("color", Color.WHITE))
			"flash":
				battle_hud.trigger_flash(ev.get("color", Color(1, 1, 1, 0.3)))
			"dust":
				arena.spawn_dust(ev.get("pos", Vector3.ZERO), int(ev.get("count", 5)))
			"hit_shake":
				var pidx: int = int(ev.get("player", 0))
				if pidx >= 0 and pidx < rigs.size():
					rigs[pidx].trigger_hit_shake(float(ev.get("duration", 0.12)))
			"spark":
				var is_h: bool = ev.get("heavy", false)
				var is_e: bool = ev.get("electric", false)
				arena.spawn_hit_vfx(
					ev.get("pos", Vector3.ZERO),
					ev.get("color", Color.YELLOW),
					is_e,
					is_h,
					ev.get("block", false),
					float(ev.get("scale", 1.0))
				)
				if is_h or is_e:
					input_manager.rumble_player(0, 0.45, 0.75, 0.16)
					input_manager.rumble_player(1, 0.45, 0.75, 0.16)

func _update_battle_camera(delta: float) -> void:
	var p1: Vector3 = combat_engine.fighters[0]["pos"]
	var p2: Vector3 = combat_engine.fighters[1]["pos"]
	var mid := (p1 + p2) * 0.5
	arena.track_combat_midpoint(mid)
	var diff := p2 - p1
	var horiz_diff := Vector2(diff.x, diff.z)
	var sep := horiz_diff.length()

	# Perpendicular camera axis so camera stays perpendicular to the fight line even as fighters 3D-sidestep!
	var fight_dir := horiz_diff.normalized() if sep > 0.01 else Vector2(1.0, 0.0)
	var cam_side := Vector3(-fight_dir.y, 0.0, fight_dir.x)
	if cam_side.z < 0.0:
		cam_side = -cam_side

	var target_pos: Vector3
	var look_target: Vector3

	if combat_engine.camera_focus_player >= 0:
		# Dramatic Tekken 8 close-up angle for Heat Burst / Heat Smash / Rage Art!
		var fp: Vector3 = combat_engine.fighters[combat_engine.camera_focus_player]["pos"]
		var side_angle := (cam_side + Vector3(fight_dir.x, 0.0, fight_dir.y) * 0.38).normalized()
		target_pos = fp + side_angle * 2.55 + Vector3(0.0, 1.38, 0.0)
		look_target = fp + Vector3(0.0, 1.18, 0.0)
	else:
		# Closer heroic Tekken 8 framing inside tunnel + impact zoom punch!
		var base_dist := clampf(3.05 + sep * 0.65, 3.6, 5.8)
		var dist := maxf(2.9, base_dist - combat_engine.camera_zoom_punch * 0.85)
		var height := 1.42 + maxf(p1.y, p2.y) * 0.30
		target_pos = Vector3(mid.x, 0.0, mid.z) + cam_side * dist + Vector3(0.0, height, 0.0)
		target_pos.z = clampf(target_pos.z, -4.2, 6.2)
		look_target = Vector3(mid.x, 1.02 + maxf(p1.y, p2.y) * 0.28, mid.z)

	# Impact Screen Shake
	if combat_engine.screen_shake > 0.01:
		var mag := combat_engine.screen_shake * 0.24
		target_pos += Vector3(randf_range(-mag, mag), randf_range(-mag, mag), 0.0)

	camera.position = camera.position.lerp(target_pos, clampf(delta * 10.5, 0.0, 1.0))
	camera.look_at(look_target, Vector3.UP)

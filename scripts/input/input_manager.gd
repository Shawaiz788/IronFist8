class_name InputManager
extends Node

signal controllers_changed(devices: Array[int])

enum ControlSource {
	TOUCH,
	CONTROLLER_0,
	CONTROLLER_1,
	KEYBOARD_P1,
	KEYBOARD_P2,
	CPU
}

var connected_joypads: Array[int] = []
var p1_source: int = ControlSource.TOUCH
var p2_source: int = ControlSource.CPU

# Previous button states per player (0 = P1, 1 = P2) for clean rising-edge detection
var _prev_state: Array[Dictionary] = [{}, {}]
var _prev_y_tap: Array[int] = [0, 0]
var _y_tap_timer: Array[float] = [0.0, 0.0]

# Live virtual touch states (written by BattleHUDView for P1 and/or P2)
var touch_state: Array[Dictionary] = [
	{
		"move": Vector2.ZERO,
		"btn1": false, "btn2": false, "btn3": false, "btn4": false,
		"throw": false, "power_crush": false, "heat": false, "rage": false,
		"sidestep_up": false, "sidestep_down": false
	},
	{
		"move": Vector2.ZERO,
		"btn1": false, "btn2": false, "btn3": false, "btn4": false,
		"throw": false, "power_crush": false, "heat": false, "rage": false,
		"sidestep_up": false, "sidestep_down": false
	}
]

func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	refresh_joypads()

func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	refresh_joypads()

func refresh_joypads() -> void:
	connected_joypads.clear()
	for dev in Input.get_connected_joypads():
		connected_joypads.append(dev)
	controllers_changed.emit(connected_joypads)

func is_mobile_platform() -> bool:
	var os_name := OS.get_name()
	return os_name == "iOS" or os_name == "Android"

func auto_assign_for_mode(match_mode: int) -> void:
	refresh_joypads()
	var n := connected_joypads.size()
	if match_mode == CombatEngine.MatchMode.VERSUS_2P:
		if n >= 2:
			p1_source = ControlSource.CONTROLLER_0
			p2_source = ControlSource.CONTROLLER_1
		elif n == 1:
			p1_source = ControlSource.CONTROLLER_0
			p2_source = ControlSource.TOUCH if is_mobile_platform() else ControlSource.KEYBOARD_P2
		else:
			if is_mobile_platform():
				p1_source = ControlSource.TOUCH
				p2_source = ControlSource.TOUCH
			else:
				p1_source = ControlSource.KEYBOARD_P1
				p2_source = ControlSource.KEYBOARD_P2
	else:
		# VS_CPU or PRACTICE
		if n >= 1:
			p1_source = ControlSource.CONTROLLER_0
		else:
			p1_source = ControlSource.TOUCH if is_mobile_platform() else ControlSource.KEYBOARD_P1
		p2_source = ControlSource.CPU

func swap_p1_p2_sources() -> void:
	var tmp := p1_source
	p1_source = p2_source
	p2_source = tmp

func set_touch_move(player_idx: int, vec: Vector2) -> void:
	touch_state[player_idx]["move"] = vec

func set_touch_button(player_idx: int, key: String, pressed: bool) -> void:
	touch_state[player_idx][key] = pressed

func get_source_label(src: int) -> String:
	match src:
		ControlSource.TOUCH:
			return "ON-SCREEN TOUCH"
		ControlSource.CONTROLLER_0:
			if connected_joypads.size() > 0:
				var n := Input.get_joy_name(connected_joypads[0])
				return "PAD 1 (%s)" % n.substr(0, mini(14, n.length()))
			return "CONTROLLER 1"
		ControlSource.CONTROLLER_1:
			if connected_joypads.size() > 1:
				var n := Input.get_joy_name(connected_joypads[1])
				return "PAD 2 (%s)" % n.substr(0, mini(14, n.length()))
			return "CONTROLLER 2"
		ControlSource.KEYBOARD_P1:
			return "KEYBOARD (WASD)"
		ControlSource.KEYBOARD_P2:
			return "KEYBOARD (ARROWS)"
		ControlSource.CPU:
			return "CPU AI"
	return "NONE"

func needs_touch_controls(player_idx: int) -> bool:
	var src := p1_source if player_idx == 0 else p2_source
	return src == ControlSource.TOUCH

func poll_player(player_idx: int, dt: float) -> Dictionary:
	var src := p1_source if player_idx == 0 else p2_source
	var raw := _read_raw(player_idx, src)
	var prev: Dictionary = _prev_state[player_idx]

	# Track quick up/down tap for 3D Sidestep on stick/dpad/keyboard
	_y_tap_timer[player_idx] = maxf(0.0, _y_tap_timer[player_idx] - dt)
	var y_now := 0
	if raw["move"].y < -0.55:
		y_now = -1
	elif raw["move"].y > 0.55:
		y_now = 1
	var prev_y: int = prev.get("y_dir", 0)
	var ss_up: bool = raw.get("sidestep_up", false) and not prev.get("sidestep_up", false)
	var ss_down: bool = raw.get("sidestep_down", false) and not prev.get("sidestep_down", false)

	# Double-tap up or down (or single tap up on Tekken stick) triggers 3D Sidestep!
	if y_now != 0 and prev_y == 0:
		if y_now == -1:
			# In Tekken, tapping Up sidesteps into the background!
			ss_up = true
		elif y_now == 1 and _prev_y_tap[player_idx] == 1 and _y_tap_timer[player_idx] > 0.0:
			# Double-tap Down sidesteps into the foreground!
			ss_down = true
		_prev_y_tap[player_idx] = y_now
		_y_tap_timer[player_idx] = 0.24

	var result := {
		"move": raw["move"],
		"btn1": raw["btn1"] and not prev.get("btn1", false),
		"btn2": raw["btn2"] and not prev.get("btn2", false),
		"btn3": raw["btn3"] and not prev.get("btn3", false),
		"btn4": raw["btn4"] and not prev.get("btn4", false),
		"throw": raw["throw"] and not prev.get("throw", false),
		"power_crush": raw["power_crush"] and not prev.get("power_crush", false),
		"heat": raw["heat"] and not prev.get("heat", false),
		"rage": raw["rage"] and not prev.get("rage", false),
		"sidestep_up": ss_up,
		"sidestep_down": ss_down
	}

	raw["y_dir"] = y_now
	_prev_state[player_idx] = raw
	return result

func is_pause_just_pressed() -> bool:
	if Input.is_key_pressed(KEY_ESCAPE):
		return true
	for dev in connected_joypads:
		if Input.is_joy_button_pressed(dev, JOY_BUTTON_START):
			return true
	return false

func rumble_player(player_idx: int, weak: float, strong: float, duration: float) -> void:
	var src := p1_source if player_idx == 0 else p2_source
	if src == ControlSource.CONTROLLER_0 and connected_joypads.size() > 0:
		Input.start_joy_vibration(connected_joypads[0], weak, strong, duration)
	elif src == ControlSource.CONTROLLER_1 and connected_joypads.size() > 1:
		Input.start_joy_vibration(connected_joypads[1], weak, strong, duration)
	elif src == ControlSource.TOUCH and is_mobile_platform():
		Input.vibrate_handheld(int(duration * 350.0))

func _read_raw(player_idx: int, src: int) -> Dictionary:
	match src:
		ControlSource.CONTROLLER_0:
			if connected_joypads.size() > 0:
				return _read_joypad(connected_joypads[0])
			return _read_touch(player_idx)
		ControlSource.CONTROLLER_1:
			if connected_joypads.size() > 1:
				return _read_joypad(connected_joypads[1])
			return _read_touch(player_idx)
		ControlSource.TOUCH:
			return _read_touch(player_idx)
		ControlSource.KEYBOARD_P1:
			return _read_keyboard_p1()
		ControlSource.KEYBOARD_P2:
			return _read_keyboard_p2()
		_:
			return _empty_raw()

func _empty_raw() -> Dictionary:
	return {
		"move": Vector2.ZERO,
		"btn1": false, "btn2": false, "btn3": false, "btn4": false,
		"throw": false, "power_crush": false, "heat": false, "rage": false,
		"sidestep_up": false, "sidestep_down": false
	}

func _read_touch(player_idx: int) -> Dictionary:
	return touch_state[player_idx].duplicate()

func _read_joypad(dev: int) -> Dictionary:
	var lx := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
	var ly := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
	if absf(lx) < 0.25:
		lx = 0.0
	if absf(ly) < 0.25:
		ly = 0.0

	if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_LEFT):
		lx = -1.0
	elif Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_RIGHT):
		lx = 1.0
	if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_UP):
		ly = -1.0
	elif Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_DOWN):
		ly = 1.0

	var ry := Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y)
	var lt := Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT)
	var rt := Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT)

	# Standard Tekken 4-limb gamepad layout:
	# Square/X = 1 (LP), Triangle/Y = 2 (RP), Cross/A = 3 (LK), Circle/B = 4 (RK)
	return {
		"move": Vector2(lx, ly),
		"btn1": Input.is_joy_button_pressed(dev, JOY_BUTTON_X),
		"btn2": Input.is_joy_button_pressed(dev, JOY_BUTTON_Y),
		"btn3": Input.is_joy_button_pressed(dev, JOY_BUTTON_A),
		"btn4": Input.is_joy_button_pressed(dev, JOY_BUTTON_B),
		"throw": Input.is_joy_button_pressed(dev, JOY_BUTTON_LEFT_SHOULDER),
		"power_crush": lt > 0.45,
		"heat": Input.is_joy_button_pressed(dev, JOY_BUTTON_RIGHT_SHOULDER),
		"rage": rt > 0.45,
		"sidestep_up": ry < -0.55,
		"sidestep_down": ry > 0.55
	}

func _read_keyboard_p1() -> Dictionary:
	var x := 0.0
	var y := 0.0
	if Input.is_key_pressed(KEY_A):
		x -= 1.0
	if Input.is_key_pressed(KEY_D):
		x += 1.0
	if Input.is_key_pressed(KEY_W):
		y -= 1.0
	if Input.is_key_pressed(KEY_S):
		y += 1.0
	return {
		"move": Vector2(x, y),
		"btn1": Input.is_key_pressed(KEY_U),
		"btn2": Input.is_key_pressed(KEY_I),
		"btn3": Input.is_key_pressed(KEY_J),
		"btn4": Input.is_key_pressed(KEY_K),
		"throw": Input.is_key_pressed(KEY_O),
		"power_crush": Input.is_key_pressed(KEY_L),
		"heat": Input.is_key_pressed(KEY_H),
		"rage": Input.is_key_pressed(KEY_Y),
		"sidestep_up": Input.is_key_pressed(KEY_Q),
		"sidestep_down": Input.is_key_pressed(KEY_E)
	}

func _read_keyboard_p2() -> Dictionary:
	var x := 0.0
	var y := 0.0
	if Input.is_key_pressed(KEY_LEFT):
		x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT):
		x += 1.0
	if Input.is_key_pressed(KEY_UP):
		y -= 1.0
	if Input.is_key_pressed(KEY_DOWN):
		y += 1.0
	return {
		"move": Vector2(x, y),
		"btn1": Input.is_key_pressed(KEY_KP_4),
		"btn2": Input.is_key_pressed(KEY_KP_5),
		"btn3": Input.is_key_pressed(KEY_KP_1),
		"btn4": Input.is_key_pressed(KEY_KP_2),
		"throw": Input.is_key_pressed(KEY_KP_6),
		"power_crush": Input.is_key_pressed(KEY_KP_3),
		"heat": Input.is_key_pressed(KEY_KP_7),
		"rage": Input.is_key_pressed(KEY_KP_8),
		"sidestep_up": Input.is_key_pressed(KEY_KP_9),
		"sidestep_down": Input.is_key_pressed(KEY_KP_0)
	}

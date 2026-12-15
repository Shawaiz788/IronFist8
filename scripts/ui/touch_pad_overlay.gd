class_name TouchPadOverlay
extends Control

var input_manager: InputManager

var _p1_root: Control
var _p2_root: Control
var _stick_touch_id: Array = [-1, -1]
var _stick_base: Array = [null, null]
var _stick_knob: Array = [null, null]
var _heat_btns: Array = [null, null]
var _rage_btns: Array = [null, null]
var _heat_state_cache: Array = [-1, -1]
var _rage_state_cache: Array = [-1, -1]
var _single_player_idx: int = 0
var _dual_mode: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func configure(im: InputManager) -> void:
	input_manager = im
	rebuild_layout()

func rebuild_layout() -> void:
	for c in get_children():
		c.queue_free()
	_stick_touch_id = [-1, -1]
	_stick_base = [null, null]
	_stick_knob = [null, null]
	_heat_btns = [null, null]
	_rage_btns = [null, null]
	_heat_state_cache = [-1, -1]
	_rage_state_cache = [-1, -1]

	if input_manager == null:
		return

	var p1_touch := input_manager.needs_touch_controls(0)
	var p2_touch := input_manager.needs_touch_controls(1)

	if not p1_touch and not p2_touch:
		visible = false
		return

	visible = true
	_dual_mode = p1_touch and p2_touch

	if _dual_mode:
		# Dual-side compact iPad touch layout (P1 left half, P2 right half)
		_p1_root = _build_compact_pad(0, true)
		_p2_root = _build_compact_pad(1, false)
		add_child(_p1_root)
		add_child(_p2_root)
	else:
		# Full ergonomic console-style touch layout for whichever player uses touch!
		_single_player_idx = 0 if p1_touch else 1
		_p1_root = _build_full_pad(_single_player_idx)
		add_child(_p1_root)

func update_state_indicators(engine: CombatEngine) -> void:
	if not visible or engine == null or engine.fighters.size() < 2:
		return
	for idx in range(2):
		var f: Dictionary = engine.fighters[idx]
		var hb: Button = _heat_btns[idx]
		if hb:
			var hs := 2 if f["heat_active"] else (1 if f["heat_available"] else 0)
			if hs != _heat_state_cache[idx]:
				_heat_state_cache[idx] = hs
				if hs == 2:
					hb.text = "SMASH"
					_tint_btn(hb, Color(0.18, 0.82, 1.0, 0.85))
				elif hs == 1:
					hb.text = "HEAT"
					_tint_btn(hb, Color(0.12, 0.52, 0.92, 0.72))
				else:
					hb.text = "HEAT"
					_tint_btn(hb, Color(0.18, 0.2, 0.25, 0.35))
		var rb: Button = _rage_btns[idx]
		if rb:
			var rs := 1 if (f["rage_active"] and not f["rage_art_used"]) else 0
			if rs != _rage_state_cache[idx]:
				_rage_state_cache[idx] = rs
				if rs == 1:
					rb.text = "RAGE!"
					_tint_btn(rb, Color(0.95, 0.14, 0.24, 0.9))
				else:
					rb.text = "RAGE"
					_tint_btn(rb, Color(0.2, 0.16, 0.18, 0.32))

func _build_full_pad(player_idx: int) -> Control:
	var root := Control.new()
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Player badge
	var tag := Label.new()
	tag.text = "TOUCH: P%d" % (player_idx + 1)
	tag.add_theme_font_size_override("font_size", 14)
	tag.modulate = Color(0.75, 0.85, 1.0, 0.75)
	tag.anchor_left = 0.02
	tag.anchor_top = 0.62
	root.add_child(tag)

	# Virtual Analog Stick (Bottom-Left)
	var stick := _make_virtual_stick(player_idx, 165.0)
	stick.anchor_left = 0.03
	stick.anchor_right = 0.03
	stick.anchor_top = 1.0
	stick.anchor_bottom = 1.0
	stick.offset_left = 20.0
	stick.offset_top = -205.0
	stick.offset_right = 185.0
	stick.offset_bottom = -40.0
	root.add_child(stick)

	# 3D Sidestep buttons right beside stick
	var ss_up := _make_action_btn(player_idx, "sidestep_up", "SS ↑", Color(0.2, 0.72, 0.95, 0.58), Vector2(68, 42))
	ss_up.anchor_left = 0.03
	ss_up.anchor_top = 1.0
	ss_up.offset_left = 200.0
	ss_up.offset_top = -175.0
	root.add_child(ss_up)

	var ss_dn := _make_action_btn(player_idx, "sidestep_down", "SS ↓", Color(0.2, 0.72, 0.95, 0.58), Vector2(68, 42))
	ss_dn.anchor_left = 0.03
	ss_dn.anchor_top = 1.0
	ss_dn.offset_left = 200.0
	ss_dn.offset_top = -122.0
	root.add_child(ss_dn)

	# Right Side: Authentic Tekken 4-Button Diamond + Action Strip
	var right_box := Control.new()
	right_box.anchor_left = 1.0
	right_box.anchor_right = 1.0
	right_box.anchor_top = 1.0
	right_box.anchor_bottom = 1.0
	right_box.offset_left = -335.0
	right_box.offset_top = -245.0
	right_box.offset_right = -20.0
	right_box.offset_bottom = -20.0
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right_box)

	# Tekken Diamond: 1 (LP), 2 (RP), 3 (LK), 4 (RK)
	var b1 := _make_action_btn(player_idx, "btn1", "1\nLP", Color(0.25, 0.52, 0.95, 0.72), Vector2(74, 74))
	b1.position = Vector2(96, 62)
	right_box.add_child(b1)

	var b2 := _make_action_btn(player_idx, "btn2", "2\nRP", Color(0.92, 0.68, 0.14, 0.74), Vector2(74, 74))
	b2.position = Vector2(184, 24)
	right_box.add_child(b2)

	var b3 := _make_action_btn(player_idx, "btn3", "3\nLK", Color(0.22, 0.76, 0.45, 0.72), Vector2(74, 74))
	b3.position = Vector2(118, 146)
	right_box.add_child(b3)

	var b4 := _make_action_btn(player_idx, "btn4", "4\nRK", Color(0.92, 0.24, 0.34, 0.74), Vector2(74, 74))
	b4.position = Vector2(206, 108)
	right_box.add_child(b4)

	# Left column of macros: THROW, ARMOR, HEAT, RAGE
	var b_throw := _make_action_btn(player_idx, "throw", "THROW", Color(0.72, 0.32, 0.92, 0.72), Vector2(78, 46))
	b_throw.position = Vector2(0, 26)
	right_box.add_child(b_throw)

	var b_armor := _make_action_btn(player_idx, "power_crush", "ARMOR", Color(0.95, 0.78, 0.18, 0.72), Vector2(78, 46))
	b_armor.position = Vector2(0, 82)
	right_box.add_child(b_armor)

	var b_heat := _make_action_btn(player_idx, "heat", "HEAT", Color(0.14, 0.65, 0.98, 0.75), Vector2(78, 46))
	b_heat.position = Vector2(0, 138)
	right_box.add_child(b_heat)
	_heat_btns[player_idx] = b_heat

	var b_rage := _make_action_btn(player_idx, "rage", "RAGE", Color(0.92, 0.16, 0.25, 0.75), Vector2(78, 44))
	b_rage.position = Vector2(184, -30)
	right_box.add_child(b_rage)
	_rage_btns[player_idx] = b_rage

	return root

func _build_compact_pad(player_idx: int, is_left: bool) -> Control:
	var root := Control.new()
	root.anchor_left = 0.0 if is_left else 0.5
	root.anchor_right = 0.5 if is_left else 1.0
	root.anchor_top = 0.55
	root.anchor_bottom = 1.0
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var stick := _make_virtual_stick(player_idx, 128.0)
	stick.anchor_left = 0.04 if is_left else 0.56
	stick.anchor_top = 0.38
	stick.custom_minimum_size = Vector2(128, 128)
	root.add_child(stick)

	var bx := 185.0 if is_left else 14.0
	var b1 := _make_action_btn(player_idx, "btn1", "1", Color(0.25, 0.52, 0.95, 0.72), Vector2(56, 56))
	b1.position = Vector2(bx, 118)
	root.add_child(b1)

	var b2 := _make_action_btn(player_idx, "btn2", "2", Color(0.92, 0.68, 0.14, 0.74), Vector2(56, 56))
	b2.position = Vector2(bx + 66, 94)
	root.add_child(b2)

	var b3 := _make_action_btn(player_idx, "btn3", "3", Color(0.22, 0.76, 0.45, 0.72), Vector2(56, 56))
	b3.position = Vector2(bx + 8, 184)
	root.add_child(b3)

	var b4 := _make_action_btn(player_idx, "btn4", "4", Color(0.92, 0.24, 0.34, 0.74), Vector2(56, 56))
	b4.position = Vector2(bx + 74, 160)
	root.add_child(b4)

	var b_throw := _make_action_btn(player_idx, "throw", "GRAB", Color(0.72, 0.32, 0.92, 0.72), Vector2(60, 42))
	b_throw.position = Vector2(bx + 138, 102)
	root.add_child(b_throw)

	var b_heat := _make_action_btn(player_idx, "heat", "HEAT", Color(0.14, 0.65, 0.98, 0.75), Vector2(60, 42))
	b_heat.position = Vector2(bx + 138, 152)
	root.add_child(b_heat)
	_heat_btns[player_idx] = b_heat

	var b_rage := _make_action_btn(player_idx, "rage", "RAGE", Color(0.92, 0.16, 0.25, 0.75), Vector2(60, 42))
	b_rage.position = Vector2(bx + 138, 202)
	root.add_child(b_rage)
	_rage_btns[player_idx] = b_rage

	return root

func _make_virtual_stick(player_idx: int, sz: float) -> Panel:
	var base := Panel.new()
	base.custom_minimum_size = Vector2(sz, sz)
	base.size = Vector2(sz, sz)
	base.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.16, 0.48)
	sb.border_color = Color(0.45, 0.72, 1.0, 0.65)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(int(sz * 0.5))
	base.add_theme_stylebox_override("panel", sb)

	var knob := Panel.new()
	var ksz := sz * 0.40
	knob.size = Vector2(ksz, ksz)
	knob.position = Vector2((sz - ksz) * 0.5, (sz - ksz) * 0.5)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ksb := StyleBoxFlat.new()
	ksb.bg_color = Color(0.85, 0.92, 1.0, 0.72)
	ksb.set_corner_radius_all(int(ksz * 0.5))
	knob.add_theme_stylebox_override("panel", ksb)
	base.add_child(knob)

	_stick_base[player_idx] = base
	_stick_knob[player_idx] = knob

	base.gui_input.connect(func(ev: InputEvent) -> void:
		_handle_stick_input(player_idx, ev, base, knob)
	)
	return base

func _handle_stick_input(player_idx: int, ev: InputEvent, base: Control, knob: Control) -> void:
	var center := base.size * 0.5
	var max_r := base.size.x * 0.42

	if ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		if st.pressed and _stick_touch_id[player_idx] == -1:
			_stick_touch_id[player_idx] = st.index
			_update_stick_vec(player_idx, st.position - center, max_r, center, knob)
		elif not st.pressed and st.index == _stick_touch_id[player_idx]:
			_stick_touch_id[player_idx] = -1
			_reset_stick(player_idx, center, knob)
	elif ev is InputEventScreenDrag:
		var sd := ev as InputEventScreenDrag
		if sd.index == _stick_touch_id[player_idx]:
			_update_stick_vec(player_idx, sd.position - center, max_r, center, knob)
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_stick_touch_id[player_idx] = 999
				_update_stick_vec(player_idx, mb.position - center, max_r, center, knob)
			else:
				_stick_touch_id[player_idx] = -1
				_reset_stick(player_idx, center, knob)
	elif ev is InputEventMouseMotion:
		if _stick_touch_id[player_idx] == 999:
			var mm := ev as InputEventMouseMotion
			_update_stick_vec(player_idx, mm.position - center, max_r, center, knob)

func _update_stick_vec(player_idx: int, offset: Vector2, max_r: float, center: Vector2, knob: Control) -> void:
	var clamped := offset.limit_length(max_r)
	knob.position = center + clamped - knob.size * 0.5
	var norm := clamped / maxf(1.0, max_r)
	if norm.length() < 0.2:
		norm = Vector2.ZERO
	if input_manager:
		input_manager.set_touch_move(player_idx, norm)

func _reset_stick(player_idx: int, center: Vector2, knob: Control) -> void:
	knob.position = center - knob.size * 0.5
	if input_manager:
		input_manager.set_touch_move(player_idx, Vector2.ZERO)

func _make_action_btn(player_idx: int, key: String, label: String, col: Color, sz: Vector2) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = sz
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 15 if sz.x >= 70.0 else 13)
	_tint_btn(btn, col)
	btn.button_down.connect(func() -> void:
		if input_manager:
			input_manager.set_touch_button(player_idx, key, true)
	)
	btn.button_up.connect(func() -> void:
		if input_manager:
			input_manager.set_touch_button(player_idx, key, false)
	)
	return btn

func _tint_btn(btn: Button, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = Color(1.0, 1.0, 1.0, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = col.lightened(0.28)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb_p)

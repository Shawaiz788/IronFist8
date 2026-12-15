class_name MenuOverlay
extends Control

signal start_match_requested(p1_id: String, p2_id: String, mode: int, ai_diff: int)
signal preview_changed(p1_id: String, p2_id: String)

var input_manager: InputManager
var roster: Array[Dictionary] = []

var selected_mode: int = CombatEngine.MatchMode.VERSUS_2P
var selected_diff: int = AIOpponent.Difficulty.WARRIOR
var p1_idx: int = 0
var p2_idx: int = 1

var _mode_btns: Array[Button] = []
var _diff_btn: Button
var _ctrl_lbl: Label
var _p1_info: Label
var _p2_info: Label
var _p1_cards: Array[Button] = []
var _p2_cards: Array[Button] = []
var _nav_cooldown: float = 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	roster = CharacterRoster.get_all()
	_build_ui()

func bind_input_manager(im: InputManager) -> void:
	input_manager = im
	input_manager.controllers_changed.connect(func(_d: Array[int]) -> void:
		input_manager.auto_assign_for_mode(selected_mode)
		_refresh_labels()
	)
	input_manager.auto_assign_for_mode(selected_mode)
	_refresh_labels()

func _process(delta: float) -> void:
	if not visible or input_manager == null:
		return
	if _nav_cooldown > 0.0:
		_nav_cooldown -= delta
		return

	# Allow players to select characters & launch match directly with Bluetooth Controllers!
	var pads := input_manager.connected_joypads
	if pads.size() >= 1:
		var d0 := pads[0]
		var lx := Input.get_joy_axis(d0, JOY_AXIS_LEFT_X)
		if Input.is_joy_button_pressed(d0, JOY_BUTTON_DPAD_RIGHT) or lx > 0.65:
			p1_idx = (p1_idx + 1) % roster.size()
			_nav_cooldown = 0.22
			_refresh_labels()
			preview_changed.emit(roster[p1_idx]["id"], roster[p2_idx]["id"])
		elif Input.is_joy_button_pressed(d0, JOY_BUTTON_DPAD_LEFT) or lx < -0.65:
			p1_idx = (p1_idx - 1 + roster.size()) % roster.size()
			_nav_cooldown = 0.22
			_refresh_labels()
			preview_changed.emit(roster[p1_idx]["id"], roster[p2_idx]["id"])
		elif Input.is_joy_button_pressed(d0, JOY_BUTTON_START) or Input.is_joy_button_pressed(d0, JOY_BUTTON_A):
			_nav_cooldown = 0.4
			_launch()
			return

	if pads.size() >= 2:
		var d1 := pads[1]
		var lx2 := Input.get_joy_axis(d1, JOY_AXIS_LEFT_X)
		if Input.is_joy_button_pressed(d1, JOY_BUTTON_DPAD_RIGHT) or lx2 > 0.65:
			p2_idx = (p2_idx + 1) % roster.size()
			_nav_cooldown = 0.22
			_refresh_labels()
			preview_changed.emit(roster[p1_idx]["id"], roster[p2_idx]["id"])
		elif Input.is_joy_button_pressed(d1, JOY_BUTTON_DPAD_LEFT) or lx2 < -0.65:
			p2_idx = (p2_idx - 1 + roster.size()) % roster.size()
			_nav_cooldown = 0.22
			_refresh_labels()
			preview_changed.emit(roster[p1_idx]["id"], roster[p2_idx]["id"])

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.04, 0.07, 0.62)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	# Title Header
	var title := Label.new()
	title.text = "IRON FIST 8"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.modulate = Color(1.0, 0.28, 0.42)
	root.add_child(title)

	var sub := Label.new()
	sub.text = "3D MARTIAL ARTS FIGHTER  •  NEO-SHIBUYA ROOFTOP ARENA  •  HEAT • RAGE ART • TORNADO • 3D SIDESTEP"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.modulate = Color(0.75, 0.85, 1.0)
	root.add_child(sub)

	# Mode Bar
	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 12)
	root.add_child(mode_row)

	var mode_defs := [
		{"label": "2P LOCAL VERSUS", "mode": CombatEngine.MatchMode.VERSUS_2P},
		{"label": "1P VS CPU", "mode": CombatEngine.MatchMode.VS_CPU},
		{"label": "PRACTICE / FRAME DATA", "mode": CombatEngine.MatchMode.PRACTICE}
	]
	for md in mode_defs:
		var b := Button.new()
		b.text = md["label"]
		b.custom_minimum_size = Vector2(205, 42)
		var mode_val: int = md["mode"]
		b.pressed.connect(func() -> void:
			selected_mode = mode_val
			if input_manager:
				input_manager.auto_assign_for_mode(selected_mode)
			_refresh_labels()
		)
		mode_row.add_child(b)
		_mode_btns.append(b)

	_diff_btn = Button.new()
	_diff_btn.text = "CPU: WARRIOR"
	_diff_btn.custom_minimum_size = Vector2(155, 42)
	_diff_btn.pressed.connect(func() -> void:
		selected_diff = (selected_diff + 1) % 3
		_refresh_labels()
	)
	mode_row.add_child(_diff_btn)

	# Live Controller Assignment Bar
	var ctrl_panel := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.07, 0.09, 0.15, 0.88)
	csb.border_color = Color(0.22, 0.72, 1.0, 0.6)
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(10)
	csb.set_content_margin_all(10)
	ctrl_panel.add_theme_stylebox_override("panel", csb)
	root.add_child(ctrl_panel)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl_row.add_theme_constant_override("separation", 16)
	ctrl_panel.add_child(ctrl_row)

	_ctrl_lbl = Label.new()
	_ctrl_lbl.add_theme_font_size_override("font_size", 15)
	_ctrl_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_row.add_child(_ctrl_lbl)

	var swap_btn := Button.new()
	swap_btn.text = "SWAP P1 ↔ P2"
	swap_btn.custom_minimum_size = Vector2(140, 34)
	swap_btn.pressed.connect(func() -> void:
		if input_manager:
			input_manager.swap_p1_p2_sources()
			_refresh_labels()
	)
	ctrl_row.add_child(swap_btn)

	var touch_p2_btn := Button.new()
	touch_p2_btn.text = "P2: TOUCH"
	touch_p2_btn.custom_minimum_size = Vector2(115, 34)
	touch_p2_btn.pressed.connect(func() -> void:
		if input_manager:
			input_manager.p2_source = InputManager.ControlSource.TOUCH
			_refresh_labels()
	)
	ctrl_row.add_child(touch_p2_btn)

	# Character Select Split (P1 Left | P2 Right)
	var sel_row := HBoxContainer.new()
	sel_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sel_row.add_theme_constant_override("separation", 20)
	root.add_child(sel_row)

	sel_row.add_child(_build_player_select_box(0))
	sel_row.add_child(_build_player_select_box(1))

	# Start Battle Button
	var start_row := HBoxContainer.new()
	start_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(start_row)

	var start_btn := Button.new()
	start_btn.text = "GET READY FOR THE NEXT BATTLE  —  FIGHT!"
	start_btn.custom_minimum_size = Vector2(460, 56)
	start_btn.add_theme_font_size_override("font_size", 20)
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.92, 0.16, 0.30)
	ssb.border_color = Color(1.0, 0.85, 0.3)
	ssb.set_border_width_all(2)
	ssb.set_corner_radius_all(12)
	start_btn.add_theme_stylebox_override("normal", ssb)
	var ssb_h := ssb.duplicate() as StyleBoxFlat
	ssb_h.bg_color = Color(1.0, 0.24, 0.38)
	start_btn.add_theme_stylebox_override("hover", ssb_h)
	start_btn.pressed.connect(_launch)
	start_row.add_child(start_btn)

func _build_player_select_box(player_idx: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.13, 0.84)
	sb.border_color = Color(0.25, 0.72, 1.0, 0.7) if player_idx == 0 else Color(1.0, 0.28, 0.42, 0.7)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "PLAYER 1 FIGHTER" if player_idx == 0 else "PLAYER 2 / CPU FIGHTER"
	hdr.add_theme_font_size_override("font_size", 18)
	hdr.modulate = Color(0.35, 0.82, 1.0) if player_idx == 0 else Color(1.0, 0.42, 0.5)
	vb.add_child(hdr)

	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 8)
	vb.add_child(grid)

	for i in range(roster.size()):
		var ch: Dictionary = roster[i]
		var btn := Button.new()
		btn.text = "%s\n%s" % [ch["name"], ch["subtitle"]]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 66)
		var ci := i
		btn.pressed.connect(func() -> void:
			if player_idx == 0:
				p1_idx = ci
			else:
				p2_idx = ci
			_refresh_labels()
			preview_changed.emit(roster[p1_idx]["id"], roster[p2_idx]["id"])
		)
		grid.add_child(btn)
		if player_idx == 0:
			_p1_cards.append(btn)
		else:
			_p2_cards.append(btn)

	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 14)
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(info)
	if player_idx == 0:
		_p1_info = info
	else:
		_p2_info = info

	return panel

func _refresh_labels() -> void:
	if _diff_btn == null or roster.is_empty():
		return
	for i in range(_mode_btns.size()):
		var active := (i == selected_mode)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.9, 0.2, 0.34) if active else Color(0.14, 0.17, 0.25)
		sb.set_corner_radius_all(8)
		_mode_btns[i].add_theme_stylebox_override("normal", sb)

	_diff_btn.visible = selected_mode == CombatEngine.MatchMode.VS_CPU
	var diff_names := ["BEGINNER", "WARRIOR", "TEKKEN GOD"]
	_diff_btn.text = "CPU: %s" % diff_names[selected_diff]

	if input_manager:
		_ctrl_lbl.text = "CONTROLLERS DETECTED: %d   |   P1: %s   |   P2: %s" % [
			input_manager.connected_joypads.size(),
			input_manager.get_source_label(input_manager.p1_source),
			input_manager.get_source_label(input_manager.p2_source)
		]

	for i in range(roster.size()):
		_style_card(_p1_cards[i], roster[i]["accent"], i == p1_idx)
		_style_card(_p2_cards[i], roster[i]["accent"], i == p2_idx)

	_p1_info.text = _format_fighter_info(roster[p1_idx])
	_p2_info.text = _format_fighter_info(roster[p2_idx])

func _style_card(btn: Button, accent: Color, selected: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.92) if selected else Color(0.11, 0.13, 0.19, 0.85)
	sb.border_color = accent if selected else Color(0.28, 0.32, 0.42)
	sb.set_border_width_all(3 if selected else 1)
	sb.set_corner_radius_all(10)
	btn.add_theme_stylebox_override("normal", sb)

func _format_fighter_info(ch: Dictionary) -> String:
	var st: Dictionary = ch["stats"]
	var txt := "%s — %s\nArchetype: %s\nPWR %d  |  SPD %d  |  RNG %d  |  GRP %d\n\nSignature Techniques:\n" % [
		ch["name"], ch["style"], ch["inspired_by"],
		st["power"], st["speed"], st["range"], st["grappling"]
	]
	for k in range(mini(3, ch["key_moves"].size())):
		txt += "• %s\n" % ch["key_moves"][k]
	return txt

func _launch() -> void:
	start_match_requested.emit(roster[p1_idx]["id"], roster[p2_idx]["id"], selected_mode, selected_diff)

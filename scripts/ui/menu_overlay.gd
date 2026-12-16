class_name MenuOverlay
extends Control

signal start_match_requested(p1_id: String, p2_id: String, mode: int, ai_diff: int)
signal preview_changed(p1_id: String, p2_id: String, changed_player: int)

enum Screen {
	MAIN_MENU,
	CHAR_SELECT
}

var input_manager: InputManager
var roster: Array[Dictionary] = []

var screen: int = Screen.MAIN_MENU
var selected_mode: int = CombatEngine.MatchMode.VERSUS_2P
var selected_diff: int = AIOpponent.Difficulty.WARRIOR
var p1_idx: int = 0
var p2_idx: int = 1
var active_picker: int = 0 # 0 = picking P1, 1 = picking P2

var _main_root: Control
var _select_root: Control

# Main Menu
var _diff_pill_btn: Button
var _main_ctrl_lbl: Label

# Character Select
var _sel_mode_lbl: Label
var _sel_ctrl_lbl: Label
var _picker_p1_btn: Button
var _picker_p2_btn: Button
var _p1_name_lbl: Label
var _p1_style_lbl: Label
var _p1_moves_lbl: Label
var _p1_stat_bars: Array = []
var _p2_name_lbl: Label
var _p2_style_lbl: Label
var _p2_moves_lbl: Label
var _p2_stat_bars: Array = []
var _roster_cards: Array[Button] = []
var _nav_cooldown: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	roster = CharacterRoster.get_all()
	_build_main_menu()
	_build_char_select()
	_set_screen(Screen.MAIN_MENU)

func _fill_parent(ctrl: Control) -> void:
	ctrl.anchor_left = 0.0
	ctrl.anchor_top = 0.0
	ctrl.anchor_right = 1.0
	ctrl.anchor_bottom = 1.0
	ctrl.offset_left = 0.0
	ctrl.offset_top = 0.0
	ctrl.offset_right = 0.0
	ctrl.offset_bottom = 0.0

func bind_input_manager(im: InputManager) -> void:
	input_manager = im
	input_manager.controllers_changed.connect(func(_d: Array[int]) -> void:
		input_manager.auto_assign_for_mode(selected_mode)
		_refresh_ui()
	)
	input_manager.auto_assign_for_mode(selected_mode)
	_refresh_ui()

func show_char_select() -> void:
	_set_screen(Screen.CHAR_SELECT)

func _set_screen(s: int) -> void:
	screen = s
	if _main_root:
		_main_root.visible = (s == Screen.MAIN_MENU)
	if _select_root:
		_select_root.visible = (s == Screen.CHAR_SELECT)
	_refresh_ui()

func _process(delta: float) -> void:
	if not visible or input_manager == null:
		return
	if _nav_cooldown > 0.0:
		_nav_cooldown -= delta
		return

	# Keyboard quick launch / back on Windows
	if screen == Screen.CHAR_SELECT:
		if Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE):
			_nav_cooldown = 0.4
			_launch()
			return
		elif Input.is_key_pressed(KEY_ESCAPE):
			_nav_cooldown = 0.35
			_set_screen(Screen.MAIN_MENU)
			return

	var pads := input_manager.connected_joypads
	if screen == Screen.MAIN_MENU:
		if pads.size() >= 1:
			var d0 := pads[0]
			if Input.is_joy_button_pressed(d0, JOY_BUTTON_A) or Input.is_joy_button_pressed(d0, JOY_BUTTON_START):
				_nav_cooldown = 0.35
				_enter_mode(selected_mode)
		return

	if pads.size() >= 1:
		var d0 := pads[0]
		var lx := Input.get_joy_axis(d0, JOY_AXIS_LEFT_X)
		if Input.is_joy_button_pressed(d0, JOY_BUTTON_DPAD_RIGHT) or lx > 0.65:
			p1_idx = (p1_idx + 1) % roster.size()
			_nav_cooldown = 0.22
			_refresh_ui()
			preview_changed.emit(roster[p1_idx]["id"], roster[p2_idx]["id"], 0)
		elif Input.is_joy_button_pressed(d0, JOY_BUTTON_DPAD_LEFT) or lx < -0.65:
			p1_idx = (p1_idx - 1 + roster.size()) % roster.size()
			_nav_cooldown = 0.22
			_refresh_ui()
			preview_changed.emit(roster[p1_idx]["id"], roster[p2_idx]["id"], 0)
		elif Input.is_joy_button_pressed(d0, JOY_BUTTON_START) or Input.is_joy_button_pressed(d0, JOY_BUTTON_A):
			_nav_cooldown = 0.4
			_launch()
			return
		elif Input.is_joy_button_pressed(d0, JOY_BUTTON_B):
			_nav_cooldown = 0.35
			_set_screen(Screen.MAIN_MENU)
			return

	if pads.size() >= 2:
		var d1 := pads[1]
		var lx2 := Input.get_joy_axis(d1, JOY_AXIS_LEFT_X)
		if Input.is_joy_button_pressed(d1, JOY_BUTTON_DPAD_RIGHT) or lx2 > 0.65:
			p2_idx = (p2_idx + 1) % roster.size()
			_nav_cooldown = 0.22
			_refresh_ui()
			preview_changed.emit(roster[p1_idx]["id"], roster[p2_idx]["id"], 1)
		elif Input.is_joy_button_pressed(d1, JOY_BUTTON_DPAD_LEFT) or lx2 < -0.65:
			p2_idx = (p2_idx - 1 + roster.size()) % roster.size()
			_nav_cooldown = 0.22
			_refresh_ui()
			preview_changed.emit(roster[p1_idx]["id"], roster[p2_idx]["id"], 1)

# ==============================================================================
# SCREEN 1: CENTERED TEKKEN 8 MAIN MENU
# ==============================================================================
func _build_main_menu() -> void:
	_main_root = Control.new()
	add_child(_main_root)
	_fill_parent(_main_root)

	var shade := ColorRect.new()
	_main_root.add_child(shade)
	_fill_parent(shade)
	shade.color = Color(0.02, 0.03, 0.06, 0.50)

	var center := CenterContainer.new()
	_main_root.add_child(center)
	_fill_parent(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.05, 0.06, 0.11, 0.88),
		Color(1.0, 0.20, 0.34, 0.90),
		2, 14, 34, 28
	))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = "IRON FIST 8"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(title, 54, Color(1.0, 0.96, 0.92), true, true)
	vb.add_child(title)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 4)
	divider.color = Color(1.0, 0.18, 0.34)
	vb.add_child(divider)

	var sub := Label.new()
	sub.text = "THE KING OF IRON FIST  •  VERONA UNDERPASS ARENA"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(sub, 14, Color(0.55, 0.85, 1.0), false, true)
	vb.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vb.add_child(spacer)

	var b_vs := Button.new()
	b_vs.text = "LOCAL VERSUS  —  2P BATTLE"
	b_vs.custom_minimum_size = Vector2(460, 56)
	UITheme.style_button(b_vs, Color(0.76, 0.12, 0.24, 0.95), Color(1.0, 0.78, 0.24), 20, true, 2)
	b_vs.pressed.connect(func() -> void: _enter_mode(CombatEngine.MatchMode.VERSUS_2P))
	vb.add_child(b_vs)

	var cpu_row := HBoxContainer.new()
	cpu_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cpu_row.add_theme_constant_override("separation", 10)
	vb.add_child(cpu_row)

	var b_cpu := Button.new()
	b_cpu.text = "ARCADE  —  1P VS CPU"
	b_cpu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_cpu.custom_minimum_size = Vector2(0, 52)
	UITheme.style_button(b_cpu, Color(0.11, 0.15, 0.24, 0.95), Color(0.24, 0.76, 1.0), 18, true, 2)
	b_cpu.pressed.connect(func() -> void: _enter_mode(CombatEngine.MatchMode.VS_CPU))
	cpu_row.add_child(b_cpu)

	_diff_pill_btn = Button.new()
	_diff_pill_btn.text = "CPU: WARRIOR"
	_diff_pill_btn.custom_minimum_size = Vector2(155, 52)
	UITheme.style_button(_diff_pill_btn, Color(0.16, 0.13, 0.24, 0.95), Color(1.0, 0.76, 0.18), 15, false, 2)
	_diff_pill_btn.pressed.connect(func() -> void:
		selected_diff = (selected_diff + 1) % 3
		_refresh_ui()
	)
	cpu_row.add_child(_diff_pill_btn)

	var b_prac := Button.new()
	b_prac.text = "PRACTICE  —  COMBOS & FRAME DATA"
	b_prac.custom_minimum_size = Vector2(460, 52)
	UITheme.style_button(b_prac, Color(0.10, 0.13, 0.20, 0.95), Color(0.45, 0.56, 0.74), 18, true, 2)
	b_prac.pressed.connect(func() -> void: _enter_mode(CombatEngine.MatchMode.PRACTICE))
	vb.add_child(b_prac)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 4)
	vb.add_child(spacer2)

	_main_ctrl_lbl = Label.new()
	_main_ctrl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(_main_ctrl_lbl, 13, Color(0.76, 0.84, 0.96), false, false)
	vb.add_child(_main_ctrl_lbl)

func _enter_mode(m: int) -> void:
	selected_mode = m
	if input_manager:
		input_manager.auto_assign_for_mode(selected_mode)
	active_picker = 0
	_set_screen(Screen.CHAR_SELECT)

# ==============================================================================
# SCREEN 2: TEKKEN 8 OPEN-STAGE CHARACTER SELECT (ZERO-OVERLAP 3-ROW VBOX!)
# ==============================================================================
func _build_char_select() -> void:
	_select_root = Control.new()
	add_child(_select_root)
	_fill_parent(_select_root)
	_select_root.visible = false

	var layout := VBoxContainer.new()
	_select_root.add_child(layout)
	_fill_parent(layout)
	layout.add_theme_constant_override("separation", 0)

	# ROW 1: TOP HEADER BAR
	var top_bar := PanelContainer.new()
	top_bar.custom_minimum_size = Vector2(0, 58)
	top_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.04, 0.05, 0.09, 0.90),
		Color(1.0, 0.22, 0.36, 0.75),
		0, 0, 18, 8
	))
	layout.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_h.alignment = BoxContainer.ALIGNMENT_CENTER
	top_h.add_theme_constant_override("separation", 12)
	top_bar.add_child(top_h)

	var back_btn := Button.new()
	back_btn.text = "← MENU"
	back_btn.custom_minimum_size = Vector2(105, 36)
	UITheme.style_button(back_btn, Color(0.14, 0.16, 0.24), Color(0.45, 0.55, 0.72), 14, false, 1)
	back_btn.pressed.connect(func() -> void: _set_screen(Screen.MAIN_MENU))
	top_h.add_child(back_btn)

	_sel_mode_lbl = Label.new()
	_sel_mode_lbl.text = "CHARACTER SELECT  —  LOCAL VERSUS"
	_sel_mode_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sel_mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_label(_sel_mode_lbl, 22, Color(1.0, 0.95, 0.90), true, true)
	top_h.add_child(_sel_mode_lbl)

	var swap_btn := Button.new()
	swap_btn.text = "SWAP P1 ↔ P2"
	swap_btn.custom_minimum_size = Vector2(135, 36)
	UITheme.style_button(swap_btn, Color(0.12, 0.18, 0.28), Color(0.24, 0.78, 1.0), 13, false, 1)
	swap_btn.pressed.connect(func() -> void:
		if input_manager:
			input_manager.swap_p1_p2_sources()
			_refresh_ui()
	)
	top_h.add_child(swap_btn)

	var p2_touch_btn := Button.new()
	p2_touch_btn.text = "P2: TOUCH"
	p2_touch_btn.custom_minimum_size = Vector2(105, 36)
	UITheme.style_button(p2_touch_btn, Color(0.18, 0.12, 0.22), Color(1.0, 0.35, 0.50), 13, false, 1)
	p2_touch_btn.pressed.connect(func() -> void:
		if input_manager:
			input_manager.p2_source = InputManager.ControlSource.TOUCH
			_refresh_ui()
	)
	top_h.add_child(p2_touch_btn)

	# ROW 2: MIDDLE OPEN 3D SHOWCASE (P1 Left Card | Open Center 3D Stage | P2 Right Card)
	var mid_margin := MarginContainer.new()
	mid_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_margin.add_theme_constant_override("margin_left", 18)
	mid_margin.add_theme_constant_override("margin_right", 18)
	mid_margin.add_theme_constant_override("margin_top", 12)
	mid_margin.add_theme_constant_override("margin_bottom", 12)
	mid_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(mid_margin)

	var mid_h := HBoxContainer.new()
	mid_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_margin.add_child(mid_h)

	var p1_card := _build_side_card(0)
	p1_card.custom_minimum_size = Vector2(275, 0)
	p1_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid_h.add_child(p1_card)

	var open_center := Control.new()
	open_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_h.add_child(open_center)

	var p2_card := _build_side_card(1)
	p2_card.custom_minimum_size = Vector2(275, 0)
	p2_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid_h.add_child(p2_card)

	# ROW 3: BOTTOM CENTERED ROSTER STRIP + BIG FIGHT BUTTON
	var bot_panel := PanelContainer.new()
	bot_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.03, 0.04, 0.08, 0.90),
		Color(0.25, 0.65, 0.95, 0.55),
		1, 0, 20, 12
	))
	layout.add_child(bot_panel)

	var bot_v := VBoxContainer.new()
	bot_v.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_v.add_theme_constant_override("separation", 8)
	bot_panel.add_child(bot_v)

	# Picker toggle + controller info
	var pick_row := HBoxContainer.new()
	pick_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pick_row.add_theme_constant_override("separation", 12)
	bot_v.add_child(pick_row)

	_picker_p1_btn = Button.new()
	_picker_p1_btn.text = "PICKING: P1"
	_picker_p1_btn.custom_minimum_size = Vector2(140, 30)
	_picker_p1_btn.pressed.connect(func() -> void:
		active_picker = 0
		_refresh_ui()
	)
	pick_row.add_child(_picker_p1_btn)

	_picker_p2_btn = Button.new()
	_picker_p2_btn.text = "PICKING: P2"
	_picker_p2_btn.custom_minimum_size = Vector2(140, 30)
	_picker_p2_btn.pressed.connect(func() -> void:
		active_picker = 1
		_refresh_ui()
	)
	pick_row.add_child(_picker_p2_btn)

	_sel_ctrl_lbl = Label.new()
	UITheme.apply_label(_sel_ctrl_lbl, 13, Color(0.75, 0.86, 1.0), false, false)
	pick_row.add_child(_sel_ctrl_lbl)

	# Centered 4-Fighter Roster Strip
	var roster_row := HBoxContainer.new()
	roster_row.alignment = BoxContainer.ALIGNMENT_CENTER
	roster_row.add_theme_constant_override("separation", 12)
	bot_v.add_child(roster_row)

	for i in range(roster.size()):
		var ch: Dictionary = roster[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 68)
		btn.text = "%s\n%s" % [ch["name"], ch["subtitle"]]
		var ci := i
		btn.pressed.connect(func() -> void:
			if active_picker == 0:
				p1_idx = ci
			else:
				p2_idx = ci
			_refresh_ui()
			preview_changed.emit(roster[p1_idx]["id"], roster[p2_idx]["id"], active_picker)
		)
		roster_row.add_child(btn)
		_roster_cards.append(btn)

	# Big Centered FIGHT! Button
	var fight_row := HBoxContainer.new()
	fight_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_v.add_child(fight_row)

	var fight_btn := Button.new()
	fight_btn.text = "GET READY FOR THE NEXT BATTLE  —  FIGHT!"
	fight_btn.custom_minimum_size = Vector2(500, 48)
	UITheme.style_button(fight_btn, Color(0.86, 0.14, 0.28), Color(1.0, 0.82, 0.24), 19, true, 2)
	fight_btn.pressed.connect(_launch)
	fight_row.add_child(fight_btn)

func _build_side_card(player_idx: int) -> PanelContainer:
	var col_border := Color(0.22, 0.80, 1.0, 0.88) if player_idx == 0 else Color(1.0, 0.24, 0.38, 0.88)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.05, 0.06, 0.11, 0.82), col_border, 2, 12, 14, 12
	))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	var tag := Label.new()
	tag.text = "PLAYER 1" if player_idx == 0 else "PLAYER 2 / CPU"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if player_idx == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	UITheme.apply_label(tag, 12, col_border, false, false)
	vb.add_child(tag)

	var name_lbl := Label.new()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if player_idx == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	UITheme.apply_label(name_lbl, 30, Color.WHITE, true, true)
	vb.add_child(name_lbl)

	var style_lbl := Label.new()
	style_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if player_idx == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	UITheme.apply_label(style_lbl, 13, Color(0.82, 0.88, 0.98), false, false)
	vb.add_child(style_lbl)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = col_border
	vb.add_child(sep)

	var stat_names := ["POWER", "SPEED", "RANGE", "GRAPPLE"]
	var bars := []
	for sn in stat_names:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		vb.add_child(r)
		var sl := Label.new()
		sl.text = sn
		sl.custom_minimum_size = Vector2(68, 0)
		UITheme.apply_label(sl, 11, Color(0.75, 0.82, 0.92), false, false)
		r.add_child(sl)

		var pb := ProgressBar.new()
		pb.max_value = 100.0
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 11)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = Color(0.12, 0.14, 0.20)
		bg_sb.set_corner_radius_all(3)
		var fl_sb := StyleBoxFlat.new()
		fl_sb.bg_color = col_border
		fl_sb.set_corner_radius_all(3)
		pb.add_theme_stylebox_override("background", bg_sb)
		pb.add_theme_stylebox_override("fill", fl_sb)
		r.add_child(pb)
		bars.append(pb)

	var moves_lbl := Label.new()
	moves_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.apply_label(moves_lbl, 11, Color(0.86, 0.90, 0.96), false, false)
	vb.add_child(moves_lbl)

	if player_idx == 0:
		_p1_name_lbl = name_lbl
		_p1_style_lbl = style_lbl
		_p1_stat_bars = bars
		_p1_moves_lbl = moves_lbl
	else:
		_p2_name_lbl = name_lbl
		_p2_style_lbl = style_lbl
		_p2_stat_bars = bars
		_p2_moves_lbl = moves_lbl

	return panel

func _refresh_ui() -> void:
	if _diff_pill_btn == null or roster.is_empty():
		return

	var diff_names := ["BEGINNER", "WARRIOR", "TEKKEN GOD"]
	_diff_pill_btn.text = "CPU: %s" % diff_names[selected_diff]

	var ctrl_text := ""
	if input_manager:
		ctrl_text = "PADS: %d  •  P1: %s  •  P2: %s" % [
			input_manager.connected_joypads.size(),
			input_manager.get_source_label(input_manager.p1_source),
			input_manager.get_source_label(input_manager.p2_source)
		]
	_main_ctrl_lbl.text = ctrl_text
	if _sel_ctrl_lbl:
		_sel_ctrl_lbl.text = ctrl_text

	var mode_names := ["LOCAL VERSUS (2P)", "ARCADE (1P VS CPU)", "PRACTICE MODE"]
	if _sel_mode_lbl:
		_sel_mode_lbl.text = "CHARACTER SELECT  —  %s" % mode_names[selected_mode]

	if _picker_p1_btn and _picker_p2_btn:
		UITheme.style_button(
			_picker_p1_btn,
			Color(0.12, 0.42, 0.65) if active_picker == 0 else Color(0.10, 0.12, 0.18),
			Color(0.24, 0.85, 1.0) if active_picker == 0 else Color(0.32, 0.38, 0.48),
			13, false, 2 if active_picker == 0 else 1
		)
		UITheme.style_button(
			_picker_p2_btn,
			Color(0.65, 0.12, 0.24) if active_picker == 1 else Color(0.10, 0.12, 0.18),
			Color(1.0, 0.26, 0.40) if active_picker == 1 else Color(0.32, 0.38, 0.48),
			13, false, 2 if active_picker == 1 else 1
		)

	for i in range(roster.size()):
		if i >= _roster_cards.size():
			break
		var ch: Dictionary = roster[i]
		var is_p1 := (i == p1_idx)
		var is_p2 := (i == p2_idx)
		var tag := ""
		if is_p1 and is_p2:
			tag = " [P1/P2]"
		elif is_p1:
			tag = " [P1]"
		elif is_p2:
			tag = " [P2]"
		_roster_cards[i].text = "%s%s\n%s" % [ch["name"], tag, ch["subtitle"]]
		var accent: Color = ch["accent"]
		var border := Color(0.24, 0.85, 1.0) if is_p1 else (Color(1.0, 0.24, 0.38) if is_p2 else Color(0.28, 0.32, 0.42))
		var bg := Color(accent.r * 0.38, accent.g * 0.38, accent.b * 0.38, 0.94) if (is_p1 or is_p2) else Color(0.09, 0.11, 0.17, 0.90)
		UITheme.style_button(_roster_cards[i], bg, border, 15, false, 3 if (is_p1 or is_p2) else 1)

	_update_side_card(roster[p1_idx], _p1_name_lbl, _p1_style_lbl, _p1_stat_bars, _p1_moves_lbl)
	_update_side_card(roster[p2_idx], _p2_name_lbl, _p2_style_lbl, _p2_stat_bars, _p2_moves_lbl)

func _update_side_card(ch: Dictionary, name_l: Label, style_l: Label, bars: Array, moves_l: Label) -> void:
	if name_l == null:
		return
	name_l.text = ch["name"]
	style_l.text = "%s\n%s" % [ch["style"], ch["inspired_by"]]
	var st: Dictionary = ch["stats"]
	var vals := [float(st["power"]), float(st["speed"]), float(st["range"]), float(st["grappling"])]
	for i in range(mini(bars.size(), vals.size())):
		(bars[i] as ProgressBar).value = vals[i]
	var txt := "SIGNATURE MOVES:\n"
	for k in range(mini(3, ch["key_moves"].size())):
		txt += "• %s\n" % ch["key_moves"][k]
	moves_l.text = txt

func _launch() -> void:
	start_match_requested.emit(roster[p1_idx]["id"], roster[p2_idx]["id"], selected_mode, selected_diff)

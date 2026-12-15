class_name BattleHUD
extends Control

signal pause_requested
signal rematch_requested
signal char_select_requested
signal swap_controllers_requested

var _p1_name: Label
var _p2_name: Label
var _p1_recov_bar: ProgressBar
var _p1_hp_bar: ProgressBar
var _p2_recov_bar: ProgressBar
var _p2_hp_bar: ProgressBar
var _p1_heat_bar: ProgressBar
var _p2_heat_bar: ProgressBar
var _p1_hp_fill: StyleBoxFlat
var _p2_hp_fill: StyleBoxFlat
var _p1_heat_fill: StyleBoxFlat
var _p2_heat_fill: StyleBoxFlat
var _p1_pips: Array[ColorRect] = []
var _p2_pips: Array[ColorRect] = []
var _timer_lbl: Label
var _p1_combo_lbl: Label
var _p2_combo_lbl: Label
var _p1_callout_lbl: Label
var _p2_callout_lbl: Label
var _frame_data_lbl: Label

var _banner_box: PanelContainer
var _banner_main: Label
var _banner_sub: Label
var _banner_timer: float = 0.0

var _flash_rect: ColorRect
var _flash_alpha: float = 0.0

var _pause_panel: Control
var _move_list_text: RichTextLabel
var _ctrl_status_lbl: Label
var _match_end_panel: Control
var _match_end_title: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_build_pause_menu()
	_build_match_end_menu()

func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_box.visible = false
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.1)
		_flash_rect.color.a = _flash_alpha
		_flash_rect.visible = _flash_alpha > 0.01

func show_banner(text: String, sub: String, col: Color, duration: float = 1.6) -> void:
	_banner_main.text = text
	_banner_main.add_theme_color_override("font_color", col)
	_banner_sub.text = sub
	_banner_sub.visible = sub != ""
	_banner_box.visible = true
	_banner_timer = duration

func trigger_flash(col: Color) -> void:
	_flash_rect.color = col
	_flash_alpha = col.a
	_flash_rect.visible = true

func set_pause_visible(show_pause: bool, engine: CombatEngine, im: InputManager) -> void:
	_pause_panel.visible = show_pause
	if show_pause and engine and im:
		_ctrl_status_lbl.text = "P1: %s   |   P2: %s   (Controllers Connected: %d)" % [
			im.get_source_label(im.p1_source),
			im.get_source_label(im.p2_source),
			im.connected_joypads.size()
		]
		var txt := ""
		for idx in range(2):
			var f: Dictionary = engine.fighters[idx]
			var prof: Dictionary = f["profile"]
			txt += "[b][color=#ffcc44]P%d — %s (%s)[/color][/b]\n" % [idx + 1, prof["name"], prof["style"]]
			for km in prof["key_moves"]:
				txt += "  • %s\n" % km
			txt += "  • R1 / HEAT : Heat Burst (Armor) -> Heat Smash (In Heat)\n"
			txt += "  • R2 / RAGE : Rage Art (Below 25% HP, Armor Super)\n"
			txt += "  • L2 / 1+2 : Power Crush (Absorbs High/Mid)\n"
			txt += "  • Tap ↑ / Right-Stick / SS : 3D Sidestep\n\n"
		_move_list_text.text = txt

func set_match_end_visible(show_end: bool, winner_name: String) -> void:
	_match_end_panel.visible = show_end
	if show_end:
		_match_end_title.text = "%s WINS THE MATCH!" % winner_name

func sync_engine(engine: CombatEngine) -> void:
	if engine == null or engine.fighters.size() < 2:
		return
	var p1: Dictionary = engine.fighters[0]
	var p2: Dictionary = engine.fighters[1]

	_p1_name.text = "%s  •  %s" % [p1["profile"]["name"], p1["profile"]["style"]]
	_p2_name.text = "%s  •  %s" % [p2["profile"]["style"], p2["profile"]["name"]]

	_p1_hp_bar.value = p1["hp"]
	_p1_recov_bar.value = p1["recoverable_hp"]
	_p2_hp_bar.value = p2["hp"]
	_p2_recov_bar.value = p2["recoverable_hp"]

	_p1_hp_fill.bg_color = Color(1.0, 0.18, 0.24) if p1["rage_active"] else Color(0.22, 0.88, 0.48)
	_p2_hp_fill.bg_color = Color(1.0, 0.18, 0.24) if p2["rage_active"] else Color(0.22, 0.88, 0.48)

	_p1_heat_bar.value = p1["heat_timer"] if p1["heat_active"] else (CombatEngine.HEAT_MAX if p1["heat_available"] else 0.0)
	_p2_heat_bar.value = p2["heat_timer"] if p2["heat_active"] else (CombatEngine.HEAT_MAX if p2["heat_available"] else 0.0)
	_p1_heat_fill.bg_color = Color(0.18, 0.90, 1.0) if p1["heat_active"] else Color(0.14, 0.48, 0.86)
	_p2_heat_fill.bg_color = Color(0.18, 0.90, 1.0) if p2["heat_active"] else Color(0.14, 0.48, 0.86)

	for i in range(CombatEngine.ROUNDS_TO_WIN):
		_p1_pips[i].color = Color(1.0, 0.80, 0.16) if i < int(p1["rounds_won"]) else Color(0.20, 0.23, 0.30)
		_p2_pips[i].color = Color(1.0, 0.80, 0.16) if i < int(p2["rounds_won"]) else Color(0.20, 0.23, 0.30)

	_timer_lbl.text = "∞" if engine.mode == CombatEngine.MatchMode.PRACTICE else "%02d" % int(ceilf(engine.round_timer))

	_p1_combo_lbl.visible = int(p1["combo_count"]) >= 2
	if _p1_combo_lbl.visible:
		_p1_combo_lbl.text = "%d HITS\n%d DMG" % [int(p1["combo_count"]), int(round(p1["combo_damage"]))]
	_p2_combo_lbl.visible = int(p2["combo_count"]) >= 2
	if _p2_combo_lbl.visible:
		_p2_combo_lbl.text = "%d HITS\n%d DMG" % [int(p2["combo_count"]), int(round(p2["combo_damage"]))]

	_p1_callout_lbl.visible = float(p1["callout_timer"]) > 0.0
	if _p1_callout_lbl.visible:
		_p1_callout_lbl.text = p1["callout_text"]
		_p1_callout_lbl.add_theme_color_override("font_color", p1["callout_color"])

	_p2_callout_lbl.visible = float(p2["callout_timer"]) > 0.0
	if _p2_callout_lbl.visible:
		_p2_callout_lbl.text = p2["callout_text"]
		_p2_callout_lbl.add_theme_color_override("font_color", p2["callout_color"])

	_frame_data_lbl.visible = engine.mode == CombatEngine.MatchMode.PRACTICE
	if _frame_data_lbl.visible:
		var adv: int = int(p1["last_frame_adv"])
		var adv_str := "+%d" % adv if adv > 0 else "%d" % adv
		_frame_data_lbl.text = "FRAME DATA  |  Last Move: %s  |  Advantage: %s frames" % [
			p1["last_move_name"] if p1["last_move_name"] != "" else "—",
			adv_str
		]

func _build_hud() -> void:
	_flash_rect = ColorRect.new()
	add_child(_flash_rect)
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.visible = false

	var top := MarginContainer.new()
	top.anchor_left = 0.0
	top.anchor_right = 1.0
	top.anchor_top = 0.0
	top.anchor_bottom = 0.0
	top.offset_bottom = 115.0
	top.add_theme_constant_override("margin_left", 24)
	top.add_theme_constant_override("margin_right", 24)
	top.add_theme_constant_override("margin_top", 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(hbox)

	# P1 Side
	var p1_col := VBoxContainer.new()
	p1_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_col.add_theme_constant_override("separation", 4)
	hbox.add_child(p1_col)

	var p1_hdr := HBoxContainer.new()
	p1_hdr.add_theme_constant_override("separation", 6)
	p1_col.add_child(p1_hdr)
	_p1_name = Label.new()
	_p1_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_label(_p1_name, 17, Color.WHITE, true, true)
	p1_hdr.add_child(_p1_name)
	for _i in range(CombatEngine.ROUNDS_TO_WIN):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(20, 12)
		p1_hdr.add_child(pip)
		_p1_pips.append(pip)

	var p1_bars := _make_layered_hp_bars(false)
	_p1_recov_bar = p1_bars[0]
	_p1_hp_bar = p1_bars[1]
	_p1_hp_fill = p1_bars[3]
	p1_col.add_child(p1_bars[2])

	var p1_hb := _make_heat_bar(false)
	_p1_heat_bar = p1_hb[0]
	_p1_heat_fill = p1_hb[1]
	p1_col.add_child(_p1_heat_bar)

	# Center Timer + Pause
	var center := VBoxContainer.new()
	center.custom_minimum_size = Vector2(114, 0)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 4)
	hbox.add_child(center)

	var timer_panel := PanelContainer.new()
	timer_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.05, 0.06, 0.11, 0.90), Color(1.0, 0.24, 0.38, 0.95), 2, 10, 10, 4
	))
	center.add_child(timer_panel)

	_timer_lbl = Label.new()
	_timer_lbl.text = "60"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(_timer_lbl, 34, Color(1.0, 0.96, 0.88), true, true)
	timer_panel.add_child(_timer_lbl)

	var pause_btn := Button.new()
	pause_btn.text = "PAUSE / MOVES"
	pause_btn.custom_minimum_size = Vector2(114, 26)
	UITheme.style_button(pause_btn, Color(0.10, 0.12, 0.19, 0.88), Color(0.45, 0.55, 0.72), 11, false, 1)
	pause_btn.pressed.connect(func() -> void: pause_requested.emit())
	center.add_child(pause_btn)

	# P2 Side
	var p2_col := VBoxContainer.new()
	p2_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_col.add_theme_constant_override("separation", 4)
	hbox.add_child(p2_col)

	var p2_hdr := HBoxContainer.new()
	p2_hdr.add_theme_constant_override("separation", 6)
	p2_col.add_child(p2_hdr)
	for _i in range(CombatEngine.ROUNDS_TO_WIN):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(20, 12)
		p2_hdr.add_child(pip)
		_p2_pips.append(pip)
	_p2_name = Label.new()
	_p2_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_p2_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_label(_p2_name, 17, Color.WHITE, true, true)
	p2_hdr.add_child(_p2_name)

	var p2_bars := _make_layered_hp_bars(true)
	_p2_recov_bar = p2_bars[0]
	_p2_hp_bar = p2_bars[1]
	_p2_hp_fill = p2_bars[3]
	p2_col.add_child(p2_bars[2])

	var p2_hb := _make_heat_bar(true)
	_p2_heat_bar = p2_hb[0]
	_p2_heat_fill = p2_hb[1]
	p2_col.add_child(_p2_heat_bar)

	# Combo & Callout Labels
	_p1_combo_lbl = Label.new()
	_p1_combo_lbl.anchor_left = 0.03
	_p1_combo_lbl.anchor_top = 0.25
	UITheme.apply_label(_p1_combo_lbl, 30, Color(1.0, 0.84, 0.20), true, true)
	_p1_combo_lbl.visible = false
	add_child(_p1_combo_lbl)

	_p2_combo_lbl = Label.new()
	_p2_combo_lbl.anchor_left = 0.72
	_p2_combo_lbl.anchor_right = 0.97
	_p2_combo_lbl.anchor_top = 0.25
	_p2_combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UITheme.apply_label(_p2_combo_lbl, 30, Color(1.0, 0.84, 0.20), true, true)
	_p2_combo_lbl.visible = false
	add_child(_p2_combo_lbl)

	_p1_callout_lbl = Label.new()
	_p1_callout_lbl.anchor_left = 0.03
	_p1_callout_lbl.anchor_top = 0.17
	UITheme.apply_label(_p1_callout_lbl, 24, Color.WHITE, true, true)
	_p1_callout_lbl.visible = false
	add_child(_p1_callout_lbl)

	_p2_callout_lbl = Label.new()
	_p2_callout_lbl.anchor_left = 0.65
	_p2_callout_lbl.anchor_right = 0.97
	_p2_callout_lbl.anchor_top = 0.17
	_p2_callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UITheme.apply_label(_p2_callout_lbl, 24, Color.WHITE, true, true)
	_p2_callout_lbl.visible = false
	add_child(_p2_callout_lbl)

	_frame_data_lbl = Label.new()
	_frame_data_lbl.anchor_left = 0.2
	_frame_data_lbl.anchor_right = 0.8
	_frame_data_lbl.anchor_top = 0.17
	_frame_data_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(_frame_data_lbl, 16, Color(0.35, 0.92, 1.0), false, true)
	_frame_data_lbl.visible = false
	add_child(_frame_data_lbl)

	# Centered Dramatic Tekken Banner (ROUND 1 / FIGHT / K.O.)
	var banner_center := CenterContainer.new()
	add_child(banner_center)
	banner_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner_center.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_banner_box = PanelContainer.new()
	_banner_box.custom_minimum_size = Vector2(560, 125)
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.03, 0.04, 0.08, 0.86), Color(1.0, 0.22, 0.36, 0.95), 3, 14, 30, 16
	))
	_banner_box.visible = false
	banner_center.add_child(_banner_box)

	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_box.add_child(bv)

	_banner_main = Label.new()
	_banner_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(_banner_main, 52, Color.WHITE, true, true)
	bv.add_child(_banner_main)

	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(_banner_sub, 18, Color(0.88, 0.92, 0.98), false, true)
	bv.add_child(_banner_sub)

func _make_layered_hp_bars(rtl: bool) -> Array:
	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(0, 28)
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.08, 0.09, 0.14, 0.92), Color(0.65, 0.72, 0.85, 0.75), 2, 4, 2, 2
	))

	var inner := Control.new()
	holder.add_child(inner)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var recov := ProgressBar.new()
	inner.add_child(recov)
	recov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	recov.max_value = CombatEngine.MAX_HP
	recov.value = CombatEngine.MAX_HP
	recov.show_percentage = false
	recov.fill_mode = ProgressBar.FILL_END_TO_BEGIN if rtl else ProgressBar.FILL_BEGIN_TO_END
	_set_bar_color(recov, Color(0.95, 0.96, 1.0, 0.88))

	var hp := ProgressBar.new()
	inner.add_child(hp)
	hp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp.max_value = CombatEngine.MAX_HP
	hp.value = CombatEngine.MAX_HP
	hp.show_percentage = false
	hp.fill_mode = ProgressBar.FILL_END_TO_BEGIN if rtl else ProgressBar.FILL_BEGIN_TO_END
	var hp_fill := _set_bar_color(hp, Color(0.22, 0.88, 0.48))

	return [recov, hp, holder, hp_fill]

func _make_heat_bar(rtl: bool) -> Array:
	var hb := ProgressBar.new()
	hb.custom_minimum_size = Vector2(0, 11)
	hb.max_value = CombatEngine.HEAT_MAX
	hb.value = CombatEngine.HEAT_MAX
	hb.show_percentage = false
	hb.fill_mode = ProgressBar.FILL_END_TO_BEGIN if rtl else ProgressBar.FILL_BEGIN_TO_END
	var fill := _set_bar_color(hb, Color(0.18, 0.78, 1.0))
	return [hb, fill]

func _set_bar_color(bar: ProgressBar, col: Color) -> StyleBoxFlat:
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.08, 0.09, 0.14, 0.5)
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = col
	sb_fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", sb_bg)
	bar.add_theme_stylebox_override("fill", sb_fill)
	return sb_fill

func _build_pause_menu() -> void:
	_pause_panel = ColorRect.new()
	add_child(_pause_panel)
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_panel.color = Color(0.02, 0.03, 0.06, 0.84)
	_pause_panel.visible = false

	var center := CenterContainer.new()
	_pause_panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780, 520)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.06, 0.08, 0.14, 0.96), Color(0.24, 0.78, 1.0, 0.85), 2, 16, 24, 20
	))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var title := Label.new()
	title.text = "PAUSED  —  COMMAND LIST & CONTROLLERS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(title, 26, Color.WHITE, true, true)
	vb.add_child(title)

	_ctrl_status_lbl = Label.new()
	_ctrl_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(_ctrl_status_lbl, 14, Color(0.42, 0.88, 1.0), false, false)
	vb.add_child(_ctrl_status_lbl)

	_move_list_text = RichTextLabel.new()
	_move_list_text.bbcode_enabled = true
	_move_list_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var f := UITheme.font_bold()
	if f != null:
		_move_list_text.add_theme_font_override("normal_font", f)
		_move_list_text.add_theme_font_override("bold_font", f)
	_move_list_text.add_theme_font_size_override("normal_font_size", 14)
	vb.add_child(_move_list_text)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	vb.add_child(btns)

	var b_resume := Button.new()
	b_resume.text = "RESUME FIGHT"
	b_resume.custom_minimum_size = Vector2(160, 44)
	UITheme.style_button(b_resume, Color(0.84, 0.16, 0.28), Color(1.0, 0.82, 0.24), 15, true, 2)
	b_resume.pressed.connect(func() -> void: pause_requested.emit())
	btns.add_child(b_resume)

	var b_swap := Button.new()
	b_swap.text = "SWAP P1 ↔ P2"
	b_swap.custom_minimum_size = Vector2(165, 44)
	UITheme.style_button(b_swap, Color(0.12, 0.18, 0.28), Color(0.24, 0.78, 1.0), 14, false, 2)
	b_swap.pressed.connect(func() -> void: swap_controllers_requested.emit())
	btns.add_child(b_swap)

	var b_rematch := Button.new()
	b_rematch.text = "RESTART"
	b_rematch.custom_minimum_size = Vector2(130, 44)
	UITheme.style_button(b_rematch, Color(0.14, 0.16, 0.24), Color(0.55, 0.65, 0.80), 14, false, 1)
	b_rematch.pressed.connect(func() -> void: rematch_requested.emit())
	btns.add_child(b_rematch)

	var b_menu := Button.new()
	b_menu.text = "CHAR SELECT"
	b_menu.custom_minimum_size = Vector2(150, 44)
	UITheme.style_button(b_menu, Color(0.14, 0.16, 0.24), Color(0.55, 0.65, 0.80), 14, false, 1)
	b_menu.pressed.connect(func() -> void: char_select_requested.emit())
	btns.add_child(b_menu)

func _build_match_end_menu() -> void:
	_match_end_panel = CenterContainer.new()
	_match_end_panel.anchor_left = 0.0
	_match_end_panel.anchor_right = 1.0
	_match_end_panel.anchor_top = 0.56
	_match_end_panel.anchor_bottom = 0.90
	_match_end_panel.visible = false
	add_child(_match_end_panel)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 170)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.05, 0.06, 0.12, 0.94), Color(1.0, 0.78, 0.20, 0.95), 3, 14, 24, 20
	))
	_match_end_panel.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)

	_match_end_title = Label.new()
	_match_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(_match_end_title, 30, Color(1.0, 0.84, 0.24), true, true)
	vb.add_child(_match_end_title)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)

	var b_rematch := Button.new()
	b_rematch.text = "REMATCH"
	b_rematch.custom_minimum_size = Vector2(180, 48)
	UITheme.style_button(b_rematch, Color(0.86, 0.14, 0.28), Color(1.0, 0.82, 0.24), 18, true, 2)
	b_rematch.pressed.connect(func() -> void: rematch_requested.emit())
	hb.add_child(b_rematch)

	var b_sel := Button.new()
	b_sel.text = "CHARACTER SELECT"
	b_sel.custom_minimum_size = Vector2(210, 48)
	UITheme.style_button(b_sel, Color(0.12, 0.18, 0.28), Color(0.24, 0.78, 1.0), 17, true, 2)
	b_sel.pressed.connect(func() -> void: char_select_requested.emit())
	hb.add_child(b_sel)

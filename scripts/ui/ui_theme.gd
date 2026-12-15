class_name UITheme
extends RefCounted

static var _font_bold: Font = null
static var _font_italic: Font = null

static func font_bold() -> Font:
	if _font_bold == null and ResourceLoader.exists("res://assets/fonts/ChakraPetch-Bold.ttf"):
		_font_bold = load("res://assets/fonts/ChakraPetch-Bold.ttf") as Font
	return _font_bold

static func font_italic() -> Font:
	if _font_italic == null and ResourceLoader.exists("res://assets/fonts/ChakraPetch-BoldItalic.ttf"):
		_font_italic = load("res://assets/fonts/ChakraPetch-BoldItalic.ttf") as Font
	return _font_italic

static func apply_label(lbl: Label, size: int, col: Color = Color.WHITE, italic: bool = false, shadow: bool = true) -> void:
	var f := font_italic() if italic else font_bold()
	if f != null:
		lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	if shadow:
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)

static func make_panel_style(bg: Color, border: Color, border_w: int = 2, radius: int = 10, pad_h: int = 16, pad_v: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

static func style_button(btn: Button, bg: Color, border: Color, font_size: int = 18, italic: bool = false, border_w: int = 2) -> void:
	var f := font_italic() if italic else font_bold()
	if f != null:
		btn.add_theme_font_override("font", f)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.82))
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.focus_mode = Control.FOCUS_NONE

	var norm := make_panel_style(bg, border, border_w, 8, 16, 10)
	var hov := make_panel_style(bg.lightened(0.14), border.lightened(0.22), border_w, 8, 16, 10)
	var prs := make_panel_style(bg.darkened(0.12), Color.WHITE, border_w, 8, 16, 10)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)

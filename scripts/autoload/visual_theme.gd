extends Node

## Shared "Lantern Ashes" visual identity — palette, fonts, StyleBoxes.

const FONT_DISPLAY := "res://assets/fonts/Cinzel.ttf"
const FONT_UI := "res://assets/fonts/Outfit.ttf"

# World
const BG_DEEP := Color("0a1210")
const BG_MOSS := Color("121c18")
const PATH_STONE := Color("2a2420")
const PATH_INNER := Color("1c1814")
const PATH_GLOW := Color(0.92, 0.58, 0.22, 0.55)
const PATH_EDGE := Color(0.78, 0.52, 0.28, 0.75)
const GRASS_A := Color("2a5a38")
const GRASS_B := Color("347844")
const BASE_CORE := Color(1.15, 0.85, 0.35)
const ASH_MOTE := Color(0.55, 0.42, 0.28, 0.35)

# Accents
const EMBER := Color("f0b84a")
const EMBER_SOFT := Color(0.95, 0.72, 0.32, 0.85)
const COPPER := Color("c77a45")
const FROST := Color("5ec8e8")
const FROST_BRIGHT := Color(0.55, 0.95, 1.2)
const HP_ROSE := Color("e85a5a")
const GOLD := Color("f2d06b")
const SUCCESS := Color("6dcc7a")
const DANGER := Color("e07060")

# UI
const PANEL_BG := Color(0.06, 0.09, 0.09, 0.94)
const PANEL_BG_SOLID := Color("0f1715")
const PANEL_BORDER := Color(0.72, 0.52, 0.28, 0.85)
const PANEL_BORDER_SOFT := Color(0.45, 0.38, 0.28, 0.7)
const TEXT_PRIMARY := Color("eee6d6")
const TEXT_MUTED := Color("9a9180")
const TEXT_DIM := Color("6a6358")
const BUTTON_BG := Color("1a2622")
const BUTTON_HOVER := Color("243530")
const BUTTON_PRESSED := Color("121c19")
const BUTTON_BORDER := Color(0.78, 0.55, 0.28, 0.9)

# Units
const ARCHER_BODY := Color("8b5a32")
const ARCHER_ACCENT := Color("e8a84a")
const ARCHER_STONE := Color("3a342e")
const FROST_BODY := Color("2a4a62")
const FROST_CRYSTAL := Color("7ad8f0")
const FROST_STONE := Color("2e3a44")

const ENEMY_BASIC := Color("c45a5e")
const ENEMY_RUNNER := Color("e0b84a")
const ENEMY_TANK := Color("4a6a8a")
const ENEMY_ELITE := Color("d44055")

var display_font: Font
var ui_font: Font
var theme: Theme


func _ready() -> void:
	display_font = _load_font(FONT_DISPLAY)
	ui_font = _load_font(FONT_UI)
	theme = _build_theme()


func _load_font(path: String) -> Font:
	var font := FontFile.new()
	if font.load_dynamic_font(path) == OK:
		return font
	if ResourceLoader.exists(path):
		var loaded := load(path)
		if loaded is Font:
			return loaded
	return ThemeDB.fallback_font


func apply_to_control(root: Control) -> void:
	if theme != null and root != null:
		root.theme = theme


func make_panel_style(accent: Color = PANEL_BORDER, fill: Color = PANEL_BG) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = accent
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_top = 12
	sb.content_margin_right = 14
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb


func make_modal_style() -> StyleBoxFlat:
	var sb := make_panel_style(EMBER, Color(0.05, 0.08, 0.08, 0.97))
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 22
	sb.content_margin_top = 20
	sb.content_margin_right = 22
	sb.content_margin_bottom = 20
	sb.shadow_color = Color(0.85, 0.5, 0.15, 0.25)
	sb.shadow_size = 24
	return sb


func make_button_style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_top = 10
	sb.content_margin_right = 14
	sb.content_margin_bottom = 10
	return sb


func style_label(label: Label, size: int = 16, color: Color = TEXT_PRIMARY, display: bool = false) -> void:
	if label == null:
		return
	var font := display_font if display else ui_font
	if font != null:
		label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)


func style_button(btn: Button, accent: Color = BUTTON_BORDER) -> void:
	if btn == null:
		return
	if ui_font != null:
		btn.add_theme_font_override("font", ui_font)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", TEXT_MUTED)
	btn.add_theme_stylebox_override("normal", make_button_style(BUTTON_BG, accent))
	btn.add_theme_stylebox_override("hover", make_button_style(BUTTON_HOVER, EMBER))
	btn.add_theme_stylebox_override("pressed", make_button_style(BUTTON_PRESSED, COPPER))
	btn.add_theme_stylebox_override("focus", make_button_style(BUTTON_HOVER, EMBER))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.12, 0.14, 0.14, 0.7), TEXT_DIM))


func make_progress_bar(ratio: float, width: float = 220.0, height: float = 8.0, fill: Color = EMBER) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(width, height + 2)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.14, 0.13, 0.95)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bg)

	var fg := ColorRect.new()
	fg.color = fill
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fg.set_anchor(SIDE_LEFT, 0.0)
	fg.set_anchor(SIDE_TOP, 0.0)
	fg.set_anchor(SIDE_BOTTOM, 1.0)
	fg.set_anchor(SIDE_RIGHT, clampf(ratio, 0.0, 1.0))
	fg.offset_left = 0
	fg.offset_top = 0
	fg.offset_right = 0
	fg.offset_bottom = 0
	wrap.add_child(fg)
	return wrap


func _build_theme() -> Theme:
	var t := Theme.new()
	if ui_font != null:
		t.default_font = ui_font
	t.default_font_size = 15

	t.set_color("font_color", "Label", TEXT_PRIMARY)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)

	t.set_stylebox("panel", "PanelContainer", make_panel_style())
	t.set_stylebox("normal", "Button", make_button_style(BUTTON_BG, BUTTON_BORDER))
	t.set_stylebox("hover", "Button", make_button_style(BUTTON_HOVER, EMBER))
	t.set_stylebox("pressed", "Button", make_button_style(BUTTON_PRESSED, COPPER))
	t.set_stylebox("focus", "Button", make_button_style(BUTTON_HOVER, EMBER))
	t.set_color("font_color", "Button", TEXT_PRIMARY)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	return t

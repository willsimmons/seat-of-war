class_name ThemeBuilder
extends RefCounted

## Period 1860s War Department UI Theme, bundled Serif font loader, & safe runtime texture loader.

const COL_INK := Color(0.137, 0.090, 0.051)
const COL_INK_MUTED := Color(0.353, 0.263, 0.176)
const COL_PARCHMENT := Color(0.941, 0.890, 0.776)
const COL_PARCHMENT_DEEP := Color(0.886, 0.820, 0.671)
const COL_MAHOGANY := Color(0.122, 0.086, 0.059)
const COL_MAHOGANY_MID := Color(0.188, 0.137, 0.094)
const COL_BRASS := Color(0.761, 0.608, 0.294)
const COL_BRASS_BRIGHT := Color(0.878, 0.737, 0.424)
const COL_UNION := Color(0.118, 0.294, 0.478)
const COL_CONFED := Color(0.561, 0.180, 0.141)
const COL_CREAM := Color(0.969, 0.929, 0.835)

static var _font_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}

static func get_serif_font(bold: bool = false, italic: bool = false) -> Font:
	var key := "bold" if bold else ("italic" if italic else "regular")
	if _font_cache.has(key):
		return _font_cache[key]

	var res_path := "res://assets/fonts/LiberationSerif-Regular.ttf"
	if bold:
		res_path = "res://assets/fonts/LiberationSerif-Bold.ttf"
	elif italic:
		res_path = "res://assets/fonts/LiberationSerif-Italic.ttf"

	var loaded: Font = null
	if ResourceLoader.exists(res_path):
		var r := ResourceLoader.load(res_path)
		if r is Font:
			loaded = r
	if loaded == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var ff := FontFile.new()
			if ff.load_dynamic_font(abs_path) == OK:
				loaded = ff
	if loaded == null:
		loaded = ThemeDB.fallback_font
	_font_cache[key] = loaded
	return loaded

static func load_texture_safe(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var r := ResourceLoader.load(res_path)
		if r is Texture2D:
			tex = r
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.new()
			if img.load(abs_path) == OK:
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_tex_cache[res_path] = tex
	return tex

static func make_panel_style(bg: Color, border: Color, border_w: int = 2, pad: int = 10, radius: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb

static func style_button(btn: Button, variant: String = "parchment") -> void:
	var bg := Color(0.92, 0.86, 0.72)
	var hover := Color(0.97, 0.92, 0.80)
	var pressed := Color(0.82, 0.75, 0.60)
	var border := Color(0.54, 0.42, 0.23)
	var fg := COL_INK

	if variant == "dark":
		bg = Color(0.24, 0.18, 0.13)
		hover = Color(0.32, 0.24, 0.17)
		pressed = Color(0.17, 0.12, 0.08)
		border = COL_BRASS
		fg = COL_CREAM
	elif variant == "brass":
		bg = Color(0.81, 0.65, 0.32)
		hover = Color(0.89, 0.74, 0.41)
		pressed = Color(0.67, 0.51, 0.21)
		border = Color(0.95, 0.85, 0.58)
		fg = Color(0.11, 0.07, 0.04)
	elif variant == "crimson":
		bg = Color(0.60, 0.20, 0.16)
		hover = Color(0.70, 0.25, 0.20)
		pressed = Color(0.46, 0.14, 0.11)
		border = Color(0.86, 0.55, 0.48)
		fg = COL_CREAM
	elif variant == "union":
		bg = Color(0.14, 0.34, 0.55)
		hover = Color(0.19, 0.42, 0.65)
		pressed = Color(0.10, 0.24, 0.40)
		border = Color(0.55, 0.72, 0.88)
		fg = Color(0.95, 0.97, 1.0)

	btn.add_theme_stylebox_override("normal", make_panel_style(bg, border, 1, 7, 2))
	btn.add_theme_stylebox_override("hover", make_panel_style(hover, border, 1, 7, 2))
	btn.add_theme_stylebox_override("pressed", make_panel_style(pressed, border, 1, 7, 2))
	btn.add_theme_stylebox_override("disabled", make_panel_style(bg.darkened(0.22), border.darkened(0.3), 1, 7, 2))
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.45))
	btn.add_theme_font_override("font", get_serif_font(true))

static func build_base_theme() -> Theme:
	var th := Theme.new()
	th.default_font = get_serif_font(false)
	th.default_font_size = 13
	th.set_color("font_color", "Label", COL_INK)
	th.set_stylebox("panel", "PanelContainer", make_panel_style(COL_PARCHMENT, COL_BRASS, 2, 10, 2))
	return th

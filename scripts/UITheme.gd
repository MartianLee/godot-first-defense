class_name UITheme
## Shared look for every screen: bark-brown panels, cream text and chunky
## buttons that match the cabin-in-the-woods splash art.

const INK := Color("1d1410")
const BARK := Color("2e211a")
const BARK_LIGHT := Color("443127")
const WOOD := Color("8a5a36")
const WOOD_DARK := Color("6e4830")   # default button face
const CREAM := Color("fbeed2")
const MUTED := Color("c4ab8a")
const LEAF := Color("649b35")
const GOLD := Color("f4c04a")
const BERRY := Color("c0443a")

const FONT_VARIABLE: FontFile = preload("res://assets/fonts/NotoSansKR-Regular.ttf")
const FONT_EMOJI: FontFile = preload("res://assets/fonts/NotoEmoji-Regular.ttf")

## Indexed by Unit.Tag
const TAG_ICONS: Array[String] = ["nature", "guardian", "poison", "chain", "music", "beast"]
const TAG_NAMES: Array[String] = ["자연", "수호", "독", "연쇄", "음악", "야수"]
const TAG_COLORS: Array[Color] = [
	Color("7dbb42"), Color("6f9fe0"), Color("a3d13f"),
	Color("ffd84a"), Color("e58ae8"), Color("f0a050"),
]

static var _theme: Theme = null
static var _fonts: Dictionary = {}


static func font(weight: int) -> Font:
	if not _fonts.has(weight):
		var f := FontVariation.new()
		f.base_font = FONT_VARIABLE
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		f.fallbacks = [FONT_EMOJI, ThemeDB.fallback_font]
		_fonts[weight] = f
	return _fonts[weight]


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font(500)
	t.default_font_size = 16

	t.set_color("font_color", "Label", CREAM)
	t.set_stylebox("panel", "Panel", panel())
	t.set_stylebox("panel", "PanelContainer", panel())

	var styles := _button_styles(WOOD_DARK)
	for state in styles:
		t.set_stylebox(state, "Button", styles[state])
	t.set_font("font", "Button", font(700))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", CREAM)
	t.set_color("font_disabled_color", "Button", Color(MUTED, 0.6))
	t.set_color("icon_disabled_color", "Button", Color(1, 1, 1, 0.4))
	t.set_constant("icon_max_width", "Button", 22)
	t.set_constant("h_separation", "Button", 8)

	t.set_stylebox("background", "ProgressBar", box(INK, INK, 2, 8))
	t.set_stylebox("fill", "ProgressBar", box(BERRY, INK, 2, 8))

	for kind in ["HSeparator", "VSeparator"]:
		var line := StyleBoxLine.new()
		line.color = Color(WOOD, 0.7)
		line.thickness = 2
		line.vertical = kind == "VSeparator"
		t.set_stylebox("separator", kind, line)

	for kind in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", kind, box(Color(INK, 0.5), INK, 0, 4, 4))
		t.set_stylebox("grabber", kind, box(WOOD, INK, 0, 4, 4))
		t.set_stylebox("grabber_highlight", kind, box(WOOD.lightened(0.15), INK, 0, 4, 4))
		t.set_stylebox("grabber_pressed", kind, box(WOOD.lightened(0.25), INK, 0, 4, 4))
	_theme = t
	return t


static func box(bg: Color, border: Color, border_width: int = 2, radius: int = 10, margin: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


## Wooden frame used for docked panels and dialogs.
static func panel(border: Color = WOOD, margin: int = 0) -> StyleBoxFlat:
	var s := box(Color(BARK, 0.95), border, 3, 12, margin)
	s.shadow_color = Color(INK, 0.45)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 3)
	return s


## Small dark capsule for numbers in the top bar.
static func chip(border: Color = WOOD) -> StyleBoxFlat:
	var s := box(INK, border, 2, 18, 4)
	s.content_margin_left = 12
	s.content_margin_right = 12
	return s


static func style_button(btn: Button, color: Color) -> void:
	var styles := _button_styles(color)
	for state in styles:
		btn.add_theme_stylebox_override(state, styles[state])


## Card that reacts to hover/press; `accent` colours the border.
static func style_card(btn: Button, bg: Color, accent: Color, border_width: int = 2) -> void:
	btn.add_theme_stylebox_override("normal", box(bg, accent, border_width, 10, 6))
	btn.add_theme_stylebox_override("hover", box(bg.lightened(0.1), accent.lightened(0.2), border_width, 10, 6))
	btn.add_theme_stylebox_override("pressed", box(bg.darkened(0.15), CREAM, border_width, 10, 6))
	btn.add_theme_stylebox_override("hover_pressed", box(bg.lightened(0.05), CREAM, border_width, 10, 6))
	btn.add_theme_stylebox_override("disabled", box(Color(INK, 0.6), BARK_LIGHT, border_width, 10, 6))


static func _button_styles(color: Color) -> Dictionary:
	var styles := {
		"normal": _raised(color, 5),
		"hover": _raised(color.lightened(0.12), 5),
		"pressed": _raised(color.darkened(0.12), 2),
		"hover_pressed": _raised(color.darkened(0.05), 2),
		"disabled": _raised(BARK_LIGHT.darkened(0.25), 2),
		"focus": StyleBoxEmpty.new(),
	}
	return styles


## A raised face with a thicker, darker bottom edge; pressing it sinks the text.
static func _raised(color: Color, depth: int) -> StyleBoxFlat:
	var s := box(color, color.darkened(0.45), 2, 9)
	s.border_width_bottom = depth
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 9 - depth
	s.content_margin_bottom = 3 + depth
	return s


static func texture(icon_name: String) -> Texture2D:
	return load("res://assets/ui/icons/%s.svg" % icon_name)


## Picture of a unit, made from its game model by tools/render_portraits.gd.
static func portrait_path(unit_type: int) -> String:
	return "res://assets/ui/portraits/%s.png" % (Unit.UnitType.find_key(unit_type) as String).to_lower()


static func portrait(unit_type: int) -> Texture2D:
	return load(portrait_path(unit_type))


static func icon(icon_name: String, size: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture(icon_name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = Vector2(size, size)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Centred "icon + text" content; Button can only pin its own icon to an edge.
static func add_icon_text(btn: Button, icon_name: String, text: String, font_size: int, icon_size: int) -> Label:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -4.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)
	row.add_child(icon(icon_name, icon_size))
	var lbl := label(text, font_size, CREAM, 800)
	row.add_child(lbl)
	return lbl


static func set_button_icon(btn: Button, icon_name: String) -> void:
	btn.icon = texture(icon_name)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func label(text: String, size: int, color: Color = CREAM, weight: int = 500) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if weight != 500:
		l.add_theme_font_override("font", font(weight))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Large heading with an ink outline, readable on top of the map or artwork.
static func title(text: String, size: int, color: Color = GOLD) -> Label:
	var l := label(text, size, color, 800)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", maxi(6, size / 4))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

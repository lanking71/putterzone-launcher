class_name ScreenViews
extends RefCounted
## 화면 3개가 같이 쓰는 것: 제목 글자, 로고 그림.

const TITLE := "퍼터존 게임 천국"
const LOGO_WHITE := "res://assets/ui/start_logo.png"
const LOGO_COLOR := "res://assets/ui/start_logo_color.png"
const FRIENDS := ["penguin", "seal", "turtle", "octopus", "dolphin", "crab", "seahorse", "whale"]


## 로고 그림 (없으면 null). 흰색 로고는 검은 바탕용, 컬러 로고는 밝은 바탕용.
static func logo(color: bool) -> Texture2D:
	var path := LOGO_COLOR if color else LOGO_WHITE
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func friend(id: String) -> Texture2D:
	var path := "res://assets/characters/%s.png" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func picture(texture: Texture2D, pos: Vector2, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE  # 먼저! (안 하면 그림 크기보다 작게 못 줄여요)
	r.position = pos
	r.size = size
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## 창(패널) 바탕: 꽉 찬 밝은 색 + 둥근 모서리
static func panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#FBFAF3")
	s.border_color = Color("#37474F")
	s.set_border_width_all(4)
	s.set_corner_radius_all(24)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 24
	s.content_margin_bottom = 24
	return s


## 밝은 바탕용 큰 버튼 색 (기본 테마는 어두워서 밝은 화면에서 비활성처럼 보여요)
static func style_light_button(b: Button, bg := Color("#FFFFFF"), fg := Color("#1B2A3A")) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = bg if state != "pressed" else bg.darkened(0.12)
		s.border_color = Color("#9AA5B1")
		s.set_border_width_all(2)
		s.set_corner_radius_all(14)
		b.add_theme_stylebox_override(state, s)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)

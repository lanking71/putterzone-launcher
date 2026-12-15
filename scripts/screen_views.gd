class_name ScreenViews
extends RefCounted
## 화면 3개가 같이 쓰는 것: 제목 글자, 로고 그림.

const TITLE := "퍼트존 퍼팅 천국"
## 로고 4개 (assets/logo/). 흰색은 검은 바탕(매트), 컬러는 밝은 바탕(모니터·터치)용
const LOGO_ROUND_WHITE := "res://assets/logo/putzone_logo_round_white.png"
const LOGO_ROUND_COLOR := "res://assets/logo/putzone_logo_round_color.png"
const WORDMARK_WHITE := "res://assets/logo/putzone_wordmark_white.png"
const WORDMARK_COLOR := "res://assets/logo/putzone_wordmark_color.png"
const FRIENDS := ["penguin", "seal", "turtle", "octopus", "dolphin", "crab", "seahorse", "whale"]


## 창 제목: "퍼트존 퍼팅 천국 - 1번 매트"
static func window_title(part: String) -> String:
	return "%s - %s" % [TITLE, part]


## 동그란 로고 (없으면 null)
static func logo(color: bool) -> Texture2D:
	return _tex(LOGO_ROUND_COLOR if color else LOGO_ROUND_WHITE)


## "(주)퍼트존" 글자 로고 (없으면 null). 컬러는 "(주)" 가 검은색이라 밝은 바탕에서만 써요.
static func wordmark(color: bool) -> Texture2D:
	return _tex(WORDMARK_COLOR if color else WORDMARK_WHITE)


static func _tex(path: String) -> Texture2D:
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


## 밝은 둥근 판 위에 컬러 "(주)퍼트존" 글자 로고를 놓아요. (판 크기는 size, 글자는 안쪽에 맞춰 줘요)
static func wordmark_plate(pos: Vector2, size: Vector2) -> Control:
	var plate := Panel.new()
	var style := panel_style()
	style.set_corner_radius_all(int(size.y / 2.0))
	style.set_border_width_all(2)
	style.border_color = Color("#C5CBD3")
	plate.add_theme_stylebox_override("panel", style)
	plate.position = pos
	plate.size = size
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := wordmark(true)
	if tex:
		var margin := size.y * 0.2
		var h := size.y - margin * 2.0
		var w := h * tex.get_width() / tex.get_height()
		plate.add_child(picture(tex, Vector2((size.x - w) / 2.0, margin), Vector2(w, h)))
	return plate

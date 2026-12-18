class_name ScreenViews
extends RefCounted
## 화면 3개가 같이 쓰는 것: 제목 글자, 로고 그림.

## 런처 이름은 여기 한 곳에만 둬요. (창 제목, 2번 큰 모니터, 3번 터치, 1번 매트가 모두 이 값을 써요)
const TITLE := "퍼팅 월드 네트워크"
const TITLE_EN := "Putting World Network"
## 2번 큰 모니터·3번 터치 맨 아래 가운데 작은 글씨
const FOOTER := "Design & Building © 2026 PUTTZONE"
## 로고 4개 (assets/logo/). 흰색은 검은 바탕(매트), 컬러는 밝은 바탕(모니터·터치)용
const LOGO_ROUND_WHITE := "res://assets/logo/putzone_logo_round_white.png"
const LOGO_ROUND_COLOR := "res://assets/logo/putzone_logo_round_color.png"
const WORDMARK_WHITE := "res://assets/logo/putzone_wordmark_white.png"
const WORDMARK_COLOR := "res://assets/logo/putzone_wordmark_color.png"
const FRIENDS := ["penguin", "seal", "turtle", "octopus", "dolphin", "crab", "seahorse", "whale"]


## 창 제목: "퍼팅 월드 네트워크 - 1번 매트"
static func window_title(part: String) -> String:
	return "%s - %s" % [TITLE, part]


## 글꼴 3개 (assets/fonts/, 라이선스는 같은 폴더의 OFL-*.txt). 가짜 굵게(embolden)는 쓰지 않아요.
const FONT_TITLE := "res://assets/fonts/BlackHanSans-Regular.ttf"      ## 큰 한글 제목
const FONT_BOLD := "res://assets/fonts/Pretendard-ExtraBold.otf"       ## 굵은 글씨
const FONT_BODY := "res://assets/fonts/Pretendard-SemiBold.otf"        ## 보통 글씨 (프로젝트 기본 글꼴과 같아요)


## 큰 한글 제목용 글꼴 (Black Han Sans)
static func title_font() -> Font:
	return load(FONT_TITLE) as Font


## 굵은 글씨 (Pretendard ExtraBold)
static func bold_font() -> Font:
	return load(FONT_BOLD) as Font


## 보통 글씨 (Pretendard SemiBold)
static func body_font() -> Font:
	return load(FONT_BODY) as Font


## 글자 사이를 띄운 보통 글씨 (제목 아랫줄 영어). spacing = 글자 사이 띄울 픽셀 수
static func spaced_font(spacing: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = body_font()
	f.spacing_glyph = spacing
	return f


## 맨 아래 가운데 작은 글씨 (화면 아래에서 24px 띄움). screen = 화면 크기
static func footer_label(screen: Vector2, color := Color(1, 1, 1, 0.6)) -> Label:
	const FONT := 24
	var l := Label.new()
	l.text = FOOTER
	l.add_theme_font_size_override("font_size", FONT)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = Vector2(screen.x, FONT * 1.4)
	l.position = Vector2(0, screen.y - 24.0 - l.size.y)
	return l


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


## ================== 화려한 꾸밈 도구 (3번 터치 화면·2번 모니터 소개) ==================

static var _dot: GradientTexture2D
static var _round_shader: Shader


## 부드럽게 번지는 동그란 빛 그림 (반짝이 가루용)
static func glow_dot() -> Texture2D:
	if _dot == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 1.0])
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 64
		_dot.height = 64
	return _dot


## 반짝이 가루를 한 번 팡! 터뜨려요. 다 끝나면 알아서 지워져요.
static func sparkle(parent: Node, pos: Vector2, amount: int, color: Color, speed := 240.0, life := 0.7) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = glow_dot()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.5
	p.color = color
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 1.0])
	p.color_ramp = ramp
	p.position = pos
	p.z_index = 30
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


## 그림 모서리를 둥글게 깎는 재료 (size = 그림 크기, radius = 둥근 정도)
static func rounded_material(size: Vector2, radius: float) -> ShaderMaterial:
	if _round_shader == null:
		_round_shader = Shader.new()
		_round_shader.code = """shader_type canvas_item;
uniform vec2 rect_size = vec2(100.0, 100.0);
uniform float radius = 16.0;
void fragment() {
	vec2 p = UV * rect_size;
	vec2 q = abs(p - rect_size * 0.5) - (rect_size * 0.5 - vec2(radius));
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	COLOR.a *= 1.0 - smoothstep(-1.0, 1.0, d);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _round_shader
	m.set_shader_parameter("rect_size", size)
	m.set_shader_parameter("radius", radius)
	return m


## 어두운 바탕에서 반짝이는 큰 버튼. 돌려주는 값 = 보통 모습 스타일 (빛 번쩍임을 바꾸고 싶을 때 써요)
## filled = true 면 색을 꽉 채워요 (예: 시작 버튼)
static func style_glow_button(b: Button, color: Color, radius := 22, filled := false, font_color := Color.WHITE) -> StyleBoxFlat:
	var normal: StyleBoxFlat
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		var bg := color if filled else Color(color.darkened(0.62), 0.9)
		if state == "hover" or state == "focus":
			bg = bg.lightened(0.1)
		elif state == "pressed":
			bg = bg.lightened(0.28)
		elif state == "disabled":
			bg = Color(bg, 0.3)
		s.bg_color = bg
		s.border_color = Color(color.lightened(0.45), 0.35 if state == "disabled" else 1.0)
		s.set_border_width_all(3)
		s.set_corner_radius_all(radius)
		s.shadow_color = Color(color, 0.15 if state == "disabled" else 0.55)
		s.shadow_size = 14
		s.content_margin_left = 10
		s.content_margin_right = 10
		b.add_theme_stylebox_override(state, s)
		if state == "normal":
			normal = s
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, font_color)
	b.add_theme_color_override("font_disabled_color", Color(font_color, 0.4))
	return normal

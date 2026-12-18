class_name TitleBlock
extends Control
## 두 줄 제목: 윗줄 한국어(크게·굵게), 아랫줄 영어(윗줄의 약 45% 크기, 글자 사이를 조금 띄움). 둘 다 가운데 정렬.
## 2번 큰 모니터·3번 터치·1번 매트가 같이 써요. 글자는 ScreenViews.TITLE / TITLE_EN.

const EN_RATIO := 0.45

var _kr: Label
var _en: Label


## kr_size: 윗줄 글자 크기. outline: 테두리 두께(0 이면 없음, 6 이하로 써요. 두꺼우면 글자가 뭉개져요)
func setup(kr_size: int, color: Color, outline_color := Color(0, 0, 0, 0), outline := 0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline = mini(outline, 6)
	_kr = _label(ScreenViews.TITLE, color, outline_color, outline)
	_kr.add_theme_font_override("font", ScreenViews.title_font())
	_en = _label(ScreenViews.TITLE_EN, color, outline_color, outline / 2)
	_en.add_theme_font_override("font", ScreenViews.spaced_font(3))
	resize_to(kr_size)


## 글자 크기를 바꾸고 가운데 정렬용 칸을 다시 맞춰요. 높이는 두 줄 합쳐서 알아서 정해요.
func resize_to(kr_size: int, width := -1.0) -> void:
	var en_size := int(round(kr_size * EN_RATIO))
	_kr.add_theme_font_size_override("font_size", kr_size)
	_en.add_theme_font_size_override("font_size", en_size)
	var w := width if width > 0.0 else size.x
	var kr_h := kr_size * 1.25
	var en_h := en_size * 1.35
	_kr.position = Vector2.ZERO
	_kr.size = Vector2(w, kr_h)
	_en.position = Vector2(0, kr_h * 0.92)
	_en.size = Vector2(w, en_h)
	size = Vector2(w, _en.position.y + en_h)
	custom_minimum_size = size


func _label(text: String, color: Color, outline_color: Color, outline: int) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", outline_color)
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

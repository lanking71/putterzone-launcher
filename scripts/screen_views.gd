class_name ScreenViews
extends RefCounted
## 화면 3개의 내용을 만들어요. (지금은 제목만. 카드와 소개는 다음 단계에서 채워요)

const TITLE := "퍼터존 게임 천국"


static func _fill(parent: Control, bg: Color) -> void:
	parent.set_anchors_preset(Control.PRESET_FULL_RECT)
	var rect := ColorRect.new()
	rect.color = bg
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(rect)


static func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


## 1번 화면 (프로젝터 → 매트): 검은 바탕에 흰 글씨
static func build_mat() -> Control:
	var root := Control.new()
	_fill(root, Color.BLACK)
	root.add_child(_label(TITLE, 200, Color.WHITE))
	return root


## 2번 화면 (큰 모니터): 제목 + 안내
static func build_monitor() -> Control:
	var root := Control.new()
	_fill(root, Color(0.05, 0.12, 0.25))
	var title := _label(TITLE, 150, Color.WHITE)
	title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	title.offset_bottom = -520
	root.add_child(title)
	var hint := _label("터치 화면에서 게임을 골라 주세요", 80, Color(0.8, 0.9, 1.0))
	hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	hint.offset_top = 600
	root.add_child(hint)
	return root


## 3번 화면 (터치 모니터): 지금은 제목만
static func build_touch() -> Control:
	var root := Control.new()
	_fill(root, Color(0.97, 0.97, 0.94))
	var title := _label("⛳ " + TITLE, 90, Color(0.1, 0.2, 0.35))
	title.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	title.offset_top = 40
	root.add_child(title)
	return root

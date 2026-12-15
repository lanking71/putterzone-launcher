class_name ScreenViews
extends RefCounted
## 1번 화면(매트) 내용. 2번은 monitor_view.gd, 3번은 touch_screen.gd 예요.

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

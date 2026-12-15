class_name Ribbon
extends Control
## 카드 모서리에 다는 리본 (NEW, 🔥 인기). 끝이 제비 꼬리 모양이고 접힌 자국이 있어요.

var _color := Color.RED


func setup(text: String, color: Color, width := 120.0) -> void:
	_color = color
	size = Vector2(width, 44)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.position = Vector2(0, -3)
	l.size = Vector2(width - 14, 44)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", color.darkened(0.6))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	# 그림자
	draw_colored_polygon(PackedVector2Array([Vector2(-6, 5), Vector2(w + 2, 5), Vector2(w - 12, h / 2 + 5), Vector2(w + 2, h + 5), Vector2(-6, h + 5)]), Color(0, 0, 0, 0.35))
	# 접힌 자국 (리본 뒤쪽)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, h), Vector2(0, h), Vector2(0, h + 12)]), _color.darkened(0.55))
	# 몸통
	draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(w, 0), Vector2(w - 14, h / 2), Vector2(w, h), Vector2(-12, h)]), _color)
	# 윗면 반짝임
	draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(w, 0), Vector2(w - 5, h * 0.18), Vector2(-12, h * 0.4)]), Color(1, 1, 1, 0.28))

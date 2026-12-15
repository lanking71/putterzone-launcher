class_name ChosungSearch
extends Control
## "🔍 찾기": 한글 자판 대신 초성 버튼(ㄱ ㄴ ㄷ …)으로 찾아요. 누를 때마다 바로 걸러져요.

signal changed(query: String)

var query := ""
var _shown: Label


func setup(current: String) -> void:
	query = current
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 40
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(210, 170)
	panel.size = Vector2(1500, 700)
	panel.add_theme_stylebox_override("panel", ScreenViews.panel_style())
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	_shown = Label.new()
	_shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shown.custom_minimum_size.y = 110
	_shown.add_theme_font_size_override("font_size", 80)
	_shown.add_theme_color_override("font_color", Color("#1B2A3A"))
	box.add_child(_shown)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	box.add_child(grid)
	for k in GameFilter.KEYS:
		var b := _button(k, 56, Vector2(190, 130))
		b.pressed.connect(func() -> void: _update_query(query + k))
		grid.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var back := _button("⌫ 한 칸 지우기", 38, Vector2(0, 110))
	back.pressed.connect(func() -> void: _update_query(query.left(-1)))
	var clear := _button("모두 지우기", 38, Vector2(0, 110))
	clear.pressed.connect(func() -> void: _update_query(""))
	var done := _button("완료", 44, Vector2(0, 110))
	done.pressed.connect(queue_free)
	for b in [back, clear, done]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_refresh()


func _button(text: String, font_size: int, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	ScreenViews.style_light_button(b)
	return b


func _update_query(value: String) -> void:
	query = value
	_refresh()
	changed.emit(query)


func _refresh() -> void:
	_shown.text = query if query != "" else "초성을 눌러 보세요 (예: ㅂ → 볼링)"
	_shown.add_theme_font_size_override("font_size", 80 if query != "" else 38)

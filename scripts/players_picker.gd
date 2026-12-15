class_name PlayersPicker
extends Control
## "👥 인원" 을 누르면 뜨는 창: [전체] [1명] [2명] … 고르면 그 인원이 할 수 있는 게임만 보여요.

signal picked(players: int)   ## 0 = 전체


func setup(max_players: int, current: int) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 40
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)   # 뒤쪽 화면이 눌리지 않게 막아요
	var panel := PanelContainer.new()
	panel.position = Vector2(360, 260)
	panel.size = Vector2(1200, 520)
	panel.add_theme_stylebox_override("panel", ScreenViews.panel_style())
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	panel.add_child(box)
	var title := Label.new()
	title.text = "몇 명이 하나요?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color("#1B2A3A"))
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	box.add_child(grid)
	_add(grid, "전체", 0, current == 0)
	for n in range(1, max_players + 1):
		_add(grid, "%d명" % n, n, current == n)
	var close := Button.new()
	close.text = "닫기"
	close.custom_minimum_size.y = 90
	close.add_theme_font_size_override("font_size", 40)
	ScreenViews.style_light_button(close, Color("#ECEFF1"))
	close.pressed.connect(queue_free)
	box.add_child(close)


func _add(parent: Control, text: String, value: int, on: bool) -> void:
	var b := Button.new()
	b.text = ("✔ " if on else "") + text
	b.custom_minimum_size = Vector2(260, 110)
	b.add_theme_font_size_override("font_size", 44)
	ScreenViews.style_light_button(b, Color("#2F6FD6") if on else Color.WHITE, Color.WHITE if on else Color("#1B2A3A"))
	b.pressed.connect(func() -> void:
		picked.emit(value)
		queue_free())
	parent.add_child(b)

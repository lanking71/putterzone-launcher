class_name CalibrationPanel
extends Control
## 제어 모니터를 보고 프로젝터의 보정을 편집해요. 모든 조작은 MatCalibration에 전달해요.

signal align_requested

const DESIGN := Vector2(1920, 1080)
var calibration: MatCalibration
var _preview := Control.new()
var _mode_label: Label
var _selected_label: Label
var _points: Array[Button] = []
var _center: Button
var _radius: Button
var _fine: Button
var _coarse: Button
var _rotate: Button
var _align: Button
var _undo: Button


func _ready() -> void:
	size = DESIGN
	var back := ColorRect.new()
	back.color = Color("102521")
	back.size = DESIGN
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(back)
	_label("매트 키보드 보정", Rect2(36, 18, 1120, 70), 48)
	_mode_label = _label("", Rect2(36, 90, 1120, 62), 33)
	_preview.position = Vector2(36, 160)
	_preview.size = Vector2(1120, 630)
	_preview.clip_contents = true
	_preview.draw.connect(_draw_preview)
	add_child(_preview)
	_align = _button("자동 정렬 (A)", Rect2(36, 808, 320, 76), func(): align_requested.emit())
	_undo = _button("정렬 취소 (Z)", Rect2(368, 808, 320, 76), func(): calibration.undo_align())
	_label("숫자 1~4: 점 선택   ·   Page Up/Down: 다음 점   ·   Home/End: 출발 원", Rect2(36, 898, 1120, 60), 29)
	_label("방향키 1px · Shift+방향키 10px · Enter/C 저장 · Esc 취소", Rect2(36, 966, 1120, 70), 31)
	_selected_label = _label("", Rect2(1200, 24, 684, 100), 40)
	for i in range(4):
		var rect := Rect2(1200 + (i % 2) * 348, 138 + floori(i / 2.0) * 85, 336, 76)
		_points.append(_button("", rect, func(): calibration.select_number(i + 1)))
	_center = _button("원 중심 (Home)", Rect2(1200, 310, 336, 76), func(): calibration.select_target(MatCalibration.CENTER_TARGET))
	_radius = _button("원 크기 (End)", Rect2(1548, 310, 336, 76), func(): calibration.select_target(MatCalibration.RADIUS_TARGET))
	_button("◀ 이전 점", Rect2(1200, 396, 336, 68), func(): calibration.select_next(-1))
	_button("다음 점 ▶", Rect2(1548, 396, 336, 68), func(): calibration.select_next(1))
	_button("↑", Rect2(1462, 474, 160, 76), func(): calibration.move_selected(Vector2.UP))
	_button("←", Rect2(1290, 560, 160, 76), func(): calibration.move_selected(Vector2.LEFT))
	_button("↓", Rect2(1462, 560, 160, 76), func(): calibration.move_selected(Vector2.DOWN))
	_button("→", Rect2(1634, 560, 160, 76), func(): calibration.move_selected(Vector2.RIGHT))
	_fine = _button("1 픽셀", Rect2(1200, 650, 336, 70), func(): calibration.set_step(false))
	_coarse = _button("10 픽셀", Rect2(1548, 650, 336, 70), func(): calibration.set_step(true))
	_rotate = _button("", Rect2(1200, 734, 684, 82), func(): calibration.toggle_rotation())
	_button("저장 (Enter / C)", Rect2(1200, 834, 336, 112), func(): calibration.end())
	_button("취소 (Esc)", Rect2(1548, 834, 336, 112), func(): calibration.cancel())
	_label("현재 화면을 보며 조절하세요", Rect2(1200, 958, 684, 65), 30)
	visible = false


func _label(text: String, rect: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("e5eee8"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _button(text: String, rect: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 34)
	button.pressed.connect(action)
	add_child(button)
	return button


func fit(screen: Vector2) -> void:
	var factor := minf(screen.x / DESIGN.x, screen.y / DESIGN.y)
	scale = Vector2.ONE * factor
	position = (screen - DESIGN * factor) / 2.0


func refresh() -> void:
	visible = calibration != null and calibration.active
	if not visible:
		return
	_mode_label.text = MatCalibration.MODE_NAMES[calibration.mode]
	_selected_label.text = "선택: %s" % calibration.target_name(calibration.selected)
	for i in range(_points.size()):
		var available := i < calibration._number_order.size()
		var button := _points[i]
		button.disabled = not available
		if available:
			var target := calibration._number_order[i]
			button.text = calibration.target_name(target)
			_highlight(button, target == calibration.selected)
		else:
			button.text = str(i + 1)
			_highlight(button, false)
	_highlight(_center, calibration.selected == MatCalibration.CENTER_TARGET)
	_highlight(_radius, calibration.selected == MatCalibration.RADIUS_TARGET)
	_highlight(_fine, calibration.step_pixels == 1)
	_highlight(_coarse, calibration.step_pixels == 10)
	_rotate.text = "매트 180도 돌리기 (T): %s" % ("켬" if calibration.mapping.rotate_180 else "끔")
	_align.disabled = not calibration.can_align()
	_undo.disabled = not calibration.can_undo_align()
	_preview.queue_redraw()


func _highlight(button: Button, on: bool) -> void:
	button.modulate = Color("ffd77c") if on else Color.WHITE


func _draw_preview() -> void:
	if calibration == null or not calibration.active:
		return
	_preview.draw_rect(Rect2(Vector2.ZERO, _preview.size), Color("173e34"))
	calibration.draw_surface(_preview, Rect2(Vector2(48, 27), _preview.size - Vector2(96, 54)))

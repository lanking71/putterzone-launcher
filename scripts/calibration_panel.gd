class_name CalibrationPanel
extends Control
## 제어 모니터를 보고 프로젝터의 보정을 편집해요. 모든 조작은 MatCalibration에 전달해요.

signal align_requested

const DESIGN := Vector2(1920, 1080)
var calibration: MatCalibration
var link: MarkerLink
var _engine_auto: Button
var _engine_manual: Button
var _link_box := Control.new()
var _link_title: Label
var _link_state: Label
var _link_detail: Label
var _link_save: Button
var _link_retry: Button
var _link_cancel: Button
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
var _manual: Button
var _auto: Button
var _inset_zero: Button
var _inset_150: Button
var _save: Button
var _cancel: Button
var _warning: Label
var _help: Label
var _edit_buttons: Array[Button] = []
var _all: Button
var _off: Button


func _ready() -> void:
	size = DESIGN
	var back := ColorRect.new()
	back.color = Color("102521")
	back.size = DESIGN
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(back)
	_label("매트 키보드 보정", Rect2(36, 18, 1120, 70), 48)
	_mode_label = _label("", Rect2(36, 90, 1120, 62), 33)
	_preview.position = Vector2(100, 160)
	_preview.size = Vector2(992, 558)
	_preview.clip_contents = true
	_preview.draw.connect(_draw_preview)
	add_child(_preview)
	_align = _button("반듯하게 펴기 (A)", Rect2(36, 730, 550, 68), func(): align_requested.emit())
	_undo = _button("펴기 취소 (Z)", Rect2(598, 730, 558, 68), func(): calibration.undo_align())
	_manual = _button("수동 정렬 (M)", Rect2(36, 812, 320, 76), func():
		if calibration.view == MatCalibration.View.MANUAL: calibration.cancel_view()
		else: calibration.start_manual())
	_auto = _button("자동 점등", Rect2(368, 812, 250, 76), func(): calibration.start_auto())
	_inset_zero = _button("0 mm", Rect2(630, 812, 250, 76), func(): calibration.set_marker_inset(0))
	_inset_150 = _button("150 mm", Rect2(892, 812, 264, 76), func(): calibration.set_marker_inset(150))
	_warning = _label("", Rect2(36, 897, 1120, 60), 30)
	_warning.add_theme_color_override("font_color", Color("ffd77c"))
	_help = _label("", Rect2(36, 966, 1120, 70), 31)
	_selected_label = _label("", Rect2(1200, 24, 684, 100), 40)
	for i in range(4):
		var rect := Rect2(1200 + (i % 2) * 348, 138 + floori(i / 2.0) * 85, 336, 76)
		_points.append(_button("", rect, func():
			if calibration.view == MatCalibration.View.MANUAL: calibration.show_marker(i + 1)
			else: calibration.select_number(i + 1)))
	_center = _button("원 중심 (Home)", Rect2(1200, 310, 336, 76), func(): calibration.select_target(MatCalibration.CENTER_TARGET))
	_radius = _button("원 크기 (End)", Rect2(1548, 310, 336, 76), func(): calibration.select_target(MatCalibration.RADIUS_TARGET))
	_all = _button("네 점 + 숫자 (M)", Rect2(1200, 310, 336, 76), func(): calibration.start_manual())
	_off = _button("모두 끄기 (0)", Rect2(1548, 310, 336, 76), func(): calibration.show_marker(0))
	_edit_buttons.append(_button("◀ 이전 점", Rect2(1200, 396, 336, 68), func(): calibration.select_next(-1)))
	_edit_buttons.append(_button("다음 점 ▶", Rect2(1548, 396, 336, 68), func(): calibration.select_next(1)))
	_edit_buttons.append(_button("↑", Rect2(1462, 474, 160, 76), func(): calibration.move_selected(Vector2.UP)))
	_edit_buttons.append(_button("←", Rect2(1290, 560, 160, 76), func(): calibration.move_selected(Vector2.LEFT)))
	_edit_buttons.append(_button("↓", Rect2(1462, 560, 160, 76), func(): calibration.move_selected(Vector2.DOWN)))
	_edit_buttons.append(_button("→", Rect2(1634, 560, 160, 76), func(): calibration.move_selected(Vector2.RIGHT)))
	_fine = _button("1 픽셀", Rect2(1200, 650, 336, 70), func(): calibration.set_step(false))
	_coarse = _button("10 픽셀", Rect2(1548, 650, 336, 70), func(): calibration.set_step(true))
	_rotate = _button("", Rect2(1200, 734, 684, 82), func(): calibration.toggle_rotation())
	_save = _button("저장 (Enter / C)", Rect2(1200, 834, 336, 112), func(): calibration.end())
	_cancel = _button("취소 (Esc)", Rect2(1548, 834, 336, 112), func(): calibration.cancel_view())
	_engine_auto = _button("자동 캘리브레이션", Rect2(1200, 958, 336, 92), func(): link.start("auto"))
	_engine_manual = _button("수동 캘리브레이션", Rect2(1548, 958, 336, 92), func(): link.start("manual"))
	_engine_auto.hide()
	_engine_manual.hide()
	_build_link_box()
	_link_box.hide()
	visible = false


func _build_link_box() -> void:
	_cover(_link_box)
	_link_title = _label("", Rect2(1200, 24, 684, 70), 48, _link_box)
	_link_state = _label("", Rect2(1200, 104, 684, 204), 36, _link_box)
	_link_detail = _label("", Rect2(1200, 310, 684, 330), 32, _link_box)
	_link_detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_link_detail.add_theme_color_override("font_color", Color("ffd77c"))
	for label in [_link_state, _link_detail]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_link_save = _button("저장", Rect2(1200, 660, 684, 120), func(): link.save(), _link_box)
	_link_retry = _button("다시 하기", Rect2(1200, 796, 684, 104), func(): link.retry(), _link_box)
	_link_cancel = _button("취소 (Esc)", Rect2(1200, 932, 684, 104), func(): link.cancel(), _link_box)
	_label("왼쪽 그림이 지금 매트에 비치는 모습이에요.\n'저장'을 누르기 전에는 볼트래커의 예전 값이 바뀌지 않아요.", Rect2(36, 820, 1120, 120), 32, _link_box)


## 다른 버튼을 덮어서 잘못 누르지 않게 해요
func _cover(box: Control) -> void:
	add_child(box)
	for rect in [Rect2(1180, 0, 740, 1080), Rect2(0, 796, 1180, 284)]:
		var cover := ColorRect.new()
		cover.color = Color("102521")
		cover.position = rect.position
		cover.size = rect.size
		cover.mouse_filter = Control.MOUSE_FILTER_STOP
		box.add_child(cover)


func _label(text: String, rect: Rect2, font_size: int, parent: Node = self) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("e5eee8"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(text: String, rect: Rect2, action: Callable, parent: Node = self) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 34)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func fit(screen: Vector2) -> void:
	var factor := minf(screen.x / DESIGN.x, screen.y / DESIGN.y)
	scale = Vector2.ONE * factor
	position = (screen - DESIGN * factor) / 2.0


func refresh() -> void:
	visible = calibration != null and calibration.active
	if not visible:
		return
	var editing := calibration.view == MatCalibration.View.EDIT
	var auto := calibration.view == MatCalibration.View.AUTO
	var manual := calibration.view == MatCalibration.View.MANUAL
	var single := manual and calibration.manual_number != -1
	var corners := calibration.mode == MatCalibration.Mode.CORNERS
	_mode_label.add_theme_font_size_override("font_size", 33)
	_mode_label.text = MatCalibration.MODE_NAMES[calibration.mode]
	if editing and calibration._just_aligned:
		_mode_label.text = "네 모서리를 다시 확인하세요"
	_mode_label.modulate = Color("ffd77c") if not editing or calibration._just_aligned else Color.WHITE
	_selected_label.text = "선택: %s" % calibration.target_name(calibration.selected)
	if not editing:
		_mode_label.text = "자동 점등" if auto else "수동 정렬"
		_selected_label.text = ("%d번 점등" % calibration.lit_number if calibration.lit_number else "전체 소등") if auto else "네 점과 큰 숫자"
		if single:
			_selected_label.text = "%d번 점만 켰어요" % calibration.manual_number if calibration.manual_number else "모두 껐어요"
	for i in range(_points.size()):
		var available := i < calibration._number_order.size()
		var button := _points[i]
		button.disabled = not available or auto
		if available:
			var target := calibration._number_order[i]
			button.text = "%d번 점만 (%d)" % [i + 1, i + 1] if manual else calibration.target_name(target)
			_highlight(button, (editing and target == calibration.selected) or (auto and i + 1 == calibration.lit_number) or (manual and calibration.manual_number == i + 1))
		else:
			button.text = str(i + 1)
			_highlight(button, false)
	_highlight(_center, calibration.selected == MatCalibration.CENTER_TARGET)
	_highlight(_radius, calibration.selected == MatCalibration.RADIUS_TARGET)
	_highlight(_fine, calibration.step_pixels == 1)
	_highlight(_coarse, calibration.step_pixels == 10)
	_rotate.text = "매트 180도 돌리기 (T): %s" % ("켬" if calibration.mapping.rotate_180 else "끔")
	_rotate.disabled = auto or single
	_align.disabled = not calibration.can_align()
	_undo.disabled = not editing or not calibration.can_undo_align()
	for button in _edit_buttons + [_center, _radius, _fine, _coarse]:
		button.disabled = not editing
		button.visible = editing
	_all.visible = manual
	_off.visible = manual
	_highlight(_all, manual and calibration.manual_number == -1)
	_highlight(_off, manual and calibration.manual_number == 0)
	_align.visible = editing
	_undo.visible = editing
	_manual.disabled = not corners or auto
	_manual.text = "편집 화면으로" if manual else "수동 정렬 (M)"
	_auto.disabled = not corners or auto
	_inset_zero.disabled = not corners or auto
	_inset_150.disabled = not corners or auto
	_highlight(_inset_zero, calibration.mapping.marker_inset_mm == 0.0)
	_highlight(_inset_150, calibration.mapping.marker_inset_mm == 150.0)
	_save.disabled = auto or single
	_cancel.text = "취소 (Esc)" if editing else ("점등 취소 (Esc)" if auto else "편집 복귀 (Esc)")
	_help.text = "방향키 1px · Shift+방향키 10px · Enter/C 저장 · Esc 취소" if editing else ("0.5초씩 점등·소등 · Esc 점등 취소" if auto else "1~4 한 점 · 0 소등 · M 네 점 · Esc 편집 복귀")
	var clipped := calibration.clipped_numbers()
	var numbers := PackedStringArray()
	for number in clipped:
		numbers.append(str(number))
	_warning.text = "⚠ %s번 흰점 일부 잘림" % ", ".join(numbers) if not numbers.is_empty() else ("흰점 중심 여백 %s mm · 지름 80 mm" % str(calibration.mapping.marker_inset_mm) if corners else "")
	_refresh_link()
	_preview.queue_redraw()


func _refresh_link() -> void:
	var on := link != null and link.available()
	_engine_auto.visible = on and calibration.view == MatCalibration.View.EDIT
	_engine_manual.visible = _engine_auto.visible
	if calibration.link_on:
		_mode_label.text = "볼트래커와 캘리브레이션 중"
		_selected_label.text = ""
	elif link != null and link.notice != "" and calibration.view == MatCalibration.View.EDIT:
		_mode_label.text = link.notice
		_mode_label.add_theme_font_size_override("font_size", 25 if link.notice.length() >= 36 else 33)
	elif _engine_auto.visible:
		_help.text = "볼트래커 연결됨 · 카메라 보정 방법을 선택하세요"
	_link_box.visible = calibration.link_on
	if not calibration.link_on:
		return
	_link_title.text = "수동 캘리브레이션" if link.mode == "manual" else "자동 캘리브레이션"
	_link_state.text = link.state_text()
	var warning := calibration.link_warning()
	_link_detail.text = link.detail_text() + ("" if warning == "" else "\n" + warning)
	_link_save.disabled = not link.can_save()
	_link_retry.disabled = not link.can_retry()
	_link_cancel.text = "기다리지 않고 돌아가기 (Esc)" if link.phase == MarkerLink.Phase.SAVING else "취소 (Esc)"


func _highlight(button: Button, on: bool) -> void:
	button.modulate = Color("ffd77c") if on else Color.WHITE


func _draw_preview() -> void:
	if calibration == null or not calibration.active:
		return
	_preview.draw_rect(Rect2(Vector2.ZERO, _preview.size), Color.BLACK)
	calibration.draw_surface(_preview, Rect2(Vector2.ZERO, _preview.size))

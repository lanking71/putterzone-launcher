class_name MatCalibration
extends Node2D
## 1번 매트 화면에서 "프로젝터 그림 ↔ 실제 매트" 를 맞추는 도구예요. C 키로 켜고 끕니다.
## Tab 키로 방법을 바꿔요. Enter/C 저장, Esc 취소.
##
## 방법 1) 모서리 + 공 맞추기
##   빨간 점 4개를 매트 네 모서리에 끌어 맞춰요 (예전과 같아요).
##   더 정확하게: 공을 쳐서 멈추면 그 자리에 주황 동그라미가 생겨요 (볼트래커가 "여기 멈췄다" 고 한 곳).
##   주황 동그라미를 마우스로 끌어서 진짜 공 위에 올려 놓으세요.
##   매트 여기저기(네 귀퉁이 쪽 + 가운데)에서 4번 이상 하면 아주 잘 맞아요.
##   Backspace = 마지막 점 지우기
## 방법 2) 홀컵 맞추기 (볼트래커가 홀컵 자리를 보내 줬을 때만)
##   파란 동그라미를 진짜 홀컵 위에 끌어 놓아요. 4개 이상.
## 방법 3) 모서리 맞추기 (기본)
##   빨간 점 4개를 매트 네 모서리에 맞춰요.
##   1~4는 실제 투영 화면의 왼쪽 위부터 시계 방향이에요. 원본 좌표는 그대로예요.
##
## 출발 원(로고): 원 안쪽을 끌면 옮기고, 가장자리를 끌면 크기가 바뀌어요. 저장은 C.
##
## 자동 정렬 (방법 1, 3 에서): 빨간 점을 얼추 맞춘 뒤 A 키나 "자동 정렬" 버튼을 누르면 반듯해져요.
## 바로 한 번 더 누르거나 Z 키를 누르면 정렬 전으로 되돌려요.

signal finished(saved: bool)
## 방법이 바뀌었거나 점이 늘었어요 (모니터 안내 글씨를 바꿔요)
signal mode_changed
## 화면의 "자동 정렬" 버튼을 눌렀어요 (main 이 F2 설정을 보고 toggle_align 을 불러요)
signal align_pressed

enum Mode { BALL, HOLES, CORNERS }
enum View { EDIT, MANUAL, AUTO, LINK }

var link_on := false
var link_points := {}
var link_show: Array[int] = []
var link_token := 0
var drawn_token := -1
var _previous_z := 0

const MARKER_RADIUS_MM := MatMarkers.DOT_MM / 2.0
const PHASE_SECONDS := 0.5
const POINT_SEQUENCE := [0, 1, 0, 2, 0, 3, 0, 4, 0]

const HANDLE_RADIUS := 26.0
const NAMES := ["1 왼쪽 위", "2 오른쪽 위", "3 오른쪽 아래", "4 왼쪽 아래"]
const MODE_NAMES := ["모서리 + 공 맞추기", "홀컵 맞추기", "모서리 맞추기"]
## 직접 맞춘 점을 얼마나 더 믿을지 (안 맞춘 점 = 1)
const MOVED_WEIGHT := 20.0

var mapping: MatMapping
var active := false
var mode := Mode.CORNERS
var view := View.EDIT
var lit_number := 0
## -1 = 네 점과 숫자, 0 = 모두 끔, 1~4 = 한 점만
var manual_number := -1
var _previous_view := View.EDIT
var _phase := 0
var _phase_drawn := false
var _phase_presented := false
var _phase_elapsed := 0.0
var selected := 0
var step_pixels := 1
const CENTER_TARGET := -1
const RADIUS_TARGET := -2
var _number_order: Array[int] = []
var _original := {}
## 화면에 보이는 손잡이 위치 (픽셀)
var _points := PackedVector2Array()
## 손잡이마다 매트 mm 위치 (모서리 맞추기에서는 안 써요)
var _mm: Array[Vector2] = []
## 사람이 직접 옮긴 손잡이인지
var _moved: Array[bool] = []
## 공 맞추기: 앞의 4개는 매트 모서리(보이지 않는 받침점), 그 뒤가 공 점이에요
const BALL_ANCHORS := 4
var _dragging := -1
var _handle_grab := Vector2.ZERO
## 출발 원을 끄는 중인지: "" / "move" / "size"
var _circle_drag := ""
## 옮길 때 잡은 자리와 원 가운데의 차이 (mm)
var _grab := Vector2.ZERO
## 가장자리를 잡았다고 쳐주는 두께 (픽셀)
const RIM_PX := 30.0
## 마지막 자동 정렬 바로 전 모습 (비어 있으면 되돌릴 것이 없어요)
var _before_align := {}
## 정렬한 뒤 아직 아무것도 안 바꿨는지 (그러면 A 를 한 번 더 누를 때 되돌려요)
var _just_aligned := false
var _align_button := Button.new()


func _ready() -> void:
	visible = false
	z_index = 20
	set_process(false)
	RenderingServer.frame_post_draw.connect(_on_frame_drawn)
	# 화면의 "자동 정렬" 버튼 (마우스로 점을 맞추다가 바로 누를 수 있게 매트 아래 가운데에 둬요)
	_align_button.position = Vector2(760, 950)
	_align_button.size = Vector2(400, 66)
	_align_button.focus_mode = Control.FOCUS_NONE
	_align_button.add_theme_font_size_override("font_size", 30)
	_align_button.pressed.connect(func(): align_pressed.emit())
	add_child(_align_button)
	_refresh_align_button()


## 맞추기 시작: 홀컵을 받았으면 홀컵 맞추기, 아니면 공 맞추기
func begin(map: MatMapping) -> void:
	if mapping != null and mapping.changed.is_connected(_on_mapping_changed):
		mapping.changed.disconnect(_on_mapping_changed)
	_stop_sequence()
	mapping = map
	_original = {"corners": map.corners.duplicate(), "start": map.custom_start,
		"rotated": map.rotate_180, "calibrated": map.calibrated, "marker_inset_mm": map.marker_inset_mm}
	view = View.EDIT
	manual_number = -1
	mapping.changed.connect(_on_mapping_changed)
	# 연결 중 HELLO가 들어와도 편집한 모서리를 기본값으로 바꾸지 않아요.
	mapping.calibrated = true
	_circle_drag = ""
	active = true
	visible = true
	step_pixels = 1
	_start_mode(Mode.CORNERS)


func has_holes() -> bool:
	return mapping != null and mapping.holes.size() >= 4


## Tab 키: 모서리 + 공 맞추기 ↔ 홀컵 맞추기 (볼트래커가 홀컵 자리를 보내 줬을 때만)
func toggle_mode() -> void:
	if not active or view != View.EDIT:
		return
	match mode:
		Mode.CORNERS: _start_mode(Mode.BALL)
		Mode.BALL: _start_mode(Mode.HOLES if has_holes() else Mode.CORNERS)
		Mode.HOLES: _start_mode(Mode.CORNERS)


## 공 맞추기에서 공 점이 몇 개인지
func ball_count() -> int:
	return maxi(_points.size() - BALL_ANCHORS, 0) if mode == Mode.BALL else 0


func _start_mode(new_mode: int) -> void:
	mode = new_mode
	_dragging = -1
	_forget_align()
	_points = PackedVector2Array()
	_mm.clear()
	_moved.clear()
	match mode:
		Mode.HOLES:
			for hole in mapping.holes:
				_add_handle(Vector2(float(hole["x_mm"]), float(hole["y_mm"])))
		Mode.BALL:
			for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				_add_handle(uv * mapping.mat_mm)
		Mode.CORNERS:
			_points = mapping.corners.duplicate()
	_update_numbers()
	selected = _number_order[0] if not _number_order.is_empty() else CENTER_TARGET
	_refresh_align_button()
	queue_redraw()
	mode_changed.emit()


func _add_handle(mm: Vector2) -> void:
	_mm.append(mm)
	_points.append(mapping.mm_to_pixel(mm))
	_moved.append(false)


## 볼트래커가 공이 멈췄다고 알려 줬어요 (main 이 불러요). 공 맞추기면 점을 하나 더해요.
func add_ball_stop(mm: Vector2) -> void:
	if not active or view != View.EDIT or mode != Mode.BALL or mm.x < 0:
		return
	_add_handle(mm)
	_number_order.append(_points.size() - 1)
	if can_undo_align():  # 정렬 전 모습에도 새 공 점을 넣어 둬야 되돌려도 안 없어져요
		_before_align.points.append(_points[-1])
		_before_align.mm.append(mm)
		_before_align.moved.append(false)
	_edited()
	queue_redraw()
	mode_changed.emit()


## 맞춘 점들로 모서리를 다시 계산하고, 안 옮긴 점은 새 계산 자리로 옮겨요.
func _fit() -> bool:
	var weights := []
	for moved in _moved:
		weights.append(MOVED_WEIGHT if moved else 1.0)
	if mapping.fit_to_points(Array(_mm), Array(_points), weights):
		for i in range(_points.size()):
			if not _moved[i]:
				_points[i] = mapping.mm_to_pixel(_mm[i])
		return true
	return false


## 맞추기 끝: 저장하고 방송해요.
func end() -> void:
	if not active or link_on or view == View.AUTO or (view == View.MANUAL and manual_number != -1):
		return
	SettingsStore.set_values("display", {"mat_rotate": mapping.rotate_180, "mat_full_window": mapping.full_window})
	# 여백만 바꾼 경우 공용 파일의 원래 해상도와 모서리 소수점까지 유지해요.
	var inset_only: bool = (mapping.marker_inset_mm != _original.marker_inset_mm
		and mapping.corners == _original.corners
		and mapping.custom_start == _original.start
		and mapping.rotate_180 == _original.rotated)
	mapping.save(inset_only)
	_close(true)


func cancel() -> void:
	if not active or link_on:
		return
	mapping.custom_start = _original.start
	mapping.rotate_180 = _original.rotated
	mapping.calibrated = _original.calibrated
	mapping.marker_inset_mm = _original.marker_inset_mm
	mapping.set_corners(_original.corners)
	_close(false)


func _close(saved: bool) -> void:
	_stop_sequence()
	view = View.EDIT
	mapping.changed.disconnect(_on_mapping_changed)
	active = false
	visible = false
	_dragging = -1
	_circle_drag = ""
	_original.clear()
	finished.emit(saved)


## Backspace: 공 맞추기에서 마지막 공 점을 지워요.
func remove_last() -> void:
	if mode != Mode.BALL or ball_count() == 0:
		return
	_points.remove_at(_points.size() - 1)
	_number_order.erase(_points.size())
	if selected >= _points.size():
		selected = _number_order[-1]
	_mm.pop_back()
	_moved.pop_back()
	if can_undo_align():
		_before_align.points.resize(_points.size())
		_before_align.mm.resize(_points.size())
		_before_align.moved.resize(_points.size())
	_edited()
	_fit()
	queue_redraw()
	mode_changed.emit()


## 자동 정렬을 할 수 있는 화면인지 (빨간 점이 있는 방법만)
func can_align() -> bool:
	return active and mode != Mode.HOLES and view == View.EDIT


func can_undo_align() -> bool:
	return not _before_align.is_empty()


## A 키 / "자동 정렬" 버튼: 정렬해요. 방금 정렬했고 아무것도 안 바꿨으면 되돌려요.
func toggle_align(allow_trapezoid := false) -> void:
	if _just_aligned:
		undo_align()
	else:
		align(allow_trapezoid)


## 빨간 점 4개를 반듯하게 정리해요.
func align(allow_trapezoid := false) -> void:
	if not can_align():
		return
	_before_align = {"points": Array(_points), "mm": _mm.duplicate(),
		"moved": _moved.duplicate(), "corners": mapping.corners.duplicate()}
	_dragging = -1
	var quad := MatMapping.aligned_quad(_points.slice(0, 4), allow_trapezoid)
	if not mapping.set_corners(quad):
		_forget_align()
		return
	for i in range(4):
		_points[i] = quad[i]
	if mode == Mode.BALL:
		for i in range(BALL_ANCHORS):
			_moved[i] = true
		# 공 점은 반듯해진 격자를 따라가요 (되돌리면 맞춰 둔 자리도 돌아와요)
		for i in range(BALL_ANCHORS, _points.size()):
			_moved[i] = false
			_points[i] = mapping.mm_to_pixel(_mm[i])
	_just_aligned = true
	_refresh_align_button()
	queue_redraw()
	mode_changed.emit()


## Z 키: 마지막 자동 정렬 전으로 되돌려요. (정렬 뒤에 마우스로 고친 것도 같이 되돌아가요)
func undo_align() -> void:
	if not active or view != View.EDIT or not can_undo_align():
		return
	_points = PackedVector2Array(_before_align.points)
	_mm = _before_align.mm
	_moved = _before_align.moved
	mapping.set_corners(_before_align.corners)
	_dragging = -1
	_forget_align()
	queue_redraw()
	mode_changed.emit()


func _forget_align() -> void:
	_before_align = {}
	_just_aligned = false
	_refresh_align_button()


## 정렬 뒤에 뭔가 바꿨어요: 이제 A 는 "다시 정렬" 이에요. (Z 로는 여전히 되돌릴 수 있어요)
func _edited() -> void:
	if _just_aligned:
		_just_aligned = false
		_refresh_align_button()


func _refresh_align_button() -> void:
	_align_button.text = "펴기 전으로 (A / Z)" if _just_aligned else "반듯하게 펴기 (A)"
	_align_button.visible = mode != Mode.HOLES and view == View.EDIT
	if mapping != null:
		_align_button.position = projection_transform().affine_inverse() * Vector2(760, 970)
		_align_button.rotation = PI if mapping.rotate_180 else 0.0


## 손잡이를 끌어 옮겨요. (마우스)
func drag_handle(index: int, pixel: Vector2) -> void:
	if view != View.EDIT or index < 0 or index >= _points.size():
		return
	selected = index
	var before := _points[index]
	if mode == Mode.CORNERS:
		var candidate := _points.duplicate()
		candidate[index] = pixel
		if mapping.set_corners(candidate):
			_points = candidate
			_edited()
	else:
		var was_moved := _moved[index]
		_moved[index] = true
		_points[index] = pixel
		if _fit():
			_edited()
		else:
			_points[index] = before
			_moved[index] = was_moved
	queue_redraw()
	mode_changed.emit()


## 마우스로 출발 원을 잡아요. 가장자리 = 크기, 안쪽 = 옮기기. 잡았으면 true.
func grab_circle(pixel: Vector2) -> bool:
	var circle := mapping.start_circle()
	var center := Vector2(circle.x, circle.y)
	var mm := mapping.pixel_to_mm(pixel)
	var px_per_mm := mapping.mm_to_pixel(center).distance_to(mapping.mm_to_pixel(center + Vector2(circle.z, 0))) / circle.z
	var from_rim := (mm.distance_to(center) - circle.z) * px_per_mm
	if from_rim > RIM_PX:
		return false
	_circle_drag = "size" if from_rim > -RIM_PX else "move"
	selected = RADIUS_TARGET if _circle_drag == "size" else CENTER_TARGET
	_grab = mm - center
	queue_redraw()
	mode_changed.emit()
	return true


func drag_circle(pixel: Vector2) -> void:
	if _circle_drag == "":
		return
	var circle := mapping.start_circle()
	var center := Vector2(circle.x, circle.y)
	var mm := mapping.pixel_to_mm(pixel)
	if _circle_drag == "size":
		mapping.set_start_circle(center, mm.distance_to(center))
	else:
		mapping.set_start_circle(mm - _grab, circle.z)
	queue_redraw()
	mode_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not active or view != View.EDIT:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if event.pressed:
			_dragging = _nearest_handle(point)
			if _dragging != -1:
				_handle_grab = _points[_dragging] - point
				selected = _dragging
				queue_redraw()
				mode_changed.emit()
			elif _dragging == -1:
				grab_circle(point)  # 빨간 점이 먼저, 그다음 출발 원
		else:
			_dragging = -1
			_circle_drag = ""
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging != -1:
		drag_handle(_dragging, get_canvas_transform().affine_inverse() * event.position + _handle_grab)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _circle_drag != "":
		drag_circle(get_canvas_transform().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()


func _nearest_handle(point: Vector2) -> int:
	var best := -1
	var best_dist := HANDLE_RADIUS * 3
	for i in range(_points.size()):
		var d := point.distance_to(_points[i])
		if mode == Mode.CORNERS:
			var transform := projection_transform()
			var area := Rect2(Vector2.ZERO, mapping.picture_size)
			var badge := _corner_badge(i, transform * _points[i], 23.0 if i == selected else 18.0, area)
			d = minf(d, (transform * point).distance_to(badge))
		if d < best_dist:
			best = i
			best_dist = d
	return best


func projection_transform() -> Transform2D:
	return Transform2D(Vector2(-1, 0), Vector2(0, -1), mapping.picture_size) if mapping.rotate_180 else Transform2D.IDENTITY


## 번호는 투영 화면 좌상단부터 시계 방향. 원본 배열의 순서는 바꾸지 않아요.
func _update_numbers() -> void:
	_number_order.clear()
	if mode != Mode.HOLES and _points.size() >= 4:
		var transform := projection_transform()
		var first := 0
		for i in range(1, 4):
			var here := (transform * _points[i]) / mapping.picture_size
			var best := (transform * _points[first]) / mapping.picture_size
			if here.x + here.y < best.x + best.y:
				first = i
		var winding := (_points[1] - _points[0]).cross(_points[2] - _points[1])
		for i in range(4):
			_number_order.append(posmod(first + i * (1 if winding > 0.0 else -1), 4))
		for i in range(4, _points.size()):
			_number_order.append(i)
	else:
		for i in _points.size():
			_number_order.append(i)


func corner_order() -> Array[int]:
	return _number_order.slice(0, 4)


func select_number(number: int) -> void:
	if number >= 1 and number <= _number_order.size():
		select_target(_number_order[number - 1])


func select_target(target: int) -> void:
	if view != View.EDIT:
		return
	if target == CENTER_TARGET or target == RADIUS_TARGET or target in _number_order:
		selected = target
		queue_redraw()
		mode_changed.emit()


func select_next(delta: int) -> void:
	var targets := _number_order.duplicate()
	targets.append_array([CENTER_TARGET, RADIUS_TARGET])
	select_target(targets[posmod(targets.find(selected) + delta, targets.size())])


func target_name(target: int) -> String:
	if target == CENTER_TARGET:
		return "출발 원 중심"
	if target == RADIUS_TARGET:
		return "출발 원 크기"
	var number := _number_order.find(target) + 1
	if mode == Mode.HOLES:
		return "홀컵 %d" % number
	if target >= BALL_ANCHORS:
		return "공 %d" % number
	return NAMES[number - 1] if number > 0 else ""


func set_step(fast: bool) -> void:
	if view != View.EDIT:
		return
	var amount := 10 if fast else 1
	if step_pixels != amount:
		step_pixels = amount
		mode_changed.emit()


func move_selected(direction: Vector2) -> void:
	if view != View.EDIT:
		return
	var delta := projection_transform().affine_inverse().basis_xform(direction * step_pixels)
	if selected >= 0:
		drag_handle(selected, _points[selected] + delta)
	else:
		var circle := mapping.start_circle()
		var center := Vector2(circle.x, circle.y)
		var center_px := mapping.mm_to_pixel(center)
		if selected == CENTER_TARGET:
			mapping.set_start_circle(mapping.pixel_to_mm(center_px + delta), circle.z)
		else:
			var edge := mapping.mm_to_pixel(center + Vector2(circle.z, 0)) - center_px
			var sign := 1.0 if direction.x > 0 or direction.y < 0 else -1.0
			var size := maxf(1.0, edge.length() + sign * step_pixels)
			var mm := mapping.pixel_to_mm(center_px + edge.normalized() * size)
			mapping.set_start_circle(center, mm.distance_to(center))
		queue_redraw()
		mode_changed.emit()


func toggle_rotation() -> void:
	if view == View.AUTO or (view == View.MANUAL and manual_number != -1):
		return
	mapping.rotate_180 = not mapping.rotate_180
	_update_numbers()  # 같은 원본 손잡이를 계속 선택하고, 화면 번호만 새 방향으로 표시해요.
	_refresh_align_button()
	queue_redraw()
	mode_changed.emit()


func _on_mapping_changed() -> void:
	queue_redraw()
	mode_changed.emit()


func set_marker_inset(value: float) -> void:
	if active and view != View.AUTO:
		mapping.marker_inset_mm = MatMapping.read_marker_inset(value)
		queue_redraw()
		mode_changed.emit()


func start_manual() -> void:
	if active and mode == Mode.CORNERS and view != View.AUTO:
		manual_number = -1
		_set_view(View.MANUAL)


func show_marker(number: int) -> void:
	if active and view == View.MANUAL and number >= 0 and number <= 4:
		manual_number = number
		queue_redraw()
		mode_changed.emit()


func start_auto() -> void:
	if not active or view not in [View.EDIT, View.MANUAL] or mode != Mode.CORNERS:
		return
	_previous_view = view
	_phase = 0
	_set_phase()
	_set_view(View.AUTO)
	set_process(true)


## 엔진에는 프로젝터에서 보이는 번호 순서대로 점의 위치를 알려 줘요.
func begin_link() -> Dictionary:
	if not active or view != View.EDIT or mode != Mode.CORNERS or _number_order.size() < 4:
		return {}
	link_points = {}
	var order := corner_order()
	for i in range(4):
		link_points[i + 1] = MatMarkers.inside(order[i], mapping.mat_mm, Vector2(MatMarkers.MARKER_INSET_X_MM, MatMarkers.MARKER_INSET_Y_MM))
	link_on = true
	_previous_z = z_index
	_set_view(View.LINK)
	z_index = 100
	_refresh_align_button()
	drawn_token = -1
	show_link([], 0)  # 0 = 시작 전 검은 화면. SHOW 의 번호표는 1부터라서 헷갈리지 않아요
	return link_points.duplicate()


## on 에 있는 점만 켜요. 다 그리면 drawn_token 이 token 이 돼요.
func show_link(on: Array[int], token: int) -> void:
	if not link_on:
		return
	link_show = on.duplicate()
	link_token = token
	queue_redraw()
	mode_changed.emit()


## 끝: 편집하던 정렬 화면 그대로 돌아가요.
func end_link() -> void:
	if not link_on:
		return
	link_on = false
	view = View.EDIT
	drawn_token = -1
	link_show = []
	z_index = _previous_z
	_refresh_align_button()
	queue_redraw()
	mode_changed.emit()


## 매트 창이 정말 그려지고 있는지 (숨겼거나 최소화했으면 false)
func link_visible() -> bool:
	return link_on and is_visible_in_tree() and get_window().visible and get_window().mode != Window.MODE_MINIMIZED


## 프로젝터 그림 밖으로 잘리는 점 안내 (없으면 "")
func link_warning() -> String:
	var clipped: Array[String] = []
	for number in link_points:
		if MatMarkers.dot_clipped_at(mapping, link_points[number]):
			clipped.append(str(number))
	return "" if clipped.is_empty() else "⚠ %s번 흰 점이 화면 밖으로 잘려요" % ", ".join(clipped)


## Esc는 점등/수동 화면을 먼저 닫고, 편집 화면에서는 보정 전체를 취소해요.
func cancel_view() -> void:
	if view == View.AUTO:
		_stop_sequence()
		_set_view(_previous_view)
	elif view == View.MANUAL:
		_set_view(View.EDIT)
	else:
		cancel()


func _set_view(next: View) -> void:
	view = next
	_dragging = -1
	_circle_drag = ""
	_refresh_align_button()
	queue_redraw()
	mode_changed.emit()


func _set_phase() -> void:
	lit_number = POINT_SEQUENCE[_phase]
	_phase_elapsed = 0.0
	_phase_drawn = false
	_phase_presented = false
	queue_redraw()


func _on_frame_drawn() -> void:
	if view == View.AUTO and _phase_drawn:
		_phase_presented = true


func _process(delta: float) -> void:
	if view != View.AUTO:
		return
	# 실제 창에서는 그린 프레임이 화면에 제출된 뒤에만 점등 시간을 세어요.
	# 헤드리스 시험에서는 렌더러가 없으므로 한 프레임 기다리는 것으로 대신해요.
	if not _phase_presented:
		if DisplayServer.get_name() == "headless":
			_phase_presented = true
		return
	_phase_elapsed += delta
	if _phase_elapsed < PHASE_SECONDS:
		return
	if _phase == POINT_SEQUENCE.size() - 1:
		cancel_view()
	else:
		_phase += 1
		_set_phase()
		mode_changed.emit()


func _stop_sequence() -> void:
	set_process(false)
	lit_number = 0
	_phase_presented = false
	_phase_drawn = false


## 편집 화면은 격자 끝점, M 시험 화면은 공용 여백을 써요. 엔진은 link_points만 써요.
func marker_inset() -> float:
	return 0.0 if view == View.EDIT else mapping.marker_inset_mm


func marker_center_mm(index: int) -> Vector2:
	return MatMarkers.dot_mm(index, mapping.mat_mm, marker_inset())


func marker_center_pixel(index: int) -> Vector2:
	if marker_inset() == 0.0:
		return mapping.corners[index]
	return mapping.mm_to_pixel(marker_center_mm(index))


func marker_rim_mm(index: int) -> PackedVector2Array:
	var rim := PackedVector2Array()
	for i in range(96):
		rim.append(marker_center_mm(index) + Vector2.from_angle(TAU * i / 96.0) * MARKER_RADIUS_MM)
	return rim


func clipped_numbers() -> Array[int]:
	var numbers: Array[int] = []
	if mode != Mode.CORNERS:
		return numbers
	for number in range(1, 5):
		if not mapping.circle_fits_picture(marker_center_mm(_number_order[number - 1]), MARKER_RADIUS_MM):
			numbers.append(number)
	return numbers


func visible_marker_numbers() -> Array[int]:
	var numbers: Array[int] = []
	if view == View.AUTO:
		if lit_number > 0:
			numbers.append(lit_number)
	elif view == View.MANUAL and manual_number != -1:
		if manual_number > 0:
			numbers.append(manual_number)
	elif mode == Mode.CORNERS:
		numbers.assign([1, 2, 3, 4])
	return numbers


func _draw_markers(canvas: CanvasItem, project: Callable, mm_pixel: Callable) -> void:
	var base := projection_transform().affine_inverse() if canvas == self else Transform2D.IDENTITY
	for number in visible_marker_numbers():
		var index := _number_order[number - 1]
		var polygon := PackedVector2Array()
		for mm in marker_rim_mm(index):
			polygon.append(mm_pixel.call(mm))
		canvas.draw_colored_polygon(polygon, Color.WHITE)
		if view == View.EDIT or (view == View.MANUAL and manual_number == -1):
			MatMarkers.draw_number(canvas, project, mapping, str(number), number_rect_mm(index, number).get_center(), base)


func number_rect_mm(index: int, number: int) -> Rect2:
	var place := MatMarkers.number_place(mapping, index, str(number), marker_inset())
	return MatMarkers.number_rect(str(number), place["at"])


func _corner_badge(index: int, point: Vector2, radius: float, area: Rect2) -> Vector2:
	var margin := Vector2.ONE * (radius + 5.0)
	var badge := point.clamp(area.position + margin, area.end - margin)
	var scale := area.size / mapping.picture_size
	var transform := projection_transform()
	var marker := area.position + (transform * marker_center_pixel(index)) * scale
	var marker_bounds := Rect2(marker, Vector2.ZERO)
	for mm in marker_rim_mm(index):
		marker_bounds = marker_bounds.expand(area.position + (transform * mapping.mm_to_pixel(mm)) * scale)
	var rect := number_rect_mm(index, _number_order.find(index) + 1)
	var glyph_bounds := Rect2(area.position + (transform * mapping.mm_to_pixel(rect.position)) * scale, Vector2.ZERO)
	for mm in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		glyph_bounds = glyph_bounds.expand(area.position + (transform * mapping.mm_to_pixel(mm)) * scale)
	# 빨간 손잡이가 흰점이나 큰 번호를 덮으면, 같은 테두리 쪽으로 옮겨 연결선을 그려요.
	if marker_bounds.grow(radius + 5.0).has_point(badge) or glyph_bounds.grow(radius + 5.0).has_point(badge):
		var dot_clearance := marker_bounds.grow(radius + 8.0)
		var number_clearance := glyph_bounds.grow(radius + 8.0)
		# inset 0에서는 교차점 바로 옆으로만 비켜요. 큰 숫자까지 한꺼번에 피해 멀리 보내지 않아요.
		var near := badge
		near.x = dot_clearance.end.x + 1.0 if point.x < area.get_center().x else dot_clearance.position.x - 1.0
		near = near.clamp(area.position + margin, area.end - margin)
		if not dot_clearance.has_point(near) and not number_clearance.has_point(near):
			return near
		var occupied := marker_bounds.merge(glyph_bounds).grow(radius + 8.0)
		badge.x = occupied.end.x + 1.0 if point.x < area.get_center().x else occupied.position.x - 1.0
		badge = badge.clamp(area.position + margin, area.end - margin)
		if occupied.has_point(badge):
			badge.y = occupied.end.y if point.y < area.get_center().y else occupied.position.y
			badge = badge.clamp(area.position + margin, area.end - margin)
	return badge


func _draw() -> void:
	if not active:
		return
	# 창은 이미 회전해 있어요. 글자까지 거꾸로 그리지 않도록 화면 좌표에서 그려요.
	draw_set_transform_matrix(projection_transform().affine_inverse())
	draw_surface(self, Rect2(Vector2.ZERO, mapping.picture_size), projection_transform().affine_inverse())
	drawn_token = link_token if link_on else -1
	if view == View.AUTO:
		_phase_drawn = true
	draw_set_transform_matrix(Transform2D.IDENTITY)


## 프로젝터와 제어판 미리보기에서 같은 격자, 원, 번호를 그려요.
func draw_surface(canvas: CanvasItem, area: Rect2, base := Transform2D.IDENTITY) -> void:
	var transform := projection_transform()
	var scale := area.size / mapping.picture_size
	var project := func(raw: Vector2) -> Vector2: return area.position + (transform * raw) * scale
	var mm_pixel := func(mm: Vector2) -> Vector2: return project.call(mapping.mm_to_pixel(mm))
	# 런처의 로고 그림을 숨긴 동안에도 프로젝터 배경은 검정으로 유지해요.
	if link_on:
		canvas.draw_rect(area, Color.BLACK)
		for number in link_show:
			MatMarkers.draw_dot_at(canvas, project, mapping, link_points[number])
		if link_show.size() > 1:  # 수동: 사람이 순서대로 클릭하게 번호도 보여 줘요
			var order := corner_order()
			for number in link_show:
				var place := MatMarkers.number_place_by(mapping, order[number - 1], str(number), link_points[number], mapping.holes)
				MatMarkers.draw_number(canvas, project, mapping, str(number), place["at"], base)
		return
	canvas.draw_rect(area, Color.BLACK)
	if view != View.EDIT:
		_draw_markers(canvas, project, mm_pixel)
		return
	var white := Color(0.87, 0.95, 0.92)
	var yellow := Color(1, 0.83, 0.35)
	for i in range(11):
		var x := mapping.mat_mm.x * i / 10.0
		canvas.draw_line(mm_pixel.call(Vector2(x, 0)), mm_pixel.call(Vector2(x, mapping.mat_mm.y)), Color(white, 0.35 if i % 10 else 0.95), 2.0, true)
	for j in range(6):
		var y := mapping.mat_mm.y * j / 5.0
		canvas.draw_line(mm_pixel.call(Vector2(0, y)), mm_pixel.call(Vector2(mapping.mat_mm.x, y)), Color(white, 0.35 if j % 5 else 0.95), 2.0, true)
	var circle := mapping.start_circle()
	var center := Vector2(circle.x, circle.y)
	var at: Vector2 = mm_pixel.call(center)
	var ring := PackedVector2Array()
	var ring_bottom := at.y
	for i in range(97):
		var rim: Vector2 = mm_pixel.call(center + Vector2.from_angle(TAU * i / 96.0) * circle.z)
		ring.append(rim)
		ring_bottom = maxf(ring_bottom, rim.y)
	canvas.draw_polyline(ring, yellow, 7.0 if selected == RADIUS_TARGET else 3.0, true)
	canvas.draw_circle(at, 9.0 if selected == CENTER_TARGET else 4.0, yellow)
	# 출발 원에서 반대쪽을 향하는 퍼팅 방향이에요.
	var destination := Vector2(mapping.mat_mm.x * (0.75 if center.x < mapping.mat_mm.x / 2.0 else 0.25), center.y)
	var end: Vector2 = mm_pixel.call(destination)
	var direction := (end - at).normalized()
	canvas.draw_line(at, end, yellow, 3.0, true)
	for angle in [-0.5, 0.5]:
		canvas.draw_line(end, end - direction.rotated(angle) * 23.0, yellow, 3.0, true)
	_label_at(canvas, "출발 원", Vector2(at.x, ring_bottom + 23), yellow, area, 26)
	_label_at(canvas, "퍼팅 방향", at.lerp(end, 0.65) + Vector2(0, -18), yellow, area, 26)
	for i in range(_points.size()):
		var color := Color(0.9, 0.18, 0.18)
		if mode == Mode.HOLES or i >= BALL_ANCHORS:
			color = Color(0.3, 0.65, 1.0) if mode == Mode.HOLES else Color(1.0, 0.55, 0.1)
			if _moved[i]:
				color = Color(0.2, 0.9, 0.3)
		var point: Vector2 = project.call(_points[i])
		# 미리보기에서도 흰 점을 가리지 않게 손잡이를 화면 비율에 맞춰 줄여요.
		var badge_scale := maxf(0.7, minf(scale.x, scale.y))
		var radius := (23.0 if i == selected else 18.0) * badge_scale
		var margin := Vector2.ONE * (radius + 5.0)
		var badge := point.clamp(area.position + margin, area.end - margin)
		if mode == Mode.CORNERS:
			badge = _corner_badge(i, point, radius, area)
		if not point.is_equal_approx(badge):
			canvas.draw_line(point, badge, yellow if i == selected else white, 3.0, true)
		canvas.draw_circle(badge, radius, color)
		canvas.draw_arc(badge, radius, 0, TAU, 40, yellow if i == selected else white, 7.0 if i == selected else 2.0, true)
		_label_at(canvas, str(_number_order.find(i) + 1), badge, Color.WHITE, area, roundi(28 * badge_scale))
	_draw_markers(canvas, project, mm_pixel)


func _label_at(canvas: CanvasItem, label: String, at: Vector2, color: Color, area: Rect2, font_size: int) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at + Vector2(-width / 2.0, font_size * 0.33)
	pos = pos.clamp(area.position + Vector2(4, font_size), area.end - Vector2(width + 4, 4))
	canvas.draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0.04, 0.08, 0.07))
	canvas.draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

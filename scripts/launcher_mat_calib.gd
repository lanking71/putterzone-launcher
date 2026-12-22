class_name LauncherMatCalib
extends Node
## 런처에서 C 키로 매트 맞추기 (모든 게임 공용).
##
## 게임과 똑같은 부품(MatMapping, MatCalibration, SharedMat)을 그대로 가져와 써요.
## 런처에서 빨간 점 4개를 매트 네 모서리에 맞추고 저장하면,
## 묶음 폴더 settings\mat_shared.cfg 의 [mat] 칸에 써져서 모든 게임이 그 값을 써요.
## (게임에서 C 를 해도 같은 칸에 써지니까, 어디서 하든 마지막에 맞춘 값이 모두에게 적용돼요)
##
## 런처는 볼트래커에 연결하지 않아서 "공 맞추기"·"홀컵 맞추기"는 없고 모서리만 맞춰요.
## 출발 원도 끌어서 옮기거나 크기를 바꿀 수 있어요 (매트 4420×1920mm 기준).
## 매트 180도: 공용 파일에 저장된 돌림 값으로 그려요 (모서리와 짝이라서). 없으면 런처 F2 값.

signal started
signal finished(saved: bool, saved_to_shared: bool)

## 프로젝터 그림 크기 (런처 1번 창은 1920×1080 으로 그려요)
const PICTURE := Vector2(1920, 1080)

var mapping: MatMapping
var calibration: MatCalibration
var panel: CalibrationPanel
var active := false
var _mat_window: Window
var _mat_view: CanvasItem
var _touch_window: Window
var _save_button := Button.new()


## 묶음 안(exe 옆에 games 폴더)이면 공용 파일 자리를 런처 settings 폴더로 알려 줘요.
## (게임은 exe\..\..\settings 를 보지만, 런처 exe 는 묶음 맨 위에 있어요)
static func setup_shared_path() -> void:
	if OS.has_feature("editor"):
		return
	var exe_dir := OS.get_executable_path().get_base_dir()
	if DirAccess.dir_exists_absolute(exe_dir.path_join("games")):
		SharedMat.override_dir = exe_dir.path_join("settings")


func setup(mat_window: Window, mat_view: CanvasItem, touch_window: Window) -> void:
	_mat_window = mat_window
	_mat_view = mat_view
	_touch_window = touch_window
	calibration = MatCalibration.new()
	calibration.finished.connect(_on_calibration_finished)
	calibration.mode_changed.connect(_refresh)
	_mat_window.add_child.call_deferred(calibration)
	panel = CalibrationPanel.new()
	panel.calibration = calibration
	panel.align_requested.connect(func() -> void: calibration.toggle_align(_trapezoid()))
	panel.z_index = 100
	_touch_window.add_child.call_deferred(panel)
	_save_button.text = "저장하고 끝내기 (C)"
	_save_button.position = Vector2(1180, 950)
	_save_button.size = Vector2(400, 66)
	_save_button.focus_mode = Control.FOCUS_NONE
	_save_button.add_theme_font_size_override("font_size", 30)
	_save_button.pressed.connect(stop)
	calibration.add_child(_save_button)
	calibration.align_pressed.connect(func() -> void: calibration.toggle_align(_trapezoid()))


## 맞추기 시작: 공용 값(없으면 런처 자기 값)을 불러와서 빨간 점을 보여 줘요.
func start() -> void:
	if active:
		return
	mapping = MatMapping.new(PICTURE)
	# 편집을 열기만 해도 공용 파일을 쓰는 일이 없게 해요.
	var found := mapping.load_saved(false)
	if mapping.full_window and not found:
		mapping.set_full_window(true)
	active = true
	_mat_view.visible = false   # 런처 매트 그림은 잠깐 숨기고 맞추기 화면만
	calibration.begin(mapping)
	panel.fit(Vector2(_touch_window.content_scale_size))
	_touch_window.grab_focus.call_deferred()
	started.emit()


## 저장하고 끝내요. (C 키 / 화면 버튼)
func stop() -> void:
	if not active:
		return
	calibration.end()


func toggle() -> void:
	if active:
		stop()
	else:
		start()


## 키 처리. 맞추는 중에 쓴 키면 true.
func handle_key(key: InputEventKey) -> bool:
	if not active:
		return false
	# 보정 중에는 다른 런처 단축키나 게임 카드에 키가 가지 않게 해요.
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return true
	if key.keycode == KEY_SHIFT:
		calibration.set_step(key.pressed)
	if not key.pressed:
		return true
	var directions := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}
	if key.keycode in directions:
		calibration.set_step(key.shift_pressed)
		calibration.move_selected(directions[key.keycode])
		return true
	if key.echo:
		return true
	if key.keycode >= KEY_1 and key.keycode <= KEY_4:
		calibration.select_number(key.keycode - KEY_1 + 1)
		return true
	if key.keycode >= KEY_KP_1 and key.keycode <= KEY_KP_4:
		calibration.select_number(key.keycode - KEY_KP_1 + 1)
		return true
	match key.keycode:
		KEY_C, KEY_ENTER, KEY_KP_ENTER:
			stop()
		KEY_ESCAPE:
			calibration.cancel()
		KEY_T:
			calibration.toggle_rotation()
		KEY_HOME:
			calibration.select_target(MatCalibration.CENTER_TARGET)
		KEY_END:
			calibration.select_target(MatCalibration.RADIUS_TARGET)
		KEY_PAGEUP:
			calibration.select_next(-1)
		KEY_PAGEDOWN:
			calibration.select_next(1)
		KEY_A:
			calibration.toggle_align(_trapezoid())
		KEY_Z:
			calibration.undo_align()
	return true


func _refresh() -> void:
	_mat_window.canvas_transform = calibration.projection_transform()
	_save_button.position = calibration.projection_transform().affine_inverse() * Vector2(1180, 970)
	_save_button.rotation = PI if mapping.rotate_180 else 0.0
	panel.refresh()


func _on_calibration_finished(saved: bool) -> void:
	active = false
	panel.refresh()
	_mat_window.canvas_transform = calibration.projection_transform()
	_mat_view.visible = true
	_touch_window.grab_focus.call_deferred()
	finished.emit(saved, saved and mapping.shared_saved)


func _trapezoid() -> bool:
	return bool(SettingsStore.get_value("display", "align_trapezoid", false))


## 터치 화면·로그에 보여 줄 한 줄
static func describe() -> String:
	return SharedMat.describe(MatMapping.use_shared())

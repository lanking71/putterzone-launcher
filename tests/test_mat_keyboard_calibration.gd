extends SceneTree
## 런처의 실제 창 연결에서 매트 보정 키와 저장·취소를 시험해요.

const QUAD := [Vector2(140, 160), Vector2(1730, 190), Vector2(1770, 960), Vector2(110, 930)]
var passed := 0
var failed := 0
var tmp := ""


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("실패: ", label)


func fresh(tag: String) -> void:
	var base := tmp.path_join(tag)
	SettingsStore.configure(base.path_join("settings"), base.path_join("user"))
	SharedMat.override_dir = base.path_join("shared")
	SharedScreens.override_path = SharedMat.path()


func snapshot() -> Dictionary:
	var result := {}
	for path in [SettingsStore.location().path_join("launcher.cfg"), SharedMat.path()]:
		for suffix in ["", ".bak", ".tmp"]:
			var file: String = path + suffix
			result[file] = FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else null
	return result


func press(main: Node, key: Key, shift := false, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	event.shift_pressed = shift
	event.echo = echo
	main.touch_window.window_input.emit(event)
	# 같은 키가 루트에도 전달되는 경우를 흉내 내요.
	main._input(event)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	release.echo = false
	main.touch_window.window_input.emit(release)


func _run() -> void:
	tmp = ProjectSettings.globalize_path("res://.godot").path_join("launcher_keyboard_%d" % Time.get_ticks_msec())
	fresh("migration")
	var reversed := PackedVector2Array([QUAD[2], QUAD[3], QUAD[0], QUAD[1]])
	SettingsStore.set_values("mat", {"corners": reversed})
	SettingsStore.set_values("display", {"mat_rotate": true, "mat_rotate_180": false})
	var before := snapshot()
	var mapping := MatMapping.new()
	check(mapping.load_saved(false) and mapping.rotate_180 and mapping.corners == reversed, "편집은 F2 방향과 로컬 좌표 읽기")
	check(snapshot() == before, "편집 읽기만 하면 공용 파일과 백업 생성 없음")
	check(mapping.load_saved() and SharedMat.load_values().get("mat_rotate_180") == true, "시작 때 로컬 C 값과 F2 방향 이관")

	fresh("windows")
	SettingsStore.set_values("display", {"test_mode": true, "mat_rotate": false})
	SettingsStore.set_values("effects", {"level": 0, "music_on": false})
	SettingsStore.set_values("mat", {"use_shared": true})
	SharedMat.save_section("screens", {"mat_screen": 0, "main_screen": 0, "control_screen": 0, "main_orientation": 1, "marker": 52}, "test")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in range(8):
		await process_frame
	var calib: MatCalibration = main.mat_calib.calibration
	var panel: CalibrationPanel = main.mat_calib.panel
	check(panel.get_parent() == main.touch_window, "3번 창에 보정판 장착")
	before = snapshot()
	press(main, KEY_C)
	check(calib.active and panel.visible and not main.touch.visible, "C로 보정 열기, 카드 감추기")
	press(main, KEY_T)
	press(main, KEY_HOME)
	press(main, KEY_RIGHT)
	press(main, KEY_ESCAPE)
	check(snapshot() == before and not panel.visible and main.touch.visible, "공용 보정 없는 첫 편집 취소: 파일·백업 불변")
	check(not main.mat_view.mapping.rotate_180 and main.mat_view.mapping.custom_start == Vector3.ZERO, "첫 편집 취소 방향·원 복원")

	var screens_before := SharedMat.load_section("screens")
	for rotated in [false, true]:
		SharedMat.save_values({"corners": reversed, "picture": Vector2(1920, 1080), "mat_rotate_180": rotated, "start_circle": Vector3(420, 870, 180)}, "test")
		main._reload_mat_mapping()
		before = snapshot()
		press(main, KEY_C)
		mapping = calib.mapping
		check(calib.mode == MatCalibration.Mode.CORNERS and calib.selected == calib._number_order[0], "1번 점으로 바로 시작")
		check(calib._number_order == ([0, 1, 2, 3] if rotated else [2, 3, 0, 1]), "뒤집힌 원본의 화면 번호")
		press(main, KEY_C, false, true)
		press(main, KEY_F11)
		press(main, KEY_F2)
		check(calib.active and main.display.test_mode and not main.has_node("SettingsMenu"), "반복 C/F11/F2는 편집 중 무시")
		for number in range(1, 5):
			press(main, KEY_1 + number - 1)
			var index: int = calib._number_order[number - 1]
			var old := mapping.corners.duplicate()
			var transform := calib.projection_transform()
			check(calib.selected == index, "숫자 선택")
			for key in [KEY_RIGHT, KEY_UP, KEY_LEFT, KEY_DOWN]:
				var direction: Vector2 = {KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_LEFT: Vector2.LEFT, KEY_DOWN: Vector2.DOWN}[key]
				var point := transform * mapping.corners[index]
				press(main, key, true)
				check((transform * mapping.corners[index]).distance_to(point + direction * 10) < 0.01, "Shift 방향 10픽셀")
			press(main, KEY_RIGHT, false, true)
			check((transform * mapping.corners[index]).distance_to(transform * old[index] + Vector2.RIGHT) < 0.01, "반복 오른쪽 1픽셀")
			for i in range(4):
				if i != index:
					check(mapping.corners[i] == old[i], "다른 점 유지")
			var valid := mapping.corners.duplicate()
			calib.drag_handle(index, mapping.corners[(index + 1) % 4])
			check(mapping.corners == valid, "교차·무너진 모서리 거절")
			calib.drag_handle(index, old[index])
			check(mapping.corners[index] == old[index], "마우스 이동도 같은 좌표")
		press(main, KEY_KP_2)
		check(calib.selected == calib._number_order[1], "숫자패드 2 선택")
		press(main, KEY_A)
		press(main, KEY_Z)
		press(main, KEY_HOME)
		press(main, KEY_RIGHT)
		press(main, KEY_END)
		press(main, KEY_UP)
		press(main, KEY_T)
		press(main, KEY_ESCAPE)
		check(snapshot() == before, "취소하면 공용·로컬·백업 바이트 유지")
		check(main.mat_view.mapping.corners == reversed and main.mat_view.mapping.rotate_180 == rotated and main.mat_view.mapping.custom_start == Vector3(420, 870, 180), "취소하면 그림 위치·방향·원 복원")

	press(main, KEY_C)
	press(main, KEY_2)
	mapping = calib.mapping
	var index: int = calib.selected
	var old := mapping.corners.duplicate()
	var transform := calib.projection_transform()
	press(main, KEY_RIGHT)
	press(main, KEY_ENTER)
	check(not calib.active and not panel.visible and main.touch.visible and not main.runner.is_running(), "Enter 한 번 저장, 게임 실행 없음")
	check((transform * mapping.corners[index]).distance_to(transform * old[index] + Vector2.RIGHT) < 0.01, "저장한 2번 점 1픽셀")
	check(SharedMat.load_values().get("corners") == mapping.corners and SharedMat.load_section("screens") == screens_before, "공용 저장, screens 유지")
	check(SettingsStore.get_value("display", "mat_rotate", false) == mapping.rotate_180, "런처 F2 키에 방향 저장")
	var restored := MatMapping.new()
	check(restored.load_saved(false) and restored.corners == mapping.corners and restored.rotate_180 == mapping.rotate_180, "재실행 시 공용 좌표 복원")
	SettingsStore.set_values("mat", {"use_shared": false})
	press(main, KEY_C)
	press(main, KEY_T)
	press(main, KEY_KP_ENTER)
	check(not calib.active and SettingsStore.get_value("display", "mat_rotate", true) == false, "로컬 방향과 숫자패드 Enter 저장")
	main._starting = true
	press(main, KEY_C)
	check(not calib.active, "팡파레 중에는 보정 열지 않음")
	main._starting = false
	main.open_settings()
	var menu: SettingsMenu = main.get_node("SettingsMenu")
	menu.mat_calib_pressed.emit()
	await process_frame
	check(calib.active and panel.visible and not main.has_node("SettingsMenu"), "F2 매트 버튼으로 같은 편집 열기")
	press(main, KEY_ESCAPE)
	main.admin_panel.open()
	main.admin_panel.mat_calib_pressed.emit()
	check(calib.active and panel.visible and not main.admin_panel.visible, "터치 관리자 메뉴로 같은 편집 열기")
	press(main, KEY_ESCAPE)
	check(main.touch.visible and main.admin_panel.visible and main.display.test_mode, "취소 후 제어 창과 시험 모드 복귀")
	SharedMat.override_dir = ""
	SharedScreens.override_path = ""
	press(main, KEY_C)
	press(main, KEY_RIGHT)
	press(main, KEY_C)
	check(not calib.active and not main.mat_calib.mapping.shared_saved, "묶음 밖에서도 기존 C 저장 가능")
	check(SettingsStore.get_value("mat", "corners", null) == main.mat_view.mapping.corners, "묶음 밖 저장은 로컬 좌표 유지")
	main.monitor.queue_free()
	main._hold_label.queue_free()
	main.queue_free()
	await process_frame
	await process_frame
	SharedMat.override_dir = ""
	SharedScreens.override_path = ""
	SettingsStore.reset()
	print("키보드 보정 검사 통과 %d개, 실패 %d개" % [passed, failed])
	quit(1 if failed else 0)

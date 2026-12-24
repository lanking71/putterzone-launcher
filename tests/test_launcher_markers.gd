extends SceneTree
## 실제 런처 창과 공용 파일을 임시 묶음에서 시험해요. -- --capture --bundle=경로

const EXPECTED := [0, 1, 0, 2, 0, 3, 0, 4, 0]
var QUAD := PackedVector2Array([Vector2(10, 120), Vector2(1780, 70), Vector2(1850, 990), Vector2(80, 950)])
var passed := 0
var failed := 0
var capture := false
var bundle := ""
var output := ""


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("실패: ", label)


func _run() -> void:
	Engine.max_fps = 60
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	bundle = ProjectSettings.globalize_path("user://").path_join("marker_bundle_%d" % OS.get_process_id())
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bundle="):
			bundle = arg.trim_prefix("--bundle=")
	var settings := bundle.path_join("settings")
	DirAccess.make_dir_recursive_absolute(bundle.path_join("games/bowling"))
	SettingsStore.configure(settings, bundle.path_join("user"))
	SharedMat.override_dir = settings
	SharedScreens.override_path = settings.path_join("mat_shared.cfg")
	SettingsStore.set_values("effects", {"music_on": false, "level": 0})
	var real_combined := capture and DisplayServer.get_screen_count() >= 2
	SettingsStore.set_values("display", {"test_mode": not real_combined, "control_screen": DisplaySettings.CONTROL_OFF})
	SharedMat.save_values({"corners": QUAD, "picture": Vector2(1920, 1080), "mat_rotate_180": true,
		"mat_full_window": false, "start_circle": Vector3(375, 960, 150), "installer_marker": 73}, "fixture")
	SharedScreens.save_values({"mat_screen": 1, "main_screen": 0, "control_screen": DisplaySettings.CONTROL_OFF,
		"main_orientation": 1, "installer_marker": 52})
	var screens := SharedScreens.load_values()
	var before := FileAccess.get_file_as_string(SharedMat.path())
	output = bundle.path_join("captures")
	if capture:
		DirAccess.make_dir_recursive_absolute(output)
	var main := await _start_launcher()
	var link: LauncherMatCalib = main.mat_calib
	var cal: MatCalibration = link.calibration
	var panel: CalibrationPanel = link.panel
	check(main.mat_view.mapping.marker_inset_mm == 0.0, "옛 공용 파일 기본 0")
	check(main.display.control_screen == DisplaySettings.CONTROL_OFF, "겸용 설정")
	# 별도 제어 모니터가 없을 때에도 진행 모니터 위의 작은 제어 창으로 조절해요.
	var combined: DisplaySettings = main.display.fixed_for(2, 0)
	check(combined.control_screen == DisplaySettings.CONTROL_OFF, "두 모니터 겸용 배치")
	if real_combined:
		check(not main.display.test_mode and main.touch_window.mode == Window.MODE_WINDOWED
			and main.mat_window.mode == Window.MODE_FULLSCREEN, "실전 겸용: 전체 화면 매트와 진행 모니터 위 제어 창")
	_key(main, KEY_C)
	check(link.active and panel.visible and cal.view == MatCalibration.View.EDIT, "C 키 진입")
	check(not main.touch.visible and not main.mat_view.visible, "게임 메뉴와 매트 로고 숨김")
	check(cal._number_order == [2, 3, 0, 1], "180도 1번은 매트 오른쪽 아래")
	check(cal.clipped_numbers() == [3] and panel._warning.text.contains("3번"), "중심이 화면 안인 점의 둘레 잘림 번호")
	check(Rect2(Vector2.ZERO, link.mapping.picture_size).has_point(cal.marker_center_pixel(0)), "잘린 점의 중심은 화면 안")
	if capture:
		await _pair(main, "combined_clipped_rotated")
	await _click(main.touch_window, panel._inset_150)
	check(link.mapping.marker_inset_mm == 150.0 and cal.clipped_numbers() == [3], "겸용 제어 창 150mm 버튼")
	check(link.mapping.corners == QUAD, "여백으로 모서리가 이동하지 않음")
	await _click(main.touch_window, panel._manual)
	check(cal.view == MatCalibration.View.MANUAL and cal.visible_marker_numbers() == [1, 2, 3, 4], "겸용 수동 정렬 버튼")
	await _click(main.touch_window, panel._points[0])
	check(cal.visible_marker_numbers() == [1], "겸용 1번 점 버튼")
	await _click(main.touch_window, panel._off)
	check(cal.visible_marker_numbers().is_empty(), "겸용 소등 버튼")
	await _click(main.touch_window, panel._all)
	check(cal.visible_marker_numbers() == [1, 2, 3, 4], "겸용 네 점 버튼")
	await _click(main.touch_window, panel._cancel)
	check(cal.view == MatCalibration.View.EDIT, "겸용 편집 복귀 버튼")
	_key(main, KEY_ESCAPE)
	check(not link.active and main.mat_view.mapping.marker_inset_mm == 0.0, "Esc로 여백 취소")
	check(FileAccess.get_file_as_string(SharedMat.path()) == before, "취소 뒤 공용 파일 바이트 보존")
	# 남는 제어 모니터를 고른 설정. 실제 물리 모니터 수가 부족해도 별도 제어 창으로 검사해요.
	SettingsStore.set_values("display", {"use_shared_screens": false, "control_screen": DisplaySettings.CONTROL_AUTO, "test_mode": true})
	main.apply_layout()
	check(main.display.fixed_for(3, 0).control_screen >= 0, "세 모니터 별도 제어 배치")
	if capture:
		main.mat_window.size = Vector2i(1920, 1080)
		main.touch_window.size = Vector2i(1920, 1080)
		await process_frame
	main.admin_panel.open()
	var entry: Button
	for child in main.admin_panel._panel.get_children():
		if child is Button and child.text.contains("매트 맞추기"):
			entry = child
	check(entry != null, "관리자 매트 맞추기 버튼")
	await _click(main.touch_window, entry)
	check(link.active and panel.visible, "관리자 터치 버튼으로 진입")
	check(cal.clipped_numbers() == [3], "회전 상태 잘림 경고")
	if capture:
		await _pair(main, "clipped_rotated")
		check(main.mat_window.get_texture().get_image().get_pixel(0, 0).get_luminance() == 0.0, "편집 투영 배경 검정")
	for inset in [0.0, 150.0]:
		await _click(main.touch_window, panel._inset_zero if inset == 0.0 else panel._inset_150)
		for index in range(4):
			check(cal.marker_center_pixel(index) == QUAD[index], "편집점은 여백과 관계없이 끝점")
		_key(main, KEY_M)
		for rotated in [true, false]:
			if link.mapping.rotate_180 != rotated:
				await _click(main.touch_window, panel._rotate)
			check(link.mapping.rotate_180 == rotated, "180도 버튼")
			for index in range(4):
				var center := cal.marker_center_mm(index)
				var corner := MatMarkers.corner_mm(index, link.mapping.mat_mm)
				check((center - corner).abs().is_equal_approx(Vector2.ONE * inset), "두 변의 여백")
				if inset == 0:
					check(cal.marker_center_pixel(index) == QUAD[index], "교차점 중심")
				var rim := cal.marker_rim_mm(index)
				var valid := true
				for mm in rim:
					valid = valid and absf(link.mapping.pixel_to_mm(link.mapping.mm_to_pixel(mm)).distance_to(center) - 40.0) < 0.02
				check(valid, "사다리꼴에서 지름 80mm")
				var rect := cal.number_rect_mm(index, cal._number_order.find(index) + 1)
				check(is_equal_approx(rect.size.y, 200.0) and (rect.get_center() - corner).abs().is_equal_approx(Vector2(330, 200)), "숫자 200mm, 위치 330×200")
				check(center.distance_to(center.clamp(rect.position, rect.end)) - 40.0 >= 60.0, "흰점과 숫자 사이 60mm")
			check(link.mapping.corners == QUAD, "모서리 보존")
			if capture:
				await _pair(main, "edit_%s_%d" % ["rotated" if rotated else "normal", int(inset)])
		_key(main, KEY_ESCAPE)
	await _click(main.touch_window, panel._rotate)
	_key(main, KEY_A)
	check(link.mapping.corners != QUAD and panel._mode_label.text == "네 모서리를 다시 확인하세요", "A 펴기와 안내")
	if capture: await _pair(main, "after_align")
	_key(main, KEY_Z)
	check(link.mapping.corners == QUAD, "Z 되돌리기")
	# 수동 정렬과 자동 점등을 각각 시험해요.
	_key(main, KEY_M)
	check(cal.view == MatCalibration.View.MANUAL and not link._save_button.visible and not cal._align_button.visible, "수동 정렬 투영 버튼 숨김")
	if capture: await _pair(main, "manual_rotated")
	for number in range(1, 5):
		await _click(main.touch_window, panel._points[number - 1])
		check(cal.visible_marker_numbers() == [number], "별도 창 한 점 시험")
		if capture: await _pair(main, "single_%d" % number)
	_key(main, KEY_0)
	check(cal.visible_marker_numbers().is_empty(), "0 소등")
	_key(main, KEY_M)
	check(cal.visible_marker_numbers() == [1, 2, 3, 4], "M 네 점")
	_key(main, KEY_ESCAPE)
	check(cal.view == MatCalibration.View.EDIT, "수동 Esc 편집 복귀")
	var selected := cal.selected
	var saved_start := link.mapping.custom_start
	await _click(main.touch_window, panel._auto)
	await _sequence(main)
	check(cal.view == MatCalibration.View.EDIT and not cal.is_processing(), "완료 후 편집 복귀")
	await _click(main.touch_window, panel._auto)
	await _wait_for(cal, 2)
	for code in [KEY_ENTER, KEY_C, KEY_A, KEY_T, KEY_RIGHT, KEY_M, KEY_3]:
		_key(main, code)
	check(cal.view == MatCalibration.View.AUTO and link.mapping.corners == QUAD and link.mapping.marker_inset_mm == 150.0, "자동 중 편집값 잠금")
	_key(main, KEY_ESCAPE)
	check(cal.view == MatCalibration.View.EDIT and cal.lit_number == 0 and not cal.is_processing(), "Esc 즉시 중지")
	check(cal.selected == selected and link.mapping.corners == QUAD and link.mapping.marker_inset_mm == 150.0 and link.mapping.rotate_180 and link.mapping.custom_start == saved_start, "진입 직전 편집값")
	await create_timer(1.05).timeout
	check(cal.view == MatCalibration.View.EDIT and cal.lit_number == 0, "취소 뒤 남은 점등 없음")
	await _click(main.touch_window, panel._auto)
	check(cal._phase == 0 and cal.lit_number == 0, "재시작 첫 검정")
	await _wait_for(cal, 1)
	if capture: await _pair(main, "auto_rotated_1")
	await _click(main.touch_window, panel._cancel)
	check(cal.view == MatCalibration.View.EDIT, "터치 점등 취소")
	_key(main, KEY_ENTER)
	check(not link.active and main.mat_view.visible and main.touch.visible, "Enter 저장 및 런처 복귀")
	var shared := SharedMat.load_values()
	check(shared.get("marker_inset_mm") == 150.0 and shared.get("corners") == QUAD and shared.get("mat_rotate_180") == true and shared.get("start_circle") == saved_start, "공용 150mm 저장과 기존 값")
	check(SharedScreens.load_values() == screens, "공용 화면 번호와 다른 화면 설정 보존")
	check(SharedMat.load_section("mat").get("installer_marker") == 73, "다른 매트 설정 보존")
	# 실제 런처 장면을 종료하고 다시 열어요.
	main.queue_free()
	await process_frame
	await process_frame
	SettingsStore.configure(settings, bundle.path_join("user"))
	main = await _start_launcher()
	check(main.mat_view.mapping.marker_inset_mm == 150.0 and main.mat_view.mapping.corners == QUAD and main.mat_view.mapping.rotate_180, "런처 재시작 150mm")
	check(SharedScreens.load_values() == screens, "재시작 후 공용 화면 번호 유지")
	_key(main, KEY_C)
	check(main.mat_calib.mapping.marker_inset_mm == 150.0, "보정 다시 열기")
	_key(main, KEY_ESCAPE)
	main.queue_free()
	await process_frame
	await process_frame
	SettingsStore.reset()
	SharedMat.override_dir = ""
	SharedScreens.override_path = ""
	print("임시 묶음: ", bundle)
	print("런처 정렬 검사 통과 %d / 실패 %d" % [passed, failed])
	quit(1 if failed else 0)


func _start_launcher() -> Node:
	var main := load("res://scenes/main.tscn").instantiate() as Node
	root.add_child(main)
	for i in range(8):
		await process_frame
	return main


func _key(main: Node, code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		main.touch_window.window_input.emit(event)


## 실제 창에서는 버튼 신호를 직접 부르지 않고 창의 GUI 입력으로 누르고 떼요.
func _click(window: Window, button: Button) -> void:
	if button == null:
		return
	await process_frame
	if DisplayServer.get_name() == "headless":
		button.pressed.emit()
		return
	var at := window.get_final_transform() * button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	motion.window_id = window.get_window_id()
	window.push_input(motion, false)
	# 화면 없는 Windows 시험 데스크톱에서는 OS 마우스 진입 알림이 빠질 수 있어요.
	# 버튼 자체의 pressed 신호는 실제 GUI 누름·뗌 이벤트로 발생해야 해요.
	var manual_hover := window.gui_get_hovered_control() != button
	if manual_hover:
		button.notification(Control.NOTIFICATION_MOUSE_ENTER)
	var fired := [false]
	var on_pressed := func(): fired[0] = true
	button.pressed.connect(on_pressed)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.window_id = window.get_window_id()
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		window.push_input(event, false)
		await process_frame
	check(fired[0], "실제 창 클릭: " + button.text)
	button.pressed.disconnect(on_pressed)
	if manual_hover:
		button.notification(Control.NOTIFICATION_MOUSE_EXIT)


func _pair(main: Node, name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	for pair in [[main.mat_window, "projector"], [main.touch_window, "control"]]:
		var image: Image = pair[0].get_texture().get_image()
		check(not image.is_empty() and image.save_png(output.path_join("%s_%s.png" % [name, pair[1]])) == OK, "실제 캡처 " + name + " " + pair[1])


func _wait_for(cal: MatCalibration, number: int) -> void:
	var deadline := Time.get_ticks_msec() + 12000
	while cal.view == MatCalibration.View.AUTO and Time.get_ticks_msec() < deadline:
		if cal.lit_number == number and cal._phase_presented:
			return
		await process_frame
	check(false, "점등 대기 시간 초과")


func _sequence(main: Node) -> void:
	var cal: MatCalibration = main.mat_calib.calibration
	var phases: Array[int] = []
	var starts: Array[int] = []
	var previous := -1
	var simultaneous := 0
	var deadline := Time.get_ticks_msec() + 18000
	while cal.view == MatCalibration.View.AUTO and Time.get_ticks_msec() < deadline:
		if cal.visible_marker_numbers().size() > 1:
			simultaneous += 1
		if cal._phase != previous and cal._phase_presented:
			previous = cal._phase
			phases.append(cal.lit_number)
			starts.append(Time.get_ticks_msec())
			check(not main.mat_view.visible and not main.mat_calib._save_button.visible and not cal._align_button.visible, "점등 중 로고와 버튼 숨김")
			if capture:
				var image := main.mat_window.get_texture().get_image() as Image
				check(image.save_png(output.path_join("auto_%02d_%d.png" % [previous, cal.lit_number])) == OK, "점등 프레임 저장")
				_check_pixels(image, cal)
		await process_frame
	check(phases == EXPECTED and simultaneous == 0, "검정 포함 순차 점등, 동시 점등 없음")
	var intervals: Array[int] = []
	for i in range(1, starts.size()):
		intervals.append(starts[i] - starts[i - 1])
		check(intervals[-1] >= 450 and intervals[-1] <= 1250, "실제 프레임 간격 약 0.5초")
	print("점등 순서: ", phases, " · 동시 점등: ", simultaneous, " · 단계 간격(ms): ", intervals)


## 원본 해상도의 모든 RGB 바이트를 검사해 점 외에 밝은 그림이 섞이지 않았는지 확인해요.
func _check_pixels(image: Image, cal: MatCalibration) -> void:
	image.convert(Image.FORMAT_RGB8)
	var pixels := image.get_data()
	var nonzero := pixels.size() - pixels.count(0)
	if cal.lit_number == 0:
		check(nonzero == 0, "실제 완전 검은 프레임")
		return
	var index := cal._number_order[cal.lit_number - 1]
	var transform := cal.projection_transform()
	var scale := Vector2(image.get_size()) / cal.mapping.picture_size
	var center := transform * cal.marker_center_pixel(index) * scale
	var bounds := Rect2(center, Vector2.ZERO)
	for mm in cal.marker_rim_mm(index):
		bounds = bounds.expand(transform * cal.mapping.mm_to_pixel(mm) * scale)
	bounds = bounds.grow(2)
	var rect := Rect2i(Vector2i(bounds.position.floor()), Vector2i(bounds.size.ceil()) + Vector2i.ONE)
	var region := image.get_region(rect)
	var bytes := region.get_data()
	check(nonzero > 0 and nonzero == bytes.size() - bytes.count(0), "점 둘레 밖 밝은 픽셀 없음")
	check(image.get_pixelv(Vector2i(center)).r > 0.9, "점 중심 흰색")
	var colored := 0
	for y in region.get_height():
		for x in region.get_width():
			var pixel := region.get_pixel(x, y)
			if pixel.r != pixel.g or pixel.r != pixel.b:
				colored += 1
	check(colored == 0, "점등 프레임 유색 픽셀 없음")

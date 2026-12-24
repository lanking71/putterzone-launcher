extends SceneTree
## 볼트래커 2.8 흰 점 캘리브레이션(자동·수동) 통신 시험. 가짜 엔진을 진짜 TCP 로 켜요 (빈 포트를 골라 써요).
## 실행: godot --headless -s res://tests/test_marker_link.gd
## 창을 띄워서 -- --capture 를 붙이면 매트 창의 픽셀로 점 자리까지 확인하고 그림을 export/marker_link 에 남겨요.

const RECT := [Vector2(40, 130), Vector2(1880, 130), Vector2(1880, 950), Vector2(40, 950)]
const TRAPEZOID := [Vector2(180, 90), Vector2(1700, 210), Vector2(1840, 1000), Vector2(60, 820)]
const MAT := Vector2(4420, 1920)
## 180도 켬 / 끔 일 때 번호별 mm (PROTOCOL.md 10-14 의 예시와 그 반대)
const ON_MM := [Vector2(4020, 1770), Vector2(400, 1770), Vector2(400, 150), Vector2(4020, 150)]
const OFF_MM := [Vector2(400, 150), Vector2(4020, 150), Vector2(4020, 1770), Vector2(400, 1770)]
## 현장 홀컵 (2026-12-24 엔진 시험 자료)
const HOLES := [[2116.3, 86.8], [2850.3, 86.9], [3589.0, 97.7], [4298.0, 105.5], [4314.7, 941.2], [4295.7, 1799.1], [3598.2, 1813.3], [2863.8, 1829.3], [2124.8, 1824.0]]

var passed := 0
var failed := 0
var capture := false
var output := ""
var sample := GameInfo.new()
var main: Node
var link: MarkerLink
var tracker: GolfTrackerClient
var calibration: MatCalibration
var panel: CalibrationPanel
var server := TCPServer.new()
var peer: StreamPeerTCP
var port := 0
var inbox := ""
var got: Array = []  ## 게임이 보낸 줄들
var session := 6
var version = "2.8"
var was_pending := false
var sent_image: Image  ## SHOWN 을 보낸 바로 그 프레임의 매트 그림
var sent_frames := 0
var early := 0         ## 그 단계 그림을 그리기 전에 나간 SHOWN 수 (0 이어야 해요)


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS " if ok else "FAIL ", label)


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	output = ProjectSettings.globalize_path("res://export/marker_link")
	if capture:
		DirAccess.make_dir_recursive_absolute(output)
	var tmp := ProjectSettings.globalize_path("res://.godot").path_join("marker_link_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	SettingsStore.configure(tmp.path_join("settings"), tmp.path_join("user"))
	SharedMat.override_dir = tmp.path_join("shared")
	SharedMat.save_values({"corners": PackedVector2Array(RECT), "picture": Vector2(1920, 1080), "mat_rotate_180": true,
		"mat_full_window": false, "marker_inset_mm": 150.0}, "test")
	SettingsStore.set_values("display", {"test_mode": true, "control_screen": DisplaySettings.CONTROL_AUTO, "main_orientation": 1})
	SettingsStore.set_values("effects", {"level": Fx.OFF, "music_on": false})
	sample.id = "marker_check"
	sample.game_name = "보정 뒤 실행 시험"
	sample.folder = tmp
	sample.exe = "run.cmd"
	var cmd := FileAccess.open(sample.exe_path(), FileAccess.WRITE)
	cmd.store_string("@echo off\r\nexit /b 0\r\n")
	cmd.close()
	main = load("res://scenes/main.tscn").instantiate()
	SharedScreens.override_path = SharedMat.path()
	RenderingServer.frame_post_draw.connect(_before_frame)  # MarkerLink 보다 먼저 불려요
	root.add_child(main)
	for i in 5:
		await process_frame
	link = main.mat_calib.link
	# 헤드리스는 화면을 안 그려서 "다 그렸다" 신호가 없어요. 시험에서 대신 내요. (진짜 순서는 --capture 창 시험에서 봐요)
	if DisplayServer.get_name() == "headless":
		process_frame.connect(func(): RenderingServer.frame_post_draw.emit())
	RenderingServer.frame_post_draw.connect(_on_frame)  # MarkerLink 보다 나중에 불려요
	tracker = main.mat_calib.tracker
	calibration = main.mat_calib.calibration
	panel = main.mat_calib.panel
	if capture:
		main.mat_window.size = Vector2i(1920, 1080)
		main.touch_window.size = Vector2i(1920, 1080)
	check(not tracker.enabled, "C 열기 전 연결 없음")
	var shared := FileAccess.get_file_as_bytes(SharedMat.path())
	if server.listen(0, "127.0.0.1") != OK:
		check(false, "임시 시험 서버 열기")
		quit(1)
		return
	port = server.get_local_port()
	tracker.port = port
	tracker.retry_seconds = 0.05
	_key(KEY_C)
	await _accept()
	for i in 4:
		check(calibration.marker_center_pixel(i) == calibration.mapping.corners[i], "편집점은 매트 끝에 표시")
	_key(KEY_M)
	check(calibration.view == MatCalibration.View.MANUAL and calibration.marker_center_mm(0) == Vector2(150, 150), "M 시험 여백 유지")
	_key(KEY_ESCAPE)
	await _test_version()
	await _test_start_refused()
	await _test_auto()
	await _test_strays()
	await _test_manual()
	await _test_save()
	await _test_returns()
	await _test_projection()
	check(early == 0 and sent_frames > 40, "그리기 전에 나간 SHOWN 0건 (확인한 SHOWN %d건)" % sent_frames)
	await _begin("manual")
	main.toggle_mat_calib()
	await _wait(0.2)
	check(not calibration.active and not tracker.enabled and not link.busy(), "C 종료 때 세션과 연결 정리")
	check(FileAccess.get_file_as_bytes(SharedMat.path()) == shared, "공용 파일 그대로")
	SharedScreens.override_path = ""
	check(not main._starting and main.touch.visible, "게임 목록 복귀")
	server.stop()
	if OS.get_name() == "Windows":
		main.touch.start_pressed.emit(sample)
		check(main.runner.is_running() and main.stats.count(sample.id) == 1, "C 종료 뒤 같은 시작 버튼으로 게임 실행")
		await _until(func(): return not main.runner.is_running())
		await _wait(1.8)
		check(main.touch_window.visible and not tracker.enabled, "게임을 끝내면 런처 복귀, 보정 연결 없음")
	main.queue_free()
	await process_frame
	await process_frame
	SharedMat.override_dir = ""
	SettingsStore.reset()
	SettingsStore._remove_dir(tmp)
	print("Marker link: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


# ---------- 시험 ----------

func _test_version() -> void:
	for pair in [["2.7", false], ["2.10", true], [null, false], ["새것", false], ["2", false], ["3.0", false], ["2.8", true]]:
		await _reconnect(pair[0])
		check(link.available() == pair[1] and panel._engine_auto.visible == pair[1] and panel._engine_manual.visible == pair[1], "HELLO.version %s → 버튼 %s" % [pair[0], "보임" if pair[1] else "숨김"])
	await _down()
	check(not panel._engine_auto.visible and not panel._engine_manual.visible and not link.start("auto"), "연결이 끊기면 버튼 숨김")
	await _shot("0_no_buttons")
	await _accept()
	check(got.is_empty(), "버튼을 누르기 전에는 아무 명령도 보내지 않음")
	await _shot("1_buttons")


func _test_start_refused() -> void:
	for item in [["auto", "bad_state", "공을 치우고"], ["manual", "no_ui", "화면 없이"], ["auto", "busy", "진행 중"]]:
		var before := _edit()
		var align := await _press(item[0])
		check(align.get("mode") == item[0] and calibration.link_on, "누른 방법으로만 시작: %s" % align.get("mode"))
		await _say({"cmd": "ALIGN", "result": "NG", "reason": item[1], "id": align.get("id")})
		check(not link.busy() and _edit() == before and panel._mode_label.text.contains(item[2]), "거절 %s → %s" % [item[1], panel._mode_label.text])
		if item[1] == "no_ui":
			await _shot("2_refused")


## 자동 9단계 → 실패 → 다시 하기 → 성공 → 취소
func _test_auto() -> void:
	calibration.select_number(3)
	calibration.move_selected(Vector2(1, 0))
	var before := _edit()
	var align := await _begin("auto")
	check(align["type"] == "MARKERS" and align["diameter_mm"] == 80.0 and align["markers"].size() == 4, "ALIGN MARKERS, 지름 80")
	for i in 4:
		check(_mm(align["markers"][i]) == ON_MM[i] and int(align["markers"][i]["no"]) == i + 1, "180도 켬 %d번 %s" % [i + 1, _mm(align["markers"][i])])
	check(link.near_holes.size() == 4 and absf(link.near_holes[0]["distance"] - 277.2) < 0.1 and link.near_holes[0]["hole"] == 6
		and link.hole_warning == "", "홀컵 거리 기록: " + str(link.near_holes.map(func(h): return "%d번→%d번 %.0fmm" % [h["no"], h["hole"], h["distance"]])))
	await _nine(1, true)
	await _say(_result([3]))
	check(not link.can_save() and panel._link_save.disabled and not panel._link_retry.disabled
		and panel._link_detail.text.contains("3번 점: 밝아진 곳이 없어요"), "실패: " + panel._link_state.text + " / " + panel._link_detail.text)
	await _shot("4_fail")
	link.save()
	await _wait(0.1)
	check(_sent("SAVE") == 0, "실패 결과에서는 SAVE 안 보냄")
	panel._link_retry.pressed.emit()
	await _until(func(): return _sent("RETRY") == 1)
	check(_sent("RETRY") == 1 and panel._link_save.disabled, "다시 하기 → RETRY 한 번")
	await _nine(10, false)
	await _say(_result([]))
	check(link.can_save() and not panel._link_save.disabled, "다시 해서 성공, 저장 버튼 켜짐")
	check(panel._link_state.text == "네 점을 찾았어요. 볼트래커 화면의 금색 테두리가 매트와 맞는지 보고, 맞으면 저장을 누르세요.", "자동 성공 안내 문구")
	await _shot("5_success")
	await _wait(0.5)
	for key in [KEY_ENTER, KEY_C, KEY_M, KEY_T, KEY_1]:
		_key(key)
	calibration.end()
	calibration.cancel()
	await _wait(0.1)
	check(_sent("SAVE") == 0 and link.can_save() and calibration.link_on, "사람이 저장을 누르기 전 SAVE 0건 (Enter·C 도 막음)")
	_key(KEY_ESCAPE)
	await _until(func(): return _sent("CANCEL") == 1)
	check(_sent("CANCEL") == 1 and not link.busy() and _edit() == before and calibration.view == MatCalibration.View.EDIT, "Esc = 취소, 편집하던 모서리와 선택 그대로")
	await _say({"cmd": "MARKER", "event": "END", "session": session, "saved": false, "by": "game", "reason": "cancelled"})
	check(not link.busy() and calibration.active, "늦은 END 는 영향 없음")
	calibration.move_selected(Vector2(-1, 0))


## 취소·새 단계·다른 세션 뒤의 SHOWN, 보정 중 퍼팅 신호
func _test_strays() -> void:
	await _begin("auto")
	# 같은 프레임에 2단계와 3단계가 함께 오면 3단계만 답해요
	tracker.handle_line(JSON.stringify(_show(1, [])))
	tracker.handle_line(JSON.stringify(_show(2, [1])))
	await _wait(0.3)
	check(_shown() == [2], "새 단계가 오면 지난 단계 SHOWN 안 보냄: " + str(_shown()))
	tracker.handle_line(JSON.stringify(_show(3, []).merged({"session": session - 1}, true)))
	await _wait(0.2)
	check(_shown() == [2] and link.step == 2, "다른 세션의 SHOW 는 무시")
	# 매트 창이 안 그려지면 답하지 않아요
	main.mat_window.visible = false
	await _say(_show(3, []))
	await _wait(0.4)
	check(_shown() == [2], "매트 창이 안 보이면 SHOWN 안 보냄")
	main.mat_window.visible = true
	await _wait(0.4)
	check(_shown() == [2, 3], "다시 보이면 한 번 보냄: " + str(_shown()))
	# 보정 중에 퍼팅 신호가 와도
	main.touch.start_pressed.emit(sample)
	var cell := Vector2(200, 300)
	for reason in ["STOP", "LOST"]:
		await _say({"cmd": "TRACK", "event": "START", "ts": 1000.0 + _clock()})
		await _say({"cmd": "STATUS", "state": "TRACKING", "x": 2000.0, "y": 960.0, "t": 0.1})
		await _say({"cmd": "RESULT", "reason": reason, "ts": 3000.0 + _clock(), "stop": [cell.x, cell.y]})
	check(main.stats.count(sample.id) == 0 and not main._starting and not main.runner.is_running() and link.busy() and link.result.is_empty(), "보정 중 게임 시작 차단, 퍼팅 결과 무시")
	tracker.handle_line(JSON.stringify(_show(4, [2])))
	link.cancel()
	await _wait(0.3)
	check(_shown() == [2, 3] and _sent("CANCEL") == 1, "취소 뒤 기다리던 SHOWN 안 보냄")
	# 시작 응답 전에 취소하면, 늦게 온 세션을 바로 취소해요
	var align := await _press("auto")
	link.cancel()
	got.clear()
	await _say({"cmd": "ALIGN", "result": "OK", "method": "markers", "session": 99, "id": align["id"]})
	await _until(func(): return _sent("CANCEL") == 1)
	check(_sent("CANCEL") == 1 and int(got[0]["session"]) == 99 and not link.busy(), "늦은 시작 응답 → 그 세션 취소")


## 수동: 네 점 + 번호, 결과 뒤 투영 유지, 다시 온 RESULT, 엔진 쪽 방법 바꾸기
func _test_manual() -> void:
	var align := await _begin("manual")
	check(align["mode"] == "manual", "ALIGN mode=manual")
	await _step(1, [])
	await _step(2, [1, 2, 3, 4])
	check(link.phase == MarkerLink.Phase.CLICKING and panel._link_state.text.contains("클릭"), panel._link_state.text)
	_check_numbers()
	await _shot("6_manual")
	for i in 60:
		link._process(0.5)
	check(link.busy() and _sent("CANCEL") == 0, "클릭하는 동안은 10초 제한 없음")
	await _say(_result([], ["click_used"]))
	check(link.can_save() and calibration.link_show == [1, 2, 3, 4], "RESULT 뒤에도 점과 번호를 그대로 비춤")
	if capture:
		check(_mat_image().get_data() == sent_image.get_data(), "수동 RESULT 뒤 프로젝터 픽셀 그대로")
	await _shot("7_manual_result")
	for i in 60:
		link._process(0.5)
	check(link.can_save(), "고르는 동안도 10초 제한 없음")
	await _say(_result([2]))
	check(not link.can_save() and panel._link_save.disabled, "다시 온 RESULT(실패)가 마지막 결과")
	await _say(_result([]))
	check(link.can_save() and not panel._link_detail.text.contains("클릭한 자리"), "또 온 RESULT(성공)가 마지막 결과")
	await _step(3, [])  # 엔진 화면에서 '다시 하기'를 눌렀어요
	check(not link.can_save() and panel._link_save.disabled and panel._link_retry.disabled, "새 SHOW 가 오면 지난 결과 저장 막음")
	await _step(4, [1, 2, 3, 4])
	link.cancel()
	# 자동 결과를 보는 중 엔진 화면에서 '수동'
	await _begin("auto")
	await _nine(1, false)
	await _say(_result([1]))
	await _step(10, [])
	await _step(11, [1, 2, 3, 4])
	check(link.phase == MarkerLink.Phase.CLICKING and panel._link_title.text == "수동 캘리브레이션", "엔진 화면에서 수동으로 바꿔도 따라감")
	for i in 60:
		link._process(0.5)
	check(link.busy(), "바뀐 수동에도 10초 제한 없음")
	# 점을 되돌려 다시 찍는 중에 저장을 누르면 bad_state
	await _say(_result([]))
	link.save()
	await _say({"cmd": "MARKER", "type": "SAVE", "result": "NG", "session": session, "reason": "bad_state"})
	check(not link.can_save() and link.busy() and panel._link_detail.text.contains("저장할 수 없어요"), "SAVE bad_state: " + panel._link_detail.text)
	await _say(_result([]))
	check(link.can_save() and _sent("SAVE") == 1, "새 RESULT 뒤 다시 저장 가능, 저절로 다시 보내지 않음")
	link.cancel()


func _test_save() -> void:
	var before := _edit()
	await _begin("auto")
	await _nine(1, false)
	await _say(_result([]))
	panel._link_save.pressed.emit()
	panel._link_save.pressed.emit()
	await _until(func(): return _sent("SAVE") >= 1)
	await _wait(0.1)
	check(_sent("SAVE") == 1 and link.phase == MarkerLink.Phase.SAVING, "저장을 누르면 SAVE 한 번")
	await _say({"cmd": "MARKER", "type": "SAVE", "result": "OK", "session": session})
	check(link.busy() and not link.notice.contains("저장했어요"), "SAVE OK 만으로는 저장 완료가 아님")
	await _say({"cmd": "ERROR", "reason": "internal_error", "received": "MARKER"})
	check(link.can_save() and panel._link_detail.text.contains("저장하지 못했어요"), "저장 오류면 다시 누를 수 있음")
	link.save()
	await _say({"cmd": "MARKER", "event": "END", "session": session, "saved": true, "by": "game", "reason": null})
	check(not link.busy() and link.notice.contains("저장했어요") and _edit() == before, "END.saved → " + panel._mode_label.text)
	await _shot("8_saved")
	# 저장을 누른 직후 끊김
	await _begin("auto")
	await _nine(1, false)
	await _say(_result([]))
	link.save()
	await _down()
	check(not link.busy() and panel._mode_label.text.contains("저장 확인 못 함") and _edit() == before, "저장 직후 끊김 → " + panel._mode_label.text)
	await _accept()


func _test_returns() -> void:
	var before := _edit()
	for reason in ["show_timeout", "auto_timeout", "choice_timeout", "processing_changed", "처음 보는 이유"]:
		await _begin("auto")
		await _step(1, [])
		await _say({"cmd": "MARKER", "event": "END", "session": session, "saved": false, "by": "engine", "reason": reason})
		check(not link.busy() and _edit() == before and not link.notice.contains("저장했어요"), "END %s → %s" % [reason, link.notice])
	# 찾는 중 끊김: 다시 이어져도 아무것도 안 보내요
	await _begin("auto")
	await _step(1, [])
	tracker.handle_line(JSON.stringify(_show(2, [1])))
	peer.disconnect_from_host()
	server.stop()
	check(await _until(func(): return not link.busy()), "끊기면 정렬 화면으로")
	check(_edit() == before and link.notice.contains("끊겨서"), link.notice)
	got.clear()
	await _accept()
	await _wait(0.3)
	check(got.is_empty() and link.available(), "다시 이어진 뒤 늦은 SHOWN·CANCEL 0건, 버튼 다시 보임")
	# 진짜 10초: STATUS 가 계속 와도 시간이 안 늘어나요
	await _begin("auto")
	await _step(1, [])
	var from := Time.get_ticks_msec()
	while link.busy() and Time.get_ticks_msec() - from < 13000:
		_write({"cmd": "STATUS", "state": "CALIBRATING", "x": null, "y": null})
		await _wait(0.1)
	var took := (Time.get_ticks_msec() - from) / 1000.0
	await _until(func(): return _sent("CANCEL") == 1)
	check(took > 9.5 and took < 11.5 and _sent("CANCEL") == 1 and _edit() == before, "10초 무응답 → %.1f초 뒤 CANCEL 한 번, 복귀" % took)
	# 시작 응답이 10초 동안 없음
	await _press("auto")
	for i in 22:
		link._process(0.5)
	check(not link.busy() and link.notice.contains("10초"), "시작 응답이 없어도 복귀")
	# 가까운 홀컵 경고
	calibration.mapping.holes = [{"id": 4, "x_mm": 4020.0, "y_mm": 270.0}]
	await _begin("auto")
	check(link.hole_warning.contains("4번 점–4번 홀컵 120mm") and panel._link_detail.text.contains("120mm") and link.busy(), "150mm 미만 경고, 시작은 함: " + link.hole_warning)
	link.cancel()
	await _reconnect("2.8")


## 진짜 창: 180도 켬·끔 × 직사각형·사다리꼴
func _test_projection() -> void:
	var saved := calibration.mapping.corners.duplicate()
	for rotated in [true, false]:
		for shape in [["rect", RECT], ["trapezoid", TRAPEZOID]]:
			if calibration.mapping.rotate_180 != rotated:
				calibration.toggle_rotation()
			calibration.mapping.set_corners(PackedVector2Array(shape[1]))
			calibration._start_mode(MatCalibration.Mode.CORNERS)
			var name := "%s_%s" % ["on" if rotated else "off", shape[0]]
			var align := await _begin("auto")
			for i in 4:
				check(_mm(align["markers"][i]) == (ON_MM if rotated else OFF_MM)[i], "%s %d번 보낸 mm %s" % [name, i + 1, _mm(align["markers"][i])])
			await _nine(1, false, name, align["markers"], shape[1], rotated)
			link.cancel()
			await _begin("manual")
			await _step(1, [])
			await _step(2, [1, 2, 3, 4])
			_check_numbers()
			if capture:
				_save(_mat_image(), "mat_%s_manual" % name)
			link.cancel()
	if not calibration.mapping.rotate_180:
		calibration.toggle_rotation()
	calibration.mapping.set_corners(saved)
	calibration._start_mode(MatCalibration.Mode.CORNERS)


# ---------- 픽셀 ----------

## 두 네모 사이의 원근 변환을 게임 코드와 다른 방법(기준점 행렬)으로 다시 계산해요
func _basis(q: Array) -> Basis:
	var m := Basis(Vector3(q[0].x, q[0].y, 1), Vector3(q[1].x, q[1].y, 1), Vector3(q[2].x, q[2].y, 1))
	var k := m.inverse() * Vector3(q[3].x, q[3].y, 1)
	return Basis(m.x * k.x, m.y * k.y, m.z * k.z)


func _mat_image() -> Image:
	var image: Image = main.mat_window.get_texture().get_image()
	return image


func _before_frame() -> void:
	was_pending = is_instance_valid(link) and not link._pending.is_empty()


## MarkerLink 다음에 불려요. 방금 SHOWN 이 나갔으면 그 프레임의 그림을 남겨요.
func _on_frame() -> void:
	if was_pending and link._pending.is_empty() and link.busy():
		sent_frames += 1
		if calibration.drawn_token != calibration.link_token:
			early += 1
		if capture:
			sent_image = _mat_image()


## SHOWN 을 받은 바로 그때의 매트 창: 켜라고 한 점만 있고, 중심이 보낸 mm 와 같아야 해요
func _check_pixels(name: String, on: Array, markers: Array, quad: Array, rotated: bool) -> void:
	var image: Image = sent_image.duplicate()
	if on.is_empty() or on[0] in [1, 3]:
		_save(image.duplicate(), "mat_%s_%s" % [name, "dark" if on.is_empty() else str(on[0])])
	image.convert(Image.FORMAT_L8)
	var data := image.get_data()
	var lit := data.size() - data.count(0)
	if on.is_empty():
		check(lit == 0 and image.get_size() == Vector2i(1920, 1080), "%s 소등: 켜진 픽셀 %d개" % [name, lit])
		return
	var want := _mm(markers[on[0] - 1])
	var to_pixel := _basis(quad) * _basis([Vector2.ZERO, Vector2(MAT.x, 0), MAT, Vector2(0, MAT.y)]).inverse()
	var to_mm := to_pixel.inverse()
	var at := to_pixel * Vector3(want.x, want.y, 1)
	var center := Vector2(at.x, at.y) / at.z
	if rotated:
		center = Vector2(1920, 1080) - center
	var sum := Vector2.ZERO
	var weight := 0.0
	var inside := 0
	for y in range(maxi(int(center.y) - 40, 0), mini(int(center.y) + 40, 1080)):
		for x in range(maxi(int(center.x) - 40, 0), mini(int(center.x) + 40, 1920)):
			var light := data[y * 1920 + x]
			if light == 0:
				continue
			inside += 1
			var raw := Vector2(x + 0.5, y + 0.5)
			if rotated:
				raw = Vector2(1920, 1080) - raw
			var mm := to_mm * Vector3(raw.x, raw.y, 1)
			sum += Vector2(mm.x, mm.y) / mm.z * light
			weight += light
	var found := sum / maxf(weight, 1.0)
	check(inside > 300 and lit == inside, "%s %d번만 켜짐 (다른 곳 %d픽셀)" % [name, on[0], lit - inside])
	check(found.distance_to(want) < 2.0, "%s %d번 점 중심 (%.1f, %.1f)mm = 보낸 (%.0f, %.0f)mm, 차이 %.2fmm" % [name, on[0], found.x, found.y, want.x, want.y, found.distance_to(want)])


## 수동 번호가 점·홀컵·출발 원과 안 겹치고 매트 안에 있는지
func _check_numbers() -> void:
	var order := calibration.corner_order()
	for number in range(1, 5):
		var dot: Vector2 = calibration.link_points[number]
		var place := MatMarkers.number_place_by(calibration.mapping, order[number - 1], str(number), dot, calibration.mapping.holes)
		var rect := MatMarkers.number_rect(str(number), place["at"])
		var clear: bool = place["ok"] and Rect2(Vector2.ZERO, MAT).encloses(rect) and _gap(rect, dot) >= 100.0
		for hole in calibration.mapping.holes:
			clear = clear and _gap(rect, Vector2(hole["x_mm"], hole["y_mm"])) > 54.0
		if not clear:
			check(false, "%d번 번호가 겹쳐요 %s" % [number, rect])
			return
	check(true, "수동 번호 네 개가 점·홀컵과 안 겹침")


func _gap(rect: Rect2, point: Vector2) -> float:
	return point.distance_to(point.clamp(rect.position, rect.end))


# ---------- 가짜 엔진 ----------

func _press(mode: String) -> Dictionary:
	got.clear()
	(panel._engine_auto if mode == "auto" else panel._engine_manual).pressed.emit()
	await _until(func(): return got.any(func(m): return m.get("cmd") == "ALIGN"))
	got = got.filter(func(m): return m.get("cmd") == "ALIGN")  # 앞 시험의 늦은 CANCEL 은 빼요
	return got[0] if got.size() == 1 else {}


func _begin(mode: String) -> Dictionary:
	var align := await _press(mode)
	session += 1
	await _say({"cmd": "ALIGN", "result": "OK", "method": "markers", "mode": mode, "session": session, "id": align.get("id")})
	return align


func _show(step: int, on: Array) -> Dictionary:
	return {"cmd": "MARKER", "event": "SHOW", "session": session, "step": step, "on": on, "timeout_ms": 3000}


func _step(step: int, on: Array) -> void:
	var before := _shown().size()
	_write(_show(step, on))
	await _until(func(): return _shown().size() > before)


## 자동 9단계. 단계마다 SHOWN 이 딱 한 번, 같은 번호로 와야 해요
func _nine(first: int, slow: bool, name := "", markers := [], quad := [], rotated := true) -> void:
	var start := _shown().size()
	var steps := []
	for i in 9:
		var on := [] if i % 2 == 0 else [(i + 1) / 2]
		await _step(first + i, on)
		steps.append(first + i)
		if calibration.link_show != on:
			check(false, "%s 를 비춤, 요청은 %s" % [calibration.link_show, on])
		if capture and name != "":
			_check_pixels(name, on, markers, quad, rotated)
		if slow:
			await _wait(0.05)
			if i == 1:
				await _shot("3_searching")
	await _wait(0.05)
	check(_shown().slice(start) == steps, "9단계 SHOWN 이 순서대로 한 번씩: " + str(_shown().slice(start)))


func _result(missing: Array, warnings := []) -> Dictionary:
	var markers := []
	for i in range(1, 5):
		markers.append({"no": i, "result": "NG", "reason": "not_found"} if i in missing else {"no": i, "result": "OK", "x_px": 100.0 * i, "y_px": 200.0})
	var msg := {"cmd": "MARKER", "event": "RESULT", "session": session, "result": "OK" if missing.is_empty() else "NG", "mode": "auto",
		"markers": markers, "warnings": warnings, "timeout_ms": 60000}
	if missing.is_empty():
		msg["corners"] = [[182.0, 213.0], [1832.0, 192.0], [1849.0, 921.0], [152.0, 942.0]]
	else:
		msg["reason"] = "marker_not_found"
	return msg


func _sent(type: String) -> int:
	return got.filter(func(m): return m.get("type") == type).size()


func _shown() -> Array:
	return got.filter(func(m): return m.get("type") == "SHOWN" and int(m["session"]) == session).map(func(m): return int(m["step"]))


func _poll() -> void:
	if peer == null:
		return
	peer.poll()
	if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED or peer.get_available_bytes() <= 0:
		return
	inbox += peer.get_utf8_string(peer.get_available_bytes())
	while inbox.contains("\n"):
		got.append(JSON.parse_string(inbox.get_slice("\n", 0)))
		inbox = inbox.substr(inbox.find("\n") + 1)


func _write(message: Dictionary) -> void:
	peer.put_data((JSON.stringify(message) + "\n").to_utf8_buffer())


func _say(message: Dictionary) -> void:
	_write(message)
	await _wait(0.08)


func _accept() -> void:
	if not server.is_listening():
		server.listen(port, "127.0.0.1")
	if not await _until(func(): return server.is_connection_available()):
		# 로컬 통신이 막힌 환경에서는 연결 실패 하나만 기록하고 바로 끝내요.
		quit(1)
		await process_frame
		return
	peer = server.take_connection()
	peer.set_no_delay(true)
	inbox = ""
	got.clear()
	var holes := []
	for i in HOLES.size():
		holes.append({"id": i + 1, "x_mm": HOLES[i][0], "y_mm": HOLES[i][1]})
	var hello := {"cmd": "HELLO", "state": "READY", "mat_w_mm": MAT.x, "mat_h_mm": MAT.y, "holes": holes,
		"start_zone": {"x_mm": 375.2, "y_mm": 956.4, "radius_mm": 150.0}}
	if version != null:
		hello["version"] = version
	await _say(hello)


func _down() -> void:
	server.stop()
	peer.disconnect_from_host()
	await _until(func(): return not tracker.is_connected_to_tracker())


func _reconnect(new_version) -> void:
	await _down()
	version = new_version
	await _accept()


# ---------- 도우미 ----------

func _until(done: Callable) -> bool:
	var end := Time.get_ticks_msec() + 3000
	while not done.call():
		if Time.get_ticks_msec() > end:
			check(false, "3초 안에 안 됨 (%s)" % str(got.slice(-2)).left(160))
			return false
		await process_frame
		_poll()
	return true


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		await process_frame
		_poll()


func _clock() -> int:
	return Time.get_ticks_msec()


func _mm(marker: Dictionary) -> Vector2:
	return Vector2(marker["x_mm"], marker["y_mm"])


func _edit() -> Array:
	return [calibration.active, calibration.mode, calibration.selected, calibration.mapping.corners.duplicate(), calibration._points.duplicate(),
		calibration.mapping.rotate_180, calibration.link_on, calibration.z_index, panel._link_box.visible]


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	main.touch_window.window_input.emit(event)
	var up := event.duplicate() as InputEventKey
	up.pressed = false
	main.touch_window.window_input.emit(up)


func _shot(name: String) -> void:
	if not capture:
		return
	await _wait(0.1)
	_save(main.touch_window.get_texture().get_image(), name + "_control")
	_save(_mat_image(), name + "_projector")


func _save(image: Image, name: String) -> void:
	if image.save_png(output.path_join(name + ".png")) != OK:
		check(false, "그림 저장 " + name)

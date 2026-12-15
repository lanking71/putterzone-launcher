extends SceneTree
## 런처 자동 테스트: 설정 저장/읽기, F10 3초 잠금, 모니터 나누기.
## 실행: Godot --headless -s res://tests/test_launcher.gd

var passed := 0
var failed := 0


func check(name: String, got, want) -> void:
	if got == want:
		passed += 1
	else:
		failed += 1
		print("실패: %s  받은 값 %s  원한 값 %s" % [name, got, want])


func _initialize() -> void:
	_test_settings()
	_test_admin_lock()
	_test_assign_screens()
	_test_mat_rotation()
	_test_names_and_logos()
	print("통과 %d / 실패 %d" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_settings() -> void:
	var tmp := ProjectSettings.globalize_path("user://").path_join("_test_launcher_%d" % Time.get_ticks_msec())
	DirAccess.make_dir_recursive_absolute(tmp)
	SettingsStore.configure(tmp.path_join("settings"), tmp.path_join("user"))
	check("없으면 기본값", SettingsStore.get_value("display", "test_mode", false), false)
	SettingsStore.set_values("display", {"test_mode": true, "mat_screen": 2})
	check("저장한 값", SettingsStore.get_value("display", "test_mode", false), true)
	check("저장한 숫자", SettingsStore.get_value("display", "mat_screen", 0), 2)
	check("launcher.cfg 만들어짐", FileAccess.file_exists(tmp.path_join("settings").path_join("launcher.cfg")), true)
	# 껐다 켠 것처럼 다시 읽기
	SettingsStore.configure(tmp.path_join("settings"), tmp.path_join("user"))
	check("다시 읽기", SettingsStore.get_value("display", "mat_screen", 0), 2)
	var d := DisplaySettings.new()
	d.load_saved()
	check("DisplaySettings 시험 모드", d.test_mode, true)
	SettingsStore.reset()


func _test_admin_lock() -> void:
	var lock := AdminLock.new()
	lock.press(1000)
	check("2.9초는 안 꺼짐", lock.check(3900), false)
	lock.release()
	check("뗐다 다시 누르면 처음부터", lock.check(5000), false)
	lock.press(5000)
	check("누르는 도중 또 눌러도(반복) 시작 시각 그대로", lock.check(7999), false)
	lock.press(7000)
	check("정확히 3초", lock.check(8000), true)
	check("한 번만 true", lock.check(9000), false)
	lock.release()
	check("진행률 0", lock.progress(9000), 0.0)
	lock.press(0)
	check("진행률 절반", lock.progress(1500), 0.5)


func _test_assign_screens() -> void:
	var a := Rect2i(0, 0, 1920, 1080)
	var b := Rect2i(1920, 0, 1920, 1080)
	var c := Rect2i(3840, 0, 1080, 1920)
	check("번호 바뀜", DisplaySettings.assign_screens([[1, b], [2, c], [0, a]], [c, a, b]), [2, 0, 1])
	check("모니터 1개", DisplaySettings.assign_screens([[1, b], [0, a]], [a]), [0, 0])


func _test_mat_rotation() -> void:
	var mat := MatView.new()
	mat.set_rotated(true)
	check("매트 180도 켜면 돌아감", is_equal_approx(mat.rotation, PI), true)
	mat.set_rotated(false)
	check("끄면 똑바로", mat.rotation, 0.0)
	mat.free()


func _test_names_and_logos() -> void:
	# 이름은 TITLE 한 곳. 창 제목 3개가 모두 TITLE 로 시작해요
	check("TITLE", ScreenViews.TITLE, "퍼트존 퍼팅 천국")
	for part in ["1번 매트", "2번 큰 모니터", "3번 터치"]:
		check("창 제목 " + part, ScreenViews.window_title(part), ScreenViews.TITLE + " - " + part)
	# 로고 4개가 모두 불러져요
	check("흰 동그란 로고", ScreenViews.logo(false) != null, true)
	check("컬러 동그란 로고", ScreenViews.logo(true) != null, true)
	check("흰 글자 로고", ScreenViews.wordmark(false) != null, true)
	check("컬러 글자 로고", ScreenViews.wordmark(true) != null, true)
	# 코드에 예전 이름(퍼터존)이 남아 있지 않아요
	var old_name := "퍼" + "터존"
	for dir in ["res://scripts", "res://scenes"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd") or f.ends_with(".tscn"):
				check("예전 이름 없음: " + f, FileAccess.get_file_as_string(dir.path_join(f)).contains(old_name), false)

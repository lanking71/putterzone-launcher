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
	_test_fx_and_cards()
	_test_old_rotate_key_ignored()
	print("통과 %d / 실패 %d" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_settings() -> void:
	var tmp := ProjectSettings.globalize_path("user://").path_join("_test_launcher_%d" % int(Time.get_unix_time_from_system() * 1000.0 + randi() % 1000))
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
	# 게임 매트(볼링·다트)와 같은 방향: 기본이 180도, 설정을 켜면 한 번 더 돌아서 0도
	check("매트 180도 켜면 180도 돌아감", is_equal_approx(mat.rotation, PI), true)
	mat.set_rotated(false)
	var sp := MatView.start_point_in_picture()
	check("출발 원 자리: 왼쪽 끝, 세로 가운데", sp.x < 300.0 and absf(sp.y - 540.0) < 10.0, true)
	check("끄면 기본 방향(안 돌림)", is_equal_approx(mat.rotation, 0.0), true)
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


func _test_fx_and_cards() -> void:
	check("연출 이름", Fx.level_name(Fx.FANCY), "화려하게")
	for n in LauncherAudio.NAMES + ["music"]:
		check("소리 파일 " + n, ResourceLoader.exists("res://assets/sfx/%s.mp3" % n), true)
	# 카드: 새 게임이면 NEW 리본, 인기면 인기 리본이 달려요
	var g := GameInfo.new()
	g.id = "t"
	g.game_name = "시험 게임"
	g.players = [1, 4]
	g.added = Time.get_date_string_from_system()
	var card := CardView.new()
	card.setup(g, true)
	var ribbons := 0
	for c in card.get_children():
		if c is Ribbon:
			ribbons += 1
	check("NEW + 인기 리본 2개", ribbons, 2)
	check("카드 크기", card.size, CardView.CARD_SIZE)
	card.set_selected(true, false)
	check("고르면 selected", card.selected, true)
	card.free()
	check("목소리 파일 없으면 빈 글자", g.voice_path(), "")


func _test_old_rotate_key_ignored() -> void:
	# 예전 키(mat_rotate_180)가 저장돼 있어도 새 기본값(안 돌림)을 덮어쓰지 않아요
	var tmp := ProjectSettings.globalize_path("user://").path_join("_test_rotkey_%d" % int(Time.get_unix_time_from_system() * 1000.0 + randi() % 1000))
	SettingsStore.configure(tmp.path_join("settings"), tmp.path_join("user"))   # 진짜 설정 파일을 건드리지 않게
	SettingsStore.set_values("display", {"mat_rotate_180": true})
	var d := DisplaySettings.new()
	d.load_saved()
	check("예전 매트 돌리기 키는 무시", d.mat_rotate_180, false)
	d.mat_rotate_180 = true
	d.save()
	var d2 := DisplaySettings.new()
	d2.load_saved()
	check("새 키는 저장·복원", d2.mat_rotate_180, true)
	SettingsStore.reset()

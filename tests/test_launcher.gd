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
	_test_four_monitors()
	_test_order_and_english()
	_test_mat_rotation()
	_test_names_and_logos()
	_test_fx_and_cards()
	_test_old_rotate_key_ignored()
	_test_shared_screens()
	_test_mat_calib_shared()
	_test_admin_panel()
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


## 모니터 4개 현장 (주 모니터가 0번이 아닌 경우 포함)
func _test_four_monitors() -> void:
	# 기본 자리: 2~3개면 2번 화면 = 주 모니터, 매트 = 주 모니터가 아닌 첫 모니터. 4개면 주 모니터는 비워요.
	check("기본 자리 4개 주=0", DisplaySettings.default_screens(4, 0), [1, 2])
	check("기본 자리 4개 주=2", DisplaySettings.default_screens(4, 2), [0, 1])
	check("기본 자리 2개 주=1", DisplaySettings.default_screens(2, 1), [0, 1])
	check("기본 자리 3개 주=1", DisplaySettings.default_screens(3, 1), [0, 1])
	check("기본 자리 1개", DisplaySettings.default_screens(1, 0), [0, 0])
	# 3번 화면 자동: 매트·2번이 안 쓰고 주 모니터도 아닌 첫 모니터, 없을 때만 주 모니터
	check("자동 터치 4개 주=2", DisplaySettings.auto_control_screen(4, 0, 1, 2), 3)
	check("자동 터치 4개 주=0", DisplaySettings.auto_control_screen(4, 1, 2, 0), 3)
	check("자동 터치 4개 주=3 (앞 번호 먼저)", DisplaySettings.auto_control_screen(4, 1, 2, 3), 0)
	check("자동 터치 3개: 남는 게 주 모니터뿐", DisplaySettings.auto_control_screen(3, 0, 1, 2), 2)
	check("자동 터치 2개: 남는 게 없음", DisplaySettings.auto_control_screen(2, 0, 1, 1), DisplaySettings.CONTROL_OFF)
	# fixed_for: 처음 상태(저장 없음)로 4개, 주 모니터가 2번
	var d := DisplaySettings.new()
	var first := DisplaySettings.default_screens(4, 2)
	d.mat_screen = first[0]
	d.main_screen = first[1]
	d.control_screen = DisplaySettings.CONTROL_AUTO
	var f := d.fixed_for(4, 2)
	check("4개(주=2) 매트", f.mat_screen, 0)
	check("4개(주=2) 2번 화면", f.main_screen, 1)
	check("4개(주=2) 터치 자동", f.control_screen, 3)
	check("4개(주=2) 주 모니터는 비어 있음", [f.mat_screen, f.main_screen, f.control_screen].has(2), false)
	# 서로 다른 모니터를 써요
	check("4개: 세 화면이 다 달라요", {f.mat_screen: 1, f.main_screen: 1, f.control_screen: 1}.size(), 3)
	# 터치를 매트와 같은 모니터로 골라도 자동으로 바뀌어요
	d.control_screen = 0
	check("터치가 매트와 겹치면 자동", d.fixed_for(4, 2).control_screen, 3)
	# 모니터를 뺐을 때: 없는 번호를 고르지 않아요 (주 모니터가 0번이 아님)
	var e := DisplaySettings.new()
	e.mat_screen = 3
	e.main_screen = 3
	e.control_screen = DisplaySettings.CONTROL_AUTO
	var g := e.fixed_for(2, 1)
	check("모니터 2개로 줄면 2번 화면은 주 모니터", g.main_screen, 1)
	check("모니터 2개로 줄면 매트는 다른 모니터", g.mat_screen, 0)
	check("모니터 2개로 줄면 터치 자동은 안 띄움", g.control_screen, DisplaySettings.CONTROL_OFF)
	# 시험 모드 작은 창: 큰 모니터는 그대로, 좁은 모니터는 줄여서 다 들어가요
	var big := DisplaySettings.test_window_rects(Rect2i(1920, 0, 1920, 1040), false)
	check("시험 창 3개", big.size(), 3)
	check("시험 창 큰 모니터: 원래 크기", big[0].size, Vector2i(420, 236))
	check("시험 창은 주 모니터 안에서 시작", big[0].position.x >= 1920, true)
	var narrow := Rect2i(0, 0, 800, 600)
	for portrait in [false, true]:
		for r in DisplaySettings.test_window_rects(narrow, portrait):
			check("좁은 모니터에 들어감 %s" % r, Rect2i(0, 0, 800, 600).encloses(r), true)
	check("좁으면 줄어듦", DisplaySettings.test_window_rects(narrow, false)[1].size.x < 420, true)
	# 설정 창: 크기 = min(원하는 크기, usable 의 90%), 가운데
	var usable := Rect2i(0, 0, 1920, 1040)
	var c := DisplaySettings.centered_rect(usable, Vector2i(1000, 1010))
	check("설정 창 높이는 90% 안", c.size.y, 936)
	check("설정 창 너비는 그대로", c.size.x, 1000)
	check("설정 창 가운데", c.position, Vector2i(460, 52))
	var small_c := DisplaySettings.centered_rect(Rect2i(100, 50, 800, 600), Vector2i(1000, 1010))
	check("작은 모니터면 90%", small_c.size, Vector2i(720, 540))
	check("작은 모니터에서도 usable 안", Rect2i(100, 50, 800, 600).encloses(small_c), true)
	# 마우스가 있는 모니터
	var rects: Array[Rect2i] = [Rect2i(0, 0, 1920, 1080), Rect2i(1920, 0, 1920, 1080)]
	check("마우스가 2번째 모니터", DisplaySettings.screen_at(Vector2i(2000, 10), rects, 0), 1)
	check("마우스가 어디에도 없으면 주 모니터", DisplaySettings.screen_at(Vector2i(-50, -50), rects, 1), 1)


## 게임 순서(game_order)와 영어 이름, "1-4인" 글자
func _test_order_and_english() -> void:
	var mk := func(id: String, game_name: String, name_en := "") -> GameInfo:
		var g := GameInfo.new()
		g.id = id
		g.game_name = game_name
		g.name_en = name_en
		g.players = [1, 4]
		return g
	var list: Array[GameInfo] = [mk.call("c", "다트"), mk.call("a", "볼링"), mk.call("z", "카드"), mk.call("b", "가위"), mk.call("y", "나비")]
	var ids := func(l: Array[GameInfo]) -> Array:
		var out: Array = []
		for g in l:
			out.append(g.id)
		return out
	GameLibrary.sort_by_order(list, ["a", "b", "c"])
	check("순서 목록대로", ids.call(list).slice(0, 3), ["a", "b", "c"])
	check("목록에 없는 게임은 뒤에 가나다순", ids.call(list).slice(3), ["y", "z"])   # 나비 < 카드
	GameLibrary.sort_by_order(list, [])
	check("목록이 비면 가나다순", ids.call(list), ["b", "y", "c", "a", "z"])   # 가위 나비 다트 볼링 카드
	GameLibrary.sort_by_order(list, ["ghost", "z"])
	check("없는 id 는 건너뜀", ids.call(list)[0], "z")
	check("처음 순서 파일 읽힘", GameLibrary.default_order().is_empty(), false)
	# 설정에 저장한 순서가 처음 순서보다 먼저예요
	var tmp := ProjectSettings.globalize_path("user://").path_join("_test_order_%d" % int(Time.get_unix_time_from_system() * 1000.0 + randi() % 1000))
	SettingsStore.configure(tmp.path_join("settings"), tmp.path_join("user"))
	check("설정이 없으면 처음 순서", GameLibrary.saved_order(), GameLibrary.default_order())
	SettingsStore.set_values("launcher", {"game_order": ["q", "p"]})
	check("저장한 순서", GameLibrary.saved_order(), ["q", "p"])
	SettingsStore.reset()
	# 영어 이름
	var gi := GameInfo.new()
	gi.load_dict({"id": "x", "name": "엑스", "name_en": "EX", "exe": "x.exe", "category": ["a"], "players": [1, 4]})
	check("name_en 읽기", gi.name_en, "EX")
	check("name_en 저장", gi.to_dict()["name_en"], "EX")
	gi.load_dict({"id": "x", "name": "엑스", "exe": "x.exe", "category": ["a"], "players": [1, 4]})
	check("name_en 없으면 빈 글자", gi.name_en, "")
	# 인원 글자
	check("인원 1-4인", mk.call("p", "피").players_text(), "1-4인")
	var two: GameInfo = mk.call("t", "티")
	two.players = [2, 2]
	check("인원 2인", two.players_text(), "2인")
	# 카드: 영어 이름이 없어도, 있어도 깨지지 않아요
	for en in ["", "BOWLING"]:
		var card := CardView.new()
		card.setup(mk.call("c1", "볼링", en), false)
		check("카드 크기 (영어 %s)" % ("있음" if en != "" else "없음"), card.size, CardView.CARD_SIZE)
		var en_lines := 0
		for c in card.get_children():
			if c is Label and c.text == "BOWLING":
				en_lines += 1
		check("영어 줄 (%s)" % en, en_lines, 1 if en != "" else 0)
		card.free()
	# 제목은 한 곳(ScreenViews)에서만
	check("제목", ScreenViews.TITLE, "퍼팅 월드 네트워크")
	check("영어 제목", ScreenViews.TITLE_EN, "Putting World Network")
	check("아래 글씨", ScreenViews.FOOTER, "Design & Building © 2026 PUTTZONE")
	check("창 제목", ScreenViews.window_title("1번 매트"), "퍼팅 월드 네트워크 - 1번 매트")
	# 순서 바꾸기 창: ▲ ▼ 로 한 칸씩
	var picker := OrderPicker.new()
	var three: Array[GameInfo] = [mk.call("a", "에이"), mk.call("b", "비"), mk.call("c", "씨")]
	picker.setup(three)
	picker.move(2, -1)
	check("한 칸 위로", picker.order(), ["a", "c", "b"])
	picker.move(0, -1)
	check("맨 위에서 더 위로는 안 움직임", picker.order(), ["a", "c", "b"])
	picker.move(2, 1)
	check("맨 아래에서 더 아래로는 안 움직임", picker.order(), ["a", "c", "b"])
	picker.free()
	# 이름이 코드에 흩어져 있지 않아요: 제목 글자는 screen_views.gd 말고 scripts 에 없어야 해요
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f != "screen_views.gd":
			var text := FileAccess.get_file_as_string("res://scripts/" + f)
			check("제목을 직접 쓰지 않음: " + f, text.contains("퍼팅 월드") or text.contains("Putting World"), false)


func _test_mat_rotation() -> void:
	var mat := MatView.new()
	var mapping := MatMapping.new()
	var usual := PackedVector2Array([Vector2(69, 176), Vector2(1884, 176), Vector2(1884, 1002), Vector2(69, 1002)])
	var reversed := PackedVector2Array([usual[2], usual[3], usual[0], usual[1]])
	for corners in [usual, reversed]:
		mapping.set_corners(corners)
		mat.set_mapping(mapping)
		# 출발 원이 매트 왼쪽에 있을 때와 오른쪽에 있을 때 모두 시험해요.
		for start in [Vector2(375.2, 956.4), Vector2(4044.8, 956.4)]:
			mapping.set_start_circle(start, 150.0)
			var center_px := mapping.mm_to_pixel(mapping.mat_mm / 2.0)
			var start_px := mapping.mm_to_pixel(start)
			var logo := mat.logo_transform()
			var word := mat.wordmark_transform()
			check("로고 가운데 = 매트 가운데", logo.origin.is_equal_approx(center_px), true)
			check("글자 가운데 = 출발 원", word.origin.is_equal_approx(start_px), true)
			check("로고 위쪽은 출발 원 반대쪽", (-logo.y).dot(center_px - start_px) > 0.0, true)
			check("글자 위쪽은 출발 원 반대쪽", (-word.y).dot(center_px - start_px) > 0.0, true)
	check("MatView 자체는 안 돌림", mat.rotation, 0.0)
	mat.free()


func _test_names_and_logos() -> void:
	# 이름은 TITLE 한 곳. 창 제목 3개가 모두 TITLE 로 시작해요
	check("TITLE", ScreenViews.TITLE, "퍼팅 월드 네트워크")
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
	# 날짜를 고정해요. (오늘이 며칠인지, 어느 나라 시간인지와 상관없이 같은 결과)
	g.added = "2026-12-15"
	var fixed_now := int(Time.get_unix_time_from_datetime_string("2026-12-18T12:00:00"))
	var card := CardView.new()
	card.setup(g, true, fixed_now)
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


## 게임들과 같이 쓰는 화면 설정 (공용 파일 mat_shared.cfg 의 [screens] 칸)
func _test_shared_screens() -> void:
	var tmp := ProjectSettings.globalize_path("user://").path_join("_test_shared_screens_%d" % int(Time.get_unix_time_from_system() * 1000.0 + randi() % 1000))
	DirAccess.make_dir_recursive_absolute(tmp.path_join("games"))
	SettingsStore.configure(tmp.path_join("settings"), tmp.path_join("user"))
	# 묶음 밖(games 폴더 없음)이면 경로 없음
	check("묶음 밖 경로 없음", SharedScreens.path_for(tmp.path_join("nowhere")), "")
	check("묶음 안 경로", SharedScreens.path_for(tmp), tmp.path_join("settings").path_join("mat_shared.cfg"))
	var file := tmp.path_join("settings").path_join("mat_shared.cfg")
	SharedScreens.override_path = file
	# 게임이 [mat](C 값)과 [screens]를 써 둔 것처럼
	var cfg := ConfigFile.new()
	cfg.set_value("mat", "corners", PackedVector2Array([Vector2(1, 2), Vector2(3, 4), Vector2(5, 6), Vector2(7, 8)]))
	var r := Rect2i(1920, 0, 1080, 1920)
	cfg.set_value("screens", "mat_screen", 2)
	cfg.set_value("screens", "main_screen", 3)
	cfg.set_value("screens", "control_screen", 1)
	cfg.set_value("screens", "main_screen_rect", r)
	cfg.set_value("screens", "main_orientation", 2)
	cfg.set_value("screens", "saved_by", "seotda")
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	cfg.save(file)
	SettingsStore.set_values("display", {"mat_screen": 0, "main_screen": 1, "test_mode": true})
	var d := DisplaySettings.new()
	d.use_shared_screens = true
	d.apply_shared_values(SharedScreens.load_values())
	check("공용 매트 모니터", d.mat_screen, 2)
	check("공용 진행 모니터", d.main_screen, 3)
	check("공용 터치 모니터", d.control_screen, 1)
	check("공용 진행 자리", d.main_screen_rect, r)
	check("공용 방향 세로", d.main_orientation, DisplaySettings.ORIENT_PORTRAIT)
	# 끄면 공용 값을 안 써요
	SettingsStore.set_values("display", {"use_shared_screens": false})
	var off := DisplaySettings.new()
	off.load_saved()
	check("끄면 공용 안 씀", off.use_shared_screens, false)
	check("시험 모드는 런처 것", off.test_mode, true)
	# 런처가 저장하면 [screens]만 바뀌고 [mat](C 값)은 그대로
	var on := DisplaySettings.new()
	on.use_shared_screens = true
	on.mat_screen = 1
	on.main_screen = 0
	on._save_shared_screens()
	var after := ConfigFile.new()
	after.load(file)
	check("런처 저장 매트", after.get_value("screens", "mat_screen", -9), 1)
	check("런처 저장 이름", after.get_value("screens", "saved_by", ""), "launcher")
	check("C 값 그대로", after.get_value("mat", "corners", PackedVector2Array()).size(), 4)
	check("로그 한 줄", SharedScreens.status_line(true).begins_with("[화면] 공용=예"), true)
	check("로그 끔", SharedScreens.status_line(false).begins_with("[화면] 공용=끔"), true)
	# 깨진 파일이어도 멈추지 않아요
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string("[[[ 깨짐")
	f.close()
	check("깨진 파일 = 빈 값", SharedScreens.load_values(), {})
	SharedScreens.override_path = ""


## 런처에서 C 로 맞춘 매트 모서리가 공용 파일 [mat] 칸에 써지고, 게임이 그 값을 읽는지
func _test_mat_calib_shared() -> void:
	var tmp := ProjectSettings.globalize_path("user://").path_join("_test_mat_calib_%d" % int(Time.get_unix_time_from_system() * 1000.0 + randi() % 1000))
	DirAccess.make_dir_recursive_absolute(tmp)
	SettingsStore.configure(tmp.path_join("settings"), tmp.path_join("user"))
	SharedMat.override_dir = tmp.path_join("shared")
	# 게임이 먼저 [screens] 를 써 둔 파일
	SharedMat.save_section(SharedMat.SCREENS_SECTION, {"mat_screen": 2}, "seotda")
	var corners := PackedVector2Array([Vector2(100, 80), Vector2(1800, 90), Vector2(1810, 1000), Vector2(110, 990)])
	var m := MatMapping.new(LauncherMatCalib.PICTURE)
	m.load_saved()
	m.rotate_180 = true
	m.set_corners(corners)
	m.save()
	check("공용에 저장됨", m.shared_saved, true)
	var shared := SharedMat.load_values()
	check("공용 모서리", shared.get("corners", PackedVector2Array()), corners)
	check("공용 돌림 짝", shared.get("mat_rotate_180", false), true)
	check("화면 설정 칸 그대로", SharedMat.load_section(SharedMat.SCREENS_SECTION).get("mat_screen", -1), 2)
	# 게임(그림 크기가 2배)이 읽으면 비율대로 바뀌어요
	var game := MatMapping.new(Vector2(3840, 2160))
	game.load_saved()
	check("게임이 공용 값 읽음", game.shared_applied, true)
	check("게임 모서리 비율", game.corners[1], Vector2(3600, 180))
	check("게임 돌림", game.rotate_180, true)
	# 여백만 저장할 때 공용 파일의 해상도와 모서리 소수점까지 그대로 남겨요.
	var original := PackedVector2Array([Vector2(200.123, 160.456), Vector2(3600.789, 180.123),
		Vector2(3620.456, 2000.789), Vector2(220.123, 1980.456)])
	SharedMat.save_values({"corners": original, "picture": Vector2(3840, 2160)}, "old")
	var mat_before := SharedMat.load_values()
	m.load_saved(false)
	m.marker_inset_mm = 150.0
	m.save(true)
	var mat_after := SharedMat.load_values()
	check("여백만 저장", mat_after["marker_inset_mm"], 150.0)
	check("저장된 모서리 소수점 보존", mat_after["corners"], mat_before["corners"])
	check("원래 그림 크기 보존", mat_after["picture"], mat_before["picture"])
	check("저장된 돌림 보존", mat_after["mat_rotate_180"], mat_before["mat_rotate_180"])
	check("화면 번호 보존", SharedMat.load_section(SharedMat.SCREENS_SECTION).get("mat_screen", -1), 2)
	SharedMat.override_dir = ""


## 터치 관리자 메뉴: 로고 3초 꾹, 시험/실전 글자
func _test_admin_panel() -> void:
	check("2.9초는 아직", AdminPanel.held_long_enough(1000, 3900), false)
	check("3초면 열림", AdminPanel.held_long_enough(1000, 4000), true)
	check("안 눌렀으면 안 열림", AdminPanel.held_long_enough(-1, 99999), false)
	var p := AdminPanel.new()
	root.add_child(p)
	check("처음엔 닫힘", p.is_open(), false)
	p.open()
	check("열림", p.is_open(), true)
	var got := []
	p.test_mode_pressed.connect(func() -> void: got.append("test"))
	p.settings_pressed.connect(func() -> void: got.append("f2"))
	p._on_test()
	check("시험 모드 버튼 = 신호", got, ["test"])
	check("시험 모드 버튼 뒤에도 열려 있음", p.is_open(), true)
	p._close_then(p.settings_pressed)
	check("설정 버튼 = 닫고 신호", [p.is_open(), got[-1]], [false, "f2"])
	p.set_test_mode(true)
	check("글자: 실전으로", p._test_btn.text.contains("실전 모드로"), true)
	p.queue_free()

extends SceneTree
## 켜기 → 기다리기 → 돌아오기 시험 (가짜 프로그램: run.cmd 가 2초 있다 꺼져요)
## 실행: Godot --headless -s res://tests/test_runner.gd

var passed := 0
var failed := 0
var events: Array = []


func check(name: String, got, want) -> void:
	if got == want:
		passed += 1
	else:
		failed += 1
		print("실패: %s  받은 값 %s  원한 값 %s" % [name, got, want])


func _make(folder: String, id: String, script: String, exe := "run.cmd") -> GameInfo:
	DirAccess.make_dir_recursive_absolute(folder)
	var f := FileAccess.open(folder.path_join(exe), FileAccess.WRITE)
	f.store_string(script)
	f.close()
	f = FileAccess.open(folder.path_join("game.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"id": id, "name": id, "exe": exe, "category": ["x"], "players": [1, 2]}))
	f.close()
	return GameInfo.from_file(folder.path_join("game.json"))


func _initialize() -> void:
	var tmp := ProjectSettings.globalize_path("user://").path_join("_test_run_%d" % int(Time.get_unix_time_from_system() * 1000.0 + randi() % 1000))
	SettingsStore.configure(tmp.path_join("settings"), tmp.path_join("user"))
	var long_game := _make(tmp.path_join("long"), "long_game", "@echo off\r\nping -n 4 127.0.0.1 >nul\r\n")
	var quick_game := _make(tmp.path_join("quick"), "quick_game", "@echo off\r\n")
	check("가짜 게임 읽힘", long_game.valid, true)
	var runner := GameRunner.new()
	runner.stats = PlayStats.new()
	runner.stats.load_from(tmp.path_join("play_stats.json"))
	root.add_child(runner)
	runner.started.connect(func(i: GameInfo) -> void: events.append("켜짐 " + i.id))
	runner.finished.connect(func(i: GameInfo, _s: float, q: bool) -> void: events.append("꺼짐 %s 바로=%s" % [i.id, q]))
	runner.failed.connect(func(i: GameInfo) -> void: events.append("실패 " + i.id))

	check("켜기 성공", runner.launch(long_game), true)
	check("켜져 있음", runner.is_running(), true)
	check("두 번째는 무시", runner.launch(quick_game), false)
	for i in range(100):
		if not runner.is_running():
			break
		await create_timer(0.1).timeout
	check("꺼진 뒤 돌아옴", runner.is_running(), false)
	check("순서", events, ["켜짐 long_game", "꺼짐 long_game 바로=false"])
	check("켠 횟수", runner.stats.count("long_game"), 1)

	# 바로 꺼지는 게임
	events.clear()
	runner.launch(quick_game)
	for i in range(100):
		if not runner.is_running():
			break
		await create_timer(0.1).timeout
	check("바로 꺼짐 알림", events, ["켜짐 quick_game", "꺼짐 quick_game 바로=true"])

	# 게임이 받는 쪽지: 런처가 "--from-launcher" 를 붙여서 켜는지 (게임 쪽 launcher_link 가 이걸 봐요)
	events.clear()
	# (한글이 든 폴더는 cmd 가 못 읽어서, 영어 이름 임시 폴더에 적어요)
	var args_file := OS.get_environment("TEMP").replace("\\", "/").path_join("launcher_args_test.txt")
	DirAccess.remove_absolute(args_file)
	var echo := _make(tmp.path_join("echo"), "echo_game", "@echo off\r\necho %* > \"%TEMP%\\launcher_args_test.txt\"\r\nping -n 3 127.0.0.1 >nul\r\n")
	runner.launch(echo)
	for i in range(100):
		if not runner.is_running():
			break
		await create_timer(0.1).timeout
	var got := FileAccess.get_file_as_string(args_file)
	check("게임이 쪽지를 받음", got.contains("-- --from-launcher"), true)
	DirAccess.remove_absolute(args_file)

	# 켤 수 없는 프로그램
	events.clear()
	var bad := _make(tmp.path_join("bad"), "bad_game", "not a program", "bad.exe")
	runner.launch(bad)
	check("못 켜면 실패 알림", events, ["실패 bad_game"])
	check("실패 뒤 켜진 것 없음", runner.is_running(), false)

	var log_file := tmp.path_join("settings").path_join("logs")
	var files := DirAccess.get_files_at(log_file)
	check("기록 파일 생김", files.size(), 1)
	var text := FileAccess.get_file_as_string(log_file.path_join(files[0]))
	check("기록에 켜짐/꺼짐", text.contains("long_game  켜짐") and text.contains("long_game  꺼짐"), true)
	print("통과 %d / 실패 %d" % [passed, failed])
	quit(1 if failed > 0 else 0)

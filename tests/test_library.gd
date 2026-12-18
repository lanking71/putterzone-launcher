extends SceneTree
## 게임 도서관 시험: game.json 읽기, 못 쓰는 게임 거르기, 목록 저장(다시 안 읽기), 가짜 200개 속도, 켠 횟수.
## 실행: Godot --headless -s res://tests/test_library.gd

var passed := 0
var failed := 0


func check(name: String, got, want) -> void:
	if got == want:
		passed += 1
	else:
		failed += 1
		print("실패: %s  받은 값 %s  원한 값 %s" % [name, got, want])


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _game(root: String, folder: String, extra := {}, with_exe := true) -> void:
	var d := {"id": folder, "name": "게임 " + folder, "exe": "run.cmd", "category": ["sports"], "players": [1, 4]}
	d.merge(extra, true)
	_write(root.path_join(folder).path_join("game.json"), JSON.stringify(d))
	if with_exe:
		_write(root.path_join(folder).path_join("run.cmd"), "@echo off\n")


func _initialize() -> void:
	var tmp := ProjectSettings.globalize_path("user://").path_join("_test_lib_%d" % int(Time.get_unix_time_from_system() * 1000.0 + randi() % 1000))
	var root := tmp.path_join("games")
	_game(root, "ok_a")
	_game(root, "ok_b", {"players": [2, 2]})
	_game(root, "no_exe", {}, false)
	_game(root, "hidden", {"show": false})
	_game(root, "no_name", {"name": ""})
	_game(root, "bad_players", {"players": [3, 1]})
	_game(root, "zdup", {"id": "ok_a"})
	_write(root.path_join("broken").path_join("game.json"), "{ 깨짐")
	var lib := GameLibrary.new()
	var index := tmp.path_join("game_index.json")
	var roots: Array[String] = [root]
	lib.scan(roots, index)
	var ids: Array = []
	for g in lib.games:
		ids.append(g.id)
	ids.sort()
	check("쓸 수 있는 게임", ids, ["ok_a", "ok_b"])
	check("못 쓰는 게임 수 (exe없음, 이름없음, 인원, 깨짐, id중복)", lib.problems.size(), 5)
	check("숨김은 문제로 안 적음", str(lib.problems).contains("hidden"), false)
	check("처음엔 8개 모두 읽음", lib.reread, 8)
	check("인원 글자 (최소=최대)", lib.games[1].players_text(), "2인")
	# 두 번째: 안 바뀌었으니 다시 안 읽어요
	lib.scan(roots, index)
	check("다시 안 읽음", lib.reread, 0)
	check("그래도 같은 결과", lib.games.size(), 2)
	# 폴더 하나 고치면 그것만 다시
	OS.delay_msec(1100)
	_game(root, "ok_b", {"name": "바뀐이름"})
	lib.scan(roots, index)
	check("바뀐 것만 읽음", lib.reread, 1)
	var names: Array = []
	for g in lib.games:
		names.append(g.game_name)
	check("바뀐 이름 보임", names.has("바뀐이름"), true)
	# exe 를 지우면 index 에서 읽어도 못 씀
	DirAccess.remove_absolute(root.path_join("ok_a").path_join("run.cmd"))
	lib.scan(roots, index)
	var folders: Array = []
	for g in lib.games:
		folders.append(g.folder.get_file())
	check("exe 지우면 그 게임 빠짐", folders.has("ok_a"), false)
	# game.json 이 바로 있는 폴더도 게임 1개
	var single := tmp.path_join("single")
	_game(single, "one")
	var single_roots: Array[String] = [single.path_join("one")]
	lib.scan(single_roots)
	check("폴더 직접 지정", lib.games.size(), 1)
	# 가짜 200개
	var big := tmp.path_join("big")
	for i in range(200):
		_game(big, "g%03d" % i)
	var big_roots: Array[String] = [big]
	var t0 := Time.get_ticks_msec()
	lib.scan(big_roots, tmp.path_join("big_index.json"))
	var first_ms := Time.get_ticks_msec() - t0
	check("200개", lib.games.size(), 200)
	t0 = Time.get_ticks_msec()
	lib.scan(big_roots, tmp.path_join("big_index.json"))
	check("200개 다시 읽기 없음", lib.reread, 0)
	print("200개: 처음 %d ms, 두 번째 %d ms" % [first_ms, Time.get_ticks_msec() - t0])
	# 쪽 수
	var grid := CardGrid.new()
	grid.games = lib.games
	check("200개 = 25쪽", grid.page_count(), 25)
	grid.free()
	# NEW 딱지
	var info := GameInfo.new()
	info.added = "2026-12-01"
	var day := int(Time.get_unix_time_from_datetime_string("2026-12-15T00:00:00"))
	check("14일 전은 NEW", info.is_new(day), true)
	info.added = "2026-10-01"
	check("오래되면 NEW 아님", info.is_new(day), false)
	# 어디를 훑나: exe 로 켜면 exe 옆 games 만 (dev 목록이 있어도 무시), 에디터면 dev 목록, 없으면 프로젝트 games
	check("exe: games 만", GameLibrary.roots_for(false, "D:/putting_games", "D:/proj", ["D:/x"]), ["D:/putting_games/games"])
	check("에디터: dev 목록", GameLibrary.roots_for(true, "C:/godot", "D:/proj", ["D:/x", "D:/y"]), ["D:/x", "D:/y"])
	check("에디터: dev 없으면 프로젝트 games", GameLibrary.roots_for(true, "C:/godot", "D:/proj", []), ["D:/proj/games"])
	# 켠 횟수
	var stats := PlayStats.new()
	stats.load_from(tmp.path_join("play_stats.json"))
	stats.record("bowling", 100)
	stats.record("bowling", 200)
	var stats2 := PlayStats.new()
	stats2.load_from(tmp.path_join("play_stats.json"))
	check("켠 횟수 저장", stats2.count("bowling"), 2)
	check("안 켠 게임", stats2.count("x"), 0)
	print("통과 %d / 실패 %d" % [passed, failed])
	quit(1 if failed > 0 else 0)

extends SceneTree
## 분류 탭 · 인원 · 초성 · 추천/인기/최근/NEW 시험.
## 실행: Godot --headless -s res://tests/test_filter.gd

var passed := 0
var failed := 0
const NOW := 1797292800   # 2026-12-15


func check(name: String, got, want) -> void:
	if got == want:
		passed += 1
	else:
		failed += 1
		print("실패: %s  받은 값 %s  원한 값 %s" % [name, got, want])


func _g(id: String, game_name: String, cats: Array, players: Array, added := "") -> GameInfo:
	var g := GameInfo.new()
	g.id = id
	g.game_name = game_name
	g.category = cats
	g.players = players
	g.added = added
	return g


func _ids(list: Array[GameInfo]) -> Array:
	var out: Array = []
	for g in list:
		out.append(g.id)
	return out


func _initialize() -> void:
	# 초성
	check("볼링", GameFilter.chosung_of("볼링"), "ㅂㄹ")
	check("띄어쓰기·숫자", GameFilter.chosung_of("다트 2"), "ㄷㅌ2")
	check("쌍자음은 기본 자음으로", GameFilter.chosung_of("빵"), "ㅂ")
	check("영어는 소문자", GameFilter.chosung_of("Pong"), "pong")
	check("ㅂ → 볼링", GameFilter.matches_chosung("볼링", "ㅂ"), true)
	check("ㅂ → 블랙잭", GameFilter.matches_chosung("블랙잭", "ㅂ"), true)
	check("ㅂㄹ → 블랙잭", GameFilter.matches_chosung("블랙잭", "ㅂㄹ"), true)
	check("ㄷ → 볼링 아님", GameFilter.matches_chosung("볼링", "ㄷ"), false)
	check("빈 초성은 모두", GameFilter.matches_chosung("볼링", ""), true)

	var games: Array[GameInfo] = [
		_g("seotda", "섯다", ["hwatu"], [2, 5], "2020-01-01"),
		_g("bowling", "볼링", ["sports"], [1, 4], "2026-12-10"),
		_g("darts", "다트", ["sports"], [1, 4], "2026-10-20"),
		_g("black", "블랙잭", ["hwatu", "party"], [1, 6], "2026-12-14"),
	]
	var stats := PlayStats.new()
	var day := 86400
	stats.record("darts", NOW - 40 * day)   # 30일 밖
	stats.record("bowling", NOW - 5 * day)
	stats.record("bowling", NOW - 2 * day)
	stats.record("seotda", NOW - 1 * day)
	var ctx := {"featured": ["darts", "gone"], "stats": stats, "now": NOW}

	check("전체", _ids(GameFilter.by_tab(games, GameFilter.ALL, ctx)), ["seotda", "bowling", "darts", "black"])
	check("분류 스포츠", _ids(GameFilter.by_tab(games, "sports", ctx)), ["bowling", "darts"])
	check("분류 여러 개에 들어간 게임", _ids(GameFilter.by_tab(games, "party", ctx)), ["black"])
	check("추천 (없어진 게임 id 는 무시)", _ids(GameFilter.by_tab(games, GameFilter.FEATURED, ctx)), ["darts"])
	check("새 게임 (30일 안)", _ids(GameFilter.by_tab(games, GameFilter.NEW, ctx)), ["bowling", "black"])
	check("인기 (30일 안, 많이 켠 순)", _ids(GameFilter.by_tab(games, GameFilter.POPULAR, ctx)), ["bowling", "seotda"])
	check("최근 (마지막 한 순서)", _ids(GameFilter.by_tab(games, GameFilter.RECENT, ctx)), ["seotda", "bowling", "darts"])
	check("기록이 없으면 인기 비어 있음", _ids(GameFilter.by_tab(games, GameFilter.POPULAR, {"now": NOW})), [])
	# 인원
	check("2명 (섯다 2~5, 볼링 1~4, 다트 1~4, 블랙잭 1~6)", _ids(GameFilter.apply(games, GameFilter.ALL, 2, "", ctx)), ["seotda", "bowling", "darts", "black"])
	check("1명", _ids(GameFilter.apply(games, GameFilter.ALL, 1, "", ctx)), ["bowling", "darts", "black"])
	check("5명", _ids(GameFilter.apply(games, GameFilter.ALL, 5, "", ctx)), ["seotda", "black"])
	check("6명", _ids(GameFilter.apply(games, GameFilter.ALL, 6, "", ctx)), ["black"])
	# 합치기
	check("스포츠 + 초성 ㅂ", _ids(GameFilter.apply(games, "sports", 0, "ㅂ", ctx)), ["bowling"])
	check("전체 + 초성 ㅂ + 5명", _ids(GameFilter.apply(games, GameFilter.ALL, 5, "ㅂ", ctx)), ["black"])
	check("맞는 게 없음", _ids(GameFilter.apply(games, "sports", 6, "", ctx)), [])
	# 쪽 수에 맞는 recent 는 8개까지
	var many: Array[GameInfo] = []
	var s2 := PlayStats.new()
	for i in range(20):
		many.append(_g("g%d" % i, "게임%d" % i, ["x"], [1, 1]))
		s2.record("g%d" % i, NOW - i * 100)
	check("최근은 8개까지", GameFilter.by_tab(many, GameFilter.RECENT, {"stats": s2, "now": NOW}).size(), 8)
	check("최근 첫째", GameFilter.by_tab(many, GameFilter.RECENT, {"stats": s2, "now": NOW})[0].id, "g0")

	# 분류 파일: 없으면 처음 분류 5개를 만들어요
	var tmp := ProjectSettings.globalize_path("user://").path_join("_test_cat_%d" % int(Time.get_unix_time_from_system() * 1000.0 + randi() % 1000))
	DirAccess.make_dir_recursive_absolute(tmp)
	SettingsStore.configure(tmp.path_join("settings"), tmp.path_join("user"))
	var cats := CategoryStore.load_all()
	check("처음 분류 5개", cats.size(), 5)
	check("처음 분류 이름", cats[0]["name"], "화투·카드")
	check("파일이 생김", FileAccess.file_exists(tmp.path_join("settings").path_join("categories.json")), true)
	# 깨진 파일은 처음 분류로
	var f := FileAccess.open(tmp.path_join("settings").path_join("categories.json"), FileAccess.WRITE)
	f.store_string("{ 깨짐")
	f.close()
	check("깨지면 처음 분류", CategoryStore.load_all().size(), 5)
	# 추천 목록 저장/읽기
	SettingsStore.set_values("launcher", {"featured": ["a", "b"]})
	check("추천 저장", SettingsStore.get_value("launcher", "featured", []), ["a", "b"])
	SettingsStore.reset()
	print("통과 %d / 실패 %d" % [passed, failed])
	quit(1 if failed > 0 else 0)

class_name GameLibrary
extends RefCounted
## 게임 도서관: 게임 폴더들을 훑어서 game.json 을 읽어요. (exe 는 열지 않고, 파일이 있는지만 봐요)
## - exe 실행: 런처 exe 옆 games/*/game.json (이것만)
## - 에디터 실행: settings/dev_games.cfg 의 폴더들 (없으면 프로젝트 폴더의 games/)
## 읽은 결과는 settings/game_index.json 에 저장하고, game.json 수정 시간이 같으면 다시 안 읽어요.

const INDEX_NAME := "game_index.json"

var games: Array[GameInfo] = []     ## 화면에 보일 게임 (scan 직후엔 이름 순. 순서는 sort_by_order 로)
var problems: Array[String] = []    ## 못 쓰는 게임과 이유
var reread := 0                     ## 이번에 실제로 game.json 을 다시 읽은 개수


## 훑을 폴더 목록을 정해요.
## - exe 로 실행: **exe 옆 games\ 폴더만** 봐요. (dev_games.cfg 가 있어도 안 봐요)
## - 에디터로 실행: settings/dev_games.cfg 의 폴더들. 그 파일이 없으면 프로젝트 폴더의 games\
static func default_roots() -> Array[String]:
	var dev: Array = []
	if OS.has_feature("editor"):
		var cfg := ConfigFile.new()
		if cfg.load(SettingsStore.location().path_join("dev_games.cfg")) == OK:
			dev = cfg.get_value("folders", "paths", [])
	return roots_for(OS.has_feature("editor"), OS.get_executable_path().get_base_dir(),
		ProjectSettings.globalize_path("res://"), dev)


## default_roots 의 규칙만 따로 (시험하기 쉬워요)
static func roots_for(is_editor: bool, exe_dir: String, project_dir: String, dev_paths: Array) -> Array[String]:
	var roots: Array[String] = []
	if not is_editor:
		roots.append(exe_dir.path_join("games"))
	elif not dev_paths.is_empty():
		for p in dev_paths:
			roots.append(str(p))
	else:
		roots.append(project_dir.path_join("games"))
	return roots


## game.json 이 있는 폴더들을 모아요. 폴더 안에 game.json 이 있으면 게임 1개, 없으면 하위 폴더들을 봐요.
static func find_game_folders(roots: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for root in roots:
		if FileAccess.file_exists(root.path_join("game.json")):
			found.append(root)
			continue
		var d := DirAccess.open(root)
		if d == null:
			continue
		for sub in d.get_directories():
			if FileAccess.file_exists(root.path_join(sub).path_join("game.json")):
				found.append(root.path_join(sub))
	return found


func scan(roots: Array[String], index_path: String = "") -> void:
	games.clear()
	problems.clear()
	reread = 0
	var old := _load_index(index_path)
	var fresh := {}
	var seen_ids := {}
	var folders := find_game_folders(roots)
	folders.sort()
	for folder in folders:
		var json_path := folder.path_join("game.json")
		var mtime := FileAccess.get_modified_time(json_path)
		var info := GameInfo.new()
		info.folder = folder
		var entry = old.get(folder)
		if entry is Dictionary and int(entry.get("mtime", -1)) == mtime and entry.get("data") is Dictionary:
			info.load_dict(entry["data"])      # 안 바뀌었으니 다시 안 읽어요 (exe 파일 확인만 새로)
			fresh[folder] = entry
		elif entry is Dictionary and int(entry.get("mtime", -1)) == mtime and entry.get("broken", false):
			info.reason = str(entry.get("reason", "game.json 이 깨졌어요"))
			fresh[folder] = entry
		else:
			reread += 1
			info = GameInfo.from_file(json_path)
			var json := JSON.new()
			var data = json.data if json.parse(FileAccess.get_file_as_string(json_path)) == OK else null
			if data is Dictionary:
				fresh[folder] = {"mtime": mtime, "data": data}
			else:
				fresh[folder] = {"mtime": mtime, "broken": true, "reason": info.reason}
		if info.valid and seen_ids.has(info.id):
			info.valid = false
			info.reason = "id 가 같은 게임이 또 있어요: " + info.id
		if not info.valid:
			problems.append("%s: %s" % [folder, info.reason])
			continue
		seen_ids[info.id] = true
		if info.show:
			games.append(info)
	games.sort_custom(func(a: GameInfo, b: GameInfo) -> bool: return a.game_name < b.game_name)
	if index_path != "":
		_save_index(index_path, fresh)


## 처음 순서(설정이 없을 때). assets/data/default_game_order.json 에서 읽어요.
## (게임 이름을 코드에 적지 않으려고 데이터 파일로 뒀어요)
static func default_order() -> Array:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/default_game_order.json"))
	if data is Dictionary and data.get("order") is Array:
		return data["order"]
	return []


## 지금 쓰는 순서: settings/launcher.cfg [launcher] game_order (없으면 처음 순서)
static func saved_order() -> Array:
	return SettingsStore.get_value("launcher", "game_order", default_order())


## 순서 목록(id)대로 놓아요. 목록에 없는 게임은 그 뒤에 가나다순.
static func sort_by_order(list: Array[GameInfo], order: Array) -> void:
	list.sort_custom(func(a: GameInfo, b: GameInfo) -> bool:
		var ra := order.find(a.id)
		var rb := order.find(b.id)
		if ra < 0:
			ra = 1 << 30
		if rb < 0:
			rb = 1 << 30
		if ra != rb:
			return ra < rb
		return a.game_name < b.game_name)


func _load_index(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


func _save_index(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()

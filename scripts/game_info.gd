class_name GameInfo
extends RefCounted
## game.json 1개 = 게임 1개. 읽고, 빠진 칸을 검사해요.

var folder := ""
var id := ""
var game_name := ""
var name_en := ""   ## 영어 이름 (없어도 돼요. 없으면 카드에 영어 줄이 안 보여요)
var exe := ""
var category: Array = []
var players: Array = [1, 1]
var minutes := 0
var tags: Array = []
var difficulty: Array = []
var age := ""
var cover := ""
var preview := ""
var version := ""
var added := ""
var show := true
var valid := false
var reason := ""   ## 못 쓰는 이유 (valid 가 false 일 때)


## game.json 파일 하나를 읽어요. exe 파일이 있는지도 봐요.
static func from_file(json_path: String) -> GameInfo:
	var info := GameInfo.new()
	info.folder = json_path.get_base_dir()
	var text := FileAccess.get_file_as_string(json_path)
	var json := JSON.new()
	var data = json.data if json.parse(text) == OK else null
	if not (data is Dictionary):
		info.reason = "game.json 이 깨졌어요"
		return info
	info.load_dict(data)
	return info


## 사전(Dictionary)에서 채우고 검사해요. (목록 저장 파일에서도 이걸 써요)
func load_dict(data: Dictionary) -> void:
	id = str(data.get("id", ""))
	game_name = str(data.get("name", ""))
	name_en = str(data.get("name_en", ""))
	exe = str(data.get("exe", ""))
	category = data.get("category", []) if data.get("category") is Array else []
	var p = data.get("players")
	if p is Array and p.size() == 2 and (p[0] is float or p[0] is int) and (p[1] is float or p[1] is int):
		players = [int(p[0]), int(p[1])]
	else:
		players = []
	minutes = int(data.get("minutes", 0)) if (data.get("minutes") is float or data.get("minutes") is int) else 0
	tags = data.get("tags", []) if data.get("tags") is Array else []
	difficulty = data.get("difficulty", []) if data.get("difficulty") is Array else []
	age = str(data.get("age", ""))
	cover = str(data.get("cover", ""))
	preview = str(data.get("preview", ""))
	version = str(data.get("version", ""))
	added = str(data.get("added", ""))
	show = bool(data.get("show", true))
	reason = _check()
	valid = reason == ""


func _check() -> String:
	if id == "":
		return "id 칸이 없어요"
	if game_name == "":
		return "name 칸이 없어요"
	if exe == "":
		return "exe 칸이 없어요"
	if exe.contains("..") or exe.contains("/") or exe.contains("\\"):
		return "exe 는 같은 폴더 안 파일 이름만 쓸 수 있어요"
	if category.is_empty():
		return "category 칸이 없어요"
	if players.size() != 2:
		return "players 칸이 없거나 모양이 틀려요 ([최소, 최대])"
	if players[0] < 1 or players[1] < players[0]:
		return "players 숫자가 이상해요"
	if not FileAccess.file_exists(exe_path()):
		return "exe 파일이 없어요: " + exe
	return ""


func to_dict() -> Dictionary:
	return {"id": id, "name": game_name, "name_en": name_en, "exe": exe, "category": category, "players": players,
		"minutes": minutes, "tags": tags, "difficulty": difficulty, "age": age, "cover": cover,
		"preview": preview, "version": version, "added": added, "show": show}


func exe_path() -> String:
	return folder.path_join(exe)


## 카드 그림 파일 경로. 없으면 "".
func cover_path() -> String:
	return _file(cover)


func preview_path() -> String:
	var p := _file(preview)
	return p if p != "" else cover_path()


## 카드를 눌렀을 때 들려줄 목소리 파일 (예: "볼링 시작!"). 없으면 "".
func voice_path() -> String:
	for f in ["voice_start.mp3", "voice_start.ogg", "voice_start.wav"]:
		var p := _file(f)
		if p != "":
			return p
	return ""


func _file(file_name: String) -> String:
	if file_name == "" or file_name.contains(".."):
		return ""
	var path := folder.path_join(file_name)
	return path if FileAccess.file_exists(path) else ""


## 사람 글자: "1-4인" (최소와 최대가 같으면 "2인")
func players_text() -> String:
	if players.size() != 2:
		return ""
	return "%d인" % players[0] if players[0] == players[1] else "%d-%d인" % [players[0], players[1]]


## 추가한 지 30일 안이면 NEW
func is_new(today_unix: int = -1) -> bool:
	if added.length() < 10:
		return false
	var t := Time.get_unix_time_from_datetime_string(added.left(10) + "T00:00:00")
	if t <= 0:
		return false
	if today_unix < 0:
		today_unix = int(Time.get_unix_time_from_system())
	return today_unix - t <= 30 * 86400 and today_unix >= t


## 그림 파일을 읽어서 텍스처로. 없거나 깨졌으면 null.
static func load_texture(path: String) -> Texture2D:
	if path == "":
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)

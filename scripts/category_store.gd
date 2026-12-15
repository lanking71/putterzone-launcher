class_name CategoryStore
extends RefCounted
## 분류 목록 settings/categories.json. 없으면 처음 분류로 만들어 줘요. 이 파일만 고치면 분류가 늘어나요.
## 모양: [{"id": "sports", "name": "스포츠", "color": "#2F6FD6"}, ...]

const FILE := "categories.json"
const DEFAULTS := [
	{"id": "hwatu", "name": "화투·카드", "color": "#D6403A"},
	{"id": "sports", "name": "스포츠", "color": "#2F6FD6"},
	{"id": "family", "name": "가족·어린이", "color": "#E3A91B"},
	{"id": "party", "name": "내기·파티", "color": "#8B4FC9"},
	{"id": "practice", "name": "퍼팅 연습", "color": "#2E9E5B"},
]


## [{id, name, color(Color)}...]  파일이 없으면 만들고, 깨졌으면 처음 분류를 써요.
static func load_all(path: String = "") -> Array[Dictionary]:
	if path == "":
		path = SettingsStore.location().path_join(FILE)
	if not FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(DEFAULTS, "\t"))
			f.close()
	var json := JSON.new()
	var data = json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null
	if not (data is Array) or data.is_empty():
		LauncherLog.line("categories.json 이 깨졌어요. 처음 분류를 써요")
		data = DEFAULTS
	var out: Array[Dictionary] = []
	for e in data:
		if e is Dictionary and str(e.get("id", "")) != "" and str(e.get("name", "")) != "":
			out.append({"id": str(e["id"]), "name": str(e["name"]), "color": Color.html(str(e.get("color", "#888888")))})
	return out


## id → 색
static func colors(list: Array[Dictionary]) -> Dictionary:
	var m := {}
	for c in list:
		m[c["id"]] = c["color"]
	return m

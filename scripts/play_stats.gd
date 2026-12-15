class_name PlayStats
extends RefCounted
## 게임 id 별로 켠 횟수와 날짜를 settings/play_stats.json 에 저장해요. (인기·최근용)
## 모양: {"bowling": {"count": 3, "last": 1767000000, "times": [unix, ...]}}

var data := {}
var path := ""


static func default_path() -> String:
	return SettingsStore.location().path_join("play_stats.json")


func load_from(p: String) -> void:
	path = p
	data = {}
	if FileAccess.file_exists(p):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
		if parsed is Dictionary:
			data = parsed


func record(id: String, unix: int = -1) -> void:
	if unix < 0:
		unix = int(Time.get_unix_time_from_system())
	var e: Dictionary = data.get(id, {"count": 0, "last": 0, "times": []})
	e["count"] = int(e.get("count", 0)) + 1
	e["last"] = unix
	var times: Array = e.get("times", [])
	times.append(unix)
	if times.size() > 500:
		times = times.slice(times.size() - 500)
	e["times"] = times
	data[id] = e
	save()


func count(id: String) -> int:
	return int(data.get(id, {}).get("count", 0))


## since(unix) 이후로 켠 횟수
func count_since(id: String, since: int) -> int:
	var n := 0
	for t in data.get(id, {}).get("times", []):
		if int(t) >= since:
			n += 1
	return n


## 마지막으로 한 순서대로 게임 id (가장 최근이 앞)
func recent_ids(limit: int) -> Array[String]:
	var pairs: Array = []
	for id in data:
		pairs.append([int(data[id].get("last", 0)), str(id)])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out: Array[String] = []
	for p in pairs:
		if out.size() >= limit:
			break
		out.append(p[1])
	return out


func save() -> void:
	if path == "":
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()

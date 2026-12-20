class_name SharedScreens
extends RefCounted
## 게임들과 같이 쓰는 "화면 설정" 공용 파일 도우미예요.
##
## 게임들은 F2 에서 고른 모니터(1·2·3번 화면, 2번 방향, 자동 정렬)를
## 런처 폴더의 settings\mat_shared.cfg 의 [screens] 칸에 같이 저장해요.
##   D:\putting_games\퍼트존퍼팅천국.exe          ← 런처 (exe 옆 settings\)
##   D:\putting_games\settings\mat_shared.cfg     ← 공용 파일
##   D:\putting_games\games\seotda\...exe          ← 게임 (..\..\settings\)
## 런처도 이 칸을 읽으면, 게임 하나에서 맞춘 모니터 자리를 런처도 그대로 써요.
## 런처에서 F2 로 저장해도 이 칸에 써서 게임들이 따라와요.
##
## ⚠ 이 파일만은 SettingsStore 말고 ConfigFile 로 직접 열어요. (여러 프로그램이 같이 쓰는 파일이라서)
##    [mat] 칸(게임의 C 매트 맞춤)은 절대 건드리지 않아요. [screens] 칸만 읽고 써요.

const FILE_NAME := "mat_shared.cfg"
const SECTION := "screens"
const VERSION := 1
const SAVED_BY := "launcher"

## 같이 쓰는 값 이름 (게임의 DisplaySettings.SHARED_KEYS 와 똑같아요)
const KEYS := ["mat_screen", "main_screen", "control_screen", "mat_screen_rect",
	"main_screen_rect", "control_screen_rect", "main_orientation", "align_trapezoid"]

## 시험용: 비어 있지 않으면 이 경로를 공용 파일로 써요.
static var override_path := ""


## 공용 파일 경로. exe 옆에 games 폴더가 있을 때(현장 묶음)만 써요. 에디터에서는 "".
static func path() -> String:
	if override_path != "":
		return override_path
	if OS.has_feature("editor"):
		return ""
	return path_for(OS.get_executable_path().get_base_dir())


## 런처 exe 폴더를 알 때의 경로. games 폴더가 없으면 "" (묶음 밖)
static func path_for(exe_dir: String) -> String:
	if not DirAccess.dir_exists_absolute(exe_dir.path_join("games")):
		return ""
	return exe_dir.path_join("settings").path_join(FILE_NAME)


## [screens] 칸 읽기. 없거나 깨졌으면 빈 Dictionary.
static func load_values() -> Dictionary:
	var file := path()
	if file == "" or not FileAccess.file_exists(file):
		return {}
	var cfg := ConfigFile.new()
	if cfg.load(file) != OK or not cfg.has_section(SECTION):
		return {}
	var result := {}
	for key in cfg.get_section_keys(SECTION):
		result[key] = cfg.get_value(SECTION, key)
	return result


## [screens] 칸 쓰기. 다른 칸([mat] = C 매트 맞춤)은 그대로 둬요.
## 쓰다가 꺼져도 안 깨지게 .tmp 에 먼저 쓰고 이름을 바꿔요. 예전 파일은 .bak 으로 남아요.
static func save_values(values: Dictionary) -> bool:
	var file := path()
	if file == "":
		return false
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(file):
		cfg.load(file)
	for key in values:
		cfg.set_value(SECTION, key, values[key])
	cfg.set_value(SECTION, "version", VERSION)
	cfg.set_value(SECTION, "saved_by", SAVED_BY)
	cfg.set_value(SECTION, "saved_at", Time.get_datetime_string_from_system(false, true).left(16))
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	var tmp := file + ".tmp"
	if cfg.save(tmp) != OK:
		return false
	if FileAccess.file_exists(file):
		DirAccess.copy_absolute(file, file + ".bak")
	if DirAccess.rename_absolute(tmp, file) != OK:
		DirAccess.remove_absolute(file)
		if DirAccess.rename_absolute(tmp, file) != OK:
			return false
	return true


## 로그·F2 에 쓸 한 줄 (현장에서 공용 파일을 썼는지 바로 보려고)
static func status_line(use_shared: bool) -> String:
	var file := path()
	if file == "":
		return "[화면] 공용=아니오 (런처 묶음 밖)"
	if not use_shared:
		return "[화면] 공용=끔 (런처만 따로) 파일=%s" % file
	var v := load_values()
	if v.is_empty():
		return "[화면] 공용=예 파일=%s 화면설정=아직 없음 (게임이나 런처 F2 에서 저장하면 생겨요)" % file
	return "[화면] 공용=예 파일=%s 저장=%s %s 매트=%s 진행=%s 터치=%s 방향=%s" % [file,
		v.get("saved_by", "?"), v.get("saved_at", "?"), v.get("mat_screen", "?"),
		v.get("main_screen", "?"), v.get("control_screen", "?"), v.get("main_orientation", "?")]


## F2 에 보여 줄 짧은 한 줄
static func describe(use_shared: bool) -> String:
	if path() == "":
		return "공용 화면 설정: 묶음 밖이라 안 써요 (에디터)"
	if not use_shared:
		return "공용 화면 설정: 끔 (런처만 따로)"
	var v := load_values()
	if v.is_empty():
		return "공용 화면 설정: 아직 저장된 값 없음"
	return "공용 화면 설정 사용 중 (%s 에서 %s 저장)" % [v.get("saved_by", "?"), v.get("saved_at", "?")]

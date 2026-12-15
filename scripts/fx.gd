class_name Fx
extends RefCounted
## 런처 연출(움직임·반짝임)과 소리 설정. F2 에서 바꿔요. (SettingsStore 의 [effects] 에 저장)
##   level    : 0 끄기 / 1 보통 / 2 화려하게
##   music_on : 은은한 배경 음악 켜기

const OFF := 0
const NORMAL := 1
const FANCY := 2

static var level := NORMAL
static var music_on := true
## main 이 만들어 줘요 (시험에서는 null 이라서 소리 없이 지나가요)
static var audio: LauncherAudio = null


static func load_saved() -> void:
	level = clampi(int(SettingsStore.get_value("effects", "level", NORMAL)), OFF, FANCY)
	music_on = bool(SettingsStore.get_value("effects", "music_on", true))


static func save() -> void:
	SettingsStore.set_values("effects", {"level": level, "music_on": music_on})


## 효과음 하나 재생 (tap, tab, page, fanfare, welcome)
static func play(sound: String) -> void:
	if audio != null:
		audio.play(sound)


static func on() -> bool:
	return level > OFF


static func fancy() -> bool:
	return level >= FANCY


static func level_name(l: int) -> String:
	return ["끄기", "보통", "화려하게"][clampi(l, OFF, FANCY)]

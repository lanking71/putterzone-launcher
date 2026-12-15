class_name LauncherAudio
extends Node
## 런처 소리: 효과음 5개 + 은은한 배경 음악 + 게임 소개 목소리.
## 소리 파일은 assets/sfx/ (tools/make_launcher_audio.py 가 ElevenLabs 로 만들고 골라요).

const NAMES := ["tap", "tab", "page", "fanfare", "welcome"]
const VOLUME_DB := {"tap": -8.0, "tab": -8.0, "page": -8.0, "fanfare": -4.0, "welcome": -3.0}
const MUSIC_DB := -22.0   ## 배경 음악은 작게

var _players := {}
var _music: AudioStreamPlayer
var _voice: AudioStreamPlayer


func _ready() -> void:
	for n in NAMES:
		var s := _load(n)
		if s == null:
			continue
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = VOLUME_DB.get(n, -6.0)
		add_child(p)
		_players[n] = p
	var m := _load("music")
	if m is AudioStreamMP3:
		(m as AudioStreamMP3).loop = true
	if m:
		_music = AudioStreamPlayer.new()
		_music.stream = m
		_music.volume_db = MUSIC_DB
		add_child(_music)
	_voice = AudioStreamPlayer.new()
	add_child(_voice)
	apply_music()


static func _load(sound: String) -> AudioStream:
	var path := "res://assets/sfx/%s.mp3" % sound
	return load(path) as AudioStream if ResourceLoader.exists(path) else null


func play(sound: String) -> void:
	if _players.has(sound):
		(_players[sound] as AudioStreamPlayer).play()


## 소리 길이(초). 없으면 0
func length_of(sound: String) -> float:
	if _players.has(sound):
		return (_players[sound] as AudioStreamPlayer).stream.get_length()
	return 0.0


## F2 의 "배경 음악" 설정대로 켜고 꺼요
func apply_music() -> void:
	if _music == null:
		return
	if Fx.music_on and not _music.playing:
		_music.play()
	elif not Fx.music_on and _music.playing:
		_music.stop()


## 게임 폴더의 목소리 파일(예: voice_start.mp3)을 읽어서 한 번 들려줘요. 없으면 조용히 지나가요.
func play_voice(path: String) -> void:
	if path == "" or _voice == null:
		return
	var stream := load_stream_file(path)
	if stream == null:
		return
	_voice.stream = stream
	_voice.volume_db = 0.0
	_voice.play()


static func load_stream_file(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null

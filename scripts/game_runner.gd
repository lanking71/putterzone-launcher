class_name GameRunner
extends Node
## 게임을 켜고, 0.5초마다 아직 켜져 있는지 보고, 꺼지면 알려 줘요. (한 번에 게임 하나만)

signal started(info: GameInfo)
signal failed(info: GameInfo)
## quick = 3초 안에 바로 꺼졌어요 (파일이 이상할 수 있어요)
signal finished(info: GameInfo, seconds: float, quick: bool)

const CHECK_EVERY := 0.5
const QUICK_SECONDS := 3.0

var stats: PlayStats
var pid := -1
var current: GameInfo
var _started_at := 0.0
var _acc := 0.0


func is_running() -> bool:
	return pid > 0


## 게임 켜기. 이미 켜져 있으면 false (두 개 켜기 금지).
func launch(info: GameInfo) -> bool:
	if is_running():
		return false
	var exe := info.exe_path()
	var args := ["--", "--from-launcher"]
	var program := exe
	var low := exe.to_lower()
	if low.ends_with(".cmd") or low.ends_with(".bat"):
		program = "cmd.exe"
		args = ["/c", exe.replace("/", "\\")] + args
	var new_pid := OS.create_process(program, args)
	if new_pid <= 0:
		LauncherLog.line("%s  켜지 못함 (%s)" % [info.id, exe])
		failed.emit(info)
		return false
	pid = new_pid
	current = info
	_started_at = Time.get_ticks_msec() / 1000.0
	_acc = 0.0
	if stats:
		stats.record(info.id)
	LauncherLog.line("%s  켜짐 (pid %d)" % [info.id, pid])
	set_process(true)
	started.emit(info)
	return true


func _init() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_acc += delta
	if _acc < CHECK_EVERY:
		return
	_acc = 0.0
	if pid > 0 and not OS.is_process_running(pid):
		_end()


func _end() -> void:
	var seconds := Time.get_ticks_msec() / 1000.0 - _started_at
	var info := current
	var code := OS.get_process_exit_code(pid)   # 0 = 잘 끝남. 3초 안에 꺼졌을 때 이유를 찾는 단서예요
	pid = -1
	current = null
	set_process(false)
	var quick := seconds < QUICK_SECONDS
	LauncherLog.line("%s  꺼짐 (%.1f분 했어요, 종료 코드 %d%s)" % [info.id, seconds / 60.0, code, ", 바로 꺼짐" if quick else ""])
	finished.emit(info, seconds, quick)

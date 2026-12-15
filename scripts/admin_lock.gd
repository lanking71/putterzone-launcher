class_name AdminLock
extends RefCounted
## 관리자 잠금: F10 을 3초 꾹 눌러야 "끌까요?" 가 나와요.
## 시계(now_ms)를 밖에서 받기 때문에 시험하기 쉬워요.

const HOLD_MS := 3000

var _down_at := -1
var _fired := false


## F10 을 눌렀어요. (꾹 누르면 계속 들어와도 처음 시각만 기억해요)
func press(now_ms: int) -> void:
	if _down_at < 0:
		_down_at = now_ms
		_fired = false


## F10 에서 손을 뗐어요. 다시 처음부터 세요.
func release() -> void:
	_down_at = -1
	_fired = false


func is_holding() -> bool:
	return _down_at >= 0


## 0.0 ~ 1.0 (3초 중 얼마나 눌렀나)
func progress(now_ms: int) -> float:
	if _down_at < 0:
		return 0.0
	return clampf(float(now_ms - _down_at) / HOLD_MS, 0.0, 1.0)


## 3초가 됐으면 딱 한 번 true. (계속 누르고 있어도 또 true 가 되지 않아요)
func check(now_ms: int) -> bool:
	if _down_at >= 0 and not _fired and now_ms - _down_at >= HOLD_MS:
		_fired = true
		return true
	return false

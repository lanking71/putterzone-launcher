class_name MarkerLink
extends Node
## 볼트래커(통신 2.8 이상)와 함께 하는 흰 점 캘리브레이션의 "진행 순서" 담당이에요.
## 규칙: golf_traker 의 docs/PROTOCOL.md 10-14절, 11-11절
##
##   사람이 버튼을 누름 → ALIGN(MARKERS) → 볼트래커가 SHOW(이 점만 켜라) → 매트에 그림 → SHOWN(켰다)
##   → … → RESULT → 사람이 저장 / 다시 하기 / 취소 → END → 원래 정렬 화면
##
## ⛔ SAVE 는 사람이 "저장"을 눌렀을 때만 보내요.
## 그림은 MatCalibration, 버튼은 CalibrationPanel, 통신은 GolfTrackerClient 가 해요.

## 화면에 보여 줄 것이 바뀌었어요
signal changed

## OFF 안 함 / STARTING 시작 응답 기다림 / SEARCHING 자동으로 찾는 중 / CLICKING 엔진 화면에서 클릭하는 중
## RESULT 사람이 고르는 중 / SAVING 저장 확인 기다림
enum Phase { OFF, STARTING, SEARCHING, CLICKING, RESULT, SAVING }

const DIAMETER_MM := 80
const SILENCE_SECONDS := 10.0  ## 자동으로 찾는 중 MARKER 소식이 이만큼 없으면 취소해요
const NEAR_HOLE_MM := 150.0    ## 점과 홀컵 중심이 이보다 가까우면 경고
const ID_PREFIX := "marker-"

const START_FAIL := {
	"bad_state": "공이 놓여 있거나 굴러가는 중이에요. 매트에서 공을 치우고 다시 눌러 주세요",
	"no_ui": "볼트래커가 화면 없이 켜져 있어서 수동은 할 수 없어요. 화면이 있는 볼트래커(run_ui.bat)로 켜 주세요",
	"busy": "다른 캘리브레이션이 진행 중이에요. 끝난 뒤에 다시 눌러 주세요",
	"no_frame": "볼트래커 카메라 영상이 없어요. 카메라를 확인해 주세요",
	"bad_markers": "볼트래커가 점 위치를 받아들이지 않았어요. 매트 크기를 확인해 주세요",
}
const FAIL := {
	"marker_not_found": "못 찾은 점이 있어요",
	"rotated_180": "점 위치가 180도 반대예요. '매트 180도 돌리기'를 확인해 주세요",
	"mirrored": "점 위치의 좌우나 위아래가 뒤집혔어요",
	"bad_corners": "계산한 매트 모양이 올바르지 않아요",
	"corners_out_of_frame": "계산한 매트 끝이 카메라 화면 밖이에요",
}
const DOT_FAIL := {
	"not_found": "밝아진 곳이 없어요",
	"ambiguous": "여러 곳이 밝아졌어요",
	"bad_size": "크기가 달라요",
}
const WARNING := {
	"dot_not_round": "점이 둥글지 않아요",
	"dot_size_mismatch": "네 점의 크기가 서로 달라요",
	"aspect_mismatch": "매트의 가로세로 비율이 달라요",
	"click_used": "흰 점을 못 찾아 클릭한 자리를 쓴 점이 있어요",
}
const END_TEXT := {
	"cancelled": "캘리브레이션을 취소했어요. 예전 값 그대로예요",
	"show_timeout": "매트 그림 답이 늦어 볼트래커가 멈췄어요",
	"camera_lost": "볼트래커 카메라 사진이 안 들어와서 멈췄어요",
	"auto_timeout": "점을 찾는 시간이 너무 길어서 멈췄어요",
	"choice_timeout": "고르는 시간이 지나서 저장하지 않고 끝났어요",
	"confirm_timeout": "저장할 시간이 지나서 저장하지 않고 끝났어요",
	"manual_timeout": "클릭할 시간이 지나서 끝났어요",
	"processing_changed": "볼트래커 설정이 바뀌어서 멈췄어요",
}
const SAVE_UNKNOWN := "저장 확인 못 함: 저장됐는지 볼트래커 화면에서 확인해 주세요"

var client: GolfTrackerClient
var calibration: MatCalibration
var phase := Phase.OFF
var mode := ""         ## 지금 하는 방법 "auto" / "manual" (엔진 화면에서 바꾸면 따라 바뀌어요)
var session := -1
var step := -1
var result := {}       ## 마지막 RESULT. 새 SHOW 가 오면 비워요
var notice := ""       ## 끝난 뒤 정렬 화면에 보여 줄 한 줄
var trouble := ""      ## 진행 판에 보여 줄 거절·저장 실패 이유
var hole_warning := "" ## 홀컵과 가까운 점 경고
var near_holes: Array = []  ## 점마다 가장 가까운 홀컵 [{"no", "hole", "distance"}]

var _request := 0
var _silent := 0.0
var _pending := {}     ## 그림이 다 그려지면 보낼 SHOWN {"session", "step", "token"}
var _token := 0
var _before_retry := {}


func _ready() -> void:
	RenderingServer.frame_post_draw.connect(_on_frame_drawn)


func _exit_tree() -> void:
	RenderingServer.frame_post_draw.disconnect(_on_frame_drawn)


func busy() -> bool:
	return phase != Phase.OFF


## 정렬 화면에 두 버튼을 보여도 되는지
func available() -> bool:
	return client != null and client.supports_markers()


func can_save() -> bool:
	return phase == Phase.RESULT and result.get("result") == "OK"


func can_retry() -> bool:
	return phase == Phase.RESULT


# ---------- 사람이 누르는 것 ----------

## new_mode = "auto" / "manual". 사람이 그 버튼을 눌렀을 때만 불러요.
func start(new_mode: String) -> bool:
	if busy() or not available() or not (new_mode in ["auto", "manual"]):
		return false
	var points := calibration.begin_link()  # 번호 → mm. 이 값을 그리기와 보내기에 같이 써요
	if points.is_empty():
		return false
	mode = new_mode
	session = -1
	step = -1
	result = {}
	notice = ""
	trouble = ""
	_pending = {}
	_silent = 0.0
	_request += 1
	phase = Phase.STARTING
	_measure_holes(points)
	var markers := []
	for number in points:
		markers.append({"no": number, "x_mm": points[number].x, "y_mm": points[number].y})
	if not client.send_message({"cmd": "ALIGN", "type": "MARKERS", "mode": mode, "diameter_mm": DIAMETER_MM,
			"id": ID_PREFIX + str(_request), "markers": markers}):
		_finish("볼트래커에 보내지 못했어요. 연결을 확인해 주세요")
		return false
	changed.emit()
	return true


func save() -> void:
	if not can_save():
		return
	phase = Phase.SAVING
	trouble = ""
	_send("SAVE")
	changed.emit()


func retry() -> void:
	if not can_retry():
		return
	_before_retry = result
	result = {}
	trouble = ""
	phase = Phase.SEARCHING
	_silent = 0.0
	_send("RETRY")
	changed.emit()


## 언제든 취소. 볼트래커의 답을 기다리지 않고 바로 정렬 화면으로 돌아가요.
func cancel() -> void:
	if not busy():
		return
	var saving := phase == Phase.SAVING
	if session >= 0:
		_send("CANCEL")
	_finish(SAVE_UNKNOWN if saving else END_TEXT["cancelled"])


# ---------- 볼트래커에서 온 것 ----------

func on_connection(connected: bool) -> void:
	if not connected and busy():
		_finish(SAVE_UNKNOWN if phase == Phase.SAVING else "볼트래커 연결이 끊겨서 멈췄어요. 저장하지 않았어요")
	else:
		changed.emit()  # 버전에 따라 버튼을 보이거나 숨겨요


func on_message(msg: Dictionary) -> void:
	match msg.get("cmd"):
		"ALIGN":
			_on_align(msg)
		"ERROR":
			_on_error(msg)
		"MARKER":
			if not busy() or session < 0 or _int(msg.get("session")) != session:
				return  # 지난번 대화의 늦은 메시지
			_silent = 0.0
			match msg.get("event"):  # RESULT 에는 event 와 result 가 둘 다 있어서 event 부터 봐요
				"SHOW":
					_on_show(msg)
				"RESULT":
					result = msg
					trouble = ""
					if phase != Phase.SAVING:
						phase = Phase.RESULT
					changed.emit()
				"END":
					_on_end(msg)
				null:
					if msg.get("result") == "NG":
						_on_refused(str(msg.get("type")), str(msg.get("reason")))


func _on_align(msg: Dictionary) -> void:
	var id := str(msg.get("id", ""))
	if not id.begins_with(ID_PREFIX):
		return
	var ok: bool = msg.get("result") == "OK"
	if phase != Phase.STARTING or id != ID_PREFIX + str(_request):
		if ok:  # 이미 그만둔 시작이 늦게 됐어요: 볼트래커가 혼자 기다리지 않게 바로 취소해요
			client.send_message({"cmd": "MARKER", "type": "CANCEL", "session": _int(msg.get("session"))})
		return
	if not ok:
		var reason := str(msg.get("reason"))
		_finish(START_FAIL.get(reason, "볼트래커가 시작을 거절했어요 (%s)" % reason))
		return
	session = _int(msg.get("session"))
	_silent = 0.0
	phase = Phase.SEARCHING
	changed.emit()


func _on_show(msg: Dictionary) -> void:
	var on: Array[int] = []
	if msg.get("on") is Array:
		for number in msg["on"]:
			if _int(number) >= 1 and _int(number) <= 4:
				on.append(_int(number))
	step = _int(msg.get("step"))
	result = {}
	trouble = ""
	_before_retry = {}
	# 여러 점을 한꺼번에 켜라고 하면 수동이에요. (엔진 화면에서 '수동'을 눌러 도중에 바뀔 수도 있어요)
	if on.size() > 1:
		mode = "manual"
		phase = Phase.CLICKING
	else:
		if on.size() == 1:
			mode = "auto"
		phase = Phase.SEARCHING
	_token += 1
	_pending = {"session": session, "step": step, "token": _token}
	calibration.show_link(on, _token)
	changed.emit()


func _on_end(msg: Dictionary) -> void:
	if msg.get("saved") == true:
		_finish("카메라 캘리브레이션을 저장했어요. 모서리를 옮겼다면 Enter 로 저장해 주세요")
		return
	var reason := str(msg.get("reason"))
	_finish(END_TEXT.get(reason, "저장하지 않고 끝났어요 (%s)" % reason))


## 내가 보낸 MARKER 명령이 거절됐어요
func _on_refused(type: String, reason: String) -> void:
	if reason in ["no_session", "bad_session", "not_owner"] and type != "CANCEL":
		_finish(SAVE_UNKNOWN if type == "SAVE" else "볼트래커에서 이미 끝난 캘리브레이션이에요")
	elif type == "SAVE" and phase == Phase.SAVING:
		# 엔진 화면에서 점을 되돌려 다시 찍는 중이에요. 새 RESULT 가 올 때까지 저장할 수 없어요
		result = {}
		phase = Phase.CLICKING
		trouble = "지금은 저장할 수 없어요 (%s). 볼트래커 화면을 확인해 주세요" % reason
		changed.emit()
	elif type == "RETRY" and phase == Phase.SEARCHING and not _before_retry.is_empty():
		result = _before_retry
		_before_retry = {}
		phase = Phase.RESULT
		trouble = "다시 할 수 없어요 (%s)" % reason
		changed.emit()


func _on_error(msg: Dictionary) -> void:
	if msg.get("received") == "ALIGN" and phase == Phase.STARTING:
		_finish("볼트래커 오류로 시작하지 못했어요 (%s)" % msg.get("reason"))
	elif msg.get("received") == "MARKER" and phase == Phase.SAVING:
		phase = Phase.RESULT
		trouble = "저장하지 못했어요. 다시 저장을 눌러 주세요 (%s)" % msg.get("reason")
		changed.emit()


# ---------- 켰다(SHOWN) ----------

## 모든 창이 한 프레임을 다 그린 뒤에 불려요. 매트 창이 바로 그 그림을 그렸을 때만 SHOWN 을 보내요.
func _on_frame_drawn() -> void:
	if _pending.is_empty() or calibration.drawn_token != _pending["token"] or not calibration.link_visible():
		return
	var sending := _pending
	_pending = {}  # 먼저 비워서 두 번 보내지 않아요
	client.send_message({"cmd": "MARKER", "type": "SHOWN", "session": sending["session"], "step": sending["step"]})


func _process(delta: float) -> void:
	if mode != "auto" or not (phase in [Phase.STARTING, Phase.SEARCHING]):
		return  # 수동이거나, 클릭하거나, 고르는 동안에는 기다려요
	_silent += minf(delta, 0.5)  # 게임이 잠깐 멈췄던 시간은 다 세지 않아요 (받은 소식을 먼저 읽게)
	if _silent > SILENCE_SECONDS:
		if session >= 0:
			_send("CANCEL")
		_finish("볼트래커 소식이 10초 동안 없어서 취소했어요")


# ---------- 도우미 ----------

func _send(type: String) -> void:
	client.send_message({"cmd": "MARKER", "type": type, "session": session})


## 무조건 정렬 화면으로. 기다리던 SHOWN 도 버려요.
func _finish(text: String) -> void:
	phase = Phase.OFF
	session = -1
	step = -1
	_pending = {}
	result = {}
	_before_retry = {}
	trouble = ""
	notice = text
	client.note("마커 캘리브레이션 끝: " + text)
	calibration.end_link()
	changed.emit()


## JSON 숫자는 7.0 처럼 와요. 숫자가 아니면 -1
static func _int(value: Variant) -> int:
	return int(value) if value is float or value is int else -1


## 점마다 가장 가까운 홀컵까지의 거리를 기록하고, 가까우면 경고해요. (시작은 막지 않아요)
func _measure_holes(points: Dictionary) -> void:
	near_holes = []
	var close: Array[String] = []
	for number: int in points:
		var best := {}
		for hole in calibration.mapping.holes:
			var distance: float = points[number].distance_to(Vector2(float(hole["x_mm"]), float(hole["y_mm"])))
			if best.is_empty() or distance < best["distance"]:
				best = {"no": number, "hole": _int(hole.get("id")), "distance": distance}
		if best.is_empty():
			client.note("마커 %d번 (%.0f, %.0f)mm: 홀컵 위치를 몰라요" % [number, points[number].x, points[number].y])
			continue
		near_holes.append(best)
		client.note("마커 %d번 (%.0f, %.0f)mm: 가장 가까운 홀컵 %d번까지 %.0fmm" % [number, points[number].x, points[number].y, best["hole"], best["distance"]])
		if best["distance"] < NEAR_HOLE_MM:
			close.append("%d번 점–%d번 홀컵 %.0fmm" % [number, best["hole"], best["distance"]])
	hole_warning = "" if not close.is_empty() or not near_holes.is_empty() else "홀컵 위치를 몰라 거리를 확인하지 못했어요"
	if not close.is_empty():
		hole_warning = "⚠ 홀컵과 가까워요: " + ", ".join(close)


## 진행 판에 보여 줄 큰 글
func state_text() -> String:
	match phase:
		Phase.STARTING: return "볼트래커에 시작을 알렸어요…"
		Phase.SEARCHING: return "점을 비출 준비를 하고 있어요…" if mode == "manual" else "점을 찾고 있어요… (매트를 가리지 마세요)"
		Phase.CLICKING: return "볼트래커 화면에서 1 → 2 → 3 → 4번 점을 차례로 클릭해 주세요"
		Phase.SAVING: return "저장하는 중이에요…"
		Phase.RESULT: return "네 점을 찾았어요. 볼트래커 화면의 금색 테두리가 매트와 맞는지 보고, 맞으면 저장을 누르세요." if can_save() else FAIL.get(result.get("reason"), "실패했어요 (%s)" % result.get("reason"))
	return ""


## 진행 판의 자세한 글: 실패한 점, 경고, 거절 이유
func detail_text() -> String:
	var lines: Array[String] = []
	if trouble != "":
		lines.append("⚠ " + trouble)
	if result.get("markers") is Array:
		for marker in result["markers"]:
			if marker is Dictionary and marker.get("result") == "NG":
				lines.append("%d번 점: %s" % [_int(marker.get("no")), DOT_FAIL.get(marker.get("reason"), str(marker.get("reason")))])
	if result.get("warnings") is Array:
		for warning in result["warnings"]:
			lines.append("⚠ " + str(WARNING.get(warning, warning)))
	if hole_warning != "":
		lines.append(hole_warning)
	return "\n".join(lines)

class_name GolfTrackerClient
extends Node
## C 화면을 열 때 연결하고 게임이 시작되기 전에 닫아요.
signal connection_changed(connected: bool, text: String)
signal marker_message(msg: Dictionary)

var enabled := false
var host := "127.0.0.1"
var port := 9000
var retry_seconds := 2.0
var mapping: MatMapping
var _tcp := StreamPeerTCP.new()
var _buffer := PackedByteArray()
var _connected := false
var _retry_timer := 0.0
## 지금 연결의 HELLO.version. 연결이 끊기면 비워요
var engine_version := ""
var _hello_has_mat := false



func is_connected_to_tracker() -> bool:
	return _connected


func open(map: MatMapping) -> void:
	mapping = map
	enabled = true
	_connect_now()


func supports_markers() -> bool:
	return _connected and _hello_has_mat and version_has_markers(engine_version)


## 글자가 아니라 숫자로 비교해요. (2.10 은 2.8 보다 새 버전이에요)
static func version_has_markers(version: String) -> bool:
	var parts := version.split(".")
	return parts.size() >= 2 and parts[0].is_valid_int() and parts[1].is_valid_int() \
		and parts[0].to_int() == 2 and parts[1].to_int() >= 8


## 볼트래커에 한 줄 보내요. 못 보냈으면 false
func send_message(message: Dictionary) -> bool:
	if not _connected:
		return false
	var line := JSON.stringify(message)
	return _tcp.put_data((line + "\n").to_utf8_buffer()) == OK


func _forget_engine() -> void:
	engine_version = ""
	_hello_has_mat = false


func close() -> void:
	enabled = false
	_connected = false
	_forget_engine()
	_tcp.disconnect_from_host()


func _exit_tree() -> void:
	_tcp.disconnect_from_host()


func _process(delta: float) -> void:
	if not enabled:
		return
	_tcp.poll()
	var status := _tcp.get_status()
	if status == StreamPeerTCP.STATUS_CONNECTED:
		if not _connected:
			_connected = true
			connection_changed.emit(true, "golf_traker 연결됨 (%s:%d)" % [host, port])
		_read_available()
	elif status == StreamPeerTCP.STATUS_CONNECTING:
		pass
	else:
		if _connected:
			_connected = false
			_forget_engine()
			connection_changed.emit(false, "golf_traker 연결 끊김. 다시 접속하는 중…")
		_retry_timer -= delta
		if _retry_timer <= 0.0:
			_connect_now()


func _connect_now() -> void:
	_retry_timer = retry_seconds
	_buffer.clear()
	_forget_engine()
	_tcp.disconnect_from_host()
	_tcp.connect_to_host(host, port)


func _read_available() -> void:
	var count := _tcp.get_available_bytes()
	if count <= 0:
		return
	var got := _tcp.get_partial_data(count)
	if got[0] != OK:
		return
	_buffer.append_array(got[1])
	if _buffer.size() > 1048576:
		_tcp.disconnect_from_host()
		return
	# 줄바꿈(\n, 10번)이 나올 때마다 한 줄씩 잘라서 읽어요.
	var newline := _buffer.find(10)
	while newline != -1:
		var line := _buffer.slice(0, newline).get_string_from_utf8().strip_edges()
		_buffer = _buffer.slice(newline + 1)
		if not line.is_empty():
			handle_line(line)
		newline = _buffer.find(10)


## 메시지 한 줄을 읽어요. 테스트에서도 바로 부를 수 있어요.
func handle_line(line: String) -> void:
	var msg = JSON.parse_string(line)
	if not (msg is Dictionary):
		push_warning("[golf_traker] 읽을 수 없는 메시지: %s" % line)
		return
	match msg.get("cmd", ""):
		"ALIGN", "MARKER", "ERROR":
			marker_message.emit(msg)
		"HELLO":
			engine_version = msg["version"] if msg.get("version") is String else ""
			_hello_has_mat = _valid_size(msg.get("mat_w_mm")) and _valid_size(msg.get("mat_h_mm"))
			if msg.get("start_zone") is Dictionary:
				mapping.start_zone = msg["start_zone"]
			# 홀컵 위치 (캘리브레이션이 안 됐으면 mm 가 null 이라서 빼요)
			mapping.holes = []
			mapping.holes_total = 0
			if msg.get("holes") is Array:
				mapping.holes_total = msg["holes"].size()
				for hole in msg["holes"]:
					if hole is Dictionary and hole.get("x_mm") != null and hole.get("y_mm") != null:
						mapping.holes.append(hole)
			if _hello_has_mat:
				mapping.set_mat_mm(Vector2(float(msg["mat_w_mm"]), float(msg["mat_h_mm"])))
			else:
				mapping.changed.emit()
			connection_changed.emit(true, engine_version)


static func _valid_size(value: Variant) -> bool:
	return (value is float or value is int) and value > 0 and is_finite(value)


func note(text: String) -> void:
	print("[marker] ", text)

class_name AdminPanel
extends Control
## 3번 터치 화면의 관리자 메뉴. 터치 모니터에는 키보드가 없어서 F11·F2·C 를 버튼으로 해요.
## 여는 법: 왼쪽 위 퍼트존 로고를 3초 꾹 누르기. (손님이 실수로 누르지 않게 숨겨 둔 문이에요)
##
##   [시험 모드 ↔ 실전 모드]  = F11
##   [화면 다시 맞추기]        = 창 3개를 저장된 모니터에 다시 놓기 (2번 화면이 안 나올 때)
##   [화면 설정]               = F2
##   [매트 맞추기]             = C
##   [닫기]

signal test_mode_pressed
signal relayout_pressed
signal settings_pressed
signal mat_calib_pressed

const HOLD_MS := 3000
## 로고 자리 (TouchScreen 의 로고 그림과 같은 곳, 조금 넉넉하게)
const LOGO_RECT := Rect2(30, 0, 130, 115)

var _hold := Control.new()
var _panel := Control.new()
var _test_btn: Button
var _down_at := -1
## 지금 시험 모드인지 (버튼 글자에 써요. main 이 넣어 줘요)
var test_mode := false


## 버튼은 만들 때 바로 지어요. (화면에 붙기 전에도 글자를 바꿀 수 있게)
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50
	# 로고 위 투명한 손잡이: 3초 꾹 누르면 열려요
	_hold.position = LOGO_RECT.position
	_hold.size = LOGO_RECT.size
	_hold.mouse_filter = Control.MOUSE_FILTER_STOP
	_hold.gui_input.connect(_on_hold_input)
	add_child(_hold)
	_build_panel()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_panel() -> void:
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.visible = false
	add_child(_panel)
	var dim := ColorRect.new()   # 뒤를 어둡게 + 뒤 버튼이 눌리지 않게 막아요
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_child(dim)
	var title := Label.new()
	title.text = "관리자 메뉴"
	title.position = Vector2(0, 90)
	title.size = Vector2(1920, 80)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 60)
	_panel.add_child(title)
	_test_btn = _button(Vector2(260, 220), _on_test)
	_button(Vector2(1000, 220), func() -> void: _close_then(relayout_pressed)).text = "🖥  화면 다시 맞추기"
	_button(Vector2(260, 470), func() -> void: _close_then(settings_pressed)).text = "⚙  화면 설정 (F2)"
	_button(Vector2(1000, 470), func() -> void: _close_then(mat_calib_pressed)).text = "🎯  매트 맞추기 (C)"
	_button(Vector2(630, 720), close).text = "닫기"
	_refresh()


func _button(pos: Vector2, handler: Callable) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = Vector2(660, 200)
	b.add_theme_font_size_override("font_size", 46)
	b.pressed.connect(handler)
	_panel.add_child(b)
	return b


func _refresh() -> void:
	if _test_btn:
		_test_btn.text = "지금: 시험 모드\n→ 실전 모드로 (F11)" if test_mode else "지금: 실전 모드\n→ 시험 모드로 (F11)"


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_refresh()
	_panel.visible = true


func close() -> void:
	_panel.visible = false


func set_test_mode(on: bool) -> void:
	test_mode = on
	_refresh()


func _on_test() -> void:
	test_mode_pressed.emit()
	# 창 자리가 바뀌어도 메뉴는 열어 둬요 (한 번 더 눌러 되돌릴 수 있게). 글자는 main 이 바꿔 줘요.


func _close_then(sig: Signal) -> void:
	close()
	sig.emit()


func _on_hold_input(event: InputEvent) -> void:
	var pressed := false
	var released := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenTouch:
		pressed = event.pressed
		released = not event.pressed
	if pressed:
		_down_at = Time.get_ticks_msec()
	elif released:
		_down_at = -1


func _process(_delta: float) -> void:
	if _down_at >= 0 and held_long_enough(_down_at, Time.get_ticks_msec()):
		_down_at = -1
		open()


## 3초 넘게 눌렀는지 (시험하기 쉽게 따로 뺐어요)
static func held_long_enough(down_at: int, now: int) -> bool:
	return down_at >= 0 and now - down_at >= HOLD_MS

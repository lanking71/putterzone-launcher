class_name SettingsMenu
extends Window
## F2 화면 설정 창. 어느 모니터에 어느 화면을 띄울지 골라요. 버튼은 손가락으로 누르기 쉽게 크게 만들었어요.

signal saved
signal featured_changed
signal order_changed
## "🎯 매트 맞추기" 버튼 (C 키와 같아요)
signal mat_calib_pressed

var _display: DisplaySettings
var _games: Array[GameInfo] = []
var _mat_pick: OptionButton
var _main_pick: OptionButton
var _touch_pick: OptionButton
var _test_check: CheckButton
var _rotate_check: CheckButton
var _shared_check: CheckButton
var _shared_label: Label
var _orient_pick: OptionButton
var _fx_pick: OptionButton
var _music_check: CheckButton
var _summary: Label
var _count_label: Label
var _hint_label: Label


func setup(display: DisplaySettings, games: Array[GameInfo] = []) -> void:
	_display = display
	_games = games
	title = "화면 설정"
	# 크기를 못 박지 않아요: 마우스가 있는 모니터의 작업 영역(작업 표시줄 뺀 곳) 90% 안, 가운데에 놓아요.
	# usable rect 는 Windows 배율이 적용된 "실제 화면 픽셀" 이라서 배율이 125%·150% 여도 그 안에 들어가요.
	# (그래서 content_scale_factor 로 나누지 않아요. 나누면 터치 글씨가 작아져요)
	var rect := DisplaySettings.centered_rect(DisplaySettings.usable_for_dialog(), Vector2i(1000, 1010))
	size = rect.size
	position = rect.position
	wrap_controls = false
	exclusive = false
	close_requested.connect(hide_and_free)
	_build()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.14, 0.2)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var outer := VBoxContainer.new()   # 위: 스크롤되는 내용 / 아래: 버튼 줄(항상 보여요)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.offset_left = 30
	outer.offset_right = -30
	outer.offset_top = 16
	outer.offset_bottom = -16
	outer.add_theme_constant_override("separation", 10)
	add_child(outer)
	var scroll := ScrollContainer.new()   # 줄이 많아도 잘리지 않게 위아래로 밀어서 볼 수 있어요
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	box.add_child(_text("화면 설정  (어느 모니터에 어느 화면을 띄울까요?)", 30))
	box.add_child(_button("🔢 모니터 번호 보기 (5초)", func() -> void: ScreenIdentify.show_on(self)))
	box.add_child(_button("🎯 매트 맞추기 (C) — 모든 게임 같이 적용", func() -> void:
		mat_calib_pressed.emit()
		hide_and_free()))
	box.add_child(_text(LauncherMatCalib.describe(), 22))
	_count_label = _text("", 40)
	box.add_child(_count_label)
	_hint_label = _text("Windows 디스플레이 설정에서 '이 디스플레이 확장' 인지 보세요. '복제' 면 한 개로 셉니다.", 24)
	_hint_label.add_theme_color_override("font_color", Color(1, 0.8, 0.3))
	box.add_child(_hint_label)
	var count := DisplayServer.get_screen_count()
	_mat_pick = _screen_pick(box, "1번 화면 (매트 · 프로젝터)", count, false)
	_main_pick = _screen_pick(box, "2번 화면 (큰 모니터)", count, false)
	_touch_pick = _screen_pick(box, "3번 화면 (터치 모니터)", count, true)
	box.add_child(_text("2번 화면 방향 (섯다와 같아요)", 26))
	_orient_pick = OptionButton.new()
	_orient_pick.custom_minimum_size.y = 64
	_orient_pick.add_theme_font_size_override("font_size", 28)
	_orient_pick.get_popup().add_theme_font_size_override("font_size", 28)
	for o in [[DisplaySettings.ORIENT_AUTO, "자동 (모니터 모양대로)"], [DisplaySettings.ORIENT_LANDSCAPE, "가로"],
			[DisplaySettings.ORIENT_PORTRAIT, "세로"], [DisplaySettings.ORIENT_PORTRAIT_FLIPPED, "세로 (반대로 돌림)"]]:
		_orient_pick.add_item(o[1])
		_orient_pick.set_item_metadata(_orient_pick.item_count - 1, o[0])
	box.add_child(_orient_pick)
	_shared_check = CheckButton.new()
	_shared_check.text = "화면 설정 모든 게임 같이 쓰기 (게임 F2 와 같은 값)"
	_shared_check.add_theme_font_size_override("font_size", 26)
	_shared_check.custom_minimum_size.y = 58
	box.add_child(_shared_check)
	_shared_label = _text("", 22)
	box.add_child(_shared_label)
	_test_check = CheckButton.new()
	_test_check.text = "시험 모드 (작은 창 3개)  — F11 로도 바꿔요"
	_test_check.add_theme_font_size_override("font_size", 26)
	_test_check.custom_minimum_size.y = 58
	box.add_child(_test_check)
	_rotate_check = CheckButton.new()
	_rotate_check.text = "1번 화면(매트) 180도 돌리기"
	_rotate_check.add_theme_font_size_override("font_size", 26)
	_rotate_check.custom_minimum_size.y = 58
	box.add_child(_rotate_check)
	box.add_child(_text("화려한 연출 (3번 터치 화면 · 2번 모니터)", 26))
	_fx_pick = OptionButton.new()
	_fx_pick.custom_minimum_size.y = 64
	_fx_pick.add_theme_font_size_override("font_size", 28)
	_fx_pick.get_popup().add_theme_font_size_override("font_size", 28)
	for l in [Fx.NORMAL, Fx.FANCY, Fx.OFF]:
		_fx_pick.add_item("연출 " + Fx.level_name(l))
		_fx_pick.set_item_metadata(_fx_pick.item_count - 1, l)
	box.add_child(_fx_pick)
	_music_check = CheckButton.new()
	_music_check.text = "은은한 배경 음악 켜기"
	_music_check.add_theme_font_size_override("font_size", 26)
	_music_check.custom_minimum_size.y = 58
	box.add_child(_music_check)
	var featured_btn := _button("⭐ 추천 게임 고르기", _open_featured)
	box.add_child(featured_btn)
	box.add_child(_button("↕ 게임 순서 바꾸기", _open_order))
	_summary = _text("", 22)
	outer.add_child(_summary)
	var row := HBoxContainer.new()   # 스크롤 밖, 창 맨 아래
	row.add_theme_constant_override("separation", 14)
	outer.add_child(row)
	row.add_child(_button("처음 설정으로", _on_reset))
	row.add_child(_button("저장하고 닫기", _on_save))
	row.add_child(_button("취소", hide_and_free))
	_load_into_widgets()


func _text(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _button(text: String, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 76)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(handler)
	return button


func _screen_pick(parent: Control, label: String, count: int, is_touch: bool) -> OptionButton:
	parent.add_child(_text(label, 26))
	var pick := OptionButton.new()
	pick.custom_minimum_size.y = 64
	pick.add_theme_font_size_override("font_size", 28)
	pick.get_popup().add_theme_font_size_override("font_size", 28)
	pick.set_meta("is_touch", is_touch)
	_fill_pick(pick, count)
	parent.add_child(pick)
	return pick


func _fill_pick(pick: OptionButton, count: int) -> void:
	pick.clear()
	if pick.get_meta("is_touch", false):
		pick.add_item("자동 (남는 모니터)")
		pick.set_item_metadata(pick.item_count - 1, DisplaySettings.CONTROL_AUTO)
		pick.add_item("안 띄움")
		pick.set_item_metadata(pick.item_count - 1, DisplaySettings.CONTROL_OFF)
	for i in range(count):
		pick.add_item(DisplaySettings.screen_label(i))
		pick.set_item_metadata(pick.item_count - 1, i)


## 모니터를 꽂거나 뺐을 때 목록을 새로 만들어요. (고르고 있던 것은 그대로 두려고 해요)
func refresh_screens() -> void:
	var count := DisplayServer.get_screen_count()
	for pick in [_mat_pick, _main_pick, _touch_pick]:
		var keep := _value(pick)
		_fill_pick(pick, count)
		_select(pick, keep)
	_update_count_label()
	_summary.text = _display.summary(count)


func _update_count_label() -> void:
	var count := DisplayServer.get_screen_count()
	_count_label.text = "찾은 모니터: %d개" % count
	_hint_label.visible = count < 4


func _select(pick: OptionButton, value: int) -> void:
	if pick.item_count == 0:
		return
	for i in range(pick.item_count):
		if int(pick.get_item_metadata(i)) == value:
			pick.select(i)
			return
	pick.select(0)


func _value(pick: OptionButton) -> int:
	if pick.selected < 0:
		return DisplaySettings.CONTROL_AUTO
	return int(pick.get_item_metadata(pick.selected))


func _load_into_widgets() -> void:
	_select(_mat_pick, _display.mat_screen)
	_select(_main_pick, _display.main_screen)
	_select(_touch_pick, _display.control_screen)
	_test_check.button_pressed = _display.test_mode
	_rotate_check.button_pressed = _display.mat_rotate_180
	_shared_check.button_pressed = _display.use_shared_screens
	_shared_label.text = SharedScreens.describe(_display.use_shared_screens)
	_select(_orient_pick, _display.main_orientation)
	_select(_fx_pick, Fx.level)
	_music_check.button_pressed = Fx.music_on
	_summary.text = _display.summary(DisplayServer.get_screen_count())
	_update_count_label()


func _open_featured() -> void:
	var picker := FeaturedPicker.new()
	picker.setup(_games, SettingsStore.get_value("launcher", "featured", []))
	picker.saved.connect(func(_ids: Array) -> void: featured_changed.emit())
	add_child(picker)
	picker.position = position + Vector2i(60, 60)
	picker.show()


func _open_order() -> void:
	var picker := OrderPicker.new()
	picker.setup(_games)
	picker.saved.connect(func(_ids: Array) -> void: order_changed.emit())
	add_child(picker)
	picker.show()


func _on_reset() -> void:
	_display.reset_screens()
	_load_into_widgets()


func _on_save() -> void:
	_display.mat_screen = _value(_mat_pick)
	_display.main_screen = _value(_main_pick)
	_display.control_screen = _value(_touch_pick)
	_display.main_orientation = _value(_orient_pick)
	_display.test_mode = _test_check.button_pressed
	_display.mat_rotate_180 = _rotate_check.button_pressed
	_display.use_shared_screens = _shared_check.button_pressed
	_display.save()
	Fx.level = _value(_fx_pick)
	Fx.music_on = _music_check.button_pressed
	Fx.save()
	saved.emit()
	hide_and_free()


func hide_and_free() -> void:
	queue_free()

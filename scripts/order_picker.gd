class_name OrderPicker
extends Window
## F2 > "게임 순서 바꾸기": ▲ ▼ 로 게임 순서를 바꾸고 저장해요. (⭐추천·🔥인기·🕘최근 탭은 자기 규칙대로예요)

signal saved(ids: Array)

var _ids: Array[String] = []        ## 지금 순서 (game.json 의 id)
var _names := {}                    ## id → 보여 줄 글자
var _list: VBoxContainer


## games: 지금 보이는 순서대로 들어 있는 게임들
func setup(games: Array[GameInfo]) -> void:
	title = "게임 순서 바꾸기"
	var rect := DisplaySettings.centered_rect(DisplaySettings.usable_for_dialog(), Vector2i(900, 800))
	size = rect.size
	position = rect.position
	wrap_controls = false
	close_requested.connect(queue_free)
	for g in games:
		_ids.append(g.id)
		_names[g.id] = "%s  (%s)" % [g.game_name, g.players_text()]
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.14, 0.2)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 24
	box.offset_right = -24
	box.offset_top = 16
	box.offset_bottom = -16
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var head := Label.new()
	head.text = "↕ 위·아래 화살표로 순서를 바꾸세요 (맨 위가 첫 번째)"
	head.add_theme_font_size_override("font_size", 28)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	var row := HBoxContainer.new()   # 스크롤 밖, 맨 아래
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for spec in [["저장하고 닫기", _on_save], ["취소", queue_free]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size.y = 80
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 30)
		b.pressed.connect(spec[1])
		row.add_child(b)
	_rebuild()


func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	if _ids.is_empty():
		var none := Label.new()
		none.text = "게임이 없어요"
		_list.add_child(none)
	for i in range(_ids.size()):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var label := Label.new()
		label.text = "%d  %s" % [i + 1, _names[_ids[i]]]
		label.add_theme_font_size_override("font_size", 28)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		line.add_child(label)
		line.add_child(_arrow("▲", i, -1, i > 0))
		line.add_child(_arrow("▼", i, 1, i < _ids.size() - 1))
		_list.add_child(line)


func _arrow(text: String, index: int, step: int, enabled: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(90, 64)
	b.add_theme_font_size_override("font_size", 30)
	b.disabled = not enabled
	b.pressed.connect(func() -> void: move(index, step))
	return b


## 한 칸 위(-1) 또는 아래(+1) 로 옮겨요. (시험에서도 불러요)
func move(index: int, step: int) -> void:
	var to := index + step
	if index < 0 or index >= _ids.size() or to < 0 or to >= _ids.size():
		return
	var id := _ids[index]
	_ids.remove_at(index)
	_ids.insert(to, id)
	_rebuild()


func order() -> Array[String]:
	return _ids


func _on_save() -> void:
	var ids: Array = []
	ids.assign(_ids)
	SettingsStore.set_values("launcher", {"game_order": ids})
	saved.emit(ids)
	queue_free()

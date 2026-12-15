class_name FeaturedPicker
extends Window
## F2 > "추천 게임 고르기": ⭐ 추천 탭에 나올 게임을 체크해요. (가게 사장님 즐겨찾기)

signal saved(ids: Array)

var _checks := {}   ## id → CheckBox


func setup(games: Array[GameInfo], current: Array) -> void:
	title = "추천 게임 고르기"
	size = Vector2i(900, 800)
	wrap_controls = false
	close_requested.connect(queue_free)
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
	head.text = "⭐ 추천 탭에 보여 줄 게임을 눌러 체크하세요"
	head.add_theme_font_size_override("font_size", 28)
	box.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if games.is_empty():
		var none := Label.new()
		none.text = "게임이 없어요"
		list.add_child(none)
	for g in games:
		var c := CheckBox.new()
		c.text = "%s  (%s)" % [g.game_name, g.players_text()]
		c.custom_minimum_size.y = 64
		c.add_theme_font_size_override("font_size", 28)
		c.button_pressed = g.id in current
		list.add_child(c)
		_checks[g.id] = c
	var row := HBoxContainer.new()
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


func _on_save() -> void:
	var ids: Array = []
	for id in _checks:
		if _checks[id].button_pressed:
			ids.append(id)
	SettingsStore.set_values("launcher", {"featured": ids})
	saved.emit(ids)
	queue_free()

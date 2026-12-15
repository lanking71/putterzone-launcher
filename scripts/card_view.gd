class_name CardView
extends Control
## 게임 카드 1장 (360×380). 그림 + 이름 + "👥 1~4명" + (새 게임이면 NEW).
## 그림(cover.png)이 없으면 분류 색 + 이름 큰 글씨의 기본 카드.

signal tapped(info: GameInfo)

const CARD_SIZE := Vector2(360, 340)
## 분류 id → 색 (categories.json). 없는 분류는 이름으로 정한 색.
static var category_colors := {}

var info: GameInfo
var _press_pos := Vector2.ZERO
var _tween: Tween


func setup(game: GameInfo) -> void:
	info = game
	custom_minimum_size = CARD_SIZE
	size = CARD_SIZE
	pivot_offset = CARD_SIZE / 2.0
	mouse_filter = Control.MOUSE_FILTER_PASS   # 쪽 넘기기 밀기도 같이 받게
	var texture := GameInfo.load_texture(info.cover_path())
	if texture:
		var pic := TextureRect.new()
		pic.texture = texture
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)
	else:
		var bg := ColorRect.new()
		bg.color = _color_for(info.category[0] if info.category.size() > 0 else info.id)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
		var big := _label(info.game_name, 64, Color.WHITE)
		big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		big.offset_bottom = -90
		big.add_theme_font_size_override("font_size", 56)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		big.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		add_child(big)
	# 아래 이름 줄
	var strip := ColorRect.new()
	strip.color = Color(0, 0, 0, 0.55)
	strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_top = -90
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	var name_label := _label(info.game_name, 38, Color.WHITE)
	name_label.position = Vector2(14, CARD_SIZE.y - 88)
	name_label.size = Vector2(CARD_SIZE.x - 28, 48)
	name_label.clip_text = true
	add_child(name_label)
	var players_label := _label("👥 " + info.players_text(), 26, Color(0.9, 0.95, 1))
	players_label.position = Vector2(14, CARD_SIZE.y - 42)
	add_child(players_label)
	if info.is_new():
		var badge := _label("NEW", 30, Color.WHITE)
		var back := ColorRect.new()
		back.color = Color(0.9, 0.15, 0.2)
		back.position = Vector2(10, 10)
		back.size = Vector2(90, 46)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(back)
		badge.position = Vector2(22, 8)
		add_child(badge)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 6)
	return l


## 분류 이름으로 정한 색 (같은 분류는 늘 같은 색)
static func _color_for(key: String) -> Color:
	if category_colors.has(key):
		return category_colors[key]
	return Color.from_hsv(float(key.hash() % 360) / 360.0, 0.55, 0.72)


func set_selected(on: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * (1.08 if on else 1.0), 0.12)
	z_index = 5 if on else 0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_pos = event.position
		elif event.position.distance_to(_press_pos) < 30.0:
			tapped.emit(info)   # 손가락을 거의 안 움직였으면 "누름"

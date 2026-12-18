class_name CardView
extends Control
## 게임 카드 1장 (385×350). 둥근 모서리 + 그림자 + 테두리 빛.
## 위쪽 그림, 아래쪽에 큰 게임 이름·인원. NEW·🔥인기는 리본. 누르면 앞으로 튀어나오며 뒤집혀요.
## 그림(cover.png)이 없으면 분류 색 + 이름 큰 글씨의 기본 카드.

signal tapped(info: GameInfo)

const CARD_SIZE := Vector2(385, 350)
const PICTURE := Rect2(10, 10, 365, 228)
const GOLD := Color("#FFD35A")
## 분류 id → 색 (categories.json). 없는 분류는 이름으로 정한 색.
static var category_colors := {}

var info: GameInfo
var selected := false
var _press_pos := Vector2.ZERO
var _tween: Tween
var _color := Color.SKY_BLUE
var _glow: Panel
var _glow_style: StyleBoxFlat
var _face_style: StyleBoxFlat
var _check: Control
var _t := 0.0
var _phase := randf() * TAU


## now_unix: 시험용. 현재 시각을 정해 두고 싶을 때만 넣어요. (-1 이면 진짜 지금)
func setup(game: GameInfo, popular := false, now_unix := -1) -> void:
	info = game
	custom_minimum_size = CARD_SIZE
	size = CARD_SIZE
	pivot_offset = CARD_SIZE / 2.0
	mouse_filter = Control.MOUSE_FILTER_PASS   # 쪽 넘기기 밀기도 같이 받게
	_color = _color_for(info.category[0] if info.category.size() > 0 else info.id)
	# 1) 테두리 빛 (카드 뒤에서 번져요)
	_glow = Panel.new()
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow_style = StyleBoxFlat.new()
	_glow_style.bg_color = Color(0, 0, 0, 0)
	_glow_style.set_corner_radius_all(30)
	_glow_style.shadow_color = Color(_color, 0.4)
	_glow_style.shadow_size = 16
	_glow.add_theme_stylebox_override("panel", _glow_style)
	add_child(_glow)
	# 2) 카드 몸통 (어두운 유리 느낌 + 분류 색 테두리 + 바닥 그림자)
	var face := Panel.new()
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face_style = StyleBoxFlat.new()
	_face_style.bg_color = Color(0.08, 0.1, 0.2).lerp(_color, 0.16)
	_face_style.set_corner_radius_all(28)
	_face_style.set_border_width_all(3)
	_face_style.border_color = Color(_color.lightened(0.3), 0.85)
	_face_style.shadow_color = Color(0, 0, 0, 0.6)
	_face_style.shadow_size = 12
	_face_style.shadow_offset = Vector2(0, 10)
	face.add_theme_stylebox_override("panel", _face_style)
	add_child(face)
	# 3) 그림 (모서리를 둥글게)
	var texture := GameInfo.load_texture(info.cover_path())
	if texture:
		var pic := TextureRect.new()
		pic.texture = texture
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.position = PICTURE.position
		pic.size = PICTURE.size
		pic.material = ScreenViews.rounded_material(PICTURE.size, 20.0)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)
	else:
		var bg := Panel.new()
		var bs := StyleBoxFlat.new()
		bs.bg_color = _color.darkened(0.1)
		bs.set_corner_radius_all(20)
		bg.add_theme_stylebox_override("panel", bs)
		bg.position = PICTURE.position
		bg.size = PICTURE.size
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
		var big := _label(info.game_name, 56, Color.WHITE)
		big.position = PICTURE.position
		big.size = PICTURE.size
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		big.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		add_child(big)
	# 4) 카드 아래 큰 글씨: 이름, 인원(+시간)
	# 윗줄 한국어 이름(크게), 아랫줄 영어 이름(작게, 없으면 줄 없음), 그 아래 인원 "1-4인"
	var has_en := info.name_en != ""
	var name_label := _label(info.game_name, 40 if has_en else 42, Color.WHITE)
	name_label.position = Vector2(16, 238 if has_en else 244)
	name_label.size = Vector2(CARD_SIZE.x - 32, 54 if has_en else 56)
	name_label.clip_text = true
	add_child(name_label)
	if has_en:
		var en_label := _label(info.name_en, 22, Color(0.75, 0.88, 1.0))
		en_label.add_theme_font_override("font", ScreenViews.spaced_font(2))
		en_label.position = Vector2(16, 280)
		en_label.size = Vector2(CARD_SIZE.x - 32, 28)
		en_label.clip_text = true
		add_child(en_label)
	var players_label := _label(info.players_text(), 30, Color(0.92, 0.96, 1))
	players_label.position = Vector2(16, 304 if has_en else 298)
	add_child(players_label)
	if info.minutes > 0:
		var min_label := _label("⏱ %d분" % info.minutes, 28, Color(1, 0.92, 0.7))
		min_label.position = Vector2(CARD_SIZE.x - 150, 306 if has_en else 300)
		min_label.size = Vector2(134, 40)
		min_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(min_label)
	# 5) 리본
	var ribbon_y := 24.0
	if info.is_new(now_unix):
		var r := Ribbon.new()
		r.position = Vector2(20, ribbon_y)
		add_child(r)
		r.setup("NEW", Color("#E5243B"), 112)
		ribbon_y += 56.0
	if popular:
		var r2 := Ribbon.new()
		r2.position = Vector2(20, ribbon_y)
		add_child(r2)
		r2.setup("🔥 인기", Color("#F08A00"), 134)
	# 6) 선택됐을 때 나타나는 "✔ 선택" 딱지
	_check = _label("✔ 선택", 30, Color("#2B1B00"))
	var cb := StyleBoxFlat.new()
	cb.bg_color = GOLD
	cb.set_corner_radius_all(18)
	cb.content_margin_left = 14
	cb.content_margin_right = 14
	_check.add_theme_stylebox_override("normal", cb)
	_check.add_theme_color_override("font_outline_color", Color(1, 0.9, 0.5, 0))
	_check.position = Vector2(CARD_SIZE.x - 140, 22)
	_check.visible = false
	add_child(_check)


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


func _process(delta: float) -> void:
	if _glow_style == null or not Fx.on():
		return
	_t += delta
	var k := 0.5 + 0.5 * sin(_t * 2.0 + _phase)
	if selected:
		_glow_style.shadow_color = Color(GOLD, 0.55 + 0.3 * k)
		_glow_style.shadow_size = int(24 + 12 * k)
	else:
		_glow_style.shadow_color = Color(_color, 0.22 + 0.22 * k)
		_glow_style.shadow_size = int(12 + 8 * k)


func _apply_selected_look() -> void:
	_check.visible = selected
	_face_style.border_color = GOLD if selected else Color(_color.lightened(0.3), 0.85)
	_face_style.set_border_width_all(6 if selected else 3)
	if not Fx.on():
		_glow_style.shadow_color = Color(GOLD if selected else _color, 0.5)
		_glow_style.shadow_size = 18 if selected else 12


## 골랐다/풀렸다. 고르면 카드가 앞으로 튀어나오며 뒤집혀요 (연출이 켜져 있을 때).
func set_selected(on: bool, animate := true) -> void:
	if on == selected:
		return
	selected = on
	if _tween:
		_tween.kill()
	z_index = 5 if on else 0
	if not animate or not Fx.on():
		scale = Vector2.ONE * (1.06 if on else 1.0)
		_apply_selected_look()
		return
	_tween = create_tween()
	if on:
		# 앞으로 튀어나오며(커지며) 옆으로 납작해졌다가 → 뒷면이 바뀌어 → 다시 펴져요
		_tween.tween_property(self, "scale", Vector2(0.0, 1.2), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tween.tween_callback(func() -> void:
			_apply_selected_look()
			ScreenViews.sparkle(self, CARD_SIZE / 2.0, 36 if Fx.fancy() else 20, GOLD, 360.0, 0.8))
		_tween.tween_property(self, "scale", Vector2.ONE * 1.1, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_apply_selected_look()
		_tween.tween_property(self, "scale", Vector2.ONE, 0.15)


func _base_scale() -> Vector2:
	return Vector2.ONE * (1.1 if selected else 1.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_pos = event.position
			if Fx.on():
				# 손가락을 대면 살짝 커지고 반짝
				if _tween:
					_tween.kill()
				_tween = create_tween()
				_tween.tween_property(self, "scale", _base_scale() * 1.05, 0.08)
				ScreenViews.sparkle(self, event.position, 8 if Fx.fancy() else 5, Color(1, 1, 1), 150.0, 0.45)
		else:
			var was := selected
			if event.position.distance_to(_press_pos) < 30.0:
				Fx.play("tap")
				tapped.emit(info)   # 손가락을 거의 안 움직였으면 "누름"
			if Fx.on() and selected == was:   # (골라져서 뒤집히는 중이면 그대로 둬요)
				if _tween:
					_tween.kill()
				_tween = create_tween()
				_tween.tween_property(self, "scale", _base_scale(), 0.12)

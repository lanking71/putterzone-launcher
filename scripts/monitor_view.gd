class_name MonitorView
extends Control
## 2번 화면 (큰 모니터). 위쪽에 컬러 로고 + 제목, 화려한 바다 배경 + 헤엄치는 바다 친구들.
## 카드를 누르면 가운데에 큰 소개가 나와요.

var _hint: Label
var _pic: TextureRect
var _name: Label
var _name_en: Label
var _info: Label
var _intro: Control
var _rays: LightRays
var _tween: Tween
var _backdrop: MonitorBackdrop
var _plate: Panel
var _logo_pic: TextureRect
var _title: TitleBlock
var _word_plate: Control
var _swimmers: Array[Dictionary] = []
var _swim_layer: Control
var _t := 0.0
var _portrait := false
var _screen := Vector2(1920, 1080)
var _center := Vector2(960, 580)   ## 게임 소개 한가운데 (반짝이 가루가 터지는 곳)
var _name_y := 735.0
var _en_y := 850.0
var _footer: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop = MonitorBackdrop.new()
	add_child(_backdrop)
	_swim_layer = Control.new()
	_swim_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_swim_layer)
	_make_swimmers()
	_build_header()
	_word_plate = ScreenViews.wordmark_plate(Vector2(730, 325), Vector2(460, 110))
	add_child(_word_plate)
	_hint = _label("터치 화면에서 게임을 골라 주세요", 84, Color(0.85, 0.94, 1.0), Vector2(0, 470), self)
	_intro = Control.new()
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.visible = false
	_intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_intro)
	_rays = LightRays.new()
	_intro.add_child(_rays)
	_pic = TextureRect.new()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_intro.add_child(_pic)
	_name = _label("", 110, Color("#FFE9A8"), Vector2(0, 735), _intro)
	_name.add_theme_color_override("font_outline_color", Color(0.0, 0.1, 0.3))
	_name.add_theme_constant_override("outline_size", 6)
	_name.add_theme_font_override("font", ScreenViews.bold_font())
	_name_en = _label("", 46, Color(0.8, 0.92, 1.0), Vector2(0, 850), _intro)
	_name_en.add_theme_font_override("font", ScreenViews.spaced_font(3))
	_name_en.add_theme_color_override("font_outline_color", Color(0.0, 0.1, 0.3))
	_name_en.add_theme_constant_override("outline_size", 4)
	_info = _label("", 56, Color(0.85, 0.94, 1.0), Vector2(0, 915), _intro)
	_footer = ScreenViews.footer_label(_screen)
	add_child(_footer)   # 맨 위에 놓아서 소개 그림에 가려지지 않게
	set_layout(_portrait)


## 가로(1920×1080)냐 세로(1080×1920)냐에 맞춰 모든 것을 다시 놓아요.
## 세로: 위에 로고+제목, 가운데에 큰 게임 소개, 아래에 바다 친구들.
func set_layout(portrait: bool) -> void:
	_portrait = portrait
	if _hint == null:
		return   # 아직 만들어지기 전이면 _ready 가 이 값으로 만들어요
	_screen = Vector2(1080, 1920) if portrait else Vector2(1920, 1080)
	var line_y := 640.0 if portrait else 290.0
	_backdrop.set_layout(_screen, line_y, portrait)
	if portrait:
		_plate.position = Vector2(425, 50)
		_logo_pic.position = Vector2(437, 62)
		_title.resize_to(96, 1080.0)
		_title.position = Vector2(0, 285)
		_word_plate.position = Vector2(310, 480)
		_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # 줄 바꿈을 먼저 켜야 폭이 1000 으로 줄어요
		_hint.add_theme_font_size_override("font_size", 62)
		_hint.custom_minimum_size = Vector2(1000, 0)
		_hint.position = Vector2(40, 800)
		_hint.size = Vector2(1000, 260)
		_center = Vector2(540, 1010)
		_pic.position = Vector2(90, 720)
		_pic.size = Vector2(900, 580)
		_name_y = 1330.0
		_en_y = 1450.0
		_name.add_theme_font_size_override("font_size", 100)
		_name_en.add_theme_font_size_override("font_size", 46)
		_info.position.y = 1535.0
		_info.add_theme_font_size_override("font_size", 52)
	else:
		_plate.position = Vector2(380, 40)
		_logo_pic.position = Vector2(392, 52)
		_title.resize_to(112, 1100.0)
		_title.position = Vector2(650, 62)
		_word_plate.position = Vector2(730, 325)
		_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
		_hint.add_theme_font_size_override("font_size", 84)
		_hint.custom_minimum_size = Vector2.ZERO
		_hint.position = Vector2(0, 470)
		_hint.size = Vector2(1920, 118)
		_center = Vector2(960, 580)
		_pic.position = Vector2(260, 320)
		_pic.size = Vector2(1400, 410)
		_name_y = 735.0
		_en_y = 855.0
		_name.add_theme_font_size_override("font_size", 100)
		_name_en.add_theme_font_size_override("font_size", 44)
		_info.position.y = 915.0
		_info.add_theme_font_size_override("font_size", 52)
	_pic.pivot_offset = _pic.size / 2.0
	_name.position = Vector2(0, _name_y)
	_name.size = Vector2(_screen.x, 150)
	_name_en.position = Vector2(0, _en_y)
	_name_en.size = Vector2(_screen.x, 70)
	_info.size = Vector2(_screen.x, 90)
	_footer.size.x = _screen.x
	_footer.position = Vector2(0, _screen.y - 24.0 - _footer.size.y)
	_rays.center = _center
	_make_swimmers()   # 헤엄치는 자리(높이·폭)가 달라서 다시 놓아요
	_swim_layer.visible = portrait or not _intro.visible


func _build_header() -> void:
	# 컬러 로고는 흰 동그라미 위에 올려요 (파란 글씨가 어두운 바탕에서도 잘 보이게)
	_plate = Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(120)
	style.shadow_color = Color(0.4, 0.8, 1.0, 0.5)
	style.shadow_size = 24
	_plate.add_theme_stylebox_override("panel", style)
	_plate.size = Vector2(230, 230)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	var tex := ScreenViews.logo(true)
	_logo_pic = ScreenViews.picture(tex, Vector2(392, 52), Vector2(206, 206))
	add_child(_logo_pic)
	_title = TitleBlock.new()
	add_child(_title)
	_title.setup(112, Color.WHITE, Color(0.0, 0.1, 0.3), 6)


func _make_swimmers() -> void:
	for c in _swim_layer.get_children():
		c.queue_free()
	_swimmers.clear()
	for i in range(ScreenViews.FRIENDS.size()):
		var tex := ScreenViews.friend(ScreenViews.FRIENDS[i])
		if tex == null:
			continue
		var r := ScreenViews.picture(tex, Vector2.ZERO, Vector2(170, 170) * (1.0 + (i % 3) * 0.25))
		_swim_layer.add_child(r)
		# 가로: 가운데 아래쪽 띠, 세로: 화면 맨 아래 띠
		var y := 1560.0 + (i % 4) * 45.0 if _portrait else 640.0 + (i % 4) * 85.0
		_swimmers.append({"node": r, "speed": 45.0 + (i * 17) % 40, "y": y, "x": i * (150.0 if _portrait else 260.0), "phase": i * 1.3, "dir": 1 if i % 2 == 0 else -1})


func _process(delta: float) -> void:
	_t += delta
	for s in _swimmers:
		s["x"] += s["speed"] * s["dir"] * delta
		var w: float = (s["node"] as Control).size.x
		if s["x"] > _screen.x + w:
			s["x"] = -w
		elif s["x"] < -w * 2.0:
			s["x"] = _screen.x
		var node: TextureRect = s["node"]
		node.position = Vector2(s["x"], s["y"] + sin(_t * 1.2 + s["phase"]) * 18.0)
		node.rotation = sin(_t * 0.9 + s["phase"]) * 0.06
		node.flip_h = s["dir"] < 0


func _label(text: String, font_size: int, color: Color, pos: Vector2, parent: Control) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(1920, font_size * 1.4)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func show_game(info: GameInfo) -> void:
	_hint.visible = false
	_swim_layer.visible = _portrait   # 세로: 바다 친구들은 아래에 계속 있어요
	_intro.visible = true
	_pic.texture = GameInfo.load_texture(info.preview_path())
	_name.text = info.game_name
	_name_en.text = info.name_en
	_name_en.visible = info.name_en != ""   # 영어 이름이 없으면 그 줄은 안 보여요
	var parts: Array[String] = [info.players_text()]
	if info.minutes > 0:
		parts.append("⏱ %d분" % info.minutes)
	_info.text = "   ".join(parts)
	if _tween:
		_tween.kill()
	if not Fx.on():
		_pic.scale = Vector2.ONE
		_pic.modulate.a = 1.0
		_name.modulate.a = 1.0
		_info.modulate.a = 1.0
		_name_en.modulate.a = 1.0
		return
	# 화려한 등장: 그림이 통! 하고 커지며 나타나고, 이름이 아래에서 올라오고, 반짝이 가루가 팡!
	_pic.scale = Vector2.ONE * 0.55
	_pic.modulate.a = 0.0
	_name.modulate.a = 0.0
	_info.modulate.a = 0.0
	_name_en.modulate.a = 0.0
	_name.position.y = _name_y + 70.0
	_name_en.position.y = _en_y + 70.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_pic, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_pic, "modulate:a", 1.0, 0.3)
	_tween.tween_property(_name, "modulate:a", 1.0, 0.35).set_delay(0.2)
	_tween.tween_property(_name, "position:y", _name_y, 0.5).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_name_en, "modulate:a", 1.0, 0.35).set_delay(0.3)
	_tween.tween_property(_name_en, "position:y", _en_y, 0.5).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_info, "modulate:a", 1.0, 0.4).set_delay(0.45)
	var amount := 90 if Fx.fancy() else 45
	ScreenViews.sparkle(_intro, _center, amount, Color("#FFE9A8"), 700.0, 1.2)
	if Fx.fancy():
		ScreenViews.sparkle(_intro, _center + Vector2(-(_screen.x * 0.34), 20), 30, Color("#7FD1FF"), 400.0, 1.0)
		ScreenViews.sparkle(_intro, _center + Vector2(_screen.x * 0.34, 20), 30, Color("#FF9DDC"), 400.0, 1.0)


func clear() -> void:
	_intro.visible = false
	_swim_layer.visible = true
	_hint.visible = true

class_name MonitorView
extends Control
## 2번 화면 (큰 모니터). 위쪽에 컬러 로고 + 제목, 화려한 바다 배경 + 헤엄치는 바다 친구들.
## 카드를 누르면 가운데에 큰 소개가 나와요.

var _hint: Label
var _pic: TextureRect
var _name: Label
var _info: Label
var _intro: Control
var _swimmers: Array[Dictionary] = []
var _swim_layer: Control
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MonitorBackdrop.new())
	_swim_layer = Control.new()
	_swim_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_swim_layer)
	_make_swimmers()
	_build_header()
	add_child(ScreenViews.wordmark_plate(Vector2(730, 325), Vector2(460, 110)))
	_hint = _label("터치 화면에서 게임을 골라 주세요", 84, Color(0.85, 0.94, 1.0), Vector2(0, 470), self)
	_intro = Control.new()
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.visible = false
	_intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_intro)
	_pic = TextureRect.new()
	_pic.position = Vector2(260, 330)
	_pic.size = Vector2(1400, 500)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_intro.add_child(_pic)
	_name = _label("", 110, Color.WHITE, Vector2(0, 835), _intro)
	_info = _label("", 56, Color(0.85, 0.94, 1.0), Vector2(0, 975), _intro)


func _build_header() -> void:
	# 컬러 로고는 흰 동그라미 위에 올려요 (파란 글씨가 어두운 바탕에서도 잘 보이게)
	var plate := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(120)
	style.shadow_color = Color(0.4, 0.8, 1.0, 0.5)
	style.shadow_size = 24
	plate.add_theme_stylebox_override("panel", style)
	plate.position = Vector2(380, 40)
	plate.size = Vector2(230, 230)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	var tex := ScreenViews.logo(true)
	if tex:
		add_child(ScreenViews.picture(tex, Vector2(392, 52), Vector2(206, 206)))
	var title := _label(ScreenViews.TITLE, 130, Color.WHITE, Vector2(650, 85), self)
	title.size.x = 1000
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_color_override("font_outline_color", Color(0.0, 0.1, 0.3))
	title.add_theme_constant_override("outline_size", 14)


func _make_swimmers() -> void:
	for i in range(ScreenViews.FRIENDS.size()):
		var tex := ScreenViews.friend(ScreenViews.FRIENDS[i])
		if tex == null:
			continue
		var r := ScreenViews.picture(tex, Vector2.ZERO, Vector2(170, 170) * (1.0 + (i % 3) * 0.25))
		_swim_layer.add_child(r)
		_swimmers.append({"node": r, "speed": 45.0 + (i * 17) % 40, "y": 640.0 + (i % 4) * 85.0, "x": i * 260.0, "phase": i * 1.3, "dir": 1 if i % 2 == 0 else -1})


func _process(delta: float) -> void:
	_t += delta
	for s in _swimmers:
		s["x"] += s["speed"] * s["dir"] * delta
		var w: float = (s["node"] as Control).size.x
		if s["x"] > 1920.0 + w:
			s["x"] = -w
		elif s["x"] < -w * 2.0:
			s["x"] = 1920.0
		var node: TextureRect = s["node"]
		node.position = Vector2(s["x"], s["y"] + sin(_t * 1.2 + s["phase"]) * 18.0)
		node.rotation = sin(_t * 0.9 + s["phase"]) * 0.06
		node.flip_h = s["dir"] < 0


func _label(text: String, font_size: int, color: Color, pos: Vector2, parent: Control) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(1920, font_size * 1.4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func show_game(info: GameInfo) -> void:
	_hint.visible = false
	_swim_layer.visible = false
	_intro.visible = true
	_pic.texture = GameInfo.load_texture(info.preview_path())
	_name.text = info.game_name
	var parts: Array[String] = ["👥 " + info.players_text()]
	if info.minutes > 0:
		parts.append("⏱ %d분" % info.minutes)
	_info.text = "   ".join(parts)


func clear() -> void:
	_intro.visible = false
	_swim_layer.visible = true
	_hint.visible = true

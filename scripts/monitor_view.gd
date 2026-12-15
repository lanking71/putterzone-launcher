class_name MonitorView
extends Control
## 2번 화면 (큰 모니터). 아무도 안 골랐으면 제목과 안내, 카드를 누르면 큰 소개.

var _title: Label
var _hint: Label
var _pic: TextureRect
var _name: Label
var _info: Label
var _intro: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.12, 0.25)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_title = _label(ScreenViews.TITLE, 150, Color.WHITE, Vector2(0, 280))
	_hint = _label("터치 화면에서 게임을 골라 주세요", 80, Color(0.8, 0.9, 1.0), Vector2(0, 600))
	_intro = Control.new()
	_intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro.visible = false
	add_child(_intro)
	_pic = TextureRect.new()
	_pic.position = Vector2(160, 80)
	_pic.size = Vector2(1600, 700)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_intro.add_child(_pic)
	_name = _label("", 140, Color.WHITE, Vector2(0, 790), _intro)
	_info = _label("", 70, Color(0.8, 0.9, 1.0), Vector2(0, 950), _intro)


func _label(text: String, font_size: int, color: Color, pos: Vector2, parent: Control = self) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(1920, font_size * 1.4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func show_game(info: GameInfo) -> void:
	_title.visible = false
	_hint.visible = false
	_intro.visible = true
	_pic.texture = GameInfo.load_texture(info.preview_path())
	_name.text = info.game_name
	var parts: Array[String] = ["👥 " + info.players_text()]
	if info.minutes > 0:
		parts.append("⏱ %d분" % info.minutes)
	_info.text = "   ".join(parts)


func clear() -> void:
	_intro.visible = false
	_title.visible = true
	_hint.visible = true

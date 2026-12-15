class_name TouchScreen
extends Control
## 3번 화면 (터치 모니터): 제목 + 카드 + ◀ ▶ + [▶ 시작] 버튼.

signal game_selected(info: GameInfo)
signal start_pressed(info: GameInfo)

var grid: CardGrid
var selected: GameInfo
var _empty: Label
var _start: Button
var _notice: Label
var _notice_timer: SceneTreeTimer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.97, 0.97, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var title := Label.new()
	title.text = ScreenViews.TITLE
	title.position = Vector2(160, 15)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.1, 0.2, 0.35))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	var tex := ScreenViews.logo(true)
	if tex:
		add_child(ScreenViews.picture(tex, Vector2(50, 10), Vector2(90, 90)))
	_empty = Label.new()
	_empty.text = "게임 폴더가 없어요. F2에서 확인해 주세요"
	_empty.position = Vector2(0, 430)
	_empty.size = Vector2(1920, 120)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.add_theme_font_size_override("font_size", 64)
	_empty.add_theme_color_override("font_color", Color(0.45, 0.3, 0.1))
	_empty.visible = false
	add_child(_empty)
	grid = CardGrid.new()
	grid.position = Vector2(0, 110)
	add_child(grid)
	grid.card_tapped.connect(_on_card)
	_start = Button.new()
	_start.text = "▶  시작"
	_start.position = Vector2(560, 960)
	_start.size = Vector2(800, 100)
	_start.add_theme_font_size_override("font_size", 56)
	_start.visible = false
	_start.pressed.connect(func() -> void:
		if selected:
			start_pressed.emit(selected))
	add_child(_start)
	_notice = Label.new()
	_notice.position = Vector2(0, 520)
	_notice.size = Vector2(1920, 120)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.add_theme_font_size_override("font_size", 52)
	_notice.add_theme_color_override("font_color", Color.WHITE)
	_notice.add_theme_stylebox_override("normal", _notice_style())
	_notice.visible = false
	_notice.z_index = 20
	add_child(_notice)


func _notice_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.7, 0.15, 0.15, 0.95)
	return s


func set_games(list: Array[GameInfo]) -> void:
	grid.set_games(list)
	_empty.visible = list.is_empty()
	clear_selection()


func _on_card(info: GameInfo) -> void:
	selected = info
	grid.set_selected(info.id)
	_start.visible = true
	game_selected.emit(info)


func clear_selection() -> void:
	selected = null
	grid.set_selected("")
	_start.visible = false


## 안내 글자를 잠깐 보여 줘요 (예: "게임을 켜지 못했어요")
func show_notice(text: String, seconds := 5.0) -> void:
	_notice.text = text
	_notice.visible = true
	var timer := get_tree().create_timer(seconds)
	_notice_timer = timer
	timer.timeout.connect(func() -> void:
		if _notice_timer == timer:
			_notice.visible = false)

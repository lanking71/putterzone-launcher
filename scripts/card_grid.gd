class_name CardGrid
extends Control
## 카드 4×2 = 8장 + ◀ ▶ + 아래 쪽 표시 + 손가락 밀기.
## 카드 그림은 지금 보이는 쪽(8장)만 불러요. 쪽을 넘기면 그때 불러요.

signal card_tapped(info: GameInfo)

const COLUMNS := 4
const PER_PAGE := 8
const GAP := Vector2(40, 20)

var games: Array[GameInfo] = []
var page := 0
var selected_id := ""
var _page_box: Control
var _prev: Button
var _next: Button
var _dots: Label
var _press_pos := Vector2.ZERO


func _ready() -> void:
	custom_minimum_size = Vector2(1920, 740)
	size = Vector2(1920, 740)
	_page_box = Control.new()
	_page_box.position = Vector2(180, 0)
	_page_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page_box)
	_prev = _arrow("◀", Vector2(20, 260))
	_next = _arrow("▶", Vector2(1920 - 20 - 130, 260))
	_prev.pressed.connect(func() -> void: set_page(page - 1))
	_next.pressed.connect(func() -> void: set_page(page + 1))
	_dots = Label.new()
	_dots.position = Vector2(0, 705)
	_dots.size = Vector2(1920, 60)
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dots.add_theme_font_size_override("font_size", 36)
	_dots.add_theme_color_override("font_color", Color(0.2, 0.3, 0.45))
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dots)
	_refresh()


func _arrow(text: String, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(130, 200)
	b.add_theme_font_size_override("font_size", 64)
	add_child(b)
	return b


func page_count() -> int:
	return maxi(1, ceili(float(games.size()) / PER_PAGE))


func set_games(list: Array[GameInfo]) -> void:
	games = list
	page = 0
	_refresh()


func set_page(p: int) -> void:
	var clamped := clampi(p, 0, page_count() - 1)
	if clamped == page:
		return
	page = clamped
	_refresh()


func set_selected(id: String) -> void:
	selected_id = id
	for c in _page_box.get_children():
		if c is CardView:
			c.set_selected(c.info.id == id)


## 지금 쪽 카드를 다시 만들어요 (이전 쪽 카드는 지워서 그림도 같이 사라져요)
func _refresh() -> void:
	if _page_box == null:
		return
	for c in _page_box.get_children():
		c.queue_free()
	var start := page * PER_PAGE
	for i in range(PER_PAGE):
		if start + i >= games.size():
			break
		var card := CardView.new()
		card.setup(games[start + i])
		card.position = Vector2((i % COLUMNS) * (CardView.CARD_SIZE.x + GAP.x), (i / COLUMNS) * (CardView.CARD_SIZE.y + GAP.y))
		card.tapped.connect(func(info: GameInfo) -> void: card_tapped.emit(info))
		_page_box.add_child(card)
		if games[start + i].id == selected_id:
			card.set_selected(true)
	_prev.disabled = page <= 0
	_next.disabled = page >= page_count() - 1
	_prev.visible = page_count() > 1
	_next.visible = page_count() > 1
	if page_count() <= 1:
		_dots.text = ""
	elif page_count() <= 10:
		var s := ""
		for i in range(page_count()):
			s += "● " if i == page else "○ "
		_dots.text = s.strip_edges()
	else:
		_dots.text = "%d / %d 쪽" % [page + 1, page_count()]


## 손가락으로 밀어서 쪽 넘기기 (카드가 PASS 로 넘겨 준 것도 여기서 받아요)
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_pos = event.position
		else:
			var dx: float = event.position.x - _press_pos.x
			if absf(dx) > 150.0:
				set_page(page + (-1 if dx > 0 else 1))

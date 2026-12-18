class_name CardGrid
extends Control
## 카드 4×2 = 8장 + ◀ ▶ + 아래 쪽 표시 + 손가락 밀기.
## 카드 그림은 지금 보이는 쪽(8장)만 불러요. 쪽을 넘기면 그때 불러요 (카드가 미끄러지듯 넘어가요).

signal card_tapped(info: GameInfo)

const COLUMNS := 4
const PER_PAGE := 8
const GAP := Vector2(24, 16)
const PAGE_WIDTH := 4 * 385.0 + 3 * 24.0
const PAGE_X := (1920.0 - PAGE_WIDTH) / 2.0
const GOLD := Color("#FFD35A")

var games: Array[GameInfo] = []
var page := 0
var selected_id := ""
## 🔥 인기 리본을 달 게임 id 들 (TouchScreen 이 채워 줘요)
var popular_ids := {}
var _page_box: Control
var _prev: Button
var _next: Button
var _arrow_styles: Array[StyleBoxFlat] = []
var _dots: Label
var _press_pos := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(1920, 740)
	size = Vector2(1920, 740)
	_prev = _arrow("◀", Vector2(14, 250))
	_next = _arrow("▶", Vector2(1920 - 14 - 120, 250))
	_prev.pressed.connect(func() -> void: set_page(page - 1))
	_next.pressed.connect(func() -> void: set_page(page + 1))
	_dots = Label.new()
	_dots.position = Vector2(0, 714)
	_dots.size = Vector2(1920, 50)
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dots.add_theme_font_size_override("font_size", 34)
	_dots.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dots)
	_refresh()


func _arrow(text: String, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(120, 220)
	b.add_theme_font_size_override("font_size", 72)
	_arrow_styles.append(ScreenViews.style_glow_button(b, GOLD, 40))
	add_child(b)
	return b


func _process(delta: float) -> void:
	if not Fx.on():
		return
	_t += delta
	var k := 0.5 + 0.5 * sin(_t * 2.6)
	for s in _arrow_styles:
		s.shadow_size = int(10 + 12 * k)
		s.shadow_color = Color(GOLD, 0.3 + 0.35 * k)


func page_count() -> int:
	return maxi(1, ceili(float(games.size()) / PER_PAGE))


func set_games(list: Array[GameInfo]) -> void:
	games = list
	page = 0
	_refresh(0)


func set_page(p: int) -> void:
	var clamped := clampi(p, 0, page_count() - 1)
	if clamped == page:
		return
	var direction := 1 if clamped > page else -1
	page = clamped
	Fx.play("page")
	_refresh(direction)


func set_selected(id: String) -> void:
	selected_id = id
	if _page_box == null:
		return
	for c in _page_box.get_children():
		if c is CardView:
			c.set_selected(c.info.id == id)


## 지금 쪽 카드를 새로 만들어요. direction = 1 이면 오른쪽에서, -1 이면 왼쪽에서 미끄러져 들어와요.
## (이전 쪽 카드는 슬라이드가 끝나면 지워서 그림도 같이 사라져요)
func _refresh(direction := 0) -> void:
	if _prev == null:
		return   # 아직 화면에 붙기 전 (시험에서 page_count 만 쓸 때)
	var old := _page_box
	_page_box = Control.new()
	_page_box.position = Vector2(PAGE_X, 0)
	_page_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page_box)
	move_child(_page_box, 0)   # ◀ ▶ 뒤쪽에
	var start := page * PER_PAGE
	for i in range(PER_PAGE):
		if start + i >= games.size():
			break
		var game := games[start + i]
		var card := CardView.new()
		card.setup(game, popular_ids.has(game.id))
		card.position = Vector2((i % COLUMNS) * (CardView.CARD_SIZE.x + GAP.x), (i / COLUMNS) * (CardView.CARD_SIZE.y + GAP.y))
		card.tapped.connect(func(info: GameInfo) -> void: card_tapped.emit(info))
		_page_box.add_child(card)
		if game.id == selected_id:
			card.set_selected(true, false)
		elif direction == 0 and Fx.on():
			# 처음 나타날 때 하나씩 통통 튀어나와요
			card.scale = Vector2.ONE * 0.85
			card.modulate.a = 0.0
			var tw := card.create_tween().set_parallel(true)
			tw.tween_property(card, "scale", Vector2.ONE, 0.3).set_delay(i * 0.04).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "modulate:a", 1.0, 0.2).set_delay(i * 0.04)
	if old != null:
		if direction != 0 and Fx.on():
			var dx := 1800.0 * direction
			old.process_mode = Node.PROCESS_MODE_DISABLED   # 나가는 카드는 눌리지 않게
			_page_box.position.x = PAGE_X + dx
			var tw2 := create_tween().set_parallel(true)
			tw2.tween_property(_page_box, "position:x", PAGE_X, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw2.tween_property(old, "position:x", PAGE_X - dx, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw2.chain().tween_callback(old.queue_free)
		else:
			old.queue_free()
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

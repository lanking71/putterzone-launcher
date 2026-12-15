class_name TouchScreen
extends Control
## 3번 화면 (터치 모니터): 제목 + 분류 탭 + 인원/찾기 + 카드 + ◀ ▶ + [▶ 시작].
## 게임이 12개 이하면 탭·인원·찾기 없이 전체를 바로 보여 줘요.

signal game_selected(info: GameInfo)
signal start_pressed(info: GameInfo)

var grid: CardGrid
var selected: GameInfo
## main 이 채워 줘요
var stats: PlayStats
var featured: Array = []
var categories: Array[Dictionary] = []
var now_override := -1   ## 시험용: 현재 시각을 정해 두고 싶을 때

var all_games: Array[GameInfo] = []
var tab := GameFilter.ALL
var players := 0
var chosung := ""
var tabs: CategoryTabs

var _empty: Label
var _start: Button
var _players_btn: Button
var _search_btn: Button
var _notice: Label
var _notice_timer: SceneTreeTimer
var _filters_on := false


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
	add_child(ScreenViews.wordmark_plate(Vector2(700, 14), Vector2(400, 84)))
	_players_btn = _top_button("👥 인원", Vector2(1160, 18), Vector2(340, 80), _open_players)
	_search_btn = _top_button("🔍 찾기", Vector2(1520, 18), Vector2(350, 80), _open_search)
	tabs = CategoryTabs.new()
	tabs.position = Vector2(40, 112)
	tabs.size = Vector2(1840, 74)
	tabs.tab_selected.connect(_on_tab)
	add_child(tabs)
	_empty = Label.new()
	_empty.position = Vector2(0, 430)
	_empty.size = Vector2(1920, 120)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.add_theme_font_size_override("font_size", 60)
	_empty.add_theme_color_override("font_color", Color(0.45, 0.3, 0.1))
	_empty.visible = false
	add_child(_empty)
	grid = CardGrid.new()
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
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.7, 0.15, 0.15, 0.95)
	_notice.add_theme_stylebox_override("normal", s)
	_notice.visible = false
	_notice.z_index = 20
	add_child(_notice)
	_layout()


func _top_button(text: String, pos: Vector2, size_: Vector2, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size_
	b.add_theme_font_size_override("font_size", 38)
	ScreenViews.style_light_button(b)
	b.pressed.connect(handler)
	add_child(b)
	return b


# ================== 게임 목록과 거르기 ==================

## 처음 목록을 넣어요. 게임이 많으면 추천이 있을 때 ⭐ 추천 탭부터 보여 줘요.
func set_games(list: Array[GameInfo]) -> void:
	all_games = list
	players = 0
	chosung = ""
	tab = GameFilter.ALL
	if not _is_small() and not _ctx_games(GameFilter.FEATURED).is_empty():
		tab = GameFilter.FEATURED
	_rebuild_tabs()
	_apply()


## 켠 기록·추천이 바뀐 뒤 다시 그려요. (고른 탭이 비었으면 전체로)
func refresh() -> void:
	if _tab_empty(tab):
		tab = GameFilter.ALL
	_rebuild_tabs()
	_apply()


func _is_small() -> bool:
	return all_games.size() <= GameFilter.SMALL_LIBRARY


func _ctx() -> Dictionary:
	var now := now_override if now_override >= 0 else int(Time.get_unix_time_from_system())
	return {"featured": featured, "stats": stats, "now": now}


func _ctx_games(t: String) -> Array[GameInfo]:
	return GameFilter.by_tab(all_games, t, _ctx())


func _tab_empty(t: String) -> bool:
	return t != GameFilter.ALL and _ctx_games(t).is_empty()


## 탭 목록: ⭐추천 🔥인기 🆕새 게임 🕘최근 (비어 있으면 숨김) + 분류들 (게임이 있는 것만) + 전체
func _rebuild_tabs() -> void:
	_layout()
	if _is_small():
		tab = GameFilter.ALL
		players = 0
		chosung = ""
		return
	var list: Array[Dictionary] = []
	var gold := Color("#C9962B")
	var autos := [
		[GameFilter.FEATURED, "⭐ 추천", Color("#E0A800")],
		[GameFilter.POPULAR, "🔥 인기", Color("#E8553A")],
		[GameFilter.NEW, "🆕 새 게임", Color("#2BA3A3")],
		[GameFilter.RECENT, "🕘 최근", Color("#5C6BC0")],
	]
	for a in autos:
		if not _tab_empty(a[0]):
			list.append({"id": a[0], "label": a[1], "color": a[2]})
	var known := {}
	for c in categories:
		known[c["id"]] = true
		if not _ctx_games(c["id"]).is_empty():
			list.append({"id": c["id"], "label": c["name"], "color": c["color"]})
	# categories.json 에 없는 분류도 게임이 있으면 보여 줘요 (이름은 id 그대로)
	var extra := {}
	for g in all_games:
		for cid in g.category:
			if not known.has(cid) and not extra.has(cid):
				extra[cid] = true
	for cid in extra:
		list.append({"id": cid, "label": str(cid), "color": Color("#78909C")})
	list.append({"id": GameFilter.ALL, "label": "전체", "color": Color("#37474F")})
	if not _has_tab(list, tab):
		tab = GameFilter.ALL
	tabs.set_tabs(list, tab)


func _has_tab(list: Array[Dictionary], id: String) -> bool:
	for t in list:
		if t["id"] == id:
			return true
	return false


func _layout() -> void:
	var small := _is_small()
	tabs.visible = not small
	_players_btn.visible = not small
	_search_btn.visible = not small
	grid.position = Vector2(0, 130 if small else 205)


func _apply() -> void:
	var shown := GameFilter.apply(all_games, tab, players, chosung, _ctx())
	grid.set_games(shown)
	clear_selection()
	_empty.visible = shown.is_empty()
	if all_games.is_empty():
		_empty.text = "게임 폴더가 없어요. F2에서 확인해 주세요"
	else:
		_empty.text = "맞는 게임이 없어요. 조건을 바꿔 보세요"
	_players_btn.text = "👥 %d명" % players if players > 0 else "👥 인원"
	_search_btn.text = "🔍 " + chosung if chosung != "" else "🔍 찾기"
	_highlight(_players_btn, players > 0)
	_highlight(_search_btn, chosung != "")


func _highlight(b: Button, on: bool) -> void:
	if on:
		ScreenViews.style_light_button(b, Color("#2F6FD6"), Color.WHITE)
	else:
		ScreenViews.style_light_button(b)


func _on_tab(id: String) -> void:
	tab = id
	tabs.select(id)
	_apply()


func _open_players() -> void:
	var max_players := 2
	for g in all_games:
		max_players = maxi(max_players, int(g.players[1]))
	var p := PlayersPicker.new()
	add_child(p)
	p.setup(mini(max_players, 8), players)
	p.picked.connect(func(n: int) -> void:
		players = n
		_apply())


func _open_search() -> void:
	var s := ChosungSearch.new()
	add_child(s)
	s.setup(chosung)
	s.changed.connect(func(q: String) -> void:
		chosung = q
		_apply())


# ================== 카드 고르기 / 알림 ==================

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

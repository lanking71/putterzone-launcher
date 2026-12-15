class_name CategoryTabs
extends HBoxContainer
## 맨 위 분류 탭 줄: [⭐추천][🔥인기][🆕새 게임][🕘최근][화투·카드]…[전체]

signal tab_selected(id: String)

var current := ""
var _buttons := {}   ## id → Button
var _colors := {}    ## id → Color


func _init() -> void:
	add_theme_constant_override("separation", 8)


## tabs: [{id, label, color}...]
func set_tabs(tabs: Array[Dictionary], selected: String) -> void:
	for c in get_children():
		c.queue_free()
	_buttons.clear()
	_colors.clear()
	for t in tabs:
		var b := Button.new()
		b.text = t["label"]
		b.custom_minimum_size = Vector2(0, 74)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		var id: String = t["id"]
		b.pressed.connect(func() -> void: select(id, true))
		add_child(b)
		_buttons[id] = b
		_colors[id] = t["color"]
	select(selected, false)


func select(id: String, emit := false) -> void:
	current = id
	for k in _buttons:
		_style(_buttons[k], _colors[k], k == id)
	if emit:
		tab_selected.emit(id)


static func _box(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(14)
	s.content_margin_left = 8
	s.content_margin_right = 8
	return s


static func _style(b: Button, color: Color, selected: bool) -> void:
	var bg := color if selected else color.lerp(Color.WHITE, 0.82)
	var fg := Color.WHITE if selected else color.darkened(0.45)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, _box(bg))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)

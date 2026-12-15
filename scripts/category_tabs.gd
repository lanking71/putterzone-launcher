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
		b.add_theme_font_size_override("font_size", 30)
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
		Fx.play("tab")
		if Fx.on() and _buttons.has(id):
			var b: Button = _buttons[id]
			b.pivot_offset = b.size / 2.0
			var tw := b.create_tween()   # 통! 하고 커졌다 돌아와요
			tw.tween_property(b, "scale", Vector2.ONE * 1.1, 0.08)
			tw.tween_property(b, "scale", Vector2.ONE, 0.14)
			if Fx.on():
				ScreenViews.sparkle(b, b.size / 2.0, 10 if Fx.fancy() else 6, Color("#FFE08A"), 170.0, 0.5)
		tab_selected.emit(id)


static func _box(bg: Color, border: Color, glow: float, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(24)
	s.set_border_width_all(width)
	s.border_color = border
	s.shadow_color = Color(border, glow)
	s.shadow_size = 12 if glow > 0.0 else 0
	s.content_margin_left = 8
	s.content_margin_right = 8
	return s


## 어두운 밤하늘 위에서 잘 보이게: 고른 탭은 색이 꽉 차고 빛나요. 안 고른 탭은 어두운 유리 느낌.
static func _style(b: Button, color: Color, selected: bool) -> void:
	var bg := color.lightened(0.05) if selected else Color(color.darkened(0.6), 0.85)
	var fg := Color.WHITE if selected else color.lightened(0.55)
	var border := Color("#FFE08A") if selected else Color(color.lightened(0.2), 0.6)
	var glow := 0.65 if selected else 0.0
	for state in ["normal", "hover", "pressed", "focus"]:
		var st := _box(bg.lightened(0.15) if state == "pressed" else bg, border, glow, 3 if selected else 2)
		b.add_theme_stylebox_override(state, st)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)

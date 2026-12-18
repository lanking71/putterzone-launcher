class_name ScreenIdentify
extends RefCounted
## "모니터 번호 보기": 연결된 모든 모니터에 큰 숫자를 5초 동안 띄워요. (Windows 의 '식별' 처럼)
## 숫자는 F2 목록의 번호와 똑같아요. (DisplaySettings.screen_label 과 같은 글자를 써요)

const SECONDS := 5.0


## parent 아래에 모니터마다 창을 하나씩 만들고, 5초 뒤에 저절로 없애요.
static func show_on(parent: Node) -> void:
	for i in range(DisplayServer.get_screen_count()):
		var w := _make_window(i)
		parent.add_child(w)
		w.position = DisplayServer.screen_get_position(i)
		w.size = DisplayServer.screen_get_size(i)
		w.show()
		parent.get_tree().create_timer(SECONDS).timeout.connect(func() -> void:
			if is_instance_valid(w):
				w.queue_free())


static func _make_window(index: int) -> Window:
	var w := Window.new()
	w.borderless = true
	w.always_on_top = true
	w.unfocusable = true   # 키보드·마우스 포커스를 빼앗지 않아요
	w.exclusive = false
	w.wrap_controls = false
	w.title = "모니터 %d" % (index + 1)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	w.content_scale_size = Vector2i(1920, 1080)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.08, 0.2, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	w.add_child(box)
	var big := Label.new()
	big.text = str(index + 1)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_theme_font_size_override("font_size", 560)
	big.add_theme_color_override("font_color", Color(1, 0.85, 0.25))
	box.add_child(big)
	var small := Label.new()
	small.text = DisplaySettings.screen_label(index)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.add_theme_font_size_override("font_size", 64)
	box.add_child(small)
	return w

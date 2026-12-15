class_name MatView
extends Control
## 1번 화면 (프로젝터 → 매트): 검은 바탕 가운데에 흰 동그란 로고(세로의 45%)가 숨 쉬듯 커졌다 작아지고,
## 아래쪽 가운데에 "(주)퍼트존" 글자(가로의 40%, 아래에서 5%)가 있어요. (프로젝터는 흰색이 잘 보여요)

const LOGO_HEIGHT := 1080.0 * 0.45
const WORDMARK_WIDTH := 1920.0 * 0.40
const WORDMARK_BOTTOM_GAP := 1080.0 * 0.05


## 매트 180도 돌리기 설정(F2)이 켜져 있으면 true. 이 화면 전체를 돌려요. (2번·3번 화면은 안 돌려요)
func set_rotated(on: bool) -> void:
	pivot_offset = Vector2(960, 540)
	rotation = PI if on else 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var tex := ScreenViews.logo(false)
	if tex == null:
		# 로고 파일이 없을 때만 글자
		var l := Label.new()
		l.text = ScreenViews.TITLE
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 200)
		add_child(l)
		return
	var pic := ScreenViews.picture(tex, Vector2.ZERO, Vector2(LOGO_HEIGHT * tex.get_width() / tex.get_height(), LOGO_HEIGHT))
	pic.position = (Vector2(1920, 1080) - pic.size) / 2.0
	pic.pivot_offset = pic.size / 2.0
	add_child(pic)
	var word := ScreenViews.wordmark(false)
	if word:
		var h := WORDMARK_WIDTH * word.get_height() / word.get_width()
		add_child(ScreenViews.picture(word, Vector2((1920.0 - WORDMARK_WIDTH) / 2.0, 1080.0 - WORDMARK_BOTTOM_GAP - h), Vector2(WORDMARK_WIDTH, h)))
	var t := create_tween().set_loops()
	t.tween_property(pic, "scale", Vector2.ONE * 1.1, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(pic, "scale", Vector2.ONE * 0.92, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

class_name MatView
extends Control
## 1번 매트: C 로 맞춘 매트 가운데에 로고, 출발 원에 회사 이름을 그려요.
## 둘 다 공을 치는 사람이 똑바로 읽을 수 있는 방향이에요.

const LOGO_MAT_RATIO := 0.45
const WORDMARK_MAT_RATIO := 0.50

var mapping := MatMapping.new()
var _logo: Texture2D
var _wordmark: Texture2D
var _logo_scale := 1.0:
	set(value):
		_logo_scale = value
		queue_redraw()


func set_mapping(new_mapping: MatMapping) -> void:
	mapping = new_mapping
	queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_logo = ScreenViews.logo(false)
	_wordmark = ScreenViews.wordmark(false)
	var t := create_tween().set_loops()
	t.tween_property(self, "_logo_scale", 1.03, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "_logo_scale", 0.97, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _start_mm() -> Vector2:
	var circle := mapping.start_circle()
	return Vector2(circle.x, circle.y)


## 틱택토처럼 글자의 오른쪽·아래쪽을 매트 mm 에서 픽셀로 바꿔요.
## 각 방향의 길이도 픽셀/mm 로 바꿔서 그림 크기를 실제 매트에 맞춰요.
func text_transform(at_mm: Vector2) -> Transform2D:
	var facing := 1.0 if mapping.mat_mm.x / 2.0 >= _start_mm().x else -1.0
	var origin := mapping.mm_to_pixel(at_mm)
	var right := (mapping.mm_to_pixel(at_mm + Vector2(0, facing) * 10.0) - origin) / 10.0
	var down := (mapping.mm_to_pixel(at_mm - Vector2(facing, 0) * 10.0) - origin) / 10.0
	return Transform2D(right, down, origin)


func logo_transform() -> Transform2D:
	return text_transform(mapping.mat_mm / 2.0)


func wordmark_transform() -> Transform2D:
	return text_transform(_start_mm())


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, mapping.picture_size), Color.BLACK)
	draw_set_transform_matrix(logo_transform())
	if _logo:
		var diameter := mapping.mat_mm.y * LOGO_MAT_RATIO * _logo_scale
		var logo_size := Vector2(diameter * _logo.get_width() / _logo.get_height(), diameter)
		draw_texture_rect(_logo, Rect2(-logo_size / 2.0, logo_size), false)
	else:
		# 로고 파일이 없으면 두 줄 제목으로 보여 줘요.
		_draw_centered_title(ScreenViews.title_font(), ScreenViews.TITLE, 170, -20.0)
		_draw_centered_title(ScreenViews.spaced_font(3), ScreenViews.TITLE_EN, 76, 100.0)
	if _wordmark:
		draw_set_transform_matrix(wordmark_transform())
		var length := mapping.mat_mm.y * WORDMARK_MAT_RATIO
		var word_size := Vector2(length, length * _wordmark.get_height() / _wordmark.get_width())
		draw_texture_rect(_wordmark, Rect2(-word_size / 2.0, word_size), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_centered_title(font: Font, title: String, font_size: int, baseline: float) -> void:
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(-width / 2.0, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)

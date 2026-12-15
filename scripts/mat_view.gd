class_name MatView
extends Control
## 1번 화면 (프로젝터 → 매트): 게임 매트와 똑같은 모습이에요.
## 검은 바탕 정중앙에 흰 동그란 로고(세로의 68%)가 숨 쉬듯 살짝 커졌다 작아지고,
## 공 출발 원이 있는 자리(매트 끝, 세로 가운데)에 "(주)퍼트존" 글자가 세로로 서 있어요. (프로젝터는 흰색이 잘 보여요)
##
## 방향(현장 확인 뒤 기본을 180도 더 돌렸어요): 기본은 그림 그대로, F2 "매트 180도 돌리기"를 켜면 180도 돌아요.
## (처음에는 볼링·다트 매트의 출발 원 로고와 같게 돌려서 그렸어요.) 그 로고 그림은 "그림 파일 기준 180도 뒤집힌 방향"으로
## 매트에 그려져서, 매트에서 공을 치는 사람이 9를 똑바로 읽어요. 그래서 이 화면도 기본으로 180도 돌려서
## 그려요 (그림·글자 함께). F2 "매트 180도 돌리기"를 켜면 반대로 한 번 더 돌려서 원래 그림 방향이 돼요.

const LOGO_HEIGHT := 1080.0 * 0.68
## "(주)퍼트존" 글자는 세로로 세워서 공 출발 원 자리(매트 왼쪽 끝, 세로 가운데)에 놓아요. 긴 쪽 길이(픽셀)
const WORDMARK_LENGTH := 560.0
## 매트 크기와 출발 원 자리 (mm). 섯다·볼링 게임의 기본값과 같아요.
const MAT_MM := Vector2(4420, 1920)
const START_MM := Vector2(375.2, 956.4)
## 출발 원 자리를 화면 그림(전체 그림 안에 매트가 꽉 차게 들어간 모양) 위의 점으로 바꿔요.
## 화면 전체를 180도 돌려 그리니까, 돌리기 전의 자리는 그 반대편이에요.
static func start_point_in_picture() -> Vector2:
	var fit := minf(1920.0 / MAT_MM.x, 1080.0 / MAT_MM.y)
	var top_left := (Vector2(1920, 1080) - MAT_MM * fit) / 2.0
	return top_left + START_MM * fit


func _wordmark_center() -> Vector2:
	return Vector2(1920, 1080) - start_point_in_picture()


## 게임 매트와 같은 방향으로 놓으려고 기본으로 돌리는 각도
const GAME_STYLE_ROTATION := 0.0


## 매트 180도 돌리기 설정(F2)이 켜져 있으면 true. 게임 매트와 똑같이 "설정 따라 한 번 더 180도" 돌려요.
## (2번·3번 화면은 안 돌려요)
func set_rotated(on: bool) -> void:
	pivot_offset = Vector2(960, 540)
	rotation = GAME_STYLE_ROTATION + (PI if on else 0.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_rotated(false)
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
		var h := WORDMARK_LENGTH * word.get_height() / word.get_width()
		var w := ScreenViews.picture(word, Vector2.ZERO, Vector2(WORDMARK_LENGTH, h))
		w.pivot_offset = w.size / 2.0
		w.position = _wordmark_center() - w.size / 2.0
		w.rotation = -PI / 2.0   # 화면 전체가 180도 돌아간 뒤에 "공 치는 사람 쪽 위"가 되게 (위 설명 참고)
		add_child(w)
	var t := create_tween().set_loops()
	t.tween_property(pic, "scale", Vector2.ONE * 1.03, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(pic, "scale", Vector2.ONE * 0.97, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

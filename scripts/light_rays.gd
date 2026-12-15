class_name LightRays
extends Control
## 게임 소개 뒤에서 천천히 도는 금빛 빛줄기 (2번 모니터).

var spin := 0.0
var center := Vector2(960, 580)
var color := Color(1.0, 0.85, 0.45, 0.07)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if visible and Fx.on():
		spin += delta * 0.12
		queue_redraw()


func _draw() -> void:
	if not Fx.on():
		return
	var c := center
	var rays := 16
	for i in range(rays):
		var a := spin + TAU * i / rays
		var half := TAU / rays * 0.28
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - half) * 1500.0, c + Vector2.from_angle(a + half) * 1500.0]), color)

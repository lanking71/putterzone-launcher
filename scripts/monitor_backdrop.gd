class_name MonitorBackdrop
extends Control
## 2번 모니터 배경: 짙은 파란 바다 + 천천히 움직이는 조명 + 금색 선.

const GOLD := Color(1.0, 0.82, 0.35)
var _t := 0.0
## 화면 크기와 금색 선 높이 (가로 1920×1080 / 세로 1080×1920)
var screen := Vector2(1920, 1080)
var line_y := 290.0
var portrait := false


func set_layout(new_screen: Vector2, new_line_y: float, is_portrait: bool) -> void:
	screen = new_screen
	line_y = new_line_y
	portrait = is_portrait
	queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := screen
	var top := Color(0.06, 0.2, 0.42)
	var bottom := Color(0.01, 0.05, 0.16)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([top, top, bottom, bottom]))
	# 조명 3개: 천천히 좌우로 움직이고 숨 쉬듯 밝아져요 (동그라미를 여러 겹)
	var colors := [Color(0.3, 0.8, 1.0), Color(1.0, 0.85, 0.4), Color(0.6, 0.5, 1.0)]
	for k in range(3):
		var c := Vector2(s.x * (0.2 + 0.3 * k) + sin(_t * 0.4 + k * 2.1) * 220.0, (260.0 + k * 520.0 if portrait else 200.0) + cos(_t * 0.3 + k) * 60.0)
		var pulse := 0.6 + 0.4 * sin(_t * 0.8 + k * 1.7)
		for i in range(14):
			draw_circle(c, 420.0 - i * 28.0, Color(colors[k], 0.018 * pulse))
	# 물방울 빛 (천천히 올라가요)
	for i in range(18):
		var x := fmod(i * 197.0 + 90.0, s.x)
		var y := s.y - fmod(_t * (18.0 + i % 5 * 6.0) + i * 131.0, s.y)
		draw_circle(Vector2(x + sin(_t + i) * 14.0, y), 6.0 + i % 4 * 3.0, Color(1, 1, 1, 0.12))
	# 금색 선 (가운데가 진하고 양 끝은 흐려요) + 바깥 테두리
	var margin := s.x * 0.08
	for i in range(40):
		var f := i / 39.0
		var alpha := 1.0 - absf(f - 0.5) * 2.0
		var x0 := lerpf(margin, s.x - margin, f)
		draw_line(Vector2(x0, line_y), Vector2(x0 + (s.x - margin * 2) / 39.0, line_y), Color(GOLD, alpha * 0.9), 3)
	draw_rect(Rect2(Vector2(14, 14), s - Vector2(28, 28)), Color(GOLD, 0.35), false, 2)

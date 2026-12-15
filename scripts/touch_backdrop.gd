class_name TouchBackdrop
extends Control
## 3번 터치 화면 배경: 어두운 밤하늘 + 천천히 움직이는 은은한 조명 + 반짝이는 별 + 떠오르는 빛방울.
## F2 연출이 "끄기" 면 움직이지 않는 그림 한 장만 그려요.

var _t := 0.0
var _last_level := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if Fx.level == Fx.OFF:
		if _last_level != Fx.OFF:
			_last_level = Fx.OFF
			queue_redraw()
		return
	_last_level = Fx.level
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := Vector2(1920, 1080)
	var top := Color(0.04, 0.06, 0.2)
	var mid := Color(0.07, 0.07, 0.26)
	var bottom := Color(0.02, 0.02, 0.09)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, s.y * 0.55), Vector2(0, s.y * 0.55)]), PackedColorArray([top, top, mid, mid]))
	draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.55), Vector2(s.x, s.y * 0.55), s, Vector2(0, s.y)]), PackedColorArray([mid, mid, bottom, bottom]))
	# 별: 자리는 정해져 있고 천천히 반짝여요
	var stars := 70 if Fx.fancy() else 45
	for i in range(stars):
		var x := fmod(i * 277.0 + 31.0, s.x)
		var y := fmod(i * 131.0 + 17.0, s.y * 0.9)
		var tw := 0.5 + 0.5 * sin(_t * (0.8 + (i % 4) * 0.35) + i)
		draw_circle(Vector2(x, y), 1.6 + (i % 3) * 0.9, Color(0.85, 0.92, 1.0, 0.18 + 0.4 * tw))
	if Fx.level == Fx.OFF:
		return
	# 조명: 천천히 좌우로 움직이고 숨 쉬듯 밝아져요
	var colors := [Color(0.35, 0.55, 1.0), Color(0.75, 0.45, 1.0), Color(1.0, 0.8, 0.45), Color(0.3, 0.9, 0.9)]
	var lights := 4 if Fx.fancy() else 3
	for k in range(lights):
		var c := Vector2(s.x * (0.12 + 0.26 * k) + sin(_t * 0.35 + k * 2.1) * 260.0, 260.0 + cos(_t * 0.28 + k * 1.3) * 120.0 + k % 2 * 330.0)
		var pulse := 0.6 + 0.4 * sin(_t * 0.7 + k * 1.7)
		for i in range(12):
			draw_circle(c, 400.0 - i * 30.0, Color(colors[k], 0.017 * pulse))
	# 빛방울: 아래에서 위로 천천히 떠올라요
	var bubbles := 26 if Fx.fancy() else 12
	for i in range(bubbles):
		var x := fmod(i * 163.0 + 70.0, s.x)
		var y := s.y - fmod(_t * (16.0 + i % 5 * 7.0) + i * 97.0, s.y + 40.0)
		draw_circle(Vector2(x + sin(_t * 0.8 + i) * 16.0, y), 4.0 + i % 4 * 2.5, Color(0.8, 0.9, 1.0, 0.1))

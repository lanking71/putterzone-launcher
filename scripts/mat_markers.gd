class_name MatMarkers
extends RefCounted
## 매트 네 모서리 안쪽의 흰 점(마커)과 큰 숫자를 계산하고 그려요.
##
## 자리는 모두 매트 mm 로 계산하고 MatMapping 으로 바꿔요. 그래서 화면이 찌그러져도 매트 위에서는 제자리예요.
## corner = 모서리의 원래 순서 0~3. (화면에 보이는 번호 1~4 가 아니에요! 번호는 180도 돌리면 달라져요)

const DOT_MM := 80.0             ## 흰 점 지름
const MARKER_INSET_X_MM := 400.0
const MARKER_INSET_Y_MM := 150.0
const NUMBER_MM := 200.0         ## 큰 숫자 높이
## 모서리에서 큰 숫자 가운데까지. 지침은 320 이지만 가장 넓은 "4"(폭 150)가 흰 점과 60 넘게 떨어지도록 330
const NUMBER_AT := Vector2(330.0, 200.0)
const DOT_GAP := 60.0            ## 큰 숫자와 흰 점 사이
const CIRCLE_GAP := 40.0         ## 큰 숫자와 출발 원 사이
const FONT_SIZE := 200


## 이 모서리의 매트 mm. (볼트래커 기준: 왼쪽 위 0,0 → 오른쪽 위 → 오른쪽 아래 → 왼쪽 아래)
static func corner_mm(corner: int, mat: Vector2) -> Vector2:
	return [Vector2.ZERO, Vector2(mat.x, 0), mat, Vector2(0, mat.y)][corner]


## 모서리에서 매트 안쪽으로 by 만큼 들어간 자리
static func inside(corner: int, mat: Vector2, by: Vector2) -> Vector2:
	var from := corner_mm(corner, mat)
	return from + Vector2(by.x if from.x == 0.0 else -by.x, by.y if from.y == 0.0 else -by.y)


static func dot_mm(corner: int, mat: Vector2, inset: float) -> Vector2:
	return inside(corner, mat, Vector2.ONE * inset)


## 엔진에 보낸 중심에서 반지름 40mm인 둘레를 매트 보정으로 옮겨요.
static func dot_rim_at(mapping: MatMapping, center: Vector2) -> PackedVector2Array:
	var rim := PackedVector2Array()
	for i in range(64):
		rim.append(mapping.mm_to_pixel(center + Vector2.from_angle(TAU * i / 64.0) * DOT_MM / 2.0))
	return rim


## 흰 점이 프로젝터 그림 밖으로 조금이라도 잘리는지
static func dot_clipped_at(mapping: MatMapping, center: Vector2) -> bool:
	return not mapping.circle_fits_picture(center, DOT_MM / 2.0)


## 글꼴에서 숫자의 실제 잉크 자리를 재요 (글꼴 크기 FONT_SIZE, 기준은 글자 왼쪽·바닥 선)
static func ink(digit: String) -> Rect2:
	var line := TextLine.new()
	line.add_string(digit, ThemeDB.fallback_font, FONT_SIZE)
	var server := TextServerManager.get_primary_interface()
	var glyph: Dictionary = server.shaped_text_get_glyphs(line.get_rid())[0]
	var points: PackedVector3Array = server.font_get_glyph_contours(glyph["font_rid"], FONT_SIZE, glyph["index"])["points"]
	var rect := Rect2(points[0].x, points[0].y, 0, 0)
	for p in points:
		rect = rect.expand(Vector2(p.x, p.y))
	return rect


## 큰 숫자가 매트에서 차지하는 네모 (mm)
static func number_rect(digit: String, center: Vector2) -> Rect2:
	var shape := ink(digit)
	var size := Vector2(shape.size.x / shape.size.y, 1.0) * NUMBER_MM
	return Rect2(center - size / 2.0, size)


static func _circle_distance(rect: Rect2, center: Vector2, radius: float) -> float:
	return center.distance_to(center.clamp(rect.position, rect.end)) - radius


## 큰 숫자 자리. 첫 칸에서 시작해 흰 점이나 출발 원과 부딪히면 옆 칸으로 비켜요.
## 돌려주는 값: {"at": 가운데 mm, "ok": 안 겹치는 자리를 찾았는지}
static func number_place(mapping: MatMapping, corner: int, digit: String, inset: float) -> Dictionary:
	return number_place_by(mapping, corner, digit, dot_mm(corner, mapping.mat_mm, inset))


## dot = 흰 점 가운데 (mm). holes 를 주면 흰 홀컵도 피해요.
static func number_place_by(mapping: MatMapping, corner: int, digit: String, dot: Vector2, holes: Array = []) -> Dictionary:
	var mat := mapping.mat_mm
	var circle := mapping.start_circle()
	var start := Vector2(circle.x, circle.y)
	var down := screen_axes(mapping, start)[1] as Vector2
	var label := start + down * (circle.z + 60.0)  # "출발 원" 글씨 자리
	for step in range(4):
		var at := inside(corner, mat, NUMBER_AT + Vector2(mat.x / 10.0 * step, 0))
		var rect := number_rect(digit, at)
		if (_circle_distance(rect, dot, DOT_MM / 2.0) >= DOT_GAP
				and holes.all(func(h): return _circle_distance(rect, Vector2(h["x_mm"], h["y_mm"]), MatMapping.HOLE_RADIUS_MM) > 0.0)
				and _circle_distance(rect, start, circle.z) >= CIRCLE_GAP
				and not rect.intersects(Rect2(label - Vector2(130, 60), Vector2(260, 120)))):
			return {"at": at, "ok": true}
	return {"at": inside(corner, mat, NUMBER_AT), "ok": false}


## 프로젝터 화면에서 보이는 [오른쪽, 아래] 가 매트 mm 로 어느 쪽인지. (글자가 거꾸로 서지 않게)
static func screen_axes(mapping: MatMapping, mm: Vector2) -> Array:
	var flip := -1.0 if mapping.rotate_180 else 1.0
	var here := mapping.mm_to_pixel(mm)
	var x := (mapping.mm_to_pixel(mm + Vector2(1, 0)) - here) * flip
	var y := (mapping.mm_to_pixel(mm + Vector2(0, 1)) - here) * flip
	return [Vector2(signf(x.x) if x.x != 0.0 else 1.0, 0), Vector2(0, signf(y.y) if y.y != 0.0 else 1.0)]


## 시작할 때 엔진에 보낸 중심으로 흰 점을 그려요.
static func draw_dot_at(canvas: CanvasItem, project: Callable, mapping: MatMapping, center: Vector2) -> void:
	var points := PackedVector2Array()
	for p in dot_rim_at(mapping, center):
		points.append(project.call(p))
	canvas.draw_colored_polygon(points, Color.WHITE)


## 큰 숫자를 매트 기울기에 맞춰 그려요. base = canvas 에 이미 걸려 있는 변환 (다 그리고 되돌려요)
static func draw_number(canvas: CanvasItem, project: Callable, mapping: MatMapping, digit: String,
		center: Vector2, base: Transform2D) -> void:
	var axes := screen_axes(mapping, center)
	var at: Vector2 = project.call(mapping.mm_to_pixel(center))
	# 매트 위 100mm 를 화면에서 재서 가로·세로 기울기를 구해요
	var right: Vector2 = (project.call(mapping.mm_to_pixel(center + axes[0] * 50.0)) - project.call(mapping.mm_to_pixel(center - axes[0] * 50.0))) / 100.0
	var down: Vector2 = (project.call(mapping.mm_to_pixel(center + axes[1] * 50.0)) - project.call(mapping.mm_to_pixel(center - axes[1] * 50.0))) / 100.0
	var shape := ink(digit)
	var mm_per_unit := NUMBER_MM / shape.size.y
	canvas.draw_set_transform_matrix(base * Transform2D(right * mm_per_unit, down * mm_per_unit, at))
	canvas.draw_string(ThemeDB.fallback_font, -shape.get_center(), digit, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE)
	canvas.draw_set_transform_matrix(base)

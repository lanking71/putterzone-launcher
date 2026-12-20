class_name DisplaySettings
extends RefCounted
## 어느 모니터에 어떤 창을 띄울지 기억하는 상자예요. (SettingsStore 에 저장)
##   mat_screen  : 1번 화면(매트 / 프로젝터)을 띄울 모니터 번호 (0 = 첫 번째)
##   main_screen : 2번 화면(진행 / 모니터)을 띄울 모니터 번호
##   test_mode   : true 면 두 창 모두 작은 창 (시뮬레이터와 같이 시험할 때)

## 2번 화면 방향 번호
const ORIENT_AUTO := 0
const ORIENT_LANDSCAPE := 1
const ORIENT_PORTRAIT := 2
const ORIENT_PORTRAIT_FLIPPED := 3

## 3번 화면(터치 메뉴) 모니터: CONTROL_AUTO = 남는 모니터가 있으면 자동, CONTROL_OFF = 안 띄움
const CONTROL_AUTO := -2
const CONTROL_OFF := -1

var mat_screen := 1
var main_screen := 0
var test_mode := false
## 1번 화면(매트) 그림을 180도 돌릴지
var mat_rotate_180 := false
## 볼트래커가 "프로젝터 그림의 네 모서리" 로 매트를 맞췄을 때 true.
## 그러면 볼트래커 mm 매트 = 프로젝터 그림 전체라서 C 키 맞추기가 필요 없어요.
var mat_full_window := false
## C 맞추기의 "자동 정렬" 을 사다리꼴까지 허용할지 (false = 직사각형, 기본)
var align_trapezoid := false
## 2번 화면 아래 작은 안내 글씨(연결 상태, 키 설명)를 보일지. 터치 모니터에서는 끄는 게 깔끔해요.
var show_info := false
## 2번 화면 방향: 0 = 자동 (모니터 모양 보고, 기본), 1 = 가로, 2 = 세로, 3 = 세로 (반대로 돌림)
var main_orientation := ORIENT_AUTO
## 고른 모니터의 자리와 크기 (재부팅하면 Windows 가 모니터 번호를 바꿀 때가 있어서
## 번호 말고 "어디에 있는 몇×몇 모니터" 인지로 다시 찾아요)
var mat_screen_rect := Rect2i()
var main_screen_rect := Rect2i()
## 3번 화면(터치 메뉴)을 띄울 모니터 번호 (CONTROL_AUTO / CONTROL_OFF / 0, 1, 2 ...)
var control_screen := CONTROL_AUTO
var control_screen_rect := Rect2i()
## 화면 설정을 게임들과 같이 쓸지 (공용 파일 mat_shared.cfg 의 [screens] 칸, 기본 켬)
var use_shared_screens := true


## 저장된 값을 불러와요. 없으면 기본값: 진행 = 첫 번째 모니터, 매트 = 두 번째 모니터
func load_saved() -> void:
	var first := default_screens(DisplayServer.get_screen_count(), DisplayServer.get_primary_screen())
	mat_screen = int(SettingsStore.get_value("display", "mat_screen", first[0]))
	main_screen = int(SettingsStore.get_value("display", "main_screen", first[1]))
	test_mode = bool(SettingsStore.get_value("display", "test_mode", test_mode))
	# 키 이름을 바꿨어요(mat_rotate): 기본 방향을 180도 뒤집기 전에 저장된 예전 값(mat_rotate_180)은 무시해요.
	mat_rotate_180 = bool(SettingsStore.get_value("display", "mat_rotate", mat_rotate_180))
	mat_full_window = bool(SettingsStore.get_value("display", "mat_full_window", mat_full_window))
	show_info = bool(SettingsStore.get_value("display", "show_info", show_info))
	align_trapezoid = bool(SettingsStore.get_value("display", "align_trapezoid", align_trapezoid))
	# 예전 버전이 키 "main_orientation" 에 "세로" 를 멋대로 저장해 뒀어서, 새 이름(main_orient)으로 읽어요. 기본은 자동.
	main_orientation = clampi(int(SettingsStore.get_value("display", "main_orient", main_orientation)), ORIENT_AUTO, ORIENT_PORTRAIT_FLIPPED)
	var mat_rect = SettingsStore.get_value("display", "mat_screen_rect", null)
	var main_rect = SettingsStore.get_value("display", "main_screen_rect", null)
	control_screen = int(SettingsStore.get_value("display", "control_screen", control_screen))
	var control_rect = SettingsStore.get_value("display", "control_screen_rect", null)
	control_screen_rect = control_rect if control_rect is Rect2i else Rect2i()
	mat_screen_rect = mat_rect if mat_rect is Rect2i else Rect2i()
	main_screen_rect = main_rect if main_rect is Rect2i else Rect2i()
	use_shared_screens = bool(SettingsStore.get_value("display", "use_shared_screens", use_shared_screens))
	_apply_shared_screens()
	# 모니터 번호가 바뀌었으면 같은 모니터를 다시 찾아요. 두 창이 한 모니터에 겹치지 않게 나눠요.
	var rects: Array[Rect2i] = []
	for i in range(DisplayServer.get_screen_count()):
		rects.append(screen_rect(i))
	var wanted: Array = [[mat_screen, mat_screen_rect], [main_screen, main_screen_rect]]
	if control_screen >= 0:
		wanted.append([control_screen, control_screen_rect])
	var picked := assign_screens(wanted, rects)
	mat_screen = picked[0]
	main_screen = picked[1]
	if control_screen >= 0:
		control_screen = picked[2] if picked[2] >= 0 else CONTROL_AUTO


## 공용 파일에 화면 설정이 있으면 그 값으로 덮어써요. (게임에서 맞춘 모니터 자리를 런처도 그대로)
## 묶음 밖(에디터)이거나 F2 에서 끄면 아무것도 안 해요.
func _apply_shared_screens() -> void:
	if not use_shared_screens:
		return
	apply_shared_values(SharedScreens.load_values())


## 공용 값(Dictionary)을 이 상자에 넣어요. (시험에서도 직접 불러요)
func apply_shared_values(shared: Dictionary) -> void:
	for key in SharedScreens.KEYS:
		if not shared.has(key):
			continue
		var value = shared[key]
		if key.ends_with("_rect"):
			if value is Rect2i:
				set(key, value)
		elif key == "align_trapezoid":
			set(key, bool(value))
		elif typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
			if key == "main_orientation":
				main_orientation = clampi(int(value), ORIENT_AUTO, ORIENT_PORTRAIT_FLIPPED)
			else:
				set(key, int(value))


## 지금 화면 설정을 공용 파일 [screens] 칸에 써요. (켜져 있고 묶음 안일 때만)
func _save_shared_screens() -> void:
	if not use_shared_screens or SharedScreens.path() == "":
		return
	var values := {}
	for key in SharedScreens.KEYS:
		values[key] = get(key)
	SharedScreens.save_values(values)


## 처음 설정으로 되돌려요. (모니터가 이상하게 잡힐 때 F2 "처음 설정으로" 버튼)
func reset_screens() -> void:
	var first := default_screens(DisplayServer.get_screen_count(), DisplayServer.get_primary_screen())
	mat_screen = first[0]
	main_screen = first[1]
	control_screen = CONTROL_AUTO
	test_mode = false
	align_trapezoid = false
	main_orientation = ORIENT_AUTO
	mat_screen_rect = Rect2i()
	main_screen_rect = Rect2i()
	control_screen_rect = Rect2i()


## 창마다 모니터를 하나씩 정해요. (모니터가 2개 이상이면 서로 겹치지 않게)
## wanted: [[저장된 번호, 저장된 자리·크기], ...] 순서대로 (매트, 진행, 터치 메뉴)
## 1) 자리·크기가 똑같은 모니터  2) 크기가 같은 모니터가 하나뿐이면 그 모니터
## 3) 저장된 번호  4) 아직 안 쓴 아무 모니터. 세 번째(터치 메뉴)는 남는 게 없으면 -1
static func assign_screens(wanted: Array, rects: Array[Rect2i]) -> Array[int]:
	var count := rects.size()
	var result: Array[int] = []
	var used: Array[int] = []
	for k in range(wanted.size()):
		var saved_index: int = wanted[k][0]
		var saved_rect: Rect2i = wanted[k][1]
		var pick := -1
		var free: Array[int] = []
		for i in range(count):
			if i not in used:
				free.append(i)
		if saved_rect.size != Vector2i.ZERO:
			for i in free:
				if rects[i] == saved_rect:
					pick = i
					break
			if pick < 0:
				var same_size: Array[int] = []
				for i in free:
					if rects[i].size == saved_rect.size:
						same_size.append(i)
				if same_size.size() == 1:
					pick = same_size[0]
		if pick < 0 and saved_index in free:
			pick = saved_index
		if pick < 0 and not free.is_empty():
			pick = free[0]
		if pick < 0 and k < 2:
			pick = clampi(saved_index, 0, maxi(count - 1, 0))  # 모니터가 1개뿐: 같이 써요
		result.append(pick)
		if pick >= 0:
			used.append(pick)
	return result


func save() -> void:
	var count := DisplayServer.get_screen_count()
	if mat_screen < count:
		mat_screen_rect = screen_rect(mat_screen)
	if main_screen < count:
		main_screen_rect = screen_rect(main_screen)
	if control_screen >= 0 and control_screen < count:
		control_screen_rect = screen_rect(control_screen)
	SettingsStore.set_values("display", {
		"mat_screen": mat_screen,
		"main_screen": main_screen,
		"test_mode": test_mode,
		"mat_rotate": mat_rotate_180,
		"mat_full_window": mat_full_window,
		"show_info": show_info,
		"align_trapezoid": align_trapezoid,
		"main_orient": main_orientation,
		"mat_screen_rect": mat_screen_rect,
		"main_screen_rect": main_screen_rect,
		"control_screen": control_screen,
		"control_screen_rect": control_screen_rect,
		"use_shared_screens": use_shared_screens,
	})
	_save_shared_screens()  # 게임들도 같은 모니터 배치를 쓰게


static func screen_rect(index: int) -> Rect2i:
	return Rect2i(DisplayServer.screen_get_position(index), DisplayServer.screen_get_size(index))


## 저장해 둔 모니터를 찾아요.
## 1) 자리와 크기가 똑같은 모니터  2) 크기가 같은 모니터가 하나뿐이면 그 모니터
## 3) 못 찾으면 저장된 번호 그대로
static func find_screen(saved_index: int, saved_rect: Rect2i, count: int) -> int:
	if saved_rect.size == Vector2i.ZERO:
		return saved_index
	var same_size: Array[int] = []
	for i in range(count):
		var rect := screen_rect(i)
		if rect == saved_rect:
			return i
		if rect.size == saved_rect.size:
			same_size.append(i)
	if same_size.size() == 1:
		return same_size[0]
	return saved_index


## 처음(저장된 게 없을 때) 쓸 모니터: [1번 매트, 2번 화면]
## - 모니터 4개 이상: 주 모니터(직원용)는 비우고, 주 모니터가 아닌 모니터 3개를 매트·2번·3번이 나눠 써요.
## - 모니터 2~3개: 2번 화면 = 주 모니터, 1번 매트 = 주 모니터가 아닌 첫 모니터
## - 모니터 1개: 둘 다 그 모니터
## "0번이 주 모니터" 라고 믿지 않아요. (Godot 의 0번은 Windows 의 주 모니터가 아닐 수 있어요)
static func default_screens(screen_count: int, primary: int) -> Array[int]:
	var prim := primary if primary >= 0 and primary < screen_count else 0
	var others: Array[int] = []
	for i in range(screen_count):
		if i != prim:
			others.append(i)
	if others.is_empty():
		return [prim, prim]
	if screen_count >= 4:
		return [others[0], others[1]]
	return [others[0], prim]


## 3번 화면 "자동": 매트·2번이 안 쓰고, 주 모니터도 아닌 첫 모니터. 그런 게 없을 때만 주 모니터.
## 그것도 이미 쓰고 있으면 CONTROL_OFF (2번 모니터 위에 작은 창으로 띄워요)
static func auto_control_screen(screen_count: int, mat: int, main: int, primary: int) -> int:
	var prim := primary if primary >= 0 and primary < screen_count else 0
	for i in range(screen_count):
		if i != mat and i != main and i != prim:
			return i
	if prim != mat and prim != main:
		return prim
	return CONTROL_OFF


## 모니터 개수에 맞게 번호를 고쳐요. (모니터를 뺐을 때 없는 번호를 고르지 않게)
## primary: 주 모니터 번호 (-1 이면 Windows 에게 물어봐요. 시험할 때는 직접 넣어요)
func fixed_for(screen_count: int, primary := -1) -> DisplaySettings:
	if primary < 0:
		primary = DisplayServer.get_primary_screen()
	if primary >= screen_count:
		primary = 0
	var result := DisplaySettings.new()
	result.test_mode = test_mode
	result.mat_rotate_180 = mat_rotate_180
	result.mat_full_window = mat_full_window
	result.show_info = show_info
	result.main_orientation = main_orientation
	result.main_screen = main_screen if main_screen < screen_count else primary
	if mat_screen < screen_count:
		result.mat_screen = mat_screen
	else:
		# 없는 모니터: 주 모니터도 2번 화면도 아닌 첫 모니터, 없으면 2번 화면이 아닌 첫 모니터
		result.mat_screen = result.main_screen
		for i in range(screen_count):
			if i != result.main_screen and i != primary:
				result.mat_screen = i
				break
		if result.mat_screen == result.main_screen:
			for i in range(screen_count):
				if i != result.main_screen:
					result.mat_screen = i
					break
	result.control_screen = control_screen
	# 없는 모니터이거나 매트·진행과 같은 모니터를 고르면 자동으로 (창이 겹쳐서 가리지 않게)
	if control_screen >= screen_count or control_screen == result.mat_screen or control_screen == result.main_screen:
		result.control_screen = CONTROL_AUTO
	if result.control_screen == CONTROL_AUTO:
		result.control_screen = auto_control_screen(screen_count, result.mat_screen, result.main_screen, primary)
	return result


## 시험 모드 작은 창 3개의 자리 [2번, 1번, 3번]. usable = 주 모니터에서 작업 표시줄을 뺀 영역.
## 3개가 모니터 폭(또는 높이)보다 크면 같은 비율로 줄여서 다 들어가게 해요.
static func test_window_rects(usable: Rect2i, portrait: bool) -> Array[Rect2i]:
	const GAP := 10
	const TOP := 60
	var base := Vector2(420, 236)
	var main_base := Vector2(236, 420) if portrait else base
	var need_w := base.x * 3 + GAP * 4.0
	var need_h := 420.0 + TOP + GAP
	var s := minf(1.0, minf(float(usable.size.x) / need_w, float(usable.size.y) / need_h))
	s = maxf(s, 0.1)
	var pitch := (base.x + GAP) * s
	var rects: Array[Rect2i] = []
	for k in range(3):
		var sz := (main_base if k == 0 else base) * s
		var pos := Vector2(usable.position) + Vector2(GAP * s + pitch * k, TOP * s)
		rects.append(Rect2i(Vector2i(pos), Vector2i(sz)))
	return rects


## 창 하나를 usable 영역 가운데에 놓는 자리. 크기 = min(원하는 크기, usable 의 90%)
static func centered_rect(usable: Rect2i, want: Vector2i) -> Rect2i:
	var limit := Vector2i(Vector2(usable.size) * 0.9)
	var sz := Vector2i(mini(want.x, limit.x), mini(want.y, limit.y))
	return Rect2i(usable.position + (usable.size - sz) / 2, sz)


## 점(마우스)이 있는 모니터 번호. 어느 모니터에도 없으면 주 모니터.
static func screen_at(point: Vector2i, rects: Array[Rect2i], primary: int) -> int:
	for i in range(rects.size()):
		if rects[i].has_point(point):
			return i
	return primary


## 마우스가 있는 모니터의 작업 영역 (없으면 주 모니터). 설정 창·끄기 창을 놓을 때 써요.
static func usable_for_dialog() -> Rect2i:
	var rects: Array[Rect2i] = []
	for i in range(DisplayServer.get_screen_count()):
		rects.append(screen_rect(i))
	var idx := screen_at(DisplayServer.mouse_get_position(), rects, DisplayServer.get_primary_screen())
	return DisplayServer.screen_get_usable_rect(idx)


## 3번 화면(터치 메뉴) 창을 따로 띄우는지. 시험 모드에서는 끄지 않았으면 작은 창으로 띄워요.
func uses_control_window(screen_count: int) -> bool:
	if control_screen == CONTROL_OFF:
		return false
	return test_mode or fixed_for(screen_count).control_screen >= 0


## 두 창이 각각 다른 모니터에 전체화면으로 뜨는지
func uses_two_screens(screen_count: int) -> bool:
	var fixed := fixed_for(screen_count)
	return not test_mode and screen_count > 1 and fixed.mat_screen != fixed.main_screen


## 2번 화면을 세로 배치로 할지
func main_is_portrait(screen_count: int) -> bool:
	if main_orientation == ORIENT_LANDSCAPE:
		return false
	if main_orientation == ORIENT_PORTRAIT or main_orientation == ORIENT_PORTRAIT_FLIPPED:
		return true
	var size := DisplayServer.screen_get_size(fixed_for(screen_count).main_screen)
	return size.y > size.x


## 2번 화면 그림을 게임이 직접 돌려야 하는지: 0 = 안 돌림, 1 = 시계 방향 90°, -1 = 반대 방향 90°
## 모니터를 세워 놨는데 Windows 는 아직 가로로 보내고 있을 때 (세로 배치인데 모니터가 가로 모양)
## 게임이 그림을 돌려서 화면을 꽉 채워요.
func main_rotation(screen_count: int) -> int:
	if not uses_two_screens(screen_count) or not main_is_portrait(screen_count):
		return 0
	var size := DisplayServer.screen_get_size(fixed_for(screen_count).main_screen)
	if size.y >= size.x:
		return 0  # Windows 가 이미 세로로 보내고 있어요
	return -1 if main_orientation == ORIENT_PORTRAIT_FLIPPED else 1


## 지금 어느 창이 어느 모니터에 뜨는지 (F2 에 보여줘요)
func summary(screen_count: int) -> String:
	var fixed := fixed_for(screen_count)
	var control := "%d번 모니터" % (fixed.control_screen + 1) if fixed.control_screen >= 0 else "안 띄움"
	if test_mode:
		return "지금: 시험 모드 (모든 창이 작은 창)"
	return "지금: 1번 화면 → %d번 모니터 · 2번 화면 → %d번 모니터 · 3번 화면 → %s" % [
		fixed.mat_screen + 1, fixed.main_screen + 1, control]


## 모니터 설명 글자 (예: "2번 모니터 · 1920×1080")
static func screen_label(index: int) -> String:
	var size := DisplayServer.screen_get_size(index)
	var text := "%d번 모니터 · %d×%d" % [index + 1, size.x, size.y]
	if index == DisplayServer.get_primary_screen():
		text += " (주 모니터)"
	return text

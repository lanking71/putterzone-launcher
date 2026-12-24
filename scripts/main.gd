extends Node
## 런처의 시작점. 창 3개를 만들고, F2 / F10 / F11 키를 처리해요.
##   1번 창 = 매트(프로젝터)   2번 창 = 큰 모니터(맨 처음 창)   3번 창 = 터치 모니터
## C 보정 중에만 볼트래커에 연결해요.

const TEST_SIZE := Vector2i(420, 236)
const SCREEN_CHECK_SECONDS := 2.0   ## 모니터를 꽂거나 뺐는지 보는 주기

var display := DisplaySettings.new()
var admin := AdminLock.new()
var mat_window: Window
var touch_window: Window
var library := GameLibrary.new()
var stats := PlayStats.new()
var runner := GameRunner.new()
var monitor: MonitorView
var touch: TouchScreen
var mat_view: MatView
var mat_calib := LauncherMatCalib.new()   ## C 키: 매트 맞추기 (모든 게임 공용)
var admin_panel := AdminPanel.new()   ## 3번 터치 화면 관리자 메뉴 (로고 3초 꾹)
var _quit_dialog: Window
var _hold_label: Label
var _orient_override := -1   ## 개발용 캡처: --orient=portrait / landscape (저장 안 함)
var _starting := false   ## 시작 팡파레를 울리는 동안 true (두 번 눌러도 한 번만 켜요)
var _last_screen_count := 0   ## apply_layout 때 모니터가 몇 개였는지
var _last_key_event := 0
var _last_key_consumed := false
var _keys_down := {}
var _consumed_keys := {}


func _ready() -> void:
	get_tree().auto_accept_quit = false  # Alt+F4, 창 닫기로는 안 꺼져요
	Fx.load_saved()
	Fx.audio = LauncherAudio.new()
	add_child(Fx.audio)
	var root_window := get_window()
	root_window.title = ScreenViews.window_title("2번 큰 모니터")
	monitor = MonitorView.new()
	root_window.add_child.call_deferred(monitor)
	_hold_label = Label.new()
	_hold_label.add_theme_font_size_override("font_size", 40)
	_hold_label.position = Vector2(40, 20)
	_hold_label.visible = false
	root_window.add_child.call_deferred(_hold_label)
	touch = TouchScreen.new()
	mat_view = MatView.new()
	mat_window = _make_window(ScreenViews.window_title("1번 매트"), mat_view)
	touch_window = _make_window(ScreenViews.window_title("3번 터치"), touch)
	touch_window.add_child(admin_panel)   # 터치 화면 맨 위에 (키보드 없는 터치 모니터용 F11·F2·C 버튼)
	admin_panel.test_mode_pressed.connect(toggle_test_mode)
	admin_panel.relayout_pressed.connect(func() -> void:
		LauncherLog.line("관리자 메뉴: 화면 다시 맞추기")
		_restore_windows())
	admin_panel.settings_pressed.connect(open_settings)
	admin_panel.mat_calib_pressed.connect(toggle_mat_calib)
	LauncherMatCalib.setup_shared_path()
	add_child(mat_calib)
	mat_calib.setup(mat_window, mat_view, touch_window)
	mat_calib.finished.connect(_on_mat_calib_finished)
	stats.load_from(PlayStats.default_path())
	runner.stats = stats
	add_child(runner)
	runner.started.connect(_on_game_started)
	runner.failed.connect(_on_game_failed)
	runner.finished.connect(_on_game_finished)
	touch.game_selected.connect(func(info: GameInfo) -> void:
		if not runner.is_running() and not mat_calib.active:
			monitor.show_game(info)
			Fx.audio.play_voice(info.voice_path()))   # 예: "볼링 시작!"
	touch.start_pressed.connect(func(info: GameInfo) -> void:
		if not runner.is_running() and not _starting and not mat_calib.active:  # 켜져 있는 동안은 무시
			_start_with_fanfare(info))
	_log_screens()
	_start_screen_watch()
	apply_layout.call_deferred()
	load_games.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a == "--orient=portrait":
			_orient_override = DisplaySettings.ORIENT_PORTRAIT
		elif a == "--orient=landscape":
			_orient_override = DisplaySettings.ORIENT_LANDSCAPE
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			_capture.call_deferred(a.trim_prefix("--capture="))  # 개발용: 화면 3장을 png 로 저장하고 끝


## 팡파레를 잠깐 울리고(연출이 켜져 있을 때) 게임을 켜요.
func _start_with_fanfare(info: GameInfo) -> void:
	if not Fx.on():
		runner.launch(info)
		return
	_starting = true
	Fx.play("fanfare")
	touch.show_notice("%s 시작!" % info.game_name, 1.6, true)
	await get_tree().create_timer(clampf(Fx.audio.length_of("fanfare"), 0.8, 1.6)).timeout
	_starting = false
	if not runner.is_running() and not mat_calib.active:
		runner.launch(info)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		pass  # 일부러 아무것도 안 해요 (손님이 끄지 못하게)


func _make_window(window_title: String, content: Control) -> Window:
	var w := Window.new()
	w.title = window_title
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	w.content_scale_size = Vector2i(1920, 1080)
	w.close_requested.connect(func() -> void: pass)  # 닫기 버튼 무시
	w.window_input.connect(_on_window_input.bind(w))
	w.add_child(content)
	add_child.call_deferred(w)
	return w


# ================== 창 자리 잡기 ==================

## 저장된 화면 설정대로 창 3개를 놓아요.
func apply_layout() -> void:
	if mat_calib.active:
		return
	display.load_saved()
	var count := DisplayServer.get_screen_count()
	if _orient_override >= 0:
		display.main_orientation = _orient_override
	_last_screen_count = count
	var primary := DisplayServer.get_primary_screen()
	var fixed := display.fixed_for(count, primary)
	var root_window := get_window()
	var portrait := display.main_is_portrait(count)
	_apply_main_layout(portrait, display.main_rotation(count))
	_reload_mat_mapping()
	Fx.audio.apply_music()
	if display.uses_two_screens(count):
		_fullscreen(root_window, fixed.main_screen)
		_fullscreen(mat_window, fixed.mat_screen)
		if fixed.control_screen >= 0:
			_fullscreen(touch_window, fixed.control_screen)
		else:
			# 3번 화면에 쓸 모니터가 없으면 2번 모니터 위에 작은 창으로
			_small(touch_window, DisplayServer.screen_get_usable_rect(fixed.main_screen).position + Vector2i(40, 40))
	else:
		# 시험 모드(또는 모니터가 1개): 작은 창 3개를 "주 모니터" 안에 나란히 (모니터보다 넓으면 줄여요)
		var rects := DisplaySettings.test_window_rects(DisplayServer.screen_get_usable_rect(primary), portrait)
		_small(root_window, rects[0].position, rects[0].size)
		_small(mat_window, rects[1].position, rects[1].size)
		_small(touch_window, rects[2].position, rects[2].size)
	mat_window.show()
	touch_window.show()
	admin_panel.set_test_mode(display.test_mode)


## C 에서 저장한 모서리와 돌림 값으로 1번 매트를 그려요.
## 맞추는 중에는 지금 보이는 빨간 점 화면을 건드리지 않아요.
func _reload_mat_mapping() -> void:
	if mat_calib.active:
		return
	var mapping := MatMapping.new(LauncherMatCalib.PICTURE)
	var found := mapping.load_saved()
	if mapping.full_window and not found:
		mapping.set_full_window(true)
	_apply_mat_mapping(mapping)


func _apply_mat_mapping(mapping: MatMapping) -> void:
	mat_view.set_mapping(mapping)
	mat_window.canvas_transform = Transform2D(PI, LauncherMatCalib.PICTURE) if mapping.rotate_180 else Transform2D.IDENTITY


## 2번 화면 배치: 가로(1920×1080) 또는 세로(1080×1920).
## rotation 이 0 이 아니면 세로 그림을 90° 돌려서, 가로로 들어오는 모니터 신호를 꽉 채워요. (섯다와 같은 방식)
func _apply_main_layout(portrait: bool, rotation: int) -> void:
	var screen := Vector2(1080, 1920) if portrait else Vector2(1920, 1080)
	var w := get_window()
	var transform := Transform2D.IDENTITY
	if rotation == 0:
		w.content_scale_size = Vector2i(screen)
	else:
		w.content_scale_size = Vector2i(int(screen.y), int(screen.x))
		if rotation > 0:
			transform = Transform2D(PI / 2, Vector2(screen.y, 0))
		else:
			transform = Transform2D(-PI / 2, Vector2(0, screen.x))
	w.canvas_transform = transform
	monitor.set_layout(portrait)


## 창 하나를 그 모니터에 꽉 채워요. 게임들과 똑같은 방법이에요:
## 잠깐 창으로 바꿨다가 current_screen 으로 모니터를 고르고 전체화면.
## (예전엔 자리·크기를 직접 넣었는데, 모니터가 3~4개이고 배율이 섞인 현장에서
##  Windows 가 큰 창을 옆 모니터로 밀어 버려서 엉뚱한 모니터에 뜰 수 있었어요)
func _fullscreen(w: Window, screen: int) -> void:
	w.mode = Window.MODE_WINDOWED
	w.borderless = false
	w.current_screen = screen
	w.mode = Window.MODE_FULLSCREEN
	LauncherLog.line("%s → %d번 모니터 (요청 %d번)" % [w.title if w.title != "" else "2번 화면", w.current_screen + 1, screen + 1])


func _small(w: Window, pos: Vector2i, window_size := TEST_SIZE) -> void:
	w.mode = Window.MODE_WINDOWED
	w.borderless = false
	w.size = window_size
	w.position = pos


func _capture(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var wins := {"1_mat": mat_window, "2_monitor": get_window(), "3_touch": touch_window}
	for w: Window in wins.values():
		w.mode = Window.MODE_WINDOWED
		w.size = Vector2i(1920, 1080)
	if monitor._portrait:
		get_window().size = Vector2i(1080, 1920)
	# 개발용 가짜 기록(저장 안 함): 🔥 인기 리본이 보이게
	var real_stats := touch.stats
	var fake_stats := PlayStats.new()
	for i in [0, 2]:
		if i < touch.all_games.size():
			fake_stats.record(touch.all_games[i].id)
	touch.stats = fake_stats
	touch.refresh()
	await get_tree().create_timer(4.0).timeout
	for key in wins:
		var img: Image = (wins[key] as Window).get_texture().get_image()
		img.save_png(dir.path_join("%s.png" % key))
	await _capture_touch_states(dir)
	touch.stats = real_stats
	get_tree().quit()


## 개발용: 터치 화면의 여러 모습(탭, 인원 창, 초성 창)을 차례로 저장해요.
func _capture_touch_states(dir: String) -> void:
	var save := func(file: String) -> void:
		await get_tree().create_timer(0.6).timeout
		touch_window.get_texture().get_image().save_png(dir.path_join(file))
	if touch.all_games.size() > 1:
		touch._on_card(touch.all_games[1])   # 카드를 누른 모습 + 2번 모니터 소개
		await get_tree().create_timer(0.9).timeout
		get_window().get_texture().get_image().save_png(dir.path_join("2_monitor_intro.png"))
		await save.call("3_touch_selected.png")
		touch.clear_selection()
		monitor.clear()
	touch._on_tab(GameFilter.POPULAR)
	await save.call("3_touch_tab_popular.png")
	touch._on_tab("sports")
	await save.call("3_touch_tab_sports.png")
	touch._on_tab(GameFilter.ALL)
	touch._open_players()
	await save.call("3_touch_players_picker.png")
	for c in touch.get_children():
		if c is PlayersPicker:
			c.picked.emit(3)
			c.queue_free()
	await save.call("3_touch_players3.png")
	touch._open_search()
	for c in touch.get_children():
		if c is ChosungSearch:
			c._update_query("ㄱ")
	await save.call("3_touch_search.png")
	for c in touch.get_children():
		if c is ChosungSearch:
			c.queue_free()


# ================== 게임 도서관 ==================

func load_games() -> void:
	library.scan(GameLibrary.default_roots(), SettingsStore.location().path_join(GameLibrary.INDEX_NAME))
	for problem in library.problems:
		LauncherLog.line("못 쓰는 게임: " + problem)
	touch.categories = CategoryStore.load_all()
	CardView.category_colors = CategoryStore.colors(touch.categories)
	touch.stats = stats
	_reload_featured(false)
	GameLibrary.sort_by_order(library.games, GameLibrary.saved_order())
	touch.set_games(library.games)
	print("[런처] 게임 %d개 (못 쓰는 게임 %d개, 새로 읽은 것 %d개)" % [library.games.size(), library.problems.size(), library.reread])


# ================== 게임 켜기 / 돌아오기 ==================

func _reload_featured(redraw := true) -> void:
	touch.featured = SettingsStore.get_value("launcher", "featured", [])
	if redraw:
		touch.refresh()


## F2 에서 게임 순서를 바꿨을 때: 다시 놓고 카드를 새로 그려요.
func _reload_order() -> void:
	GameLibrary.sort_by_order(library.games, GameLibrary.saved_order())
	touch.refresh()


func _on_game_started(_info: GameInfo) -> void:
	mat_window.hide()
	touch_window.hide()
	get_window().mode = Window.MODE_MINIMIZED
	AudioServer.set_bus_mute(0, true)
	OS.low_processor_usage_mode = true


## 게임이 끝나고 런처 창 3개를 다시 보여 줘요.
## 2번 화면(맨 처음 창)은 게임 하는 동안 "작게 숨기기(최소화)" 해 둬서,
## 숨긴 걸 풀자마자 같은 순간에 전체화면으로 바꾸면 Windows 가 가끔 무시해요 → 2번 화면이 안 나와요.
## 그래서 ① 먼저 보통 창으로 풀고 ② 두 장면 쉬었다가 자리 잡기 ③ 1.5초 뒤에 다시 보고 틀렸으면 한 번 더.
func _restore_windows() -> void:
	var w := get_window()
	if w.mode == Window.MODE_MINIMIZED:
		w.mode = Window.MODE_WINDOWED
	await get_tree().process_frame
	await get_tree().process_frame
	apply_layout()
	_bring_to_front()
	await get_tree().create_timer(1.5).timeout
	if runner.is_running():
		return
	var problem := layout_problem()
	if problem != "":
		LauncherLog.line("창 다시 놓기 (%s)" % problem)
		w.mode = Window.MODE_WINDOWED
		await get_tree().process_frame
		apply_layout()
		_bring_to_front()


func _bring_to_front() -> void:
	for win: Window in [get_window(), mat_window, touch_window]:
		if win.visible:
			win.move_to_foreground()
	touch_window.grab_focus()   # 터치가 바로 먹게


## 창이 제자리에 없으면 이유 한 줄, 괜찮으면 "". (실전 모드에서 모니터가 2개 이상일 때만 봐요)
func layout_problem() -> String:
	var count := DisplayServer.get_screen_count()
	if not display.uses_two_screens(count):
		return ""
	var fixed := display.fixed_for(count)
	var w := get_window()
	if w.mode != Window.MODE_FULLSCREEN:
		return "2번 화면이 전체화면이 아님 (mode %d)" % w.mode
	if w.current_screen != fixed.main_screen:
		return "2번 화면이 %d번 모니터에 있음" % (w.current_screen + 1)
	if not mat_window.visible or mat_window.current_screen != fixed.mat_screen:
		return "1번 매트가 제자리에 없음"
	if fixed.control_screen >= 0 and (not touch_window.visible or touch_window.current_screen != fixed.control_screen):
		return "3번 터치가 제자리에 없음"
	return ""


func _on_game_failed(_info: GameInfo) -> void:
	touch.show_notice("게임을 켜지 못했어요", 5.0)


func _on_game_finished(_info: GameInfo, _seconds: float, quick: bool) -> void:
	AudioServer.set_bus_mute(0, false)
	OS.low_processor_usage_mode = false
	_restore_windows()
	Fx.play("welcome")   # "어서 와요!"
	touch.refresh()   # 방금 한 게임이 🕘최근·🔥인기에 들어가요
	monitor.clear()
	if quick:
		touch.show_notice("게임이 바로 꺼졌어요. 파일을 확인해 주세요", 8.0)


# ================== 키 ==================

## 루트 창은 _input, 별도 창은 window_input으로 받아요.
## 루트의 window_input도 연결하면 별도 창의 키가 두 번 전달될 수 있어요.
func _input(event: InputEvent) -> void:
	_on_window_input(event, get_window())


func _on_window_input(event: InputEvent, source: Window) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	# 같은 실제 키가 창 신호와 루트 입력에 함께 도착해도 한 번만 써요.
	if key.get_instance_id() == _last_key_event:
		if _last_key_consumed:
			source.set_input_as_handled()
		return
	_last_key_event = key.get_instance_id()
	var code := key.keycode
	var consumed := mat_calib.active or code == KEY_C or _consumed_keys.has(code)
	_last_key_consumed = consumed
	if consumed:
		source.set_input_as_handled()
	if key.pressed:
		if not key.echo and _keys_down.has(code):
			return
		_keys_down[code] = true
		if consumed:
			_consumed_keys[code] = true
	else:
		_keys_down.erase(code)
		_consumed_keys.erase(code)
	if mat_calib.handle_key(key):
		return
	if consumed and code != KEY_C:
		return
	match key.keycode:
		KEY_C:
			if key.pressed and not key.echo:
				toggle_mat_calib()
		KEY_F10:
			if key.pressed:
				admin.press(Time.get_ticks_msec())
			else:
				admin.release()
		KEY_F11:
			if key.pressed and not key.echo:
				toggle_test_mode()
		KEY_F2:
			if key.pressed and not key.echo:
				open_settings()


## C 키 / F2 버튼: 매트 맞추기 시작 ↔ 저장하고 끝내기. 게임이 켜져 있는 동안은 안 해요.
func toggle_mat_calib() -> void:
	if runner.is_running() or _starting:
		return
	if not mat_calib.active:
		admin.release()
		admin_panel.close()
		admin_panel.hide()
		touch.hide()
		var menu := get_node_or_null("SettingsMenu")
		if menu:
			menu.queue_free()
	mat_calib.toggle()


func _on_mat_calib_finished(saved: bool, saved_to_shared: bool) -> void:
	# 취소할 때는 복원된 값을 사용해요. 설정을 다시 읽거나 쓰지 않아요.
	var mapping := mat_calib.mapping
	if saved:
		mapping.set_corners(MatMapping.rounded_corners(mapping.corners))
		mapping.custom_start = mapping.custom_start.snappedf(0.01)
		display.mat_rotate_180 = mapping.rotate_180
	_apply_mat_mapping(mapping)
	touch.show()
	admin_panel.show()
	var text := "매트 맞추기를 취소했어요"
	if saved_to_shared:
		text = "매트 맞춤 저장! 모든 게임에 같이 적용돼요"
	elif saved:
		var stored_circle = mapping.custom_start if mapping.custom_start.z > 0.0 else null
		var local_saved: bool = (SettingsStore.get_value("mat", "corners", null) == mapping.corners
			and SettingsStore.get_value("mat", "start_circle", null) == stored_circle
			and SettingsStore.get_value("mat", "marker_inset_mm", 0.0) == mapping.marker_inset_mm
			and SettingsStore.get_value("display", "mat_rotate", null) == mapping.rotate_180)
		if not local_saved:
			text = "매트 맞춤을 저장하지 못했어요"
		elif MatMapping.use_shared() and SharedMat.path() != "":
			text = "공용 저장 실패! 런처에서만 사용해요"
		else:
			text = "매트 맞춤 저장 (런처에서만 사용해요)"
	touch.show_notice(text, 5.0)
	LauncherLog.line("[MAT] " + text + " · 모서리=" + str(mapping.corners) + " · 돌림=" + str(mapping.rotate_180))


func toggle_test_mode() -> void:
	if mat_calib.active:
		return
	display.load_saved()
	display.test_mode = not display.test_mode
	display.save()
	apply_layout()
	admin_panel.set_test_mode(display.test_mode)


func open_settings() -> void:
	if mat_calib.active:
		return
	if has_node("SettingsMenu"):   # 이미 열려 있으면 또 열지 않아요
		return
	display.load_saved()
	var menu := SettingsMenu.new()
	menu.name = "SettingsMenu"
	menu.setup(display, library.games)
	menu.featured_changed.connect(_reload_featured)
	menu.order_changed.connect(_reload_order)
	menu.saved.connect(apply_layout)
	menu.mat_calib_pressed.connect(toggle_mat_calib)
	add_child(menu)   # 자리와 크기는 SettingsMenu 가 모니터에 맞춰서 정해요
	menu.show()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if admin.is_holding():
		_hold_label.visible = true
		_hold_label.text = "끄는 중... F10 을 계속 누르세요 (%d%%)" % int(admin.progress(now) * 100.0)
	else:
		_hold_label.visible = false
	if admin.check(now):
		ask_quit()


# ================== 끌까요? ==================

func ask_quit() -> void:
	if is_instance_valid(_quit_dialog):
		return
	_quit_dialog = Window.new()
	_quit_dialog.title = "끌까요?"
	var quit_rect := DisplaySettings.centered_rect(DisplaySettings.usable_for_dialog(), Vector2i(800, 360))
	_quit_dialog.size = quit_rect.size
	_quit_dialog.position = quit_rect.position   # 마우스가 있는 모니터의 가운데
	_quit_dialog.wrap_controls = false
	_quit_dialog.close_requested.connect(_quit_dialog.queue_free)
	var bg := ColorRect.new()
	bg.color = Color(0.15, 0.1, 0.1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quit_dialog.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 30
	box.offset_right = -30
	box.offset_top = 30
	box.offset_bottom = -30
	box.add_theme_constant_override("separation", 30)
	var label := Label.new()
	label.text = "런처를 끌까요?"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 56)
	box.add_child(label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var yes := Button.new()
	yes.text = "예, 끄기"
	var no := Button.new()
	no.text = "아니요"
	for b: Button in [yes, no]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 44)
		row.add_child(b)
	yes.pressed.connect(func() -> void: get_tree().quit())
	no.pressed.connect(_quit_dialog.queue_free)
	box.add_child(row)
	_quit_dialog.add_child(box)
	add_child(_quit_dialog)
	_quit_dialog.show()


# ================== 모니터 지켜보기 ==================

## 모니터마다 한 줄씩 로그에 적어요. (현장에서 4번 모니터가 안 잡힐 때 원인을 찾으려고)
func _log_screens() -> void:
	var primary := DisplayServer.get_primary_screen()
	LauncherLog.line("모니터 %d개 찾음" % DisplayServer.get_screen_count())
	LauncherLog.line(SharedScreens.status_line(display.use_shared_screens))
	for i in range(DisplayServer.get_screen_count()):
		LauncherLog.line("모니터 %d: 위치 %s, 크기 %s, 배율 %.2f, 주 모니터 %s" % [
			i + 1, DisplayServer.screen_get_position(i), DisplayServer.screen_get_size(i),
			DisplayServer.screen_get_scale(i), "예" if i == primary else "아니요"])


func _start_screen_watch() -> void:
	var timer := Timer.new()
	timer.wait_time = SCREEN_CHECK_SECONDS
	timer.timeout.connect(_check_screen_count)
	add_child(timer)
	timer.start()


## 모니터 개수가 바뀌면 창을 다시 놓고, F2 가 열려 있으면 목록도 새로 만들어요.
func _check_screen_count() -> void:
	if _last_screen_count == 0 or DisplayServer.get_screen_count() == _last_screen_count:
		return
	if runner.is_running() or _starting or mat_calib.active:
		return   # 게임이 켜져 있는 동안은 건드리지 않아요. (게임이 끝나면 apply_layout 이 해요)
	_log_screens()
	apply_layout()
	var menu := get_node_or_null("SettingsMenu")
	if menu != null:
		menu.refresh_screens()

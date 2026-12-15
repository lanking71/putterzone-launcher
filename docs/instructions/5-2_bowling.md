# 5-2. 볼링에 적용

- 폴더: `D:\무한테크프로젝트_1\Game\Bowling\bowling`  (github.com/lanking71/bowling)
- **5-1(하네스)이 끝난 다음에** 해요.
- id=`bowling`, 이름=볼링, 분류=`sports`, 인원 1~4, exe=`bowling_putting.exe`, 폴더=`D:\bowling_release`

## 알아 둔 것 (볼링 코드)
- 처음 메뉴: `scripts/game/setup_screen.gd` (`SetupScreen`, 설정 버튼은 오른쪽 위 `Rect2(1650, 40, 230, 100)`, `fit(screen, wide)` 로 가로/세로 배치)
- 우승 화면: `scripts/game/result_cards.gd` 의 `mode == "champion"`. 버튼은 `scripts/main.gd` 의 `restart_button`, `quit_button`
  (우승일 때 `quit_button` 글자가 "▶  새 게임", 누르면 `_quit_match()` → `flow.open_setup()`)
- 시작 화면 열기: `scripts/game/match_flow.gd` 의 `open_setup()`
- 볼트래커: `scripts/core/golf_tracker_client.gd` (`_exit_tree` 에서 끊음). 버전: `scripts/core/game_version.gd` (지금 1.0.0)
- 테스트: `python tools/run_tests.py`

## 지시서 (Claude Code 에 붙여 넣기)

```
이 게임(볼링)이 런처 "퍼터존 게임 천국"에서 켜질 수 있게 해 줘. 설명은 초등학생도 알 수 있게 아주 쉬운 한국어로.
규칙: D:\무한테크프로젝트_1\Game\launcher\docs\GAME_SIDE.md 와 docs\GAME_JSON.md 를 먼저 읽어.
하네스 D:\무한테크프로젝트_1\Game\godori\golf-game-template 에 이미 들어간 것을 복사해 와:
  scripts/core/launcher_link.gd, scripts/core/launcher_idle.gd, golf_tracker_client.gd 의 close(),
  tools/check_game_json.py, tools/make_cover.py, tests/test_launcher_link.gd, .claude/commands/export.md 의 변경.
(.uid 파일도 같이 복사/생성. 우리 게임에만 있는 코드는 덮어쓰지 않게 차이를 보고 합쳐 줘.)

[1. launcher/ 폴더]
- launcher/game.json:
  {"id":"bowling","name":"볼링","exe":"bowling_putting.exe","category":["sports"],"tags":["공굴리기","핀"],
   "players":[1,4],"minutes":15,"age":"all","difficulty":["아마추어","프로","투어프로"],
   "cover":"cover.png","preview":"preview.png","version":"1.0.0","added":"2026-12-15","show":true}
- launcher/cover.png(600×800), preview.png(1920×1080): 볼링 그림으로. 게임 안의 핀·바다 친구 그림(assets/characters)을 써서
  tools/make_cover.py 로 만들어 줘. 마음에 안 들면 내가 나중에 바꿀 수 있게 파일 하나씩만 덮어쓰면 되게.
- launcher/voice_start.mp3: tools/make_voices.py 로 "볼링 시작!" (ElevenLabs 키 없으면 건너뛰고 알려 줘).

[2. 처음 메뉴 (SetupScreen) — 쪽지가 있을 때만]
- LauncherLink.add_home_button 으로 "🏠  다른 게임 고르기" 큰 버튼을 SetupScreen 에 붙여.
  설정 버튼(오른쪽 위)의 반대쪽인 왼쪽 위에 놓고, fit() 의 가로/세로 배치에서 모두 화면 안에 들어오게 해.
  쪽지가 없으면 버튼도 자리도 없어야 해(지금과 똑같은 모양).
- 처음 메뉴가 보이는 동안만 3분 세기: LauncherLink.watch_idle(main, func(): return flow.setup.visible) .
  3분이 되면 끄기. 게임 중(공 치는 중)에는 세지 않아.

[3. 우승 화면 (mode == "champion")]
- 쪽지가 있을 때만, 우승 화면의 버튼 두 개를 이렇게 바꿔:
  "↻  같은 게임 또 하기" → 지금 "새 게임"(_quit_match → flow.open_setup)과 같은 동작 (처음 메뉴로 돌아가 인원부터 다시)
  "🏠  다른 게임 고르기" → LauncherLink.quit_to_launcher
  (main.gd 의 restart_button / quit_button 글자·자리를 우승 화면일 때만 바꾸는 기존 방식을 따라. 터치 화면 배치도 확인.)
- 쪽지 없을 때는 지금과 똑같이 "▶  새 게임" 한 개.

[4. 끄는 순서]
- main.gd 에서 LauncherLink.on_before_quit 으로 ① 설정 저장 ② tracker.close() 를 등록. 그다음 quit.
- 끄기 전에 목소리·효과음이 끊겨도 괜찮아.

[5. /export 와 game.json]
- /export 가 D:\bowling_release 에 exe + launcher/ 안 파일을 같이 넣고(settings\ 는 그대로), game.json 의 version 을
  GameVersion.VERSION 으로 채우고 check_game_json.py --strict 를 돌리게 되어 있는지 확인.
- 이번에 VERSION 을 1.1.0 으로 올려서 한 번 내보내 줘: D:\bowling_release (기존 settings\ 폴더가 그대로 남아야 해).

[6. 테스트]
- python tools/run_tests.py 가 모두 통과해야 해.
- 새 테스트: 쪽지 없이 SetupScreen/우승 화면 버튼 모양이 예전과 같은지, 쪽지 있을 때 🏠 버튼이 보이는지(force_for_test),
  우승 화면 버튼 두 개의 글자, 3분 타이머는 처음 메뉴가 보일 때만 세는지.

끝나면 쉽게 설명하고, 직접 확인하는 법을 알려 줘:
 Godot Debug > Customize Run Instances 의 Launch Arguments 에 "-- --from-launcher" 넣고 ▶
 → 처음 메뉴에 🏠 → 눌러서 게임이 꺼지는지, 한 판 끝낸 우승 화면의 두 버튼, 넣지 않고 ▶ 하면 예전 모양인지.
커밋(한국어)하고 push 해 줘.
```

## 끝났는지 확인 (직접)
1. `D:\bowling_release` 에 `bowling_putting.exe`, `game.json`, `cover.png`, `preview.png`, `settings\` 가 있어요.
2. 런처 저장소에서 `python tools/check_game_json.py D:/bowling_release --strict` 가 통과해요.
3. 런처에서 볼링 카드 → [▶ 시작] → 🏠 → 런처로 돌아와요. 다음 게임이 볼트래커에 바로 붙어요.

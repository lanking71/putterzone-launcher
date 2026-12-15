# 5-3. 다트에 적용

- 폴더: `D:\무한테크프로젝트_1\Game\darts`  (github.com/lanking71/darts)
- **5-1(하네스)이 끝난 다음에** 해요. (5-2 볼링과 비슷해요. 볼링을 먼저 해 보고 하면 편해요)
- id=`darts`, 이름=다트, 분류=`sports`, 인원 1~4, exe=`darts_putting.exe`, 폴더=`D:\darts_release`

## 알아 둔 것 (다트 코드)
- 처음 메뉴: `scripts/game/setup_screen.gd`. 시작 화면 열기: `scripts/game/match_flow.gd` 의 `open_setup()`, 시작은 `start_match(count, holes, friends)`
- 우승 화면: `scripts/game/result_cards.gd` 의 `mode == "champion"`. 버튼은 `scripts/main.gd` 의 `restart_button`("↻  처음부터"), `quit_button`
  (우승일 때 글자가 "▶  새 게임", 누르면 `_quit_match()`; 한 번 더 확인은 `flow.confirm("quit")`)
- 볼트래커: `scripts/core/golf_tracker_client.gd`. 버전: `scripts/core/game_version.gd` (1.0.0). 테스트: `python tools/run_tests.py`

## 지시서 (Claude Code 에 붙여 넣기)

```
이 게임(다트)이 런처 "퍼트존 퍼팅 천국"에서 켜질 수 있게 해 줘. 설명은 초등학생도 알 수 있게 아주 쉬운 한국어로.
규칙: D:\무한테크프로젝트_1\Game\launcher\docs\GAME_SIDE.md 와 docs\GAME_JSON.md 를 먼저 읽어.
하네스 D:\무한테크프로젝트_1\Game\godori\golf-game-template 에 이미 들어간 것을 복사해 와:
  scripts/core/launcher_link.gd, scripts/core/launcher_idle.gd, golf_tracker_client.gd 의 close(),
  tools/check_game_json.py, tools/make_cover.py, tests/test_launcher_link.gd, .claude/commands/export.md 의 변경.
(.uid 파일도 같이. 우리 게임에만 있는 코드는 덮어쓰지 않게 차이를 보고 합쳐 줘.)
볼링(D:\무한테크프로젝트_1\Game\Bowling\bowling)에 이미 같은 작업이 되어 있으면 그 모양을 참고해서 똑같이 맞춰 줘.

[1. launcher/ 폴더]
- launcher/game.json:
  {"id":"darts","name":"다트","exe":"darts_putting.exe","category":["sports"],"tags":["다트판","점수"],
   "players":[1,4],"minutes":15,"age":"all","difficulty":["아마추어","프로","투어프로"],
   "cover":"cover.png","preview":"preview.png","version":"1.0.0","added":"2026-12-15","show":true}
  (난이도 이름은 이 게임이 실제로 쓰는 이름으로 맞춰 줘)
- launcher/cover.png(600×800), preview.png(1920×1080): 다트판과 바다 친구 그림으로 tools/make_cover.py 로 만들어 줘.
- launcher/voice_start.mp3: "다트 시작!" (ElevenLabs 키 없으면 건너뛰고 알려 줘).

[2. 처음 메뉴 (SetupScreen) — 쪽지가 있을 때만]
- LauncherLink.add_home_button 으로 "🏠  다른 게임 고르기" 큰 버튼을 SetupScreen 의 왼쪽 위에 붙여.
  가로/세로 배치 모두에서 화면 안에, 설정 버튼과 겹치지 않게. 쪽지 없으면 지금과 똑같이.
- 처음 메뉴가 보이는 동안만 3분 세기: LauncherLink.watch_idle(main, func(): return flow.setup.visible)
  (flow.setup 이 실제로 어떤 이름인지는 코드에서 확인). 3분이 되면 끄기. 게임 중에는 세지 않아.

[3. 우승 화면 (mode == "champion")]
- 쪽지가 있을 때만 두 버튼: "↻  같은 게임 또 하기"(= 지금 "새 게임"과 같은 동작, 처음 메뉴로) /
  "🏠  다른 게임 고르기"(= LauncherLink.quit_to_launcher). 확인 한 번 더(한 번 더!) 같은 단계는 두 버튼에는 넣지 마. 
- 쪽지 없으면 지금과 똑같이 "▶  새 게임" 한 개.

[4. 끄는 순서]
- on_before_quit: ① 설정 저장 ② tracker.close(). 그다음 quit.

[5. /export 와 game.json]
- /export 가 D:\darts_release 에 exe + launcher/ 파일을 같이 넣고(settings\ 그대로), version 채우고, check_game_json.py --strict 통과.
- VERSION 을 1.1.0 으로 올려서 D:\darts_release 로 한 번 내보내 줘 (기존 settings\ 가 그대로 남아야 해).

[6. 테스트]
- python tools/run_tests.py 모두 통과. 새 테스트: 쪽지 없을 때 예전 모양, 있을 때 🏠 버튼(force_for_test),
  우승 화면 버튼 두 개, 3분 타이머는 처음 메뉴가 보일 때만.

끝나면 쉽게 설명하고, 직접 확인하는 법
(Debug > Customize Run Instances 의 Launch Arguments 에 "-- --from-launcher" → ▶ → 처음 메뉴 🏠, 우승 화면 두 버튼, 없이 ▶ 하면 예전 모양)을
알려 줘. 커밋(한국어)하고 push 해 줘.
```

## 끝났는지 확인 (직접)
1. `D:\darts_release` 에 `darts_putting.exe`, `game.json`, `cover.png`, `preview.png`, `settings\` 가 있어요.
2. `python tools/check_game_json.py D:/darts_release --strict` (런처 저장소에서) 통과.
3. 런처에서 다트 카드 → [▶ 시작] → 🏠 → 런처로 돌아와요.

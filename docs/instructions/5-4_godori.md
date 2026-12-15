# 5-4. 섯다(godori)에 적용

- 폴더: `D:\무한테크프로젝트_1\Game\godori\godori`  (github.com/lanking71/godori)
- **5-1(하네스)이 끝난 다음에** 해요.
- id=`seotda`, 이름=섯다, 분류=`hwatu`, 인원 **2~5**, exe=`seotda_putting.exe`, 폴더=`D:\seotda_release`
- 섯다는 `scripts/core/` 폴더가 없고 `.claude/commands/` 도 없어요. 파일이 `scripts/` 바로 아래에 있어요.
  그래서 하네스 파일을 `scripts/launcher_link.gd`, `scripts/launcher_idle.gd` 로 **옮겨 넣고**, `/export` 는 새로 만들어요.

## 알아 둔 것 (섯다 코드)
- `scripts/main.gd`: 처음 메뉴 = `$StartMenu` (인원·레벨 고르기, `show_start_menu()`, 설정 버튼 `$StartMenu/Panel/SettingsButton`)
- 한 판이 끝나면 `celebration`(`scripts/celebration.gd`)이 뜨고 `_celebrate_final()`. 터치 층의 `restart_button`("다시 하기")이 누르면 `show_start_menu()` 로 가요.
  (키 R = 같은 인원으로 새 판, M = 인원 다시 고르기)
- 볼트래커: `scripts/golf_tracker_client.gd` (`_exit_tree` 에서 끊음). 버전: `scripts/game_version.gd` (지금 1.1.2)
- 테스트: `godot --headless -s res://tests/test_xxx.gd` 를 하나씩 (godori CLAUDE.md 3번). `tools/run_tests.py` 는 없어요.
- 기존 exe 를 내보낸 폴더: `D:\seotda_release` (settings 폴더가 있어요. **건드리지 마요**)

## 지시서 (Claude Code 에 붙여 넣기)

```
이 게임(섯다 퍼팅 게임, godori)이 런처 "퍼터존 게임 천국"에서 켜질 수 있게 해 줘. 설명은 초등학생도 알 수 있게 아주 쉬운 한국어로.
규칙: D:\무한테크프로젝트_1\Game\launcher\docs\GAME_SIDE.md 와 docs\GAME_JSON.md 를 먼저 읽어.
하네스 D:\무한테크프로젝트_1\Game\godori\golf-game-template 에 이미 들어간 것을 참고해 와.
이 게임에는 scripts/core/ 폴더가 없어. 그래서:
  - 하네스의 scripts/core/launcher_link.gd, launcher_idle.gd 를 scripts/launcher_link.gd, scripts/launcher_idle.gd 로 복사
    (class_name 과 함수 이름은 그대로. .uid 도 새로 생기게 에디터에서 한 번 불러와 줘: godot --headless --import)
  - golf_tracker_client.gd 에 close() 를 같은 모양으로 추가 (enabled=false + _tcp.disconnect_from_host)
  - tools/check_game_json.py, tools/make_cover.py 복사 (tools 의 .gdignore 유지)
  - tests/test_launcher_link.gd 복사 (경로·이름이 scripts/ 로 바뀐 것만 고쳐)
  - tools/run_tests.py 도 하네스 것을 복사해서 python tools/run_tests.py 로 전체 테스트를 돌릴 수 있게 해 줘.
  - .claude/commands/export.md, test.md 도 하네스 것을 가져와서 이 게임에 맞게 고쳐 줘
    (exe 이름 seotda_putting.exe, 내보낼 폴더 D:\seotda_release, 버전 파일 scripts/game_version.gd)

[1. launcher/ 폴더]
- launcher/game.json:
  {"id":"seotda","name":"섯다","exe":"seotda_putting.exe","category":["hwatu"],"tags":["화투","패","끗"],
   "players":[2,5],"minutes":20,"age":"all","difficulty":["아마추어","프로","투어프로"],
   "cover":"cover.png","preview":"preview.png","version":"1.1.2","added":"2026-12-15","show":true}
- launcher/cover.png(600×800), preview.png(1920×1080): 화투 패(assets 에 있는 카드 그림)로 tools/make_cover.py 가 만들게.
- launcher/voice_start.mp3: "섯다 시작!" (ElevenLabs 키 없으면 건너뛰고 알려 줘).

[2. 처음 메뉴 ($StartMenu) — 쪽지가 있을 때만]
- LauncherLink.add_home_button 으로 "🏠  다른 게임 고르기" 큰 버튼을 시작 메뉴(인원·레벨 고르는 화면) 왼쪽 위에 붙여.
  설정 버튼과 안 겹치게. 터치 모니터용 큰 레이아웃에서도 화면 안에. 쪽지 없으면 지금과 똑같이.
- 처음 메뉴가 보이는 동안만 3분 세기: LauncherLink.watch_idle(self, func(): return start_menu.visible)
  (캐릭터 고르는 화면·홀 고르기 화면이 떠 있어도 처음 메뉴 안이니까 계속 세 줘. 만지면 0 부터.)
  3분이 되면 끄기. 게임 중에는 세지 않아.

[3. 축하 화면 (celebration, 한 판이 끝났을 때)]
- 쪽지가 있을 때만 터치 화면에 두 버튼: "↻  같은 게임 또 하기"(= 지금 restart_button 이 하는 일, show_start_menu) /
  "🏠  다른 게임 고르기"(= LauncherLink.quit_to_launcher).
  지금 있는 "다시 하기" 버튼(restart_button)을 쪽지가 있을 때 글자만 "↻  같은 게임 또 하기" 로 바꾸고 옆에 🏠 버튼을 하나 더 두는 방식이면 돼.
  축하 화면(celebration)보다 위 층에 있어서 눌려야 해. 키보드 R / M 은 그대로.
- 쪽지 없으면 지금과 똑같이.

[4. 끄는 순서]
- on_before_quit: ① 설정 저장 ② tracker.close(). 그다음 quit.
  (진행 중인 한 판의 기록이 저장되는 곳이 있으면 함께 확인)

[5. /export 와 game.json]
- 새 /export 로 VERSION 을 1.2.0 으로 올려서 D:\seotda_release 에 내보내 줘:
  exe + launcher/ 안 파일(game.json, cover.png, preview.png, voice_start.mp3), 기존 settings\ 는 그대로,
  game.json 의 version 은 1.2.0, check_game_json.py --strict 통과.
  (이 PC 에 이미 있는 D:\seotda_release\game.json 이 있으면 added 를 그대로 둬)

[6. 테스트]
- 기존 테스트 전체 + 새 테스트가 모두 통과 (python tools/run_tests.py).
- 새 테스트: 쪽지 없이는 🏠 버튼·추가 버튼이 없음, 있으면 보임(force_for_test), 3분 타이머는 처음 메뉴가 보일 때만.

끝나면 쉽게 설명하고, 직접 확인하는 법
(Godot Debug > Customize Run Instances 의 Launch Arguments 에 "-- --from-launcher" → ▶ → 처음 메뉴 🏠 → 눌러서 꺼지는지,
 한 판 끝낸 축하 화면의 두 버튼, 없이 ▶ 하면 예전 모양인지)을 알려 줘. 커밋(한국어)하고 push 해 줘.
```

## 끝났는지 확인 (직접)
1. `D:\seotda_release` 에 `seotda_putting.exe`, `game.json`, `cover.png`, `preview.png`, `settings\` 가 있어요.
2. `python tools/check_game_json.py D:/seotda_release --strict` (런처 저장소에서) 통과.
3. 런처에서 섯다 카드 → [▶ 시작] → 🏠 → 런처가 돌아와요. (이전 단계에서 창을 직접 닫던 것을 이제 버튼으로)

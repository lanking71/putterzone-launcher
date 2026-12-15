# 5-1. 하네스 golf-game-template 에 런처 규칙 넣기

- 폴더: `D:\무한테크프로젝트_1\Game\godori\golf-game-template`  (github.com/lanking71/golf-game-template)
- **가장 먼저** 해요. 볼링·다트·섯다는 여기서 만든 것을 복사해 가요.
- 읽을 문서: 런처 저장소 `D:\무한테크프로젝트_1\Game\launcher\docs\GAME_SIDE.md`, `docs\GAME_JSON.md`

## 지시서 (Claude Code 에 붙여 넣기)

```
이 하네스(golf-game-template)로 만드는 모든 게임이 런처 "퍼터존 게임 천국"에서 켜질 수 있게 해 줘.
설명은 초등학생도 알 수 있게 아주 쉬운 한국어로 해 줘.
먼저 읽어: D:\무한테크프로젝트_1\Game\launcher\docs\GAME_SIDE.md 와 docs\GAME_JSON.md (규칙은 거기 그대로).
런처는 게임을 `게임.exe -- --from-launcher` 로 켜고, 게임 프로세스가 끝나면 돌아와. 게임은 끄기만 하면 돼.
쪽지(--from-launcher)가 없으면 지금과 똑같이 동작해야 해.

[1. scripts/core/launcher_link.gd + scripts/core/launcher_idle.gd]  (GAME_SIDE.md 3번의 함수 이름·모양 그대로)
- LauncherLink (class_name, extends RefCounted): FLAG="--from-launcher", IDLE_SECONDS=180.0
  from_launcher(), force_for_test(mode), on_before_quit(action), quit_to_launcher(tree),
  add_home_button(parent, rect, text), watch_idle(host, menu_showing, seconds)
- add_home_button: 쪽지 없으면 null. 있으면 큰 터치 버튼(글자 크기 40 이상), 누르면 quit_to_launcher.
  버튼 소리는 core 의 버튼 소리 규칙을 따라 줘.
- quit_to_launcher: on_before_quit 으로 등록된 일을 등록 순서대로 하고(하나가 실패해도 다음 것은 계속),
  마지막에 tree.quit(). 두 번 눌러도 한 번만 하게 막아.
- LauncherIdle (Node): advance(delta, active, touched) -> bool 은 시간만 세는 순수 함수
  (active 가 false 면 0 으로 되돌림, touched 면 0 으로 되돌림, seconds 이상이면 true 를 한 번). 
  _process/_input 에서 이걸 불러 처음 메뉴가 보일 때만 세고, 시간이 되면 quit_to_launcher.
  터치·마우스 클릭·키·마우스 움직임을 "만졌다"로 봐.

[2. 볼트래커 끊기]
- scripts/core/golf_tracker_client.gd 에 close() 를 만들어: enabled=false 로 다시 접속을 막고 _tcp.disconnect_from_host().
- scripts/main.gd 에서 LauncherLink.on_before_quit(tracker.close) 로 등록하고,
  설정 저장(display 등 저장 안 된 것이 있으면)도 on_before_quit 으로 등록해.
  순서: 설정 저장 → 볼트래커 끊기 → quit.

[3. 예시 게임에 붙이기]
- 예시 게임은 처음 메뉴가 없으니, main.gd 의 터치 버튼 층에 add_home_button 을 한 번 불러서 쓰는 모양을 보여 줘.
  새 게임을 만드는 사람이 처음 메뉴·우승 화면에서 어떻게 붙이는지 README 와 CLAUDE.md 에 예제 코드로 적어.
  (우승 화면은 "↻  같은 게임 또 하기" = 처음 메뉴로 돌아가기 / "🏠  다른 게임 고르기" = 끄기 두 버튼)
- watch_idle 은 "처음 메뉴가 보일 때만" 세는 Callable 을 받아. 예시에서는 항상 true 를 돌려주는 자리표시로 두고 주석으로 설명해.

[4. launcher/ 폴더 (게임 저장소 안)]
- launcher/game.json 견본: id, name, exe, category, players 는 반드시, 그리고 version, added, cover, preview.
  값은 자리표시(예: "my_game", "내 게임")로 두고, 새 게임을 만들 때 채우라고 CLAUDE.md 에 적어.
- launcher/cover.png (600×800), launcher/preview.png (1920×1080): 기본 그림. 게임 이름이 큰 글씨로 들어가는 간단한 그림이면 돼.
  tools/make_cover.py 로 game.json 의 name 을 읽어 만들게 해(파이썬 기본 기능 + Pillow 가 있으면 Pillow). 폰트는 Windows 의 맑은 고딕(malgun.ttf).
- launcher/voice_start.mp3 : tools/make_voices.py 에 "<게임 이름> 시작!" 한 줄을 launcher/voice_start.mp3 로 만드는 부분을 넣어.
  ElevenLabs 키(.env)가 없으면 건너뛰고 "키가 없어서 건너뜀"이라고만 알려 줘. (.env 는 git 에 올리지 마)
- tools/check_game_json.py : D:\무한테크프로젝트_1\Game\launcher\tools\check_game_json.py 를 그대로 복사.
  (tools/ 의 .gdignore 는 지우지 마)

[5. /export 명령 고치기 (.claude/commands/export.md)]
기존 순서(테스트 → VERSION 올림 → git archive → export → settings 건드리지 않음 → 켜 보기)에 더해:
- 내보낸 폴더를 <id>_release 로 둬 (예: D:\seotda_release). id 는 launcher/game.json 의 id.
- exe 옆에 launcher/ 안 파일(game.json, cover.png, preview.png, voice_start.mp3)을 복사.
  단 settings\ 폴더는 절대 지우거나 덮어쓰지 않아.
- 복사한 game.json 의 version 을 GameVersion.VERSION 으로, exe 를 실제 exe 이름으로 바꿔 써.
  added 는 release 폴더에 이미 game.json 이 있으면 그 값을 그대로 두고, 없으면 오늘 날짜.
- 마지막에 `python tools/check_game_json.py <id>_release --strict` 를 돌려서 통과해야 끝.
- 끝나면 "카드 그림이 기본이에요" 같은 경고가 있었는지 알려 줘.

[6. 테스트 (tests/test_launcher_link.gd, python tools/run_tests.py 에 자동으로 들어감)]
- 쪽지 없을 때: add_home_button 이 null, watch_idle 이 시간을 세지 않음 (force_for_test(0))
- 쪽지 있을 때: add_home_button 이 Button 을 만들고 parent 에 붙음 (force_for_test(1)), 글자가 "다른 게임 고르기" 를 포함
- LauncherIdle.advance: 179초는 false, 180초에 true 한 번만, active=false 면 0 으로 돌아감, touched 면 0 으로 돌아감
- quit_to_launcher 의 순서: on_before_quit 을 3개 등록(하나는 일부러 실패) → 등록 순서대로 불리고 그다음에 quit
  (tree.quit 은 진짜로 부르지 말고 시험에서는 바꿔 끼울 수 있게 해: 예) static var quit_action: Callable)
- tests 에서 launcher/game.json 견본이 check_game_json.py 규칙의 "꼭 필요한 칸"을 모두 가졌는지 검사.

[7. 문서]
- README.md, CLAUDE.md 에 "새 게임은 launcher/game.json 부터 채운다(id 는 한 번 정하면 절대 안 바꾼다), 처음 메뉴·우승 화면에 LauncherLink 를 붙인다" 를 적어.
- CLAUDE.md 폴더 지도에 launcher/ 와 launcher_link.gd, launcher_idle.gd 를 추가.

끝나면 무엇을 했는지, 내가 직접 확인하는 방법
(Godot Debug > Customize Run Instances 에서 Launch Arguments 에 "-- --from-launcher" 넣고 ▶ → 🏠 버튼이 보이는지,
 넣지 않고 ▶ 하면 안 보이는지)을 쉽게 알려 줘.
python tools/run_tests.py 가 모두 통과해야 해. 커밋(한국어)하고 push 해 줘.
```

## 하네스가 끝났는지 확인 (직접)

1. 테스트 통과 (`python tools/run_tests.py`)
2. `launcher/` 안에 `game.json`, `cover.png`, `preview.png` 가 있어요.
3. `scripts/core/launcher_link.gd`, `launcher_idle.gd`, `tools/check_game_json.py` 가 있어요.
4. `Launch Arguments` 에 `-- --from-launcher` 를 넣고 ▶ → 🏠 버튼. 넣지 않으면 버튼 없음.

## (선택) 새 게임 스킬 체크리스트

`godot-golf-tracker-game` 스킬(`/new-game`)에 "game.json 의 id·분류·인원을 정했나?" 질문을 넣고 싶으면,
스킬의 `SKILL.md` 에 질문 한 줄을 더해요. 이 스킬은 Claude 플러그인 폴더에 있어서(동기화되는 복사본) **원본 플러그인 저장소에서 고쳐야** 안 사라져요.
원본 위치를 모르면 이 항목은 건너뛰어요. 하네스의 CLAUDE.md 에 같은 문장이 있으니 당장은 충분해요.

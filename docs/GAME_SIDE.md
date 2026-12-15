# 게임 쪽 약속 (런처 ↔ 게임)

런처 기획서 `PLAN.md` 13번을 자세히 쓴 문서예요. 하네스(golf-game-template)와 모든 게임이 **똑같이** 지켜요.
각 저장소에 넣을 지시서는 `docs/instructions/` 에 따로 있어요.

## 1. 런처가 게임을 켜는 방법

```
게임.exe -- --from-launcher
```

- Godot 에서는 `OS.get_cmdline_user_args()` 에 `"--from-launcher"` 가 들어 있어요. 이것이 **쪽지**예요.
- 개발용 가짜 게임(`run.cmd`)은 `cmd.exe /c` 로 켜요. 진짜 게임은 exe 를 바로 켜요.
- 런처는 게임이 켜져 있는 동안 창을 숨기고 0.5초마다 확인해요. **게임 프로세스가 끝나면** 런처가 돌아와요.
  그래서 게임은 "다른 게임 고르기"를 누르면 **스스로 꺼지면** 돼요 (런처를 부를 필요 없음).
- 런처는 게임이 3초 안에 꺼지면 "게임이 바로 꺼졌어요. 파일을 확인해 주세요"를 보여 주고, 종료 코드를 기록 파일에 적어요.
  (정상으로 끝날 때는 종료 코드 0)

## 2. 게임이 지킬 규칙 (모든 게임 같음)

쪽지가 **있을 때만** 아래가 생겨요. 쪽지 없이 혼자 켜면 **지금과 똑같아야 해요.**

| 어디 | 무엇 |
|---|---|
| 처음 메뉴 (인원·캐릭터·레벨 고르는 화면) | 큰 버튼 **"🏠  다른 게임 고르기"** → 누르면 끄기. 터치로 누르기 쉬운 크기(높이 100 이상) |
| 우승(축하) 화면 | 버튼 두 개: **"↻  같은 게임 또 하기"** (처음 메뉴로 돌아가 다시 시작) / **"🏠  다른 게임 고르기"** (끄기) |
| 처음 메뉴에서 **3분 동안 아무도 안 만지면** | 저절로 끄기. 게임을 하는 중에는 세지 않아요 (공 치는 동안 조용할 수 있어요) |
| 끄는 순서 | ① 설정 저장 → ② 볼트래커 연결 끊기 → ③ `get_tree().quit()`. 다음 게임이 볼트래커(TCP 9000)에 바로 붙게 하려고요 |

- "그만두기"(게임 중 처음 메뉴로 돌아가기)는 그대로예요. 끄는 버튼이 아니에요.
- 게임이 **켜지는 동안** 이미 볼트래커에 연결하는 것은 게임의 일이에요. (런처는 연결하지 않아요)

## 3. 하네스 `launcher_link.gd` 가 주는 도구

게임이 쓰기 쉽게 하네스의 `scripts/core/launcher_link.gd` 와 `launcher_idle.gd` 에 모아 둬요. (섯다는 `scripts/`)

```gdscript
LauncherLink.from_launcher() -> bool                  # 쪽지가 있나
LauncherLink.on_before_quit(action: Callable)         # 끄기 전에 할 일 등록 (설정 저장, 볼트래커 끊기)
LauncherLink.quit_to_launcher(tree: SceneTree)        # 등록한 일을 차례로 하고 tree.quit()
LauncherLink.add_home_button(parent: Control, rect: Rect2, text := "🏠  다른 게임 고르기") -> Button
                                                      # 쪽지가 없으면 아무것도 안 만들고 null
LauncherLink.watch_idle(host: Node, menu_showing: Callable, seconds := 180.0) -> LauncherIdle
                                                      # 처음 메뉴가 보일 때만 세요. 터치·키·마우스가 있으면 0 부터 다시
LauncherLink.force_for_test(mode: int)                # 시험용: -1 자동 / 0 쪽지 없음 / 1 쪽지 있음
LauncherIdle.advance(delta: float, active: bool, touched: bool) -> bool   # 시간만 세는 순수 함수 (시험하기 쉬움)
```

## 4. 게임 폴더 (내보내기 결과 = 현장에 넣는 것)

```
<id>_release\
├── <id>_putting.exe        ← game.json 의 exe 와 같은 이름
├── game.json               ← 이 게임의 정보 (docs/GAME_JSON.md)
├── cover.png               ← 카드 그림 600×800
├── preview.png             ← 큰 모니터 소개 그림 1920×1080 (없어도 됨)
├── voice_start.mp3         ← "볼링 시작!" (없어도 됨, 단계 6에서 런처가 읽어요)
└── settings\               ← 게임 설정. 절대 지우거나 덮어쓰지 않아요
```

- 소스 저장소에는 `launcher/` 폴더(`game.json`, `cover.png`, `preview.png`, `voice_start.mp3`)로 두고,
  `/export` 가 exe 와 **같이** `<id>_release\` 에 복사해요.
- 새 버전으로 바꿀 때는 **exe 와 이 파일들만** 덮어써요. `settings\` 는 건드리지 않아요.
- `game.json` 의 `version` 은 `GameVersion.VERSION` 과 같게 `/export` 가 자동으로 채워요. `added` 는 처음 만든 날로 두고 바꾸지 않아요 (NEW 딱지 30일 기준).
- `id` 는 **한 번 정하면 절대 안 바꿔요.** (인기 순위·최근 기록이 이 이름으로 세어져요)

## 5. 검사

```
python tools/check_game_json.py D:/bowling_release            # 런처에서 보일지 검사 (오류는 실패)
python tools/check_game_json.py D:/bowling_release --strict   # 경고도 실패로 (export 할 때)
```

이 파일은 런처 저장소 `tools/check_game_json.py` 를 각 게임 저장소의 `tools/` 에 **그대로 복사**해서 써요.
런처 `scripts/game_info.gd` 와 같은 규칙이고, 런처 쪽 테스트(`tests/test_check_game_json.py`)가 지켜 줘요.

## 6. 직접 확인하는 법

1. **게임만 따로**: Godot 위쪽 메뉴 Debug > Customize Run Instances 에서 "Enable Multiple Instances" 를 켜고
   Launch Arguments 에 `-- --from-launcher` 를 넣고 ▶. → 처음 메뉴에 🏠 버튼이 보여야 해요. (쪽지 없이 켜면 안 보여야 해요)
2. **런처와 같이**: 런처 `settings/dev_games.cfg` 의 `paths` 에 `D:/<id>_release` 를 적고 런처 ▶ →
   카드 → [▶ 시작] → 게임이 켜지고 런처가 숨어요 → 게임의 🏠 → 런처가 다시 나타나요.
3. 처음 메뉴에서 3분(시험할 때는 `LauncherLink.IDLE_SECONDS` 를 잠깐 10으로) 두면 저절로 런처로 돌아와요.

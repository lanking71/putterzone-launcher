# CLAUDE.md — 퍼터존 게임 천국 (런처)

기획서는 `docs/PLAN.md` 예요. 먼저 읽어요.

## 규칙
- 설명은 **쉬운 한국어**(초등학생도 알 수 있게)로 해요. 주석도 쉬운 한국어.
- 코드를 고치면 테스트를 돌려요:
  `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_launcher.gd`
- 런처는 **볼트래커(TCP 9000)에 절대 연결하지 않아요.** (게임이 연결해요)
- **게임 이름을 코드에 적지 않아요.** 게임 정보는 각 게임의 `game.json` 으로만 읽어요.
- `.env`(ElevenLabs 키)는 git에 올리지 않아요. (`.gitignore`)
- 커밋 메시지는 한국어로 써요.
- 설정은 exe 옆 `settings/launcher.cfg` (에디터에서는 `user://`). `SettingsStore` 로만 읽고 써요.

## 키
- F2 화면 설정 / F10 3초 꾹 = 끄기 / F11 시험 모드 ↔ 실전 모드

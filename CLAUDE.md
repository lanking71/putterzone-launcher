# CLAUDE.md — 퍼트존 퍼팅 천국 (런처)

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

## 현장 묶음
- 런처는 exe 로 켜면 **exe 옆 `games\` 폴더만** 읽어요. (`dev_games.cfg` 는 에디터에서만. 에디터에서 그것도 없으면 프로젝트 폴더의 `games\`)
- 묶음 만들기: `/bundle` 또는 `python tools/make_bundle.py` → `D:\putting_games\` + `D:\putting_games_YYYYMMDD.zip`
- 게임 목록은 코드에 없어요. `D:\*_release` 중 `game.json` 이 있는 폴더를 자동으로 찾아요. 새 게임은 그 게임에서 `/export` 한 뒤 `/bundle` 만 다시 돌려요.
- 게임 폴더의 `settings\` 는 묶음에 넣지도, 덮어쓰지도 않아요. 현장 설치 안내: `docs/설치방법.txt`

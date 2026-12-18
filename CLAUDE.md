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

## 모니터 (현장은 4개)
- "0번 모니터 = 주 모니터" 라고 믿지 않아요. 항상 `DisplayServer.get_primary_screen()` 을 써요. 시험 모드 작은 창 3개는 주 모니터 안에, F2·끄기 창은 마우스가 있는 모니터 가운데에 (작업 영역 90% 안).
- 모니터가 4개면 주 모니터(직원용)는 비우고 매트·2번·3번이 나머지 3개를 나눠 써요. F2 "🔢 모니터 번호 보기" 로 번호를 확인해요. 2초마다 모니터 개수를 보고, 시작할 때 로그에 모니터마다 한 줄 적어요.

## 현장 묶음
- 런처는 exe 로 켜면 **exe 옆 `games\` 폴더만** 읽어요. (`dev_games.cfg` 는 에디터에서만. 에디터에서 그것도 없으면 프로젝트 폴더의 `games\`)
- 묶음 만들기: `/bundle` 또는 `python tools/make_bundle.py` → `D:\putting_games\` + `D:\putting_games_YYYYMMDD.zip`
- 게임 목록은 코드에 없어요. `D:\*_release` 중 `game.json` 이 있는 폴더를 자동으로 찾아요. 새 게임은 그 게임에서 `/export` 한 뒤 `/bundle` 만 다시 돌려요.
- 게임 폴더의 `settings\` 는 묶음에 넣지도, 덮어쓰지도 않아요. 현장 설치 안내: `docs/설치방법.txt`

## 화려한 연출과 소리
- 3번 터치 화면·2번 모니터 소개의 움직임은 `Fx`(scripts/fx.gd) 한 곳에서 켜고 꺼요. F2 에서 연출 보통/화려하게/끄기, 배경 음악 켜기/끄기.
- 소리는 `assets/sfx/*.mp3` (tap, tab, page, fanfare, welcome, music). 다시 만들려면 `.env` 에 ElevenLabs 키를 넣고
  `python tools/make_launcher_audio.py all` (후보 3개씩 만들고 숫자로 재서 알아서 골라요. 후보는 `audio_candidates/`, git 에 안 올려요).
- 카드를 누르면 게임 폴더의 `voice_start.mp3` 를 들려줘요 (없으면 조용히).
- 1번 매트는 볼링·다트 매트처럼 로고를 그림 파일 방향 그대로 그리고, F2 "매트 180도 돌리기"를 켜면 180도 돌아요. (현장 확인 후 기본값을 한 번 뒤집었어요)


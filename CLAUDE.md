# CLAUDE.md — 퍼팅 월드 네트워크 (런처)

기획서는 `docs/PLAN.md` 예요. 먼저 읽어요.

## 규칙
- 설명은 **쉬운 한국어**(초등학생도 알 수 있게)로 해요. 주석도 쉬운 한국어.
- 코드를 고치면 테스트를 돌려요:
  `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_launcher.gd`
- C 보정 중에만 로컬 볼트래커(기본 TCP 9000, 임시 시험은 [tracker] port)에 연결해요. 자동·수동 캘리브레이션은 2.8 이상에서만 보여요. 저장은 END.saved가 참일 때만 완료로 안내해요. C 화면을 닫으면 진행 중인 보정을 취소하고 접속을 닫아요.
- **게임 이름을 코드에 적지 않아요.** 게임 정보는 각 게임의 `game.json` 으로만 읽어요.
- `.env`(ElevenLabs 키)는 git에 올리지 않아요. (`.gitignore`)
- 커밋 메시지는 한국어로 써요.
- 설정은 exe 옆 `settings/launcher.cfg` (에디터에서는 `user://`). `SettingsStore` 로만 읽고 써요.

## 제목·순서·영어 이름
- 런처 이름은 `ScreenViews.TITLE`("퍼팅 월드 네트워크") / `TITLE_EN`("Putting World Network") 한 곳에만 있어요. 맨 아래 글씨는 `ScreenViews.FOOTER`. 다른 곳에 직접 쓰지 않아요 (시험이 지켜 봐요). 회사 이름(퍼트존 로고·"(주)퍼트존")과 exe 이름(퍼트존퍼팅천국.exe)은 그대로예요.
- 게임 순서: `settings/launcher.cfg [launcher] game_order` (game.json 의 id 목록). 목록에 없는 게임은 뒤에 가나다순. 설정이 없을 때는 `assets/data/default_game_order.json` (데이터 파일이라 코드에 게임 이름이 없어요). F2 "↕ 게임 순서 바꾸기"로 바꿔요. ⭐추천·🔥인기·🕘최근 탭은 자기 규칙대로예요.
- game.json 의 `name_en`(영어 이름)은 없어도 돼요. 카드·2번 모니터 소개에 이름 아래 작게 나와요. 인원은 "1-4인" / "2인".

- 글꼴(assets/fonts/, 라이선스 OFL-*.txt 같이): 큰 한글 제목 = Black Han Sans(`ScreenViews.title_font()`), 굵은 글씨 = Pretendard ExtraBold(`bold_font()`), 나머지 = Pretendard SemiBold(`body_font()`, 프로젝트 기본 글꼴). 가짜 굵게(embolden)와 6보다 두꺼운 글자 테두리는 쓰지 않아요 (글자가 뭉개져요).

## 키
- F2 화면 설정 / F10 3초 꾹 = 끄기 / F11 시험 모드 ↔ 실전 모드 / C 매트 맞추기 (3번 창에서도 가능, 숫자 1~4로 점 선택, 방향키 1픽셀, Shift+방향키 10픽셀, Enter/C 저장, Esc 취소, A 자동 정렬, Z 되돌리기, T 180도 돌리기)

- 터치 모니터에는 키보드가 없어서 **3번 화면 왼쪽 위 퍼트존 로고를 3초 꾹** 누르면 관리자 메뉴(`admin_panel.gd`)가 열려요: 시험/실전 모드(F11), 화면 다시 맞추기, 화면 설정(F2), 매트 맞추기(C), 닫기. 손님이 실수로 못 열게 숨겨 둔 문이에요.
- 게임이 끝나면 `_restore_windows()`: 최소화한 2번 화면을 먼저 보통 창으로 풀고 → 두 장면 뒤 자리 잡기 → 1.5초 뒤 `layout_problem()` 으로 다시 보고 틀렸으면 한 번 더 (로그 "창 다시 놓기").

## 매트 맞추기(C)는 모든 게임 공용
- 런처에서 C (또는 F2 "🎯 매트 맞추기") → 1번 매트에 빨간 점 4개 + 출발 원, 3번 창에 같은 보정판이 나와요. 키보드나 화면 버튼으로 조절할 수 있고, 1번 창에서 마우스로 끌어도 돼요. 저장하면 묶음 폴더 `settings\mat_shared.cfg` 의 `[mat]` 칸에 써져서 모든 게임이 그 값을 써요. Esc로 취소하면 편집 전 모습으로 돌아가요.
- 게임 부품 `mat_mapping.gd`·`mat_calibration.gd`·`shared_mat.gd` 를 템플릿(`golf-game-template/scripts/core`)에서 **그대로** 가져왔어요. 고칠 때는 템플릿 먼저. 런처 쪽 붙이기는 `launcher_mat_calib.gd` (공용 파일 자리 = 런처 exe 옆 `settings\`, `SharedMat.override_dir`).
- 볼트래커 연결이 없어도 모서리를 맞출 수 있어요. 매트 180도는 공용 파일의 돌림 값으로 그려요 (모서리와 짝). 공용 값이 없으면 런처 F2 값.

## 모니터 (현장은 4개)
- "0번 모니터 = 주 모니터" 라고 믿지 않아요. 항상 `DisplayServer.get_primary_screen()` 을 써요. 시험 모드 작은 창 3개는 주 모니터 안에, F2·끄기 창은 마우스가 있는 모니터 가운데에 (작업 영역 90% 안).
- 모니터가 4개면 주 모니터(직원용)는 비우고 매트·2번·3번이 나머지 3개를 나눠 써요. F2 "🔢 모니터 번호 보기" 로 번호를 확인해요. 2초마다 모니터 개수를 보고, 시작할 때 로그에 모니터마다 한 줄 적어요.
- **화면 설정은 게임들과 같이 써요**: 묶음 폴더 `settings\mat_shared.cfg` 의 `[screens]` 칸 (`scripts/shared_screens.gd`, 키는 게임의 `DisplaySettings.SHARED_KEYS` 와 같아요). 런처가 켤 때 읽고, F2 저장 때 써요. `[mat]`(C 매트 맞춤)은 절대 안 건드려요. F2 "화면 설정 모든 게임 같이 쓰기"(`[display] use_shared_screens`, 기본 켬)로 끄고 켜요. 시험 모드·연출·매트 180도는 런처 것만. 로그에 `[화면] 공용=…` 한 줄.
- 창을 모니터에 놓을 때는 게임과 똑같이 `current_screen` + 전체화면 (`main.gd _fullscreen`). 자리·크기를 직접 넣지 않아요 (배율이 섞인 여러 모니터에서 옆 모니터로 밀려요). 어느 모니터에 떴는지 로그에 남겨요.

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
- 1번 매트는 C 에서 맞춘 매트 가운데에 로고(매트 세로의 45%), 출발 원에 회사 이름(매트 세로의 50%)을 그려요. 둘 다 출발 원 쪽에서 공을 치는 사람이 똑바로 읽는 방향이에요. 화면 돌림도 C 공용 값을 쓰고, 공용 값이 없으면 F2 "매트 180도 돌리기" 값을 써요.


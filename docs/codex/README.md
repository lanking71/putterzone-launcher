# 퍼팅 게임 프로젝트: Codex 이어받기 문서 (2026-12-22 기준)

Codex는 일을 시작하기 전에 이 파일을 먼저 읽는다. 로컬 보조 지침과 `plans/`는 해당 파일이 있는 작업 환경에서 참고한다. 공통 작업 기준과 적용 현황은 아래의 템플릿 원본에서 확인한다.
이 문서는 대화 기록과 메모로 정리했다. **코드와 다르면 코드가 맞다.** 버전과 경로는 작업 전에 직접 확인한다.

## 1. 사용자와 일하는 규칙
- 모든 게임의 공통 하네스·스킬·템플릿은 `D:\game\golf-game-template`에서 관리하고 업데이트한다. 게임별 채팅에서도 공통 기능을 계획할 때 이 원본을 먼저 확인한다.
- 기존 게임 수정과 신규 개발을 시작할 때 `D:\game\golf-game-template\.agents\skills\putting-game-guide\SKILL.md`를 읽는다. 같은 원본의 `docs/GAME_GUIDE_ROLLOUT.md`에서 바둑이 첫 사례와 여섯 게임의 UI·음성·캐릭터 확인 결과를 이어간다. 공통 스킬·적용 현황은 템플릿 커밋 `b1670f3`에 등록했다.
- 사용자는 초보 프로그래머다. 초등학생도 알 수 있는 쉬운 한국어로 설명한다.
- 계획·분석·작업 지침서 작성은 데스크톱 앱에서 하고, 코드 수정·시험·내보내기·Git 커밋/Push는 VS Code의 Codex CLI에서 실행한다. 작업 후 앱으로 결과를 전달한다.
- 모든 게임 인원은 1~4인. 틱택토(빙고)만 1~2인.
- 모든 게임에 [규칙 보기]가 꼭 있어야 한다.
- 상호는 "퍼트존"(퍼터존 아님). 매트(프로젝터) 로고는 흰색만 쓴다.
- `.env`(ElevenLabs 키)는 절대 커밋하지 않는다.
- Godot 때문에 `project.godot` 만 저절로 바뀌었으면 커밋하지 말고 되돌린다. 내가 일부러 바꾼 것까지 되돌리지 않게 먼저 `git diff` 를 본다.

## 2. 무엇을 만드나
Godot 4.x 2D 퍼팅 게임 6개와 게임을 고르는 런처. 볼트래커(golf_tracker)가 공 위치를 TCP 9000 으로 알려 준다.
- 1번 화면: 매트를 비추는 프로젝터 / 2번 화면: 점수와 연출 모니터 / 3번 화면: 터치 메뉴
- 볼트래커 코드는 게임 저장소와 따로 있다.

## 3. 저장소 (GitHub 사용자 lanking71)
실제 Git 저장소 루트를 아래 표에 적는다. 예전 `D:\무한테크프로젝트_1\Game\...` 에 옛 사본이 있을 수 있으므로 작업 전에 `git rev-parse --show-toplevel`, `git remote -v`, `git status` 를 먼저 확인한다.

2026-12-22 공통 지침 커밋 작업 기준 로컬 경로, 소스 버전 및 HEAD를 확인한 표다. 변경이 계속 진행되므로 작업 때마다 실제 상태와 원격을 다시 확인한다.

| 게임 | 저장소 | 실제 로컬 Git 루트 | 내보내는 폴더 | 코드 버전 / 로컬 HEAD |
|---|---|---|---|---|
| 틱택토 (빙고 5×5 모드 포함) | bingo | D:\game\bingo | D:\bingo_release | 2.2.4 / 62aee90 |
| 다트 | darts | D:\game\darts | D:\darts_release | 1.4.0 / deb0512 |
| 바둑이 | badugi | D:\game\badugi | D:\badugi_release | 1.1.4 / a4ac831 |
| 볼링 | bowling | D:\game\Bowling\bowling | D:\bowling_release | 1.3.2 / 2fb8c5f |
| 섯다 | godori | D:\game\godori\godori | D:\seotda_release | 1.4.1 / 8fabdfb |
| 포켓볼 (8볼) | pocketball9 | D:\game\pocketball-9 | D:\pocketball9_release | 1.1.1 / a225d2e |
| 런처 | putterzone-launcher | D:\game\launcher | launcher\export | 850e8af |
| 새 게임 틀 | golf-game-template | D:\game\golf-game-template | 없음 | 0.1.0 / b1670f3 |

- 바둑이와 볼링의 소스 `launcher/game.json`과 현재 release의 버전은 각각 1.1.4와 1.3.2로 일치한다. 새 게임이나 다음 배포도 `scripts/core/game_version.gd`와 `launcher/game.json`을 맞춘다.
- `D:\game\samok`은 이전 삼목 저장소(4c522c8), `D:\game\godori\golf-game-template`은 별도의 오래된 템플릿 복사본(99372b0)이다. 이번 관리 대상 8개에서 제외한다. 두 폴더를 삭제하거나 수정하지 않는다.

### 작업 시작 전 발견한 기존 변경(보존)

| 저장소 | 변경 사항 |
|---|---|
| bingo | 최초 확인 시 `launcher/game.json`, `scripts/core/game_version.gd`, `tests/test_board_side.gd` 미커밋. 작업 중 별도 작업에서 62aee90으로 커밋 및 로컬 origin/main 참조 갱신됨. 마지막 확인 시 이번 AGENTS.md 외 변경 없음. |
| darts | `project.godot` |
| badugi | `docs/MONITOR_HOTFIX_지시서.md`, `scripts/core/screen_watch.gd`, `scripts/core/screen_watch.gd.uid` (미등록) |
| launcher | `docs/codex/` 전체 미등록 상태(기존 README, NEXT 및 plans 포함) |
| golf-game-template | `assets/sounds/candidates/`, `docs/instructions/` (미등록) |
| bowling, godori, pocketball9 | 기존 변경 없음 |

`git add .`, `git add -A`, `git reset --hard`, `git clean` 등으로 다른 작업을 섞거나 지우지 않는다. 기존 변경과 이번에 만든 문서를 따로 구분한다. 작업에서 지정한 파일만 개별 스테이징하고 커밋할 파일 목록을 확인한다. 이번 공통 지침 등록에서 런처는 `docs/codex/README.md` 한 파일만 올린다. 다른 로컬 작업 지침·미리보기·`plans/`와 진행 중인 키보드 보정 코드는 해당 작업에서 관리한다.

- 틱택토의 id 와 폴더는 `bingo`. 삼목(samok)은 빙고로 바뀌었고 묶음에서 뺀다(`tools/bundle_exclude.json`).
- 런처 이름 "퍼팅 월드 네트워크 / Putting World Network", 아래 글씨 "Design & Building © 2026 PUTTZONE", exe 이름 `퍼트존퍼팅천국.exe`.

## 4. 시험과 내보내기

### 모든 게임의 수정 완료 후 배포 순서

공통 기능을 적용한 게임은 템플릿의 `D:\game\golf-game-template\docs\SHARED_CALIBRATION_ROLLOUT.md`에서 게임별 적용 현황과 완료 보고 양식을 확인한다.

게임을 수정한 VS Code Codex CLI가 같은 작업에서 아래 순서를 마친다. 공통 내보내기 지침은 `D:\game\golf-game-template\.claude\commands\export.md`에 있다. 최종 배포 폴더는 항상 `D:\<id>_release`이며 id는 해당 게임의 `launcher/game.json`에서 읽는다.

1. 해당 게임의 전체 자동 시험을 실행한다. 실패 항목은 수정하고 다시 시험한다.
2. 통과하면 게임의 패치 버전을 한 번 올리고 소스의 `launcher/game.json` 버전도 맞춘다. 빌드를 다시 시도할 때는 같은 버전을 쓴다.
3. 이번 수정, 필요한 리소스와 버전 변경이 모두 포함된 소스로 Windows 릴리스 exe를 만든다. 최종 커밋 전에 빌드하므로 이전 `HEAD`만 내보내면 변경이 빠진다. 이번 배포 파일만 선별해 Git 스테이징 영역에 올린 뒤 그 내용으로 깨끗한 임시 빌드 폴더를 만들 수 있다.
4. 새 exe, 런처용 `game.json`, `cover.png`, `preview.png`, `voice_start.mp3`를 확인하고 실행에 필요한 동반 파일도 포함한다. 기존 `game.json`의 `added` 날짜를 보존하고 exe 이름과 새 버전을 확인한다. 시험 실행은 별도 임시 폴더에서 진행한다.
5. 검증된 파일만 각 게임의 배포 폴더에 복사한다. 기존 `settings` 폴더에는 어떤 파일도 생성·수정·삭제하지 않는다. 배포 폴더 전체를 교체하거나 동기화로 비우지 않는다. 해당 게임의 `tools/check_game_json.py`로 배포 폴더를 엄격 모드(`--strict`)에서 검사하고, 실제 배포 exe가 검증한 파일과 같은지 확인한다.
6. 검증한 소스와 리소스, 버전 변경을 커밋하고 현재 작업 브랜치의 원격 브랜치로 일반 push한다. 완료 보고에는 전체 시험 결과, 최종 exe의 절대 경로, 실제 수정 일시(한국시간), 확인한 게임 버전, 커밋 번호와 push 결과를 적는다.
- Godot: `D:\Godot\Godot_v4.7.2-stable_win64_console.exe` (환경 변수 `GODOT` 에 넣는다)
- 게임 시험: `python tools/run_tests.py`
- 런처 시험: `<Godot> --headless --path . -s res://tests/test_launcher.gd` → "실패 0"
- 전체 묶음: 런처 폴더에서 `python tools/make_bundle.py`를 실행한다. 기본 입력은 `D:\*_release`이며 각 폴더의 `game.json`에 적힌 ID로 `D:\putting_games\games\<id>\`를 구성하고 날짜가 붙은 ZIP을 만든다. `tools/bundle_exclude.json`의 제외 목록을 적용하며, 포함되는 게임의 기존 `settings`와 공용 `mat_shared.cfg`를 보존하고 ZIP에서도 제외한다. 각 게임의 최종 exe와 런처용 파일은 항상 `D:\<id>_release`에 먼저 내보낸다.
- 예전 문서의 `/test`, `/export`, `/bundle` 은 Claude CLI용 명령이다. Codex는 `.claude/` 안의 명령 파일을 읽고 같은 일을 직접 한다.

## 5. 현장 PC에 넣기 (`D:\putting_games`)
- 이미 설치된 게임의 내용만 갱신할 때는 게임을 종료하고 `D:\<id>_release`의 같은 이름 exe 하나를 `D:\putting_games\games\<id>\`에 덮어쓴다. 예: `D:\badugi_release\badugi_putting.exe` → `D:\putting_games\games\badugi\badugi_putting.exe`. 게임 안의 버전 표시는 새 exe를 따르고, 런처가 읽는 버전·표지·시작 음성은 전체 묶음을 갱신할 때 반영된다. 새 게임의 첫 설치와 런처용 정보 변경은 해당 release 폴더로 전체 묶음을 만든다.
- 런처만 고침: `퍼트존퍼팅천국.exe` 하나만 덮어쓰기.
- 여러 개 고침: 새 묶음 ZIP.
- **`settings` 폴더는 절대 덮어쓰거나 지우지 않는다.** `settings\mat_shared.cfg` 에 모든 게임이 같이 쓰는 매트 맞춤(C) 값이 있다.
- F2 의 "그림 전체"를 끄면 공용 C 값이 기본값으로 바뀐 적이 있다(.bak 있음).
- 끄기: 런처에서 F10 3초. 관리자 메뉴: 로고 3초 꾹.

## 6. 화면을 그릴 때 꼭 지킬 것
- 매트 그림은 mm 로 계산하고 `mapping.mm_to_pixel` 로 바꾼다. 화면 픽셀 가운데를 기준으로 삼지 않는다.
- 판, 패, 칸은 **출발 원 반대쪽 절반**에만 놓는다. 퍼팅하는 자리에 그리지 않는다.
- 글자는 출발 원에 선 사람이 바로 읽는 방향으로 그린다.
- 현장은 C 모서리로 180도를 맞춘 상태다(1번 점이 그림의 오른쪽 아래). 돌림을 두 번 적용하지 않는다.

## 7. 오늘(12-22)까지 된 일
- 공통 UI·음성·캐릭터 작업 스킬과 내보내기 기준을 템플릿 `b1670f3`에 커밋·push했다. 커밋 전 전체 시험 14개 통과. `docs/GAME_GUIDE_ROLLOUT.md`에서 여섯 게임의 작업 현황을 확인한다.
- 바둑이 1.1.4(`a4ac831`)에서 가로 진행 화면을 반영했다. 배포 game.json의 1.1.4와 가로 화면 캡처를 로컬에서 확인했다. 공통 스킬의 첫 사례로 화면·음성·캐릭터를 이어서 검토한다.
- 런처 키보드 매트 보정(`850e8af`, 2026-12-22): 3번 창에서 C → 2 → 오른쪽 → Enter로 투영점 하나를 정확히 1픽셀 옮겨 공용 저장 한 번 완료. 런처 자동 검사 405개와 Python 시험 13개 통과. 임시 묶음에서 바둑이 1.1.4(`a4ac831`)와 볼링 1.3.2(`2fb8c5f`)가 같은 네 모서리·180도 방향·출발 원을 실제 화면에 적용했어요. 볼링 정상 종료 때 `[screens]`는 갱신됐지만 `[mat]`은 그대로였어요. 최종 exe에서 F2 진입·Esc 취소·설정과 백업 불변도 확인했어요. 현장 장비는 아직 확인하지 않았고, 운영 중인 묶음은 건드리지 않았어요. 자료: `export/keyboard_mat_trial_bed4d326/verification_report.md`.
- 공통 키보드 매트 보정 이식 완료(템플릿 `d3e2704`, 시험 격리 `b3100e9`, 전체 14개 통과). 볼링 `2fb8c5f` 1.3.2 배포·push 완료, 전체 16개 및 실제 키 입력·TCP 보정 검사 124개 통과. D:\bowling_release\bowling_putting.exe 수정 시각 2026-12-22 17:07:29, settings 파일 3개 보존. 실제 장비 확인 대기. 상세 기록은 템플릿 docs/SHARED_CALIBRATION_ROLLOUT.md.
- 바둑이 1.1.2(`5eb0ea7`)에서 교환·족보 음성을 배포했고, 1.1.3(`d1c0a2e`)에서 제어 모니터 키보드 보정을 배포했다. 1.1.3 배포 폴더의 game.json과 exe 수정 일시(한국시간 2026-12-22 16:19:27)를 확인했다. CLI 보고에 따르면 전체 시험 24개와 보정 검사 118개 통과, 설정 파일 6개 보존, GitHub push 완료. 현장 프로젝터 투영 위치와 볼트래커 판정 대조는 남아 있다.
- 12-22 바둑이 1차 수정(1.1.1 / 7df5649 기준 미커밋 소스). 매트 뒷면을 진행 모니터와 통일하고, 20장 공개 후 퍼팅·교체 중에도 앞면을 표시한다. 홀 결과에서 실제 족보 이름을 읽는다. 자동 시험 22개 통과, 렌더링 캡처와 재생 로그 확인. 현장용 exe 내보내기는 아직 진행하지 않았다.
- 런처 매트 화면: 로고를 C 매트 가운데에 세로 45%로, (주)퍼트존 글자를 퍼팅하는 사람 방향으로 고침. 사용자가 전한 Codex 보고: 시험 219개 통과, push 368e41d, exe 와 묶음 완료. **현장 확인은 아직.**
- 로고 크기는 `scripts/mat_view.gd` 의 `LOGO_MAT_RATIO` 로 바꾼다.
- **2026-12-22 틱택토 2.2.4 업데이트와 현장용 묶음 제작 완료** (`62aee90`). CLI 완료 보고에 따르면 PR #4의 방향 계산을 확인하고 출발 원과 판이 겹치지 않는 시험을 추가했다. 자동 시험 36개(`test_bingo_show` 포함)와 판 위치 검사 134개가 모두 통과했다. GitHub에 Push했고 기존 설정 파일 19개를 보존했다.
- 로컬에서 `D:\bingo_release`, `D:\putting_games\games\bingo`, `D:\putting_games_20261222.zip`에 든 exe의 SHA256과 game.json 버전이 모두 같음을 확인했다. exe 수정 시각은 2026-12-22 14:19:37이다. F2 문구 `2.2.4 (exe 2026-12-22 14:19)`는 코드와 실행 로그로 확인했다. 실제 화면에서 잘 보이는지는 현장 확인이 필요하다.

## 8. 남은 일 (위에서부터)

- 볼링 1.3.2의 현장 프로젝터·제어 모니터에서 C 보정을 저장하고 실제 공을 좌우로 굴려 투영 적중 및 궤적 끝을 대조한다. 후속 게임 확대는 현장 결과 확인 뒤 진행한다.
1. **현장 PC에 틱택토 2.2.4를 설치하고 실제 매트에서 확인한다.** 기존 설정은 보존한다. 런처에서 게임을 연 뒤 F2 버전이 잘 보이는지, 3×3과 5×5 판 전체가 출발 원 반대쪽에 있는지, 공이 멈춘 칸과 판정이 맞는지 본다. 이전 PC 묶음은 2.2.3이었다. 겹침의 원인은 아직 확정되지 않았다. 문제가 계속되면 설정을 바꾸기 전에 매트 전체 사진과 실행 로그를 확보한다. `NEXT_TICTACTOE.md`는 최초 계획이며 최신 진행 상태는 `CODEX_CLI_HANDOFF.md`를 따른다.
2. 런처 로고 크기, 가운데 위치, 글자 방향 현장 확인.
3. 바둑이 1.1.4를 기준으로 가로 진행 화면과 터치 카드 선택, 점수·홀 기록, 세로 궤적을 검토한다. 공통 스킬의 첫 사례는 템플릿 `docs/GAME_GUIDE_ROLLOUT.md`를 따르고, 로컬 `BADUGI_LANDSCAPE_UI.md`가 있으면 구현·캡처·좌우 적중 시험에 참고한다. 현장에서는 프로젝터 카드 가독성, 투영 위치와 실제 적중 칸, 스피커의 족보 음성을 확인한다.
4. 섯다가 갑자기 꺼지는 문제(원인 모름). 로그가 에러 없이 끊긴다. Windows 한국어 음성 안내가 의심되지만 확실하지 않다.
5. 현장에서 모니터 3~4개일 때 번호가 섞이지 않는지, 공 궤적이 맞는지 확인.
6. 볼트래커가 매트를 자동으로 맞추는 기능은 나중 선택(`plans/calib-docs`).

## 9. 기록하는 법
일이 끝날 때마다 7번과 8번을 고치고 날짜, 버전, 커밋 번호를 적는다.

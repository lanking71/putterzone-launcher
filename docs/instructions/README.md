# 단계 5 지시서 모음

게임 쪽(다른 저장소)에 넣을 일을 저장소마다 따로 썼어요. **순서대로** 해요. 각 파일의 코드 블록 안 글을 그 저장소 폴더에서 Claude Code 에게 붙여 넣어요.

| 순서 | 파일 | 어느 폴더에서 | 하는 일 |
|---|---|---|---|
| 1 | `5-1_golf-game-template.md` | `D:\무한테크프로젝트_1\Game\godori\golf-game-template` | 하네스에 런처 규칙을 한 번 넣어요. **이게 먼저예요.** 나머지는 여기서 복사해요 |
| 2 | `5-2_bowling.md` | `D:\무한테크프로젝트_1\Game\Bowling\bowling` | 볼링에 적용 |
| 3 | `5-3_darts.md` | `D:\무한테크프로젝트_1\Game\darts` | 다트에 적용 |
| 4 | `5-4_godori.md` | `D:\무한테크프로젝트_1\Game\godori\godori` | 섯다(godori)에 적용. core 폴더가 없어서 따로 써요 |

모두 읽어 둘 문서: 런처 저장소의 `docs/GAME_SIDE.md` (규칙), `docs/GAME_JSON.md` (game.json), `tools/check_game_json.py` (검사 도구).
지시서 안에서는 런처 저장소를 `D:\무한테크프로젝트_1\Game\launcher` 로 불러요.

## 끝난 뒤 한 번에 확인

1. 세 게임(섯다·볼링·다트)을 `/export` 로 `D:\seotda_release`, `D:\bowling_release`, `D:\darts_release` 에 내보내요. (game.json 이 같이 생겨요)
2. 런처 `settings/dev_games.cfg` 에 그 세 폴더를 적고 런처를 켜요. 카드 3장이 보여야 해요.
3. 카드마다 [▶ 시작] → 처음 메뉴의 🏠 → 런처로 돌아오는지, 우승 화면의 두 버튼, 3분 자동 종료까지 봐요.
4. 세 게임을 번갈아 켜서, 매번 볼트래커에 바로 붙는지(연결됨 글자) 봐요.

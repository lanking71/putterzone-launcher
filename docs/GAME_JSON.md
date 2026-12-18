# game.json 규칙

게임 폴더 안에 `game.json` 1개와 그림이 있으면 런처가 스스로 알아봐요. (기획서 `PLAN.md` 2번)

```json
{
  "id": "bowling",
  "name": "볼링",
  "name_en": "BOWLING",
  "exe": "bowling_putting.exe",
  "category": ["sports"],
  "tags": ["공굴리기", "핀"],
  "players": [1, 4],
  "minutes": 15,
  "age": "all",
  "difficulty": ["아마추어", "프로", "투어프로"],
  "cover": "cover.png",
  "preview": "preview.png",
  "version": "1.0.0",
  "added": "2026-12-15",
  "show": true
}
```

| 칸 | 뜻 | 꼭 필요? |
|---|---|---|
| id | 영어 이름. 절대 안 바뀜 (기록·인기 순위가 이걸로 셈) | 꼭 |
| name | 카드에 보일 한국어 이름 | 꼭 |
| name_en | 영어 이름 (카드 이름 아래 작게, 2번 모니터 소개에도 나와요). 없으면 영어 줄이 안 보여요 | 아니요 |
| exe | 같은 폴더 안 exe 파일 이름 (폴더 밖으로 나가는 `..` 은 안 돼요) | 꼭 (파일도 있어야 해요) |
| category | 분류 id 목록 (비어 있으면 안 돼요) | 꼭 |
| players | `[최소, 최대]` 인원. 1 이상, 최소 ≤ 최대. 카드에는 "1-4인" (최소=최대면 "2인") 으로 나와요 | 꼭 |
| cover | 카드 그림 (세로 600×800 png). 없으면 이름 글자로 만든 기본 카드 | 아니요 |
| preview | 큰 모니터 소개 그림 (가로 1920×1080). 없으면 cover | 아니요 |
| tags, minutes, age, difficulty | 찾기·소개용 | 아니요 |
| added | `YYYY-MM-DD`. 30일 동안 "NEW" 딱지 | 아니요 |
| show | false 면 숨김. 없으면 true | 아니요 |

## 못 쓰는 게임

꼭 필요한 칸이 없거나, exe 파일이 없거나, json 이 깨졌으면 그 게임은 **화면에 안 나와요.**
이유는 `settings/logs/launcher_YYYYMMDD.txt` 에 한 줄 적혀요.
`show: false` 는 "일부러 숨김"이라 기록하지 않아요.

## 시험할 때 (에디터 실행)

`settings/dev_games.cfg` (에디터에서는 `user://` 폴더 안):

```ini
[folders]
paths=["D:/seotda_release", "D:/darts_release", "D:/bowling_release", "D:/fake_games"]
```

- 폴더 안에 `game.json` 이 있으면 그 폴더가 게임 1개예요.
- 없으면 그 폴더 안의 하위 폴더들을 게임으로 봐요. (가짜 게임 200개 폴더를 통째로 적을 수 있어요)

## 게임 쪽 규칙과 검사

- 게임이 지킬 규칙(🏠 버튼, 3분 자동 종료, 끄는 순서, 폴더 모양): `docs/GAME_SIDE.md`
- game.json 검사: `python tools/check_game_json.py D:/bowling_release` (게임 저장소에 복사해서 써요)

## 켜는 방법

런처는 `exe --from-launcher` 쪽지와 함께 게임을 켜요. 개발용으로 exe 이름이 `.cmd` / `.bat` 이면 `cmd.exe /c` 로 켜요.

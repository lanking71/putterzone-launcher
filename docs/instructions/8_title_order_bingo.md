# 지시서 8: 제목 "퍼팅 월드 네트워크", 아래 글씨, 게임 순서, 삼목 → 빙고

`D:\game\launcher` 에서 CLI에 아래 상자 글을 그대로 붙여 넣으세요.
(이 파일은 `docs\instructions\8_title_order_bingo.md` 로 저장해 두면 좋아요.)

```
런처 화면 글자와 게임 순서를 바꿔 줘. 설명은 초등학생도 알 수 있게 아주 쉬운 한국어로.
빙고 게임 자체(게임 저장소) 수정은 나중에 따로 한다. 지금은 런처만.

[1. 제목]
- 런처 이름: 한국어 "퍼팅 월드 네트워크", 영어 "Putting World Network"
  (사진의 "Networld" 는 오타라서 "Network" 로 고침)
- scripts/screen_views.gd 한 곳에만 둔다:
    const TITLE := "퍼팅 월드 네트워크"
    const TITLE_EN := "Putting World Network"
  창 제목, 2번 큰 모니터, 3번 터치, 1번 매트 글자가 모두 이 값을 쓴다. 다른 곳에 이름을 직접 쓰지 마.
- 2번 큰 모니터와 3번 터치 화면의 큰 제목은 두 줄로 예쁘게:
    윗줄  퍼팅 월드 네트워크      (크게, 굵게)
    아랫줄 Putting World Network  (윗줄의 약 45% 크기, 글자 사이 조금 띄우기)
  두 줄 모두 가운데 정렬. 로고 자리는 지금 그대로.
- 1번 매트(프로젝터)는 흰색만. 지금처럼 로고 중심, 제목 글자가 있으면 같은 두 줄 흰색.
- 퍼트존 로고, "(주)퍼트존" 글자 그림은 그대로 둔다 (회사 이름이라서).
- exe 이름(퍼트존퍼팅천국.exe)과 저장소 이름은 지금은 그대로 둔다.

[2. 맨 아래 글씨]
- 2번 큰 모니터와 3번 터치 화면 맨 아래 가운데에 한 줄:
    Design & Building © 2026 PUTTZONE
  ScreenViews.FOOTER 상수로. 작고(약 22~26px) 은은한 색(흰색 60% 투명 또는 바탕에 맞는 회색),
  화면 아래에서 약 24px 띄우기. 카드나 ◀ ▶ 버튼, 쪽 표시(● ○)와 겹치지 않게 자리를 맞춰.
  세로 모니터일 때도 아래 가운데.

[3. 게임 순서 (런처가 정함)]
- 지금은 게임을 이름 가나다순으로 놓는다(game_library.gd 의 sort). 바꿔 줘:
  settings/launcher.cfg [launcher] game_order 목록 순서대로, 목록에 없는 게임은 그 뒤에 가나다순.
  기본값(설정이 없을 때):
    1 빙고 BINGO      1-2인
    2 다트 DART       1-4인
    3 바둑이 BADUGI   1-4인
    4 볼링 BOWLING    1-4인
    5 섯다 SUTDA      1-4인
    6 포켓볼 POCKETBALL 1-4인
  game_order 에는 game.json 의 id 를 적는다. 지금 dev_games 폴더들과 games 폴더에 있는
  game.json 을 읽어서 실제 id 를 찾아 기본값을 만들어 줘 (예: bingo 또는 sammok, darts, badugi,
  bowling, seotda, pocketball 등). 못 찾은 게임이 있으면 나에게 알려 줘.
- "전체" 탭과 게임이 12개 이하라 탭 없이 보일 때 이 순서를 쓴다.
  ⭐추천·🔥인기·🆕새 게임·🕘최근 탭은 원래 규칙(추천 순서, 많이 한 순서…) 그대로.
- F2 "⭐ 추천 게임 고르기" 옆에 "↕ 게임 순서 바꾸기" 버튼: 목록에서 위/아래 화살표로 순서 바꾸고 저장.

[4. 카드에 영어 이름과 인원]
- game.json 에 "name_en" 칸을 새로 받는다 (없어도 됨). docs/GAME_JSON.md 표에 추가.
- 카드 글자: 윗줄 한국어 이름(크게), 아랫줄 영어 이름(작게), 그 아래 인원 "1-4인".
  인원 글자 모양을 "👥 1~4명" 대신 "1-4인" 으로 (최소=최대면 "2인").
- name_en 이 없으면 영어 줄은 안 보인다.
- 2번 모니터 큰 소개에도 영어 이름 같이.

[5. 삼목 → 빙고]
- 삼목 게임 폴더의 game.json 을 고쳐 줘 (게임 exe 는 그대로):
    "name": "빙고", "name_en": "BINGO", "players": [1, 2]
  id 는 지금 값을 그대로 둔다 (켠 기록·인기 순위가 id 로 이어지기 때문).
  나중에 빙고 게임을 새로 만들 때 id 를 바꿀지 다시 정한다.
- 다른 게임 game.json 에도 name_en 을 넣어 줘:
    다트 DART / 바둑이 BADUGI / 볼링 BOWLING / 섯다 SUTDA / 포켓볼 POCKETBALL
  (볼링은 사진에 BALLING 으로 적혀 있었는데 BOWLING 이 맞는 글자)
- tools/write_game_json.py 와 tools/check_game_json.py 도 name_en 을 알게 고쳐 줘.
- 이 game.json 변경은 각 게임 저장소의 launcher/game.json 에도 똑같이 넣어야 다음 /export 때
  되돌아가지 않는다. 어느 저장소의 어느 파일을 고쳐야 하는지 목록으로 알려 줘 (그건 내가 따로 시킬게).

[6. 테스트·사진]
- tests: game_order 순서대로 놓이는지, 목록에 없는 게임은 뒤에 가나다순인지,
  name_en 없을 때 카드가 깨지지 않는지, 인원 글자 "1-4인"/"2인".
- docs/screenshots 의 2_monitor, 3_touch_cards 를 새로 찍어 줘.

끝나면 F11 시험 모드로 무엇을 보면 되는지 쉽게 알려 주고, 커밋·push 해 줘.
```

---

## 고친 오타 (사진 → 지시서)

| 사진 | 지시서 |
|---|---|
| Putting World **Networld** | Putting World **Network** |
| **BALLING** | **BOWLING** |
| 2026**@** PUTTZONE | **©** 2026 PUTTZONE (저작권 표시는 보통 ©를 써요. @ 그대로 원하시면 알려 주세요) |

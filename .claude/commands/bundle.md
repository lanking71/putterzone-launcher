---
description: 현장 설치용 묶음 폴더(D:\putting_games)와 zip 을 만들어요
argument-hint: "[--skip-tests] [--skip-launcher] [--no-zip] [--lenient]"
---
현장 설치용 묶음을 만들어 주세요. 옵션: $ARGUMENTS

1. `python tools/make_bundle.py $ARGUMENTS` 를 실행해요. (D:\*_release 중 game.json 이 있는 게임을 **자동으로** 찾아요. 게임 이름을 코드에 적지 않아요.)
2. 중간에 멈추면(시험·game.json 검사 실패) 이유를 쉬운 말로 설명하고, 게임 쪽 `/export` 를 다시 하라고 안내해요. 묶음 폴더는 바뀌지 않았다고 알려 줘요.
3. 끝나면 만든 폴더, zip 크기, 들어간 게임 목록을 알려 주세요.
4. 각 게임의 settings\ 는 덮어쓰지도, 새로 복사하지도 않아요. (이 PC 의 설정이 현장으로 가면 안 돼요)
5. 새 게임이 생겼을 때: 그 게임 저장소에서 `/export` → 여기서 `/bundle` 만 하면 돼요.

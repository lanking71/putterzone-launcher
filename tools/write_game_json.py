"""진짜 게임 3개(섯다·볼링·다트) 릴리스 폴더에 game.json 을 손으로 만들어 넣어요.
나중에는 게임 하네스가 자동으로 만들어요. 쓰는 법:  python tools/write_game_json.py
이미 game.json 이 있으면 덮어쓰지 않아요. cover.png 는 없으면 런처가 기본 카드를 만들어요.
"""
import json
from pathlib import Path

# 인원 규칙: 빙고만 [1, 2], 나머지 게임은 모두 [1, 4]
GAMES = [
    ("D:/seotda_release", {"id": "seotda", "name": "섯다", "name_en": "SUTDA", "exe": "seotda_putting.exe", "category": ["hwatu"], "players": [1, 4]}),
    ("D:/bowling_release", {"id": "bowling", "name": "볼링", "name_en": "BOWLING", "exe": "bowling_putting.exe", "category": ["sports"], "players": [1, 4]}),
    ("D:/darts_release", {"id": "darts", "name": "다트", "name_en": "DART", "exe": "darts_putting.exe", "category": ["sports"], "players": [1, 4]}),
]

for folder, info in GAMES:
    path = Path(folder) / "game.json"
    if not Path(folder).exists():
        print("폴더가 없어요:", folder)
    elif path.exists():
        print("이미 있어요 (그대로 둠):", path)
    else:
        info.update({"cover": "cover.png", "version": "1.0.0", "added": "2026-12-15", "show": True})
        path.write_text(json.dumps(info, ensure_ascii=False, indent=2), encoding="utf-8")
        print("만들었어요:", path)

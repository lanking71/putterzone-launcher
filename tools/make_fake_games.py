"""시험용 가짜 게임 폴더를 만들어요. (게임이 많을 때 넘기기가 잘 되나 보려고)

쓰는 법:
    python tools/make_fake_games.py D:/fake_games          # 200개
    python tools/make_fake_games.py D:/fake_games 500       # 500개
    python tools/make_fake_games.py D:/fake_games 200 --broken   # 못 쓰는 게임 3개도 섞기

그다음 settings/dev_games.cfg (에디터에서는 user:// 폴더 안) 에 적어요:
    [folders]
    paths=["D:/fake_games"]

가짜 게임은 run.cmd 를 켜요. 6초 뒤에 저절로 꺼져요.
"""
import json
import sys
from pathlib import Path

CATS = ["hwatu", "sports", "family", "party", "practice"]


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        print(__doc__)
        sys.exit(1)
    out = Path(args[0])
    count = int(args[1]) if len(args) > 1 else 200
    for i in range(1, count + 1):
        folder = out / f"fake_{i:04d}"
        folder.mkdir(parents=True, exist_ok=True)
        info = {
            "id": f"fake_{i:04d}",
            "name": f"가짜게임 {i}",
            "exe": "run.cmd",
            "category": [CATS[i % len(CATS)]],
            "players": [1, 1 + (i % 4)],
            "minutes": 5 + i % 20,
            "added": "2026-12-01" if i % 10 == 0 else "2025-01-01",
            "version": "0.0.1",
            "show": True,
        }
        (folder / "game.json").write_text(json.dumps(info, ensure_ascii=False, indent=2), encoding="utf-8")
        (folder / "run.cmd").write_text("@echo off\r\nping -n 7 127.0.0.1 >nul\r\n", encoding="ascii")
    if "--broken" in sys.argv:
        (out / "broken_json").mkdir(exist_ok=True)
        (out / "broken_json" / "game.json").write_text("{ 이건 깨진 파일", encoding="utf-8")
        (out / "no_exe").mkdir(exist_ok=True)
        (out / "no_exe" / "game.json").write_text(json.dumps({"id": "no_exe", "name": "exe없음", "exe": "none.exe", "category": ["sports"], "players": [1, 2]}), encoding="utf-8")
        (out / "hidden").mkdir(exist_ok=True)
        (out / "hidden" / "run.cmd").write_text("@echo off\r\n", encoding="ascii")
        (out / "hidden" / "game.json").write_text(json.dumps({"id": "hidden", "name": "숨김", "exe": "run.cmd", "category": ["sports"], "players": [1, 2], "show": False}), encoding="utf-8")
    print(f"가짜 게임 {count}개를 {out} 에 만들었어요.")


if __name__ == "__main__":
    main()
